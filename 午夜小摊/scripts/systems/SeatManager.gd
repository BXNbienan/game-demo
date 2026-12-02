extends Node

signal seat_released(seat_id: int)
signal waiting_customer_called(customer_id: int, seat_id: int)

enum SeatState { FREE, RESERVED, OCCUPIED }

const STREET_SCENE := preload("res://scenes/actors/customer_actor.tscn")
const INDOOR_SCENE := preload("res://scenes/actors/IndoorCustomerNPC.tscn")
const Icons := preload("res://scripts/ui/DishIcons.gd")
const SeatPoint := preload("res://scripts/world/SeatPoint.gd")
const EXIT_FADE_SECONDS := 0.24

@onready var game: Node2D = get_parent()
var _pathfinder: Node
var _door: Marker2D
var _tables: Array[Node2D] = []
var _seats: Dictionary[int, Dictionary] = {}
var _waiting: Array[Marker2D] = []
var _wait_owners: Dictionary[int, int] = {}
var _next_wait_order := 1

var _actors: Dictionary[int, Node2D] = {}
var _plates: Dictionary[int, Sprite2D] = {}
var _leaving: Array[Dictionary] = []
var _room := ""

func _ready() -> void:
	NightOrderManager.customer_departed.connect(_on_departure)

func configure(zone: Node2D, pathfinder: Node) -> void:
	_pathfinder = pathfinder
	_door = zone.get_node("DoorSpawnPoint")
	for child in zone.get_children():
		if not child.is_in_group("dining_table"):
			continue
		_tables.append(child)
		var table_id := int(child.get_meta("table_id"))
		for marker in child.get_children():
			if not marker is SeatPoint:
				continue
			var id: int = table_id + 1000 * marker.slot
			if _seats.has(id):
				push_error("Duplicate table/seat ID: %d" % id)
				continue
			_seats[id] = {"point": marker, "table": child, "state": SeatState.FREE, "customer": -1}
	for marker: Marker2D in zone.get_node("Waiting").get_children():
		_waiting.append(marker)

func table_bodies() -> Array[StaticBody2D]:
	var bodies: Array[StaticBody2D] = []
	for table in _tables:
		for child in table.get_children():
			if child is StaticBody2D:
				bodies.append(child)
	return bodies

func seat_ids() -> Array[int]:
	return _seats.keys()

func has_seat(id: int) -> bool:
	return _seats.has(id)

func capacity() -> int:
	return _seats.size() + _waiting.size()

func door_position() -> Vector2:
	return _door.global_position

func seat_position(id: int) -> Vector2:
	return _seats[id].point.global_position

func serve_position(id: int) -> Vector2:
	return _seats[id].point.serve_point.global_position

func seat_status(id: int) -> int:
	return int(_seats[id].state)

func reserve_empty_seat(customer_id: int) -> Dictionary:
	# Reservation happens synchronously, before setting up a path or a Tween.
	if customer_id < 0:
		return {}
	for id in _seats:
		if int(_seats[id].customer) == customer_id:
			return _seat_result(id)
	for id in _wait_owners:
		if _wait_owners[id] == customer_id:
			return _wait_result(id)
	var available := _free_seats()
	if not available.is_empty():
		return _claim_seat(available[game.rng.randi_range(0, available.size() - 1)], customer_id)
	return _claim_wait(customer_id)

func release_seat(seat_id: int) -> void:
	if not has_seat(seat_id) or seat_status(seat_id) == SeatState.FREE:
		return
	_seats[seat_id].state = SeatState.FREE
	_seats[seat_id].customer = -1
	seat_released.emit(seat_id)

func release_guest(guest: Dictionary) -> void:
	var seat := int(guest.seat_id)
	var id := int(guest.id)
	if has_seat(seat) and int(_seats[seat].customer) == id:
		release_seat(seat)
	var wait := int(guest.wait_spot)
	if int(_wait_owners.get(wait, -1)) == id:
		_wait_owners.erase(wait)

func reset_assignments() -> void:
	for id in _seats:
		_seats[id].state = SeatState.FREE
		_seats[id].customer = -1
	_wait_owners.clear()
	_next_wait_order = 1

func place_arrival(guest: Dictionary) -> void:
	guest.position = door_position()
	var assignment := reserve_empty_seat(int(guest.id))
	if not assignment.is_empty() and _apply_route(guest, assignment):
		return
	if not assignment.is_empty():
		release_guest({"id": guest.id, "seat_id": assignment.seat_id, "wait_spot": assignment.wait_spot})
	_assign_wait(guest)

func promote_waiting(all: Array[Dictionary]) -> void:
	var available := _free_seats()
	if available.is_empty():
		return
	var waiting: Array[Dictionary] = []
	for guest in all:
		if guest.location == NightOrderManager.Location.INDOOR_WAITING_SEAT:
			waiting.append(guest)
	waiting.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.wait_order) < int(b.wait_order))
	for guest in waiting:
		if available.is_empty():
			return
		var i: int = game.rng.randi_range(0, available.size() - 1)
		var seat := available[i]
		var previous_wait := int(guest.wait_spot)
		var assignment := _claim_seat(seat, int(guest.id))
		if _apply_route(guest, assignment):
			available.remove_at(i)
			_wait_owners.erase(previous_wait)
			waiting_customer_called.emit(int(guest.id), seat)
		else:
			release_seat(seat)
			return

func on_arrived(guest: Dictionary) -> void:
	var seat := int(guest.seat_id)
	if not has_seat(seat):
		return
	if int(_seats[seat].customer) == int(guest.id):
		_seats[seat].state = SeatState.OCCUPIED
		guest.position = seat_position(seat)
		guest.facing = String(_seats[seat].point.facing)

func restore_guest(guest: Dictionary) -> void:
	if guest.location == NightOrderManager.Location.STREET_WALKING:
		return
	var id := int(guest.id)
	var old_seat := int(guest.seat_id)
	var was_arrived := bool(guest.arrived)
	var was_eating: bool = guest.location == NightOrderManager.Location.EATING
	var assignment: Dictionary
	guest.position = _pathfinder.recover_position(guest.position, door_position())
	if guest.location == NightOrderManager.Location.INDOOR_WAITING_SEAT:
		var order := int(guest.get("wait_order", id))
		guest.wait_order = order
		_next_wait_order = maxi(_next_wait_order, order + 1)
		assignment = _claim_wait(id, int(guest.wait_spot))
	elif has_seat(old_seat) and seat_status(old_seat) == SeatState.FREE:
		assignment = _claim_seat(old_seat, id)
	else:
		assignment = reserve_empty_seat(id)

	if not assignment.is_empty() and int(assignment.seat_id) >= 0 and (was_arrived or was_eating):
		guest.seat_id = assignment.seat_id
		guest.wait_spot = -1
		guest.route = []
		guest.arrived = true
		on_arrived(guest)
		return
	if was_eating:
		# Keep a paid-for order settleable if a table was removed from the scene.
		release_guest({"id": id, "seat_id": -1, "wait_spot": assignment.get("wait_spot", -1)})
		guest.seat_id = -1
		guest.route = []
		return
	if not assignment.is_empty():
		if _apply_route(guest, assignment):
			return
		release_guest({"id": id, "seat_id": assignment.seat_id, "wait_spot": assignment.wait_spot})
	_assign_wait(guest)

func _free_seats() -> Array[int]:
	var available: Array[int] = []
	for id in _seats:
		if seat_status(id) == SeatState.FREE:
			available.append(id)
	return available

func _claim_seat(id: int, customer_id: int) -> Dictionary:
	_seats[id].state = SeatState.RESERVED
	_seats[id].customer = customer_id
	return _seat_result(id)

func _seat_result(id: int) -> Dictionary:
	return {"seat_id": id, "wait_spot": -1, "position": seat_position(id), "facing": _seats[id].point.facing}

func _claim_wait(customer_id: int, preferred: int = -1) -> Dictionary:
	if preferred >= 0 and preferred < _waiting.size() and not _wait_owners.has(preferred):
		_wait_owners[preferred] = customer_id
		return _wait_result(preferred)
	for i in range(_waiting.size()):
		if not _wait_owners.has(i):
			_wait_owners[i] = customer_id
			return _wait_result(i)
	return {}

func _wait_result(id: int) -> Dictionary:
	return {"seat_id": -1, "wait_spot": id, "position": _waiting[id].global_position, "facing": "down"}

func _assign_wait(guest: Dictionary) -> void:
	var assignment := _claim_wait(int(guest.id))
	if not assignment.is_empty() and _apply_route(guest, assignment):
		return
	if not assignment.is_empty():
		_wait_owners.erase(int(assignment.wait_spot))
	guest.location = NightOrderManager.Location.INDOOR_WAITING_SEAT
	guest.route = []
	guest.arrived = false
	guest.seat_id = -1
	guest.wait_spot = -1
	_note_wait_order(guest)

func _note_wait_order(guest: Dictionary) -> void:
	if not guest.has("wait_order"):
		guest.wait_order = _next_wait_order
		_next_wait_order += 1

func _apply_route(guest: Dictionary, destination: Dictionary) -> bool:
	var path: PackedVector2Array = _pathfinder.get_walk_path(guest.position, destination.position)
	if path.is_empty():
		return false
	guest.route = Array(path)
	guest.arrived = false
	guest.seat_id = destination.seat_id
	guest.wait_spot = destination.wait_spot
	if int(destination.seat_id) >= 0:
		guest.location = NightOrderManager.Location.INDOOR_SEATED
	else:
		guest.location = NightOrderManager.Location.INDOOR_WAITING_SEAT
		_note_wait_order(guest)
	if Vector2(guest.position).is_equal_approx(Vector2(destination.position)):
		guest.route.clear()
		guest.arrived = true
		on_arrived(guest)
	return true

func clear_views() -> void:
	for actor in _actors.values():
		actor.hide()
		actor.queue_free()
	for plate in _plates.values():
		plate.hide()
		plate.queue_free()
	_actors.clear()
	_plates.clear()

func reset_views() -> void:
	_leaving.clear()
	clear_views()

func actor_for(id: int) -> Node2D:
	return _actors.get(id)

func flash_question(id: int) -> void:
	if _actors.has(id):
		_actors[id].flash_question()

func _process(delta: float) -> void:
	for guest in _leaving.duplicate():
		guest.feedback_time = float(guest.feedback_time) - delta
		if float(guest.feedback_time) > 1.25:
			continue
		if not NightOrderManager.walk_route(guest, delta * NightOrderManager.WALK_SPEED):
			continue
		guest.exit_fade = maxf(0.0, float(guest.exit_fade) - delta / EXIT_FADE_SECONDS)
		if float(guest.exit_fade) <= 0.0:
			_leaving.erase(guest)
	refresh()

func refresh() -> void:
	if game.room != _room:
		clear_views()
		_room = game.room
	var visible_ids: Array[int] = []
	var visible_plates: Array[int] = []
	var target := target_seat()
	for guest in NightOrderManager.active_customers + _leaving:
		var street: bool = guest.location == NightOrderManager.Location.STREET_WALKING
		if (street and _room != "market") or (not street and _room != "shop"):
			continue
		var id := int(guest.id)
		visible_ids.append(id)
		if not _actors.has(id):
			var actor := (STREET_SCENE if street else INDOOR_SCENE).instantiate() as Node2D
			game.world_y_sort.add_child(actor)
			_actors[id] = actor
		var leaving := bool(guest.get("leaving", false))
		_actors[id].display(guest, target >= 0 and int(guest.seat_id) == target and guest.arrived and not leaving)
		if guest.location == NightOrderManager.Location.EATING and not leaving and has_seat(int(guest.seat_id)):
			visible_plates.append(id)
			_show_plate(id, int(guest.seat_id), String(guest.recipe_id))
	for id in _actors.keys():
		if id not in visible_ids:
			_actors[id].hide()
			_actors[id].queue_free()
			_actors.erase(id)
	for id in _plates.keys():
		if id not in visible_plates:
			_plates[id].hide()
			_plates[id].queue_free()
			_plates.erase(id)

func target_seat() -> int:
	if game.room != "shop" or not game.world_prompts_allowed() or game.game_finished:
		return -1
	var best := GameData.SHOP_INTERACT_RADIUS + 0.01
	var seat := -1
	for id in _seats:
		if NightOrderManager.seated_at(id).is_empty():
			continue
		var distance: float = game.player.global_position.distance_to(serve_position(id))
		if distance < best:
			best = distance
			seat = id
	return seat

func _show_plate(id: int, seat: int, recipe_id: String) -> void:
	if _plates.has(id):
		return
	var info := _seats[seat]
	var tabletop: Node2D = info.table.get_node("Tabletop")
	var anchor: Marker2D = info.point.dish_anchor
	var plate := Sprite2D.new()
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.texture = Icons.icon(recipe_id)
	tabletop.add_child(plate)
	plate.global_position = anchor.global_position
	_plates[id] = plate

func _on_departure(guest: Dictionary, angry: bool) -> void:
	var feedback := "等太久了 · 口碑 %d" % int(guest.rep_delta)
	if not angry:
		var tip := int(guest.bill.tip_percent)
		feedback = "+¥%d  口碑%+d" % [guest.bill.reward, guest.rep_delta]
		if tip > 0:
			feedback += "  连击×%d" % int(guest.bill.combo)
	if angry:
		game.play_sfx("angry")
		if game.room == "shop":
			game.juice.spawn_angry(Vector2(guest.position))
	if game.room != "shop":
		game.show_toast(feedback, angry)
	var row := guest.duplicate(true)
	row.leaving = true
	row.angry = angry
	row.feedback = feedback
	row.feedback_time = 1.65
	row.exit_fade = 1.0
	var path: PackedVector2Array = _pathfinder.get_walk_path(row.position, door_position())
	if not path.is_empty():
		row.route = Array(path)
		_leaving.append(row)
