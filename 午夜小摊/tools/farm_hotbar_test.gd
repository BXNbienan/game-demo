extends SceneTree

const Outdoor := preload("res://scripts/world/OutdoorMapLayout.gd")

var game: Node2D
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		failures += 1

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)

func mouse(button: MouseButton, point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)

func aim(cell: Vector2i, facing: String = "right") -> void:
	var direction := Vector2.RIGHT if facing == "right" else Vector2.LEFT
	game.player.facing_name = facing
	game.player.position = game.farm.tile_center(cell) - direction * game.farm_tools.reach

func capture(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(label + ".png"))

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var tools: Node2D = game.farm_tools
	var bar: Control = game.farm_hotbar
	game.reputation = 80
	for index in range(3, 6):
		game.seed_stock[index] = 2
		game.seed_cost_queue[index] = [0.0, 0.0]
	game.farm.publish_seed_counts()
	var world_click := Vector2(44, 154)
	check(bar.visible and bar._icons.size() == 9, "A nine-slot toolbar appears on the outdoor farm")
	check(bar.get_node("Slot1Icon").position.y < bar.get_node("Slot2Icon").position.y, "Selected slot icon is raised")

	mouse(MOUSE_BUTTON_WHEEL_UP, world_click)
	check(tools.selected_slot == 8, "Wheel up wraps from slot 1 to slot 9")
	mouse(MOUSE_BUTTON_WHEEL_DOWN, bar.get_global_rect().get_center())
	check(tools.selected_slot == 0, "Wheel over toolbar moves a single slot and wraps")
	key(KEY_KP_3)
	check(tools.selected_slot == 2, "Numeric keypad can select the harvest basket")

	var radish := Vector2i(4, 16)
	aim(radish)
	key(KEY_7)
	check(tools.target_cell() == radish and tools.issue_for(radish) == "先用锄头开垦", "Seed preview marks the facing unplowed tile invalid")
	key(KEY_E)
	check(not game.farm_tiles.has(radish) and game.seed_stock[3] == 2, "Invalid planting neither creates a plot nor consumes a seed")
	game.camera.global_position = game.player.global_position
	await capture("farm-hotbar-invalid")
	key(KEY_1)
	check(tools.issue_for(radish).is_empty(), "Hoe preview marks the same facing tile valid")
	await capture("farm-hotbar-valid")
	mouse(MOUSE_BUTTON_LEFT, world_click)
	check(game.farm_tiles.has(radish) and not game.farm_tiles.has(radish - Vector2i(1, 0)), "World click tills the facing tile only")
	var slot_icon: TextureRect = bar.get_node("Slot7Icon")
	mouse(MOUSE_BUTTON_LEFT, slot_icon.get_global_rect().get_center())
	check(tools.selected_slot == 6 and game.farm_tiles[radish].crop == -1, "Clicking the toolbar equips a seed without planting")
	mouse(MOUSE_BUTTON_LEFT, world_click)
	check(game.farm_tiles[radish].crop == 3 and game.seed_stock[3] == 1 and bar._seed_counts[3] == 1, "Planting a radish consumes live inventory and updates the hotbar")
	key(KEY_2)
	key(KEY_E)
	check(game.farm_tiles[radish].watered and tools.water == 9 and bar._water == 9, "E waters a plot and updates the water meter")
	key(KEY_E)
	check(tools.water == 9 and tools.issue_for(radish) == "今天已浇水", "Repeat watering consumes no water")

	key(KEY_B)
	await process_frame
	await process_frame
	check(not bar.visible, "Seed shop hides the hotbar")
	key(KEY_5)
	var old_cash: int = game.cash
	var old_mushroom_count: int = game.seed_stock[4]
	key(KEY_ENTER)
	mouse(MOUSE_BUTTON_LEFT, world_click)
	check(game.seed_stock[4] == old_mushroom_count + 1 and game.cash == old_cash - 6, "Seed shop hotkey purchases mushrooms without applying the active tool")
	check(tools.selected_slot == 1 and tools.water == 9, "Shop clicks and number keys do not control tools")
	await capture("farm-hotbar-seeds")
	key(KEY_ESCAPE)
	key(KEY_8)
	var mushroom := Vector2i(5, 17)
	aim(mushroom)
	game.farm.apply_tool(0, mushroom)
	key(KEY_E)
	var chili := Vector2i(6, 17)
	aim(chili, "left")
	game.farm.apply_tool(0, chili)
	key(KEY_9)
	key(KEY_E)
	check(game.farm_tiles[mushroom].crop == 4 and game.farm_tiles[chili].crop == 5, "Mushroom and chili use distinct seed slots and support either facing direction")

	key(KEY_2)
	game.player.position = Vector2(480, 132)
	key(KEY_E)
	check(tools.water == 10 and tools.can_refill(), "E refills the watering can by the well")
	for i in range(10):
		var cell: Vector2i = Outdoor.farmable_cells()[18 + i]
		game.farm_tiles[cell] = {"crop": 0, "growth": 0, "watered": false, "plant_cost": 0.0}
		aim(cell, "left" if i == 0 else "right")
		key(KEY_E)
	check(tools.water == 0 and bar._water == 0, "Ten successful watering actions empty the can")
	aim(chili)
	check(tools.issue_for(chili) == "水壶空了", "Empty watering can gives the tile an invalid reason")
	key(KEY_E)
	check(not game.farm_tiles[chili].watered and tools.water == 0, "Empty can cannot change the plot")
	game.player.position = Vector2(463, 353)
	key(KEY_E)
	check(tools.water == 10 and bar._water == 10, "The reachable pond shore refills the water meter")
	aim(chili)
	key(KEY_E)
	game._advance_farm_day()
	check(game.farm_tiles[chili].growth == 1 and not game.farm_tiles[chili].watered, "Existing overnight growth uses the watering action")
	aim(radish)
	key(KEY_E)
	game._advance_farm_day()
	key(KEY_3)
	check(tools.issue_for(radish).is_empty(), "Basket preview becomes valid when the radish matures")
	key(KEY_E)
	check(game.produce_stock[3] == 1 and game.harvested_today[3] == 1, "Harvest updates crop inventory and daily summary")

	key(KEY_I)
	await process_frame
	await process_frame
	mouse(MOUSE_BUTTON_WHEEL_UP, world_click)
	check(not bar.visible and tools.selected_slot == 2, "Inventory modal blocks farm inputs")
	key(KEY_ESCAPE)
	check(not game.inventory_open and not paused, "Esc closes inventory and returns control to the farm")
	key(KEY_9)
	var save: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	var saved_water: int = tools.water
	tools.restore_save({})
	game.apply_save_dict(save)
	check(tools.selected_slot == 8 and tools.water == saved_water and game.produce_stock[3] == 1 and game.farm_tiles[chili].crop == 5, "Save/load preserves water, selected slot, crops and plots")
	save.erase("farm_tools")
	for row: Dictionary in save.farm_tiles:
		row.crop = GameData.LEGACY_CROP_IDS.find(row.crop_id)
		row.erase("crop_id")
	save.seed_stock = [4, 3, 2]
	save.seed_cost_queue = [[0, 0, 2, 2], [0, 0, 3], [0, 0]]
	game.apply_save_dict(save)
	check(tools.water == 10 and tools.selected_slot == 0 and game.seed_stock == [4, 3, 2, 0, 0, 0]
		and game.farm_tiles[chili].crop == 5 and game.farm.seed_id_for_slot(8) == "chili", "Older saves keep original seeds, planted crops and default slots")

	var open_button := bar.get_node("SeedBagButton") as Button
	mouse(MOUSE_BUTTON_LEFT, open_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	var seed_panel: Control = game.seed_panel
	check(game.panel_mode == "seed_bag" and seed_panel.visible and not bar.visible, "Clicking the toolbar button opens the seed bag")
	key(KEY_DOWN)
	key(KEY_DOWN)
	var initial_stock: Array[int] = game.seed_stock.duplicate()
	mouse(MOUSE_BUTTON_LEFT, seed_panel._slot_buttons[3].get_global_rect().get_center())
	check(game.farm.seed_id_for_slot(6) == "lemon" and game.farm.seed_id_for_slot(5) == "radish"
		and game.seed_stock == initial_stock, "Clicking slot 7 swaps assigned seeds without changing their stock")
	await capture("farm-seed-bag")
	key(KEY_5)
	check(game.farm.seed_id_for_slot(4) == "lemon" and game.farm.seed_id_for_slot(6) == "vegetable",
		"Number keys assign or swap the selected seed inside the bag")
	key(KEY_ESCAPE)
	key(KEY_5)
	var lemon := Vector2i(10, 17)
	game.farm.apply_tool(0, lemon)
	aim(lemon)
	key(KEY_E)
	check(game.farm_tiles[lemon].crop == 2 and game.seed_stock[2] == initial_stock[2]-1 and bar.slot_name(4) == "柠檬苗",
		"The rebound shortcut plants and consumes the assigned seed by ID")
	key(KEY_Q)
	var rebound: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(save)
	game.apply_save_dict(rebound)
	check(game.panel_mode == "seed_bag" and game.seed_panel_visible() and game.seed_selection() == 2
		and game.farm.seed_id_for_slot(4) == "lemon" and game.farm_tiles[lemon].crop == 2,
		"Saving from the bag restores its selection, the shortcuts and the planted crop")
	key(KEY_ESCAPE)
	game.player.position = GameData.FARM_DOOR
	key(KEY_E)
	await process_frame
	await process_frame
	check(game.room == "home" and not bar.visible, "E still opens the cottage door")
	game._begin_night_market()
	await process_frame
	await process_frame
	check(bar.visible and bar._night and not bar.get_node("SeedBagButton").visible, "The market reuses the tray in dish mode and hides the seed bag")
	quit(failures)
