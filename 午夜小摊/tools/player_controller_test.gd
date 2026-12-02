extends SceneTree

const Controller := preload("res://scripts/actors/PlayerController.gd")
var game: Node2D
var player: CharacterBody2D
var sprite: AnimatedSprite2D
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ", message)
	if not ok:
		failures += 1

func steps(count: int) -> void:
	for i in range(count):
		await physics_frame
	await process_frame

func relocate(point: Vector2) -> void:
	player.position = point
	player.reset_physics_interpolation()
	game.camera.snap_to_target()
	await steps(2)

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name + ".png"))

func check_atlas() -> void:
	var source := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/player_sheet.png"))
	check(source.get_size() == Vector2i(256, 256) and source.get_format() == Image.FORMAT_RGBA8, "Transparent source atlas is 256 × 256")
	for row in range(4):
		for col in range(4):
			var cell := source.get_region(Rect2i(64 * col, 64 * row, 64, 64))
			var pixels := cell.get_used_rect()
			check(pixels.has_area() and pixels.end.y == 61 and pixels.position.x * 2 + pixels.size.x == 64,
				"Cell %d,%d is centered and touches the same row-local baseline" % [col, row])
			if row == 2:
				cell.flip_x()
				check(cell.get_data() == source.get_region(Rect2i(64 * col, 192, 64, 64)).get_data(),
					"Left profile is the exact mirror of right column %d" % col)
	var standing := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/player_idle.png"))
	check(standing.get_size() == source.get_size(), "Standing and walking atlases share the same cell layout")
	for row in range(Controller.ROWS.size()):
		var direction: String = Controller.ROWS[row]
		var idle := StringName("idle_" + direction)
		var walk := StringName("walk_" + direction)
		var frames := sprite.sprite_frames
		check(frames.get_frame_count(idle) == 4 and frames.get_animation_loop(idle)
			and frames.get_animation_speed(idle) == 2.0 and frames.get_frame_count(walk) == 4
			and frames.get_animation_speed(walk) == 8.0, "Separate slow standing and 8 FPS walking loops for " + direction)
		var rest := standing.get_region(Rect2i(0, row*64, 64, 64))
		var soles := rest.get_region(Rect2i(0, 50, 64, 14)).get_data()
		check(standing.get_region(Rect2i(128, row*64, 64, 64)).get_data() != rest.get_data(),
			"Breathing has distinct upper-body pixels for " + direction)
		for col in range(4):
			var region := Rect2i(col*64, row*64, 64, 64)
			var breath := standing.get_region(region)
			check(breath.get_used_rect().end.y == 61 and breath.get_region(Rect2i(0, 50, 64, 14)).get_data() == soles
				and rest.get_data() != source.get_region(region).get_data(), "Planted standing feet and distinct pose %s %d" % [direction, col])

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	player = game.player
	sprite = player.get_node("AnimatedSprite2D")
	await steps(3)
	check_atlas()
	check(sprite.animation == &"idle_down" and sprite.frame == 0 and sprite.visible, "Existing Main starts with a visible down-facing atlas idle")
	check(sprite.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and (sprite.offset.y + 61 - 32) * sprite.scale.y == 0,
		"Nearest sprite places the frame's foot baseline on the physics origin")
	check(player.get_node("GroundShadow").z_index == -1, "Ground shadow is below the player")
	await relocate(Vector2(286, 265))
	Input.action_press("move_right")
	await steps(16)
	check(player.position.x > 298 and sprite.animation == &"walk_right" and sprite.frame > 0, "Right moves and advances the atlas at 8 FPS")
	var before: Vector2 = player.position
	Input.action_press("move_up")
	await steps(10)
	check(player.position.x > before.x and player.position.y < before.y and sprite.animation == &"walk_right",
		"Diagonal input moves on both axes while keeping the horizontal facing")
	Input.action_release("move_right")
	await steps(3)
	check(sprite.animation == &"walk_up", "Keeping only up switches to up row")
	Input.action_release("move_up")
	await steps(3)
	check(sprite.animation == &"idle_up" and sprite.frame == 0, "Stopping returns to the first frame of the current direction")
	Input.action_press("move_left")
	await steps(10)
	check(sprite.animation == &"walk_left" and not sprite.flip_h, "Left uses the already-mirrored fourth row")
	Input.action_release("move_left")
	await steps(3)
	game.open_shared_inventory()
	before = player.position
	Input.action_press("move_down")
	await steps(7)
	Input.action_release("move_down")
	check(player.position == before and sprite.animation == &"idle_left", "Inventory blocks movement without changing the remembered direction")
	game.inventory_open = false

	game.enter_room("market")
	game.stock[0] = 2
	await relocate(Vector2(471, 257))
	var carry: Node2D = player.get_node("CarryAnchor")
	for direction in ["down", "right", "up", "left"]:
		Input.action_press("move_" + direction)
		await steps(9)
		var pose: Vector2 = Controller.CARRY_OFFSETS[direction]
		check(not carry._recipe.is_empty() and carry.position.x == pose.x and absf(carry.position.y - pose.y) <= 1.11
			and carry.z_index == (-1 if direction == "up" else 0), "Selected dish follows facing and depth for " + direction)
		if direction == "right":
			var low := carry.position.y
			var high := carry.position.y
			for tick in range(12):
				await steps(1)
				low = minf(low, carry.position.y)
				high = maxf(high, carry.position.y)
			check(high - low >= 0.6, "Dish rises and falls with the walking animation")
		Input.action_release("move_" + direction)
		await steps(3)
		check(carry.position == pose and sprite.frame == 0 and sprite.animation == StringName("idle_" + direction),
			"Releasing movement enters the planted stance for " + direction)
		await capture("carry-" + direction)
		before = player.position
		await steps(82)
		check(sprite.frame > 0 and carry.position.y < pose.y and carry.position.y >= pose.y-1.0
			and player.position == before and player.velocity == Vector2.ZERO, "Idle breathing moves the dish but never the feet for " + direction)
	game.hotbar_controller.select_slot(1)
	await steps(2)
	check(carry._recipe.is_empty(), "An empty hotbar slot hides the carried dish")
	quit(failures)
