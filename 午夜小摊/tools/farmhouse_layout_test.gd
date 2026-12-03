extends SceneTree
## Exercises the real farmhouse controls. An optional output folder collects in-game screenshots.
const Farmhouse := preload("res://scripts/world/FarmhouseInterior.gd")
const SIZES := [Vector2(768,448), Vector2(864,480), Vector2(960,512)]

var game: Node2D
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(passed: bool, label: String) -> void:
	print("PASS " if passed else "FAIL ", label)
	if not passed:
		failures += 1

func tap(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event, true)

func settle(point: Vector2) -> void:
	game.player.position = point
	game.player.reset_physics_interpolation()
	game.camera.snap_to_target()
	for _tick in range(5):
		await physics_frame
	await process_frame

func use_station(id: String, code: Key = KEY_E) -> void:
	var point := Farmhouse.approach(game.map_size(), id)
	await settle(point + Vector2(7, 0))
	Input.action_press("move_left")
	for _tick in range(5):
		await physics_frame
	Input.action_release("move_left")
	await physics_frame
	tap(code)

func photograph(id: String, at: Vector2) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await settle(at)
	game.toast_manager.dismiss()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(args[0].path_join(id + ".png")) == OK, "Screenshot " + id)

func overview(id: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	var camera_view := SubViewport.new()
	camera_view.size = Vector2i(game.map_size())
	camera_view.world_2d = game.get_world_2d()
	camera_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	camera_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(camera_view)
	await process_frame
	await RenderingServer.frame_post_draw
	check(camera_view.get_texture().get_image().save_png(args[0].path_join(id + ".png")) == OK, "Overview " + id)
	camera_view.queue_free()

func cook_at_home() -> void:
	game.produce_stock[0] = 3
	game.raw_stock[0] = 3
	var dishes_before: int = game.stock[0]
	await use_station("hearth")
	check(game.kitchen_panel_visible(), "E opens the visual kitchen at the farmhouse stove")
	if not game.kitchen_panel_visible():
		return
	tap(KEY_1)
	tap(KEY_ENTER)
	check(game.cooking_item == 0 and game.produce_stock[0] == 2 and game.raw_stock[0] == 2,
		"The daytime kitchen consumes the same shared ingredients exactly once")
	var batch: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.enter_room("farm")
	game.apply_save_dict(batch)
	check(game.kitchen_panel_visible() and game.cooking_item == 0 and game.cooking_room == "home"
		and game.produce_stock[0] == 2 and game.raw_stock[0] == 2, "Reloading the active home stove restores the pan and its paid ingredients")
	for _action in range(2):
		game._update_cooking(0.45)
		game.cooking.heat.cursor = 0.5
		tap(KEY_SPACE)
	check(game.cooking_item < 0 and game.stock[0] == dishes_before + 1 and game.quality_stock[0].back() == 2,
		"Two gold input actions finish one perfect serving in shared storage")
	tap(KEY_ESCAPE)
	await use_station("hearth", KEY_C)
	check(game.kitchen_panel_visible(), "C reopens the kitchen beside the farmhouse stove")
	if game.kitchen_panel_visible():
		tap(KEY_ESCAPE)
	await use_station("prep")
	check(game.kitchen_panel_visible(), "E at the farmhouse chopping block also opens recipes")
	if game.kitchen_panel_visible():
		tap(KEY_ESCAPE)

func verify_save() -> void:
	var pos := Farmhouse.approach(game.map_size(), "tea") + Vector2(10, 9)
	await settle(pos)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	var funds: int = game.cash
	var seeds: int = game.seed_stock[0]
	var stock: int = game.stock[0]
	var level: int = game.house_level
	var style: int = game.house_style
	check(int(saved.get("farmhouse_layout", 0)) == 1, "New saves identify the current farmhouse layout")
	game.enter_room("farm")
	game.apply_save_dict(saved)
	check(game.room == "home" and game.player.position.is_equal_approx(pos), "New farmhouse saves restore exact feet position")
	saved.erase("farmhouse_layout")
	saved.session.position = [240, 207]
	game.apply_save_dict(saved)
	check(game.player.position.is_equal_approx(game.home_door_pos() + Vector2(0,-30))
		and game._position_is_clear(game.player.position), "Legacy farmhouse saves arrive inside the new doorway")
	check(game.cash == funds and game.stock[0] == stock and game.seed_stock[0] == seeds
		and game.house_level == level and game.house_style == style,
		"Legacy migration preserves food, seed purchases, cash and renovation progress")

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await settle(GameData.FARM_DOOR)
	tap(KEY_E)
	if game.room != "home":
		check(false, "The farm front door opens the farmhouse")
		quit(1)
		return
	check(game.map_size() == SIZES[0] and game.has_bed(), "The first-day farmhouse is spacious and has a usable bed")
	await use_station("storage")
	check(game.inventory_open, "E at the chest opens shared storage")
	if game.inventory_open:
		tap(KEY_I)
	game.farm_tools.water = 2
	await use_station("water")
	check(game.farm_tools.water == game.farm_tools.WATER_CAPACITY, "The indoor water crock fills the watering can")
	await use_station("seeds")
	check(game.seed_panel_visible(), "E at the indoor seed cabinet opens seed ordering")
	if game.seed_panel_visible():
		tap(KEY_1)
		var before: int = game.seed_stock[0]
		var cash: int = game.cash
		tap(KEY_ENTER)
		check(game.seed_stock[0] == before+1 and game.cash == cash-int(GameData.FARM_CROPS[0].seed_cost),
			"Ordering from the cabinet adds the seed and deducts its configured price")
		tap(KEY_ESCAPE)
	game.toast_manager.dismiss()
	await use_station("forecast")
	check(not game.toast_manager.message.is_empty(), "The indoor noticeboard displays the night forecast")
	game.toast_manager.dismiss()
	await use_station("tea")
	check(not game.toast_manager.message.is_empty(), "The tea table displays the farm journal")
	await cook_at_home()
	await photograph("farmhouse-kitchen", Vector2(197,226))
	await photograph("farmhouse-bedroom", Farmhouse.approach(game.map_size(), "bed") + Vector2(18, 13))
	await photograph("farmhouse-hall", Vector2(390,295))
	await overview("farmhouse-plan")
	await verify_save()

	await use_station("bed")
	check(game.sleep_phase == 1, "The first-day bed starts the sleep transition")
	var day: int = game.farm_day
	game._update_sleep(1.0)
	tap(KEY_ENTER)
	game._update_sleep(1.0)
	check(game.sleep_phase == 0 and game.farm_day == day + 1 and game.room == "home"
		and game._position_is_clear(game.player.position), "A full night advances the day and wakes at a clear spot indoors")

	game.cash = 1000
	for level in [1, 2]:
		await use_station("upgrade")
		check(game.panel_open and game.panel_mode == "upgrade", "Renovation bench works at level %d" % level)
		if level == 2:
			var style_cash: int = game.cash
			tap(KEY_2)
			check(game.house_style == 1 and game.cash == style_cash - GameData.HOUSE_STYLES[1].cost,
				"Changing the interior finish keeps the existing renovation price")
		var cash: int = game.cash
		tap(KEY_4)
		check(game.house_level == level + 1 and game.map_size() == SIZES[level]
			and game.cash == cash - GameData.HOUSE_EXPAND_COSTS[level-1],
			"Renovating expands both dimensions at the advertised price")
		if game.panel_open:
			tap(KEY_ESCAPE)
		check(game.camera.limit_right == int(SIZES[level].x) and game.camera.limit_bottom == int(SIZES[level].y),
			"The home camera uses the expanded walls")
	await verify_save()
	await use_station("door")
	check(game.room == "farm" and game._position_is_clear(game.player.position), "The enlarged house returns to the farm door")
	game._begin_night_market()
	await photograph("town-west", Vector2(160,192))
	await photograph("town-square", Vector2(934,205))
	await photograph("town-river", Vector2(944,495))
	await overview("town-plan")
	print("Farmhouse test failures: ", failures)
	quit(1 if failures else 0)
