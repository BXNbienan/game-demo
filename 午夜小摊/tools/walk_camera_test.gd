extends SceneTree
## Run using an actual renderer with --fixed-fps 120 --resolution 1440x810.

var game: Node2D
var failures := 0
var sampled_fps := 120
var player_marker: Sprite2D

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		failures += 1

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This regression samples drawn frames. Use a window with --fixed-fps 120.")
		quit(2)
		return
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		sampled_fps = int(args[0])
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	var marker_image := Image.create_empty(3, 2, false, Image.FORMAT_RGBA8)
	marker_image.fill(Color.MAGENTA)
	player_marker = Sprite2D.new()
	player_marker.texture = ImageTexture.create_from_image(marker_image)
	player_marker.position = Vector2(0, -19)
	player_marker.z_index = 25
	game.player.add_child(player_marker)
	await RenderingServer.frame_post_draw
	print("Output scale: ", root.get_stretch_transform().get_scale(), " | physics: ", Engine.physics_ticks_per_second)
	await walk("farm", Vector2(297, 260), false)
	await walk("farm", Vector2(297, 239), true)
	await walk("market", Vector2(260, 271), false)
	await walk("shop", Vector2(278, 273), false)
	await validate_transfer()
	quit(failures)

func walk(room: String, start: Vector2, diagonal: bool) -> void:
	game.enter_room(room)
	game.player.position = start
	game.player.reset_physics_interpolation()
	game.camera.snap_to_target()
	await RenderingServer.frame_post_draw
	Input.action_press("move_right")
	if diagonal:
		Input.action_press("move_down")
	for i in range(roundi(sampled_fps * 0.32)):
		await RenderingServer.frame_post_draw

	var scale := root.get_stretch_transform().get_scale()
	var previous := root.canvas_transform.origin * scale
	var stationary := 0
	var max_step := 0.0
	var backwards := 0
	var aligned := true
	var largest_player_step := 0
	var last_marker := -1
	var markers_sampled := 0
	var samples := roundi(sampled_fps * 0.65)
	var position_before: Vector2 = game.player.position
	for i in range(samples):
		await RenderingServer.frame_post_draw
		var current := root.canvas_transform.origin * scale
		var movement := previous - current
		if absf(movement.x) < 0.01:
			stationary += 1
		if movement.x < -0.01 or (diagonal and movement.y < -0.01):
			backwards += 1
		aligned = aligned and current.is_equal_approx(current.round())
		max_step = maxf(max_step, maxf(absf(movement.x), absf(movement.y)))
		previous = current
		if room == "farm" and not diagonal and i < 24:
			var marker := player_left_pixel(scale)
			if marker >= 0:
				markers_sampled += 1
				if last_marker >= 0:
					largest_player_step = maxi(largest_player_step, absi(marker - last_marker))
			last_marker = marker
	Input.action_release("move_right")
	Input.action_release("move_down")
	var allowed_step := ceilf(game.player.speed * scale.x / sampled_fps) + 1.0
	check(game.player.position.distance_to(position_before) > 35.0, room + " input moved freely")
	check(aligned and stationary < samples * 0.16 and backwards == 0 and max_step <= allowed_step,
		"%s %s every render frame follows smoothly (held %d/%d, reversed %d, largest %.1f px)" %
		[room, "diagonal" if diagonal else "straight", stationary, samples, backwards, max_step])
	if room == "farm" and not diagonal:
		check(markers_sampled == 24 and largest_player_step <= 2,
			"Rendered player remains stable relative to the camera (largest %d px)" % largest_player_step)

func player_left_pixel(scale: Vector2) -> int:
	var image := root.get_texture().get_image()
	var predicted := Vector2i((root.canvas_transform * player_marker.global_position * scale).round())
	for x in range(predicted.x - 14, predicted.x + 15):
		for y in range(predicted.y - 6, predicted.y + 7):
			if image.get_pixel(x, y).is_equal_approx(Color.MAGENTA):
				return x
	return -1

func validate_transfer() -> void:
	for room in ["market", "shop", "farm", "home"]:
		game.enter_room(room)
		await RenderingServer.frame_post_draw
		var viewport: Vector2 = game.camera.get_viewport_rect().size
		var world_offset := root.canvas_transform.affine_inverse() * Vector2.ZERO
		var visible_end: Vector2 = world_offset + viewport / game.camera.zoom
		var bounds: Vector2 = game.map_size()
		var half_view := (visible_end - world_offset) * 0.5
		var target: Vector2 = game.camera.global_position.clamp(half_view, bounds - half_view)
		check(world_offset.x >= -0.01 and world_offset.y >= -0.01
			and visible_end.x <= bounds.x + 0.01 and visible_end.y <= bounds.y + 0.01
			and (world_offset + half_view).distance_to(target) <= 1.0,
			"First rendered frame is centered on the new spawn and stays inside " + room)
