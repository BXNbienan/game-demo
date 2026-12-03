extends SceneTree
const Outdoor := preload("res://scripts/world/OutdoorMapLayout.gd")
const Farmhouse := preload("res://scripts/world/FarmhouseInterior.gd")
const Neighborhood := preload("res://scripts/world/neighborhood.gd")
var game: Node2D
var checks := 0
var failures: Array[String] = []
var query := PhysicsShapeQueryParameters2D.new()
var feet_offset := Vector2.ZERO

func _initialize() -> void: _run.call_deferred()
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok: failures.append(label)
	print("ok " if ok else "FAIL ",label)
func wait_physics(count: int = 3) -> void:
	for i in range(count): await physics_frame
func clear_at(p: Vector2) -> bool:
	query.transform = Transform2D(0,p+feet_offset)
	return game.get_world_2d().direct_space_state.intersect_shape(query,1).is_empty()

func reachable() -> Array[Vector2]:
	var start: Vector2 = game.player.position
	var pending: Array[Vector2] = [start]
	var seen := {start:true}
	var result: Array[Vector2] = []
	var head := 0
	while head < pending.size():
		var p := pending[head]
		head += 1
		if not clear_at(p): continue
		result.append(p)
		for step in [Vector2(8,0),Vector2(-8,0),Vector2(0,8),Vector2(0,-8)]:
			var q: Vector2 = p+step
			if q.x < 4 or q.y < 5 or q.x > game.map_size().x-4 or q.y > game.map_size().y-1: continue
			if seen.has(q): continue
			seen[q] = true
			pending.append(q)
	return result
func can_reach(points: Array[Vector2], target: Vector2, radius: float) -> bool:
	for p in points:
		if p.distance_to(target) <= radius: return true
	return false

func _run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await wait_physics()
	var collider: CollisionShape2D = game.player.get_node("CollisionShape2D")
	feet_offset = collider.position
	query.shape = collider.shape
	query.collision_mask = 1
	query.exclude = [game.player.get_rid()]
	# 角色有起步加速，先跑 20 帧到全速，再回到起点计时，测的是「全速」而不是起步距离
	game.player.position = Vector2(255,254)
	Input.action_press("move_right")
	await wait_physics(20)
	game.player.position = Vector2(255,254)
	await wait_physics(60)
	Input.action_release("move_right")
	var straight: float = game.player.position.distance_to(Vector2(255,254))
	check(absf(straight-78)<3.0,"One second straight walking is 78 pixels")
	game.player.position = Vector2(254,255)
	Input.action_press("move_right")
	Input.action_press("move_down")
	await wait_physics(20)
	game.player.position = Vector2(254,255)
	await wait_physics(60)
	Input.action_release("move_right")
	Input.action_release("move_down")
	check(absf(game.player.position.distance_to(Vector2(254,255))-straight)<3.0,"Diagonal speed equals straight speed")
	# Move directly into the well for a full second, testing real move_and_slide.
	game.player.position = Vector2(480,145)
	Input.action_press("move_up")
	await wait_physics(60)
	Input.action_release("move_up")
	check(game.player.position.y >= 129.9,"Walking into well is physically blocked")
	game.player.set_physics_process(false)
	var probes := {
		"farm":[Vector2(563,72),Vector2(480,120),Vector2(435,154),Vector2(474,156),Vector2(62,258),Vector2(559,345),Vector2(641,321)],
		"market":[Vector2(678,230),Vector2(771,236),Vector2(710,212),Vector2(737,213),Vector2(768,211),Vector2(424,204)],
		"home":[],
		"shop": [Vector2(120,87)],
		"tea_house":[Vector2(100,195),Vector2(370,195),Vector2(64,265),Vector2(380,265)],
		"general_store":[Vector2(80,180),Vector2(390,180)],
		"bath_house":[Vector2(100,195),Vector2(370,195),Vector2(90,263),Vector2(370,263)]
	}
	for body: StaticBody2D in game.seats.table_bodies():
		probes.shop.append(body.get_child(0).global_position)
	for id in ["sweet_shop", "flower_shop", "produce_shop"]:
		var facade: Rect2 = Neighborhood.shop_data(id).front
		probes.market.append(Vector2(facade.get_center().x, facade.end.y-4))
	for furniture: Rect2 in [GameData.SHOP_PREP_BENCH, GameData.SHOP_STOVE, GameData.SHOP_BAR, GameData.SHOP_BILLIARDS]:
		probes.shop.append(Vector2(furniture.get_center().x, furniture.end.y - 2))
	for room: String in probes:
		game.enter_room(room)
		await wait_physics()
		for p: Vector2 in probes[room]: check(not clear_at(p),"Solid footprint %s %s" % [room,p])
		var points := reachable()
		if room == "farm":
			for cell in Outdoor.farmable_cells():
				check(can_reach(points,game.farm.tile_center(cell),5.0),"Reach crop %s" % cell)
			check(can_reach(points,GameData.FARM_DOOR,16),"Farm door remains reachable")
			var rear := Vector2(358,104)
			check(clear_at(rear) and can_reach(points,rear,9),"Farmhouse has a walkable lane behind its roof")
		elif room == "market":
			for p in [Vector2(240,146),Vector2(416,146),Vector2(592,146),GameData.MARKET_DOOR]:
				check(can_reach(points,p,18),"Market door reachable %s" % p)
			check(can_reach(points,GameData.STALL_INTERACT,12), "Reach the shop service window")
			for id in ["sweet_shop", "flower_shop", "produce_shop"]:
				var facade := Neighborhood.shop_data(id)
				check(can_reach(points,facade.door,8) and can_reach(points,facade.talk,8),"Reach %s door and vendor" % id)
			var rear := Vector2(416,70)
			check(clear_at(rear) and can_reach(points,rear,9),"Night market can be crossed behind the rear facade")
		elif room == "shop":
			for id: int in game.seats.seat_ids():
				var serving: Vector2 = game.seats.serve_position(id)
				check(can_reach(points, serving, 8), "Reach dining table %d" % id)
			for point in [GameData.SHOP_PREP_INTERACT, GameData.SHOP_STOVE_INTERACT, GameData.SHOP_BAR_INTERACT, GameData.SHOP_BILLIARDS_INTERACT]:
				check(can_reach(points,point,8),"Reach interior station %s" % point)
		elif room == "home":
			verify_home_routes(points, 1)
		else:
			check(can_reach(points,Vector2(240,146),20),"Shop owner reachable "+room)
	for level in [2,3]:
		game.house_level = level
		game.enter_room("home")
		await wait_physics()
		var points := reachable()
		verify_home_routes(points, level)
		check(not clear_at(game.house_bed_pos()),"Bed collision level %d" % level)
		check(can_reach(points,game.house_bed_point(),24),"Bed reachable level %d" % level)
		check(can_reach(points,game.home_upgrade_pos(),34),"Desk reachable level %d" % level)
		game.player.position = game.house_bed_pos()
		game._ensure_player_clear()
		check(clear_at(game.player.position),"Old obstructed position recovered level %d" % level)
	# Dining customers must reach their own seats and avoid tables on both trips.
	game.enter_room("shop")
	game.weather_index = 0
	game.daily_forecast.current = {"weather": "clear", "event": "", "night": game.night}
	await wait_physics()
	game.set_process(false)
	var orders: Node = game.orders
	var marker_points: Array[Vector2] = []
	var door: Vector2 = game.seats.door_position()
	for id: int in game.seats.seat_ids():
		marker_points.append(game.seats.seat_position(id))
	for marker: Marker2D in game.dining_zone.get_node("Waiting").get_children():
		marker_points.append(marker.global_position)
	for point in marker_points:
		check(path_clear(door, point) and path_clear(point, door), "Door and marker are mutually reachable %s" % point)
	for point in marker_points:
		var connects := true
		for other in marker_points:
			if not path_clear(point, other):
				connects = false
		check(connects, "All dining and waiting markers reachable from %s" % point)
	for i in range(7):
		orders.spawn_customer()
	var paths_clear := true
	for tick in range(900):
		orders.advance(1.0 / 60.0)
		for guest: Dictionary in orders.active_customers:
			if guest.location != 0 and not clear_at(guest.position):
				paths_clear = false
	check(paths_clear, "Diners and waiting guests use unobstructed indoor paths")
	var seats := 0
	var pausing := 0
	for guest: Dictionary in orders.active_customers:
		if guest.location == 2 and guest.arrived:
			pausing += 1
		if guest.location == 1 and guest.arrived:
			seats += 1
			check(guest.position == game.seats.seat_position(int(guest.seat_id)), "Diner aligns to the scene marker")
			guest.patience = 0.0
	check(seats == 5 and pausing == 2, "Five diners sit and two guests reach waiting spots")
	orders.advance(1.0 / 60.0)
	paths_clear = true
	for tick in range(800):
		game.seats._process(1.0 / 60.0)
		for guest: Dictionary in game.seats._leaving:
			if not clear_at(guest.position):
				paths_clear = false
	check(paths_clear, "Diners use side aisles on exit")
	check(game.seats._leaving.is_empty(), "Departing guests disappear after the doorway fade")
	print("RESULT ",checks-failures.size(),"/",checks," failures=",failures)
	quit(0 if failures.is_empty() else 1)

func verify_home_routes(points: Array[Vector2], level: int) -> void:
	var size: Vector2 = game.map_size()
	for id: String in game.HOME_STATIONS:
		var at := Farmhouse.approach(size, id)
		check(clear_at(at) and can_reach(points, at, 7), "Walk from farmhouse door to %s (Lv%d)" % [id, level])
		if id != "door":
			check(not clear_at(Farmhouse.anchor(size, id)), "Solid furniture feet at %s (Lv%d)" % [id, level])

func path_clear(from: Vector2, to: Vector2) -> bool:
	var path: PackedVector2Array = game.indoor_pathfinder.get_walk_path(from, to)
	if path.is_empty() or path[-1] != to:
		return false
	for point in path:
		var steps := maxi(1, ceili(from.distance_to(point)))
		for i in range(steps + 1):
			if not clear_at(from.lerp(point, float(i) / steps)):
				return false
		from = point
	return true
