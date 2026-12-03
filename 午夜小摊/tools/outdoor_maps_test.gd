extends SceneTree

const L := preload("res://scripts/world/OutdoorMapLayout.gd")
const Neighborhood := preload("res://scripts/world/neighborhood.gd")
const CameraSetup := preload("res://scripts/world/MapCameraSetup.gd")
var game: Node2D
var failures := 0
var query := PhysicsShapeQueryParameters2D.new()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)

func move_to(p: Vector2) -> void:
	game.player.position = p
	game.player.reset_physics_interpolation()
	game.camera.snap_to_target()
	await physics_frame
	await physics_frame
	await process_frame

func walk(action: StringName, ticks: int, until_room := "") -> void:
	game.player.set_physics_process(true)
	Input.action_press(action)
	for tick in range(ticks):
		await physics_frame
		if game.room == until_room:
			break
	Input.action_release(action)
	await physics_frame
	game.player.set_physics_process(false)

func clear_at(p: Vector2) -> bool:
	query.transform = Transform2D(0.0, p - Vector2(0, 4))
	return game.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func reachable(start: Vector2) -> Dictionary:
	var seen := {start: true}
	var visited := {}
	var queue: Array[Vector2] = [start]
	var size: Vector2 = game.map_size()
	var i := 0
	while i < queue.size():
		var p := queue[i]
		i += 1
		if not clear_at(p):
			continue
		visited[p] = true
		for offset in [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
			var q: Vector2 = p + offset
			if q.x < 3 or q.y < 6 or q.x > size.x - 3 or q.y > size.y - 1 or seen.has(q):
				continue
			seen[q] = true
			queue.append(q)
	return visited

func reached(points: Dictionary, target: Vector2, radius: int = 5) -> bool:
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			if points.has(target + Vector2(x, y)):
				return true
	return false

func limits_match(world_size: Vector2) -> bool:
	var camera: Camera2D = game.camera
	return camera.limit_left == 0 and camera.limit_top == 0 and camera.limit_right == int(world_size.x) \
		and camera.limit_bottom == int(world_size.y) and camera.position_smoothing_enabled \
		and camera.position_smoothing_speed == 6.0 and camera.zoom == Vector2.ONE

func capture(title: String, point: Vector2) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	game.toast_manager.dismiss()
	await move_to(point)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(title + ".png"))

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.player.set_physics_process(false)
	query.shape = game.player.get_node("CollisionShape2D").shape
	query.exclude = [game.player.get_rid()]
	await move_to(L.FARM_SPAWN)
	check(game.farm_map.map_size_tiles == Vector2i(45, 30) and limits_match(Vector2(720, 480)),
		"Farm viewport shows 30 × 16.875 tiles and locks to 720 × 480")
	check(game.farm_map.boundary_bodies().size() == 4 and game.night_street.boundary_bodies().size() == 4,
		"Each outdoor scene creates exactly four edge bodies")
	for body: StaticBody2D in game.farm_map.boundary_bodies():
		check(body.collision_layer == 1, "Farm wall active: " + body.name)
	for body: StaticBody2D in game.night_street.boundary_bodies():
		check(body.collision_layer == 0, "Street wall inactive on farm: " + body.name)
	check(not clear_at(Vector2(723, 207)) and not clear_at(Vector2(300, 485)),
		"Physics bodies stop the player at the farm edges")
	var farm_positions := reachable(game.player.position)
	var reachable_fields := 0
	for cell in L.farmable_cells():
		if game.farm.is_farmable_tile(cell) and clear_at(game.farm.tile_center(cell)) and reached(farm_positions, game.farm.tile_center(cell)):
			reachable_fields += 1
	check(reachable_fields == 36, "All 36 exact crop coordinates can be walked to through the fence gates")
	check(not game.farm.is_farmable_tile(Vector2i(7, 16)) and not game.farm.is_farmable_tile(Vector2i(12, 22))
		and not game.farm.is_farmable_tile(Vector2i(30, 20)), "Stone aisles and lotus pond reject cultivation")
	check(reached(farm_positions, L.FARM_DOOR + Vector2(0, 9)) and reached(farm_positions, L.FARM_GATE),
		"Main road connects the farmhouse and the eastern exit")
	check(not clear_at(L.POND_CENTER) and not clear_at(L.WELL_FOOT.get_center() + Vector2(0, 4)),
		"Pond water and well footprint are solid")
	await capture("01-farm-west", Vector2(210, 247))
	await capture("02-farm-east", Vector2(463, 345))

	var rice := Vector2i(4, 15)
	await move_to(game.farm.tile_center(rice) - Vector2(0, 16))
	game.player.facing_name = "down"
	key(KEY_3)
	key(KEY_E)
	check(game.produce_stock[0] == 2, "The farm tool really harvests using one 16px reach")
	key(KEY_2)
	game.farm_tools.water = 0
	await move_to(Vector2(480, 132))
	key(KEY_E)
	check(game.farm_tools.water == 10, "Old stone well refills the can")
	game.farm_tools.water = 0
	await move_to(Vector2(463, 353))
	key(KEY_E)
	check(game.farm_tools.water == 10, "Dock shoreline also refills the can")
	var center := Vector2i(5, 16)
	for y in range(15, 18):
		for x in range(4, 7):
			game.farm_tiles[Vector2i(x, y)] = {"crop": -1, "growth": 0, "watered": false}
	game.game_state.grant_upgrade("sprinkler")
	game.farm.place_sprinkler(center)
	game.farm.water_from_sprinkler()
	var watered := 0
	for cell: Vector2i in game.farm_tiles:
		if game.farm_tiles[cell].watered:
			watered += 1
	check(watered == 9 and game.game_state.sprinkler_tiles == [center], "One central sprinkler waters exactly one 3 × 3 pen")

	var road := L.pixels(L.FARM_ROAD_CELLS)
	var east_edge := road.end.x - 6
	await move_to(Vector2(east_edge, road.get_center().y))
	check(game.room == "farm", "Spawning or loading at the exit does not travel automatically")
	await walk(&"move_left", 6)
	check(game.room == "farm", "Walking inland from the threshold stays on the farm")
	await move_to(Vector2(east_edge, road.get_center().y))
	game.open_shared_inventory()
	await walk(&"move_right", 4)
	check(game.room == "farm" and game.inventory_open, "The exit cannot interrupt inventory input")
	game.inventory_open = false
	await move_to(Vector2(685, road.end.y + 40))
	await walk(&"move_right", 35)
	check(game.room == "farm" and game.player.position.x >= east_edge, "The solid east edge off the road does not send players to market")
	for y in [road.position.y + 1, road.get_center().y, road.end.y - 1]:
		await move_to(Vector2(L.FARM_GATE.x - 54, y))
		await walk(&"move_right", 90, "market")
		check(game.room == "market" and game.player.position.distance_to(L.MARKET_SPAWN) <= 3.0,
			"Walking the paved lane at y=%s reaches the west market spawn without a keypress" % y)
		await walk(&"move_right", 12)
		check(game.room == "market" and game.player.position.x > L.MARKET_SPAWN.x + 8,
			"Holding right continues into the street")
		game.return_through_market_gate()

	await move_to(L.FARM_GATE)
	key(KEY_E)
	check(game.room == "market" and game.player.position.distance_to(L.MARKET_SPAWN) <= 2.0
		and game.night_street.map_size_tiles == Vector2i(80, 40)
		and game.map_size() == GameData.MARKET_MAP and limits_match(Vector2(1280, 640)),
		"Eastern E gate enters the 80 × 40 town at the west spawn with matching camera and map size")
	await physics_frame
	await physics_frame
	var street_positions := reachable(game.player.position)
	check(not clear_at(Vector2(1283, 261)) and not clear_at(Vector2(500, 643)), "Market walls follow the new width and height")
	check(reached(street_positions, L.MARKET_GATE) and reached(street_positions, L.WINDOW)
		and reached(street_positions, L.MIDNIGHT_DOOR) and reached(street_positions, L.CAT), "Main lane reaches gate, window, shop door and cat")
	for shop: Dictionary in Neighborhood.HOUSES:
		check(reached(street_positions, shop.door), "Door connects to the market lane: " + String(shop.name))
	var town_destinations := {
		"east square": Vector2(920, 246), "theatre approach": Vector2(920, 191),
		"residential court": Vector2(1124, 170), "river garden": Vector2(1090, 575),
	}
	for district: String in town_destinations:
		var point: Vector2 = town_destinations[district]
		check(clear_at(point) and reached(street_positions, point), "West entrance connects to " + district)
	for landmark in game.night_street.get_node("WorldYSort/TownLandmarks").get_children():
		var approach: Vector2 = landmark.to_global(landmark.prompt_offset)
		await move_to(approach + Vector2(11, 0))
		await walk(&"move_left", 7)
		await physics_frame
		key(KEY_E)
		check(reached(street_positions, approach), "Walking route to landmark " + String(landmark.name))
		check(game.toast_manager.message == landmark.message, "E at %s shows its dialogue (%s)" % [landmark.name, game.toast_manager.message])
	check(not clear_at(Vector2(920, 179)) and not clear_at(Vector2(1104, 122)),
		"The theatre and new courtyard building have solid feet")
	await move_to(Vector2(116, 175))
	await walk(&"move_up", 40)
	check(game.player.position.y < 145, "Walk through the west moon gate into the tea garden")
	await move_to(Vector2(91, 175))
	await walk(&"move_up", 40)
	check(game.player.position.y >= 149, "The same walk stops at the moon gate's masonry wing")
	for id in ["flower_shop", "produce_shop"]:
		var shop := Neighborhood.shop_data(id)
		await move_to(shop.door + Vector2(0, 3))
		key(KEY_E)
		check(game.room == id, "Enter the relocated %s through its visible door" % id)
		await move_to(Neighborhood.INTERIOR_DOOR)
		key(KEY_E)
		check(game.room == "market" and game.player.position.distance_to(shop.door) <= 10,
			"Leave the shop at its own new doorstep")
	for bridge_x in [272, 944]:
		await move_to(Vector2(bridge_x, 450))
		await walk(&"move_down", 64)
		check(game.room == "market" and game.player.position.y >= 525,
			"The player walks across the canal on the bridge at x=%d" % bridge_x)
	await move_to(Vector2(659, 450))
	await walk(&"move_down", 48)
	check(game.player.position.y > 450 and game.player.position.y <= 462 and not clear_at(Vector2(659, 482)),
		"The same walking input stops at the water between bridges")
	check(game.world_y_sort.y_sort_enabled and game.night_street.sorting.y_sort_enabled
		and game.farm_map.sorting.y_sort_enabled and not game.farm_map.ground.y_sort_enabled,
		"Drawn ground is separate and the facade/farm props share the player depth sort")
	await capture("03-night-west", Vector2(246, 229))
	await capture("04-night-east", Vector2(586, 244))
	await capture("05-night-shops", Vector2(410, 142))
	await capture("06-town-square", town_destinations["east square"])
	await capture("07-residential-court", town_destinations["residential court"])
	await capture("08-canal", Vector2(944, 490))
	await capture("09-garden", town_destinations["river garden"])
	await move_to(Neighborhood.shop_data("general_store").door)
	key(KEY_E)
	check(game.upgrade_shop_visible(), "Repositioned store opens the upgrade panel")
	key(KEY_ESCAPE)
	await move_to(L.MIDNIGHT_DOOR + Vector2(0, 3))
	key(KEY_E)
	check(game.room == "shop", "ShopDoorTrigger still enters the actual restaurant")
	game.enter_room("market")
	game.stock[0] = 1
	await move_to(L.WINDOW)
	key(KEY_F)
	check(game.service_started and not game.orders.active_customers.is_empty(), "F opens service from the new window")
	var guest: Dictionary = game.orders.active_customers.front()
	check(guest.route.back() == game.night_street.shop_door_position() and guest.position.x > 760,
		"Street customer path ends at the same door marker as E")
	await move_to(L.MARKET_GATE)
	key(KEY_E)
	var at_farm: bool = game.room == "farm" and game.service_started
	var clock_before: float = game.orders._clock
	await create_timer(0.15).timeout
	check(at_farm and game.orders._clock > clock_before, "West gate returns to farm while live orders continue ticking")
	await walk(&"move_right", 80, "market")
	check(game.room == "market" and game.service_started and not game.orders.active_customers.is_empty()
		and game.orders.active_customers.front().id == guest.id, "Walking back east during service preserves the active guest")
	game.return_through_market_gate()
	key(KEY_F)
	check(game.room == "market" and game.orders.active_customers.front() == guest, "Returning with F resumes the same shift and guest")
	for i in range(170):
		game.orders.advance(0.05)
	check(guest.location != 0 and guest.arrived, "Guest crosses the reconfigured street and reaches a dining seat")

	await move_to(town_destinations["river garden"])
	var garden_position: Vector2 = game.player.position
	var modern: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.enter_room("farm")
	game.apply_save_dict(modern)
	check(game.game_state.sprinkler_tiles == [center] and game.farm_tiles.has(rice), "New map save round-trips using absolute field cells")
	check(game.room == "market" and game.player.position.is_equal_approx(garden_position) and game.service_started
		and not game.orders.active_customers.is_empty() and game.orders.active_customers.front().id == guest.id,
		"Town save restores the riverside position and the same ongoing shift and guest")
	var old_street_save := modern.duplicate(true)
	old_street_save.outdoor_layout = 2
	old_street_save.session.position = [597, 229]
	game.apply_save_dict(old_street_save)
	check(game.room == "market" and game.player.position.is_equal_approx(Vector2(597, 229))
		and not game.orders.active_customers.is_empty() and game.orders.active_customers.front().id == guest.id,
		"A layout-2 save at the old restaurant entrance keeps its position and order")
	var legacy := modern.duplicate(true)
	legacy.erase("outdoor_layout")
	legacy.farm_tiles = []
	for y in range(6):
		for x in range(10):
			legacy.farm_tiles.append({"col": x, "row": y, "crop_id": "rice" if x != 1 or y != 1 else "",
				"growth": 1, "watered": false, "plant_cost": float(x + y)})
	legacy.equipment.sprinkler_tiles = [[1, 1]]
	game.apply_save_dict(legacy)
	check(game.farm_tiles.size() == 36 and game.farm.pending_transplants.size() == 24 and game.game_state.sprinkler_tiles == [center],
		"60-plot legacy migration preserves all 59 crops, one sprinkler and 24 waiting transplants")
	game.farm._harvest(rice, game.farm_tiles[rice])
	check(game.farm.pending_transplants.size() == 23 and int(game.farm_tiles[rice].crop) >= 0,
		"Harvest frees a bed and automatically transplants one saved crop")
	var alternate := CameraSetup.new()
	alternate.tile_size = 32
	alternate.map_size_tiles = Vector2i(45, 30)
	alternate.bind_camera(game.camera)
	check(game.camera.zoom == Vector2(0.5, 0.5) and game.camera.limit_right == 1440 and game.camera.limit_bottom == 960,
		"32px tiles get 0.5 logical zoom (1.5× at 1440) and accurate limits")
	alternate.free()
	quit(failures)
