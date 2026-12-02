extends Node
## An order belongs to the shift. Actor nodes only render the data for the visible room.

signal customer_entered_shop(data: Dictionary)
signal customer_served(id: int, reward: int, rep_delta: int)
signal customer_angry_left(id: int)
signal customer_departed(data: Dictionary, angry: bool)

enum Location { STREET_WALKING, INDOOR_SEATED, INDOOR_WAITING_SEAT, EATING }

const ARRIVAL_INTERVAL := 4.2
const EAT_SECONDS := 4.0
const COMBO_WINDOW := 8.0
const WALK_SPEED := 94.0

var active_customers: Array[Dictionary] = []
var spawned := 0
var closing := false
var _next_id := 1
var _clock := 0.0
var _arrival_in := 0.0
var _last_serve := -100.0
var _combo := 0
var _game: Node2D

func bind_game(game: Node2D) -> void:
	_game = game
	reset()

func reset() -> void:
	active_customers.clear()
	_game.seats.reset_assignments()
	spawned = 0
	closing = false
	_next_id = 1
	_clock = 0.0
	_arrival_in = ARRIVAL_INTERVAL
	_last_serve = -100.0
	_combo = 0

func start() -> void:
	spawn_customer()

func _process(delta: float) -> void:
	if is_instance_valid(_game) and _game.service_started and not _game.settlement_open \
			and not _game.close_confirmation_open \
			and not _game.hotkey_help.expanded and _game.sleep_phase == 0 and _game.is_processing():
		advance(delta)

func advance(delta: float) -> void:
	_clock += delta
	for guest in active_customers.duplicate():
		_tick_guest(guest, delta)
	if closing:
		if active_customers.is_empty() and not _game.settlement_open:
			_game.finalize_night_summary()
		return
	if not _game.service_started or _game.game_finished:
		return
	_game.seats.promote_waiting(active_customers)
	_game.service.tick_night_clock(delta)
	if closing:
		return
	_arrival_in -= delta
	if _arrival_in <= 0.0 and spawned < _game.total_customers() and active_customers.size() < _game.seats.capacity():
		spawn_customer()
		_arrival_in = ARRIVAL_INTERVAL
	try_finish_shift()

func try_finish_shift() -> void:
	if _game.service_started and not _game.game_finished and _game.cooking_item < 0 \
			and spawned >= _game.total_customers() and active_customers.is_empty():
		_game._finish_night()

func spawn_customer(recipe_override: String = "") -> Dictionary:
	if closing or spawned >= _game.total_customers():
		return {}
	var profile: Dictionary = GameData.CUSTOMERS[spawned % GameData.CUSTOMERS.size()]
	var index: int = _game.pick_favorite(String(profile.name), String(profile.need))
	# The opening guest gives a new player a chance to serve their first cooked dish.
	if spawned == 0 and not _game.is_regular(String(profile.name)) and _game.stock[index] == 0:
		for i in range(_game.stock.size()):
			if _game.stock[i] > 0:
				index = i
				break
	var recipe_id := recipe_override if not recipe_override.is_empty() else String(GameData.ITEMS[index].id)
	var patience := 34.0 + 9.0 * int(profile.patience)
	var guest := _record(recipe_id, String(profile.name), patience, _game.rng.randi())
	active_customers.append(guest)
	spawned += 1
	_game.service.start_street_walk(guest)
	return guest

func _record(recipe_id: String, guest_name: String, patience: float, seed: int) -> Dictionary:
	var guest := {
		"id": _next_id, "appearance_seed": seed, "recipe_id": recipe_id,
		"name": guest_name, "location": Location.STREET_WALKING, "seat_id": -1,
		"patience": patience, "max_patience": patience, "wait_spot": -1,
		"position": Vector2.ZERO, "route": [], "facing": "up",
		"arrived": false, "door_time": -1.0, "eat_time": 0.0, "bill": {},
	}
	_next_id += 1
	return guest

func walk_route(guest: Dictionary, distance: float) -> bool:
	var route: Array = guest.route
	while not route.is_empty():
		var target: Vector2 = route.front()
		var position: Vector2 = guest.position
		var offset := target - position
		var step := offset.length()
		if step > 0.001:
			guest.facing = "right" if offset.x > 0.0 else "left"
			if absf(offset.y) > absf(offset.x):
				guest.facing = "down" if offset.y > 0.0 else "up"
		if step > distance:
			guest.position = position.move_toward(target, distance)
			return false
		guest.position = target
		distance -= step
		route.pop_front()
	return true

func _tick_guest(guest: Dictionary, delta: float) -> void:
	match int(guest.location):
		Location.STREET_WALKING:
			_game.service.advance_street_walk(guest, delta)
		Location.EATING:
			guest.eat_time = float(guest.eat_time) - delta
			if float(guest.eat_time) <= 0.0:
				active_customers.erase(guest)
				_game.seats.release_guest(guest)
				var change: int = _game.serve.settle(guest)
				guest.rep_delta = change
				customer_served.emit(int(guest.id), int(guest.bill.reward), change)
				customer_departed.emit(guest, false)
		_:
			var was_arrived := bool(guest.arrived)
			if not was_arrived and not guest.route.is_empty():
				guest.arrived = walk_route(guest, WALK_SPEED * delta)
				if guest.arrived:
					_game.seats.on_arrived(guest)
			if guest.location == Location.INDOOR_WAITING_SEAT:
				guest.patience = float(guest.patience) - delta * 0.5
			elif was_arrived:
				guest.patience = float(guest.patience) - delta
			if float(guest.patience) <= 0.0:
				active_customers.erase(guest)
				_game.seats.release_guest(guest)
				var before: int = _game.reputation
				_game.reputation = maxi(0, before - 2)
				_game.lost_customers += 1
				guest.rep_delta = _game.reputation - before
				customer_angry_left.emit(int(guest.id))
				customer_departed.emit(guest, true)

func add_indoor_customer(id: int) -> void:
	for guest in active_customers:
		if int(guest.id) == id and guest.location == Location.STREET_WALKING:
			_game.seats.promote_waiting(active_customers)
			_game.seats.place_arrival(guest)
			customer_entered_shop.emit(guest.duplicate(true))
			return

func seated_at(seat: int) -> Dictionary:
	for guest in active_customers:
		if guest.location == Location.INDOOR_SEATED and int(guest.seat_id) == seat and guest.arrived:
			return guest
	return {}

func waiting_for_food() -> int:
	var count := 0
	for guest in active_customers:
		if guest.location == Location.INDOOR_SEATED and guest.arrived:
			count += 1
	return count

func eating_count() -> int:
	var count := 0
	for guest in active_customers:
		if guest.location == Location.EATING:
			count += 1
	return count

func start_eating(guest: Dictionary, item: Dictionary) -> void:
	_combo = mini(4, _combo + 1) if _clock - _last_serve <= COMBO_WINDOW else 1
	_last_serve = _clock
	var tip := (_combo - 1) * 10
	guest.bill = {
		"quality": item.quality, "cost": item.cost, "combo": _combo, "tip_percent": tip,
		"reward": roundi(_game.serve.price_for(String(guest.recipe_id), int(item.quality)) * (1.0 + tip / 100.0)),
	}
	guest.location = Location.EATING
	guest.eat_time = EAT_SECONDS

func close_intake() -> void:
	closing = true
	for guest in active_customers.duplicate():
		if guest.location != Location.EATING:
			active_customers.erase(guest)
			_game.seats.release_guest(guest)

func save_state() -> Dictionary:
	var guests: Array[Dictionary] = []
	for guest in active_customers:
		var row := guest.duplicate(true)
		row.position = [guest.position.x, guest.position.y]
		var path: Array = []
		for point: Vector2 in guest.route:
			path.append([point.x, point.y])
		row.route = path
		guests.append(row)
	return {"guests": guests, "spawned": spawned, "next_id": _next_id,
		"clock": _clock, "arrival_in": _arrival_in, "last_serve": _last_serve,
		"combo": _combo, "closing": closing}

func restore_state(state: Dictionary, legacy: Dictionary) -> void:
	reset()
	if state.is_empty():
		_restore_legacy(legacy)
		return
	spawned = int(state.get("spawned", 0))
	_next_id = int(state.get("next_id", 1))
	_clock = float(state.get("clock", 0.0))
	_arrival_in = float(state.get("arrival_in", ARRIVAL_INTERVAL))
	_last_serve = float(state.get("last_serve", -100.0))
	_combo = int(state.get("combo", 0))
	closing = bool(state.get("closing", false))
	for row: Dictionary in state.get("guests", []):
		if GameData.dish_index(String(row.get("recipe_id", ""))) < 0:
			continue
		var guest := row.duplicate(true)
		guest.position = _point(guest.position)
		var route: Array[Vector2] = []
		for point: Array in guest.route:
			route.append(_point(point))
		guest.route = route
		active_customers.append(guest)
		_game.seats.restore_guest(guest)

func _restore_legacy(session: Dictionary) -> void:
	spawned = int(session.get("spawned_customers", 0))
	if not bool(session.get("service_started", false)) or bool(session.get("settlement_open", false)):
		return
	for row: Dictionary in session.get("queue", []):
		var order: Dictionary = row.get("order", {})
		if order.is_empty():
			continue
		var index := clampi(int(order.get("likes", 0)), 0, GameData.ITEMS.size() - 1)
		var patience := 34.0 + 9.0 * int(order.get("patience_max", 2))
		var guest := _record(String(GameData.ITEMS[index].id), String(order.get("name", "")), patience, active_customers.size())
		guest.patience = patience * clampf(float(order.get("patience", 2)) / maxf(float(order.get("patience_max", 2)), 1.0), 0.0, 1.0)
		active_customers.append(guest)
		if String(session.get("service_room", "")) == "shop":
			guest.location = Location.INDOOR_SEATED
			guest.position = _game.seats.door_position()
			guest.seat_id = int(row.get("seat_index", 0))
			guest.arrived = bool(row.get("has_arrived", false))
			_game.seats.restore_guest(guest)
		else:
			_game.service.start_street_walk(guest)
	spawned = maxi(spawned, active_customers.size())

func _point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1])) if value.size() == 2 else Vector2.ZERO
