extends SceneTree
## Uses actual inputs, transactions, save paths and rendering nodes.

var game: Node2D
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		failures += 1

func key(code: Key, shift: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.shift_pressed = shift
	root.push_input(event, true)

func click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		root.push_input(event, true)

func frames() -> void:
	for i in range(4):
		await physics_frame
	await process_frame

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name + ".png"))

func aim(cell: Vector2i) -> void:
	game.player.facing_name = "right"
	game.player.position = game.farm.tile_center(cell) - Vector2(game.farm_tools.reach, 0)
	game.camera.global_position = game.player.global_position

func empty_tile() -> Dictionary:
	return {"crop": -1, "growth": 0, "watered": false, "plant_cost": 0.0}

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.player.set_physics_process(false)
	var state: Node = game.game_state
	var panel: Control = game.upgrade_shop
	var pristine: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	check(state.get_storage_limit() == 40 and state.get_seasoning_buy_limit() == 10 and not state.has_double_stove()
		and not state.legacy_sprinkler, "New saves start at base capacity and with no free bought equipment")

	game._begin_night_market()
	game.player.position = Vector2(416, 146)
	game.camera.global_position = game.player.global_position
	await frames()
	var door_prompt: Area2D = game.proximity_prompts.get_node("general_store")
	check(door_prompt.key_label.text == "E" and door_prompt.label.text == "逛杂货", "Existing proximity prompt points to the store")
	key(KEY_E)
	check(panel.visible and game.panel_mode == "upgrade_shop" and game.room == "market", "Door E opens the upgrade shop on the street")
	check(panel.get_global_rect().end.y <= 197.0, "Upgrade shop leaves the hotbar safe area clear")
	game.cash = 179
	key(KEY_ENTER)
	check(game.cash == 179 and state.get_storage_limit() == 40 and game.toast_manager.message.contains("现金不足"), "Unaffordable keyboard purchase leaves funds and equipment unchanged")
	await capture("01-shop")
	game.cash = 180
	panel._refresh()
	click(panel.buy)
	check(game.cash == 0 and state.get_storage_limit() == 70 and state.offer("storage").price == 550, "Mouse purchase applies level 1 and reveals level 2")
	game.cash = 1910
	key(KEY_ENTER)
	check(game.cash == 1360 and state.get_storage_limit() == 120 and state.offer("storage").price == 0, "Level 2 costs ¥550 and raises actual storage to 120")
	key(KEY_ENTER)
	check(game.cash == 1360, "Maxed storage cannot be bought again")
	key(KEY_3)
	key(KEY_ENTER)
	check(game.cash == 1120 and game.max_item_stock() == 25, "Bar expansion charges ¥240 and raises per-item stock to 25")
	key(KEY_4)
	key(KEY_ENTER)
	check(game.cash == 800 and state.has_double_stove(), "Stove upgrade is purchasable for ¥320")
	key(KEY_2)
	for i in range(5):
		key(KEY_ENTER)
	check(game.cash == 160 and state.sprinklers_available() == 4 and state.offer("sprinkler").price == 0, "Exactly four paid sprinklers are buyable")
	check(game.daily_stats.upgrade_spend == 1930 and game.daily_stats.summary(game.reputation).cash_net == -1930, "Receipt keeps device upgrades as a separate cash expense")
	var shop_checkpoint: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(shop_checkpoint)
	await process_frame
	await process_frame
	check(game.panel_mode == "upgrade_shop" and panel.selected == 1 and state.sprinklers_available() == 4, "Store selection and equipment round-trip")
	await capture("02-upgraded-shop")
	key(KEY_ESCAPE)
	game.player.position = GameData.STALL_INTERACT
	game.cash = 400
	game.raw_stock[0] = 24
	game.stock[0] = 93
	key(KEY_B)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(game.raw_stock[0] == 25 and game.total_stock() == 118 and game.cash == 395, "Purchase enforces the upgraded SKU limit and pays only for purchased packs")
	key(KEY_2)
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(game.total_stock() == 120 and game.raw_stock[1] == 2, "Purchase fills the enlarged shared warehouse exactly")
	key(KEY_ENTER)
	check(game.total_stock() == 120, "Another purchase cannot overflow upgraded storage")

	game.enter_room("farm")
	var sprinkler := Vector2i(5, 16)
	aim(sprinkler)
	await frames()
	key(KEY_P)
	key(KEY_E)
	check(state.sprinklers_available() == 4 and state.sprinkler_tiles.is_empty(), "Placing on unplowed soil consumes no item")
	game.farm_tiles[sprinkler] = empty_tile()
	key(KEY_E)
	check(state.sprinkler_tiles == [sprinkler] and state.sprinklers_available() == 3 and game.farm.markers.get_child_count() == 1, "E places the item and creates a world sprite node")
	key(KEY_E)
	check(state.sprinklers_available() == 3 and state.sprinkler_tiles.size() == 1, "Repeated E does not duplicate a device")
	key(KEY_ESCAPE)
	check(not game.farm_tools.placing_sprinkler and not game.pause_menu.visible, "Esc exits placement mode")
	var watered_count := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var cell := sprinkler + Vector2i(dx, dy)
			if cell != sprinkler:
				game.farm_tiles[cell] = empty_tile()
	var outside := Vector2i(9, 16)
	game.farm_tiles[outside] = empty_tile()
	game.begin_sleep()
	game._update_sleep(1.0)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if game.farm_tiles[sprinkler + Vector2i(dx, dy)].watered:
				watered_count += 1
	check(watered_count == 9 and not game.farm_tiles[outside].watered, "Actual dawn waters all nine tilled tiles, and none outside coverage")
	game.close_sleep_summary()
	game._update_sleep(1.0)
	var planted := sprinkler + Vector2i(1, 0)
	aim(planted)
	key(KEY_4)
	key(KEY_E)
	check(game.farm_tiles[planted].crop == 0 and game.farm_tiles[planted].watered, "New planting retains sprinkler water on the soil")
	await capture("03-sprinkler")
	var farm_checkpoint: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(farm_checkpoint)
	check(state.sprinkler_tiles == [sprinkler] and state.sprinklers_available() == 3 and game.farm.markers.get_child_count() == 1, "Loaded sprinkler coordinates resync the visual scene")

	game._begin_night_market()
	game.enter_room("shop")
	game.stock.fill(0)
	game.raw_stock.fill(0)
	game.produce_stock.fill(0)
	game.quality_stock[0].clear()
	game.cooked_produce_cost_stock[0].clear()
	game.stock[1] = 116
	game.raw_stock[0] = 2
	game.produce_stock[0] = 1
	game.produce_cost_stock[0] = [0.75]
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.camera.global_position = game.player.global_position
	key(KEY_C)
	key(KEY_1)
	await capture("04-double-stove")
	key(KEY_ENTER, true)
	check(game.cooking_item < 0 and game.produce_stock[0] == 1 and game.raw_stock[0] == 2, "Batch failure leaves partly fulfilled materials alone")
	game.produce_stock[0] = 2
	game.produce_cost_stock[0].append(2.25)
	key(KEY_ENTER, true)
	check(game.total_stock() == 118 and game.cooking_item == 0 and game.cooking_batch_size == 2 and game.raw_stock[0] == 0 and game.produce_stock[0] == 0,
		"Shift+Enter spends double ingredients and reserves two result slots")
	check(is_equal_approx(game.cooking_time_total, (2.6 + 4.8) * 0.65), "Installed stove reduces the total cooking duration by 35 percent")
	check(is_equal_approx(game.cooking.heat.sweep_speed() * 0.65, 0.79)
		and is_equal_approx(game.cooking.heat.gold_hold_target(), 1.5 * 0.65), "Upgraded timing actions also run 35 percent faster")
	game._update_cooking(0.38)
	game.cooking.heat.cursor = 0.5
	key(KEY_SPACE)
	var cooking_checkpoint: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(cooking_checkpoint)
	check(state.has_double_stove() and game.cooking_batch_size == 2 and game.total_stock() == 118 and game.cooking_time_scale == 0.65,
		"Reload mid-batch preserves duration, grade state, equipment and reserved slots")
	await capture("05-active-batch")
	game._update_cooking(0.30)
	game.cooking.heat.cursor = 0.5
	key(KEY_SPACE)
	check(game.stock[0] == 2 and game.quality_stock[0] == [2, 2] and game.cooked_produce_cost_stock[0] == [0.75, 2.25]
		and game.total_stock() == 118 and game.perfect_cooks_today == 1, "One QTE pays out two equal quality servings with independent FIFO costs")
	game._update_cooking(20.0)
	check(game.stock[0] == 2, "A completed batch cannot be added twice")

	game.raw_stock[0] = 1
	game.produce_stock[0] = 1
	key(KEY_ENTER)
	check(game.cooking_batch_size == 1 and is_equal_approx(game.cooking_time_total, (2.6 + 4.8) * 0.65), "Normal Enter still makes one portion on the faster stove")
	pristine.erase("equipment")
	game.apply_save_dict(pristine)
	check(state.get_storage_limit() == 40 and state.legacy_sprinkler and state.sprinkler_tiles.is_empty(), "Legacy save retains its starter sprinkler and base limits without leaking an upgraded profile")
	quit(failures)
