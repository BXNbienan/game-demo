extends SceneTree

var game: Node2D
var orders: Node
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ", label)
	if not condition:
		failures += 1

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e, true)

func move_to(point: Vector2) -> void:
	game.player.position = point
	game.camera.reset_smoothing()
	game.camera.force_update_scroll()
	await physics_frame
	await physics_frame
	await process_frame

func advance(seconds: float) -> void:
	var frames := maxi(1, ceili(seconds / 0.05))
	for i in range(frames):
		orders.advance(seconds / frames)

func prepare(index: int, grades: Array, costs: Array) -> void:
	game.stock[index] = grades.size()
	game.quality_stock[index] = grades.duplicate()
	game.cooked_produce_cost_stock[index] = costs.duplicate()

func snapshot() -> Dictionary:
	return JSON.parse_string(JSON.stringify(game.to_save_dict()))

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
	game.set_process(false)
	game.player.set_physics_process(false)
	orders = game.orders
	var config: Node = root.get_node("GameData")
	var regular_dish := String(config.ITEMS[0].id)
	var wrong_dish := String(config.ITEMS[1].id)
	game._begin_night_market()
	game.rng.seed = 2319
	prepare(0, [2, 0, -1, 0, 2], [1.75, 2.0, 2.5, 1.0, 1.0])
	prepare(1, [0, 2], [2.0, 2.0])
	await move_to(config.STALL_INTERACT)
	key(KEY_F)
	check(game.service_started and orders.active_customers.size() == 1, "F opens dining-room service even at the window")
	var first: Dictionary = orders.active_customers.front()
	first.recipe_id = regular_dish
	var id := int(first.id)
	var seed := int(first.appearance_seed)
	var walk_from: Vector2 = first.position
	advance(0.6)
	game.seats.refresh()
	check(first.position != walk_from and game.seats.actor_for(id).get_parent() == game.world_y_sort, "Visible street guest walks in the same Y-sort as the player")
	advance(2.05)
	game.seats.refresh()
	check(first.location == 0 and first.position == config.MARKET_DOOR and game.seats.actor_for(id).modulate.a < 1.0,
		"Street guest fades on the right-hand doorstep")
	advance(5.1)
	check(first.location == 1 and first.arrived and orders.waiting_for_food() == 1, "Shop order advances off-screen into a seat")
	game.seats.refresh()
	check(game.seats.actor_for(id) == null, "Indoor guest is not represented on the street")
	await capture("01-street")
	await move_to(config.MARKET_DOOR + Vector2(0, 10))
	key(KEY_E)
	check(game.room == "shop" and game.seats.actor_for(id).get_parent() == game.world_y_sort, "E through the actual door restores the same indoor actor")
	check(first.id == id and first.appearance_seed == seed, "Guest ID and appearance survive room changes")

	game.reputation = 80
	var forecast: Node = game.daily_forecast
	forecast.current = {"event": "sweet_stroll", "night": game.night, "weather": "clear"}
	var full_price: float = float(config.ITEMS[0].base_price) * forecast.get_price_multiplier(regular_dish)
	check(forecast.get_price_multiplier(regular_dish) == 1.15, "Fixture enables a price forecast for the served dish")

	var second: Dictionary = {}
	for guest: Dictionary in orders.active_customers:
		if guest.id != first.id:
			second = guest
			break
	second.recipe_id = regular_dish
	var third: Dictionary = orders.spawn_customer(regular_dish)
	var fourth: Dictionary = orders.spawn_customer(regular_dish)
	var fifth: Dictionary = orders.spawn_customer(regular_dish)
	var sixth: Dictionary = orders.spawn_customer(regular_dish)
	var seventh: Dictionary = orders.spawn_customer(regular_dish)
	orders._arrival_in = 99.0
	advance(3.0)
	var first_seat := int(first.seat_id)
	var second_seat := int(second.seat_id)
	var third_seat := int(third.seat_id)
	var fourth_seat := int(fourth.seat_id)
	var assigned := {}
	for guest in [first, second, third, fourth, fifth]:
		assigned[int(guest.seat_id)] = true
	check(game.seats.seat_ids().size() == 5 and assigned.size() == 5 and not assigned.has(-1)
		and game.seats.seat_status(third_seat) == 1, "Concurrent door arrivals exclusively reserve different table IDs")
	check(sixth.wait_spot == 0 and seventh.wait_spot == 1, "Guests six and seven split between billiards and the lounge")
	var repeated: Dictionary = game.seats.reserve_empty_seat(int(third.id))
	check(int(repeated.seat_id) == third_seat, "Reservation is idempotent for the same customer")
	game.seats.refresh()
	advance(7.0)
	game.seats.refresh()
	check(sixth.arrived and seventh.arrived and fourth.arrived and game.seats.seat_status(third_seat) == 2,
		"Five assigned seats become occupied and both waiting routes reach their markers")
	var third_actor: Node2D = game.seats.actor_for(int(third.id))
	check(third.facing == "down" and third_actor._sit_tween.is_running(), "Arriving NPC faces the seat direction and plays the short sit-down Tween")
	var patience_before := float(sixth.patience)
	var seated_before := float(first.patience)
	advance(1.0)
	check(is_equal_approx(patience_before - float(sixth.patience), 0.5) and is_equal_approx(seated_before - float(first.patience), 1.0),
		"Waiting guests lose half as much patience as seated guests")
	await move_to(Vector2(442, 277))
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		game.toast_manager.dismiss()
		await create_timer(0.28).timeout
	await capture("02-five-tables")

	var approach: Vector2 = game.seats.serve_position(first_seat)
	await move_to(approach + Vector2(0, 5))
	key(KEY_9)
	var count: int = game.stock[0] + game.stock[1]
	key(KEY_E)
	check(game.stock[0] + game.stock[1] == count and first.location == 1 and not game.panel_open, "E with empty hands neither deducts food nor opens a sale panel")
	key(KEY_2)
	check(game.hotbar_controller.carried_recipe() == wrong_dish, "Night numbers equip a specific stocked dish")
	key(KEY_E)
	check(game.stock[0] + game.stock[1] == count and first.location == 1, "Wrong dish is never consumed")
	key(KEY_1)
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		game.toast_manager.dismiss()
		await create_timer(1.4).timeout
	await capture("03-ready-to-serve")
	var cash: int = game.cash
	var expected := roundi(full_price * 1.3)
	key(KEY_E)
	check(first.location == 3 and int(first.bill.reward) == expected and int(first.bill.quality) == 2
		and game.stock[0] == 4 and game.quality_stock[0].front() == 0 and game.cash == cash, "Correct E deducts one FIFO serving and defers payment")
	game.seats.refresh()
	var plate: Sprite2D = game.seats._plates.get(id)
	var anchor: Vector2 = game.seats._seats[first_seat].point.dish_anchor.global_position
	check(plate != null and plate.global_position == anchor and plate.get_parent().name == "Tabletop",
		"Eating displays the plate on its registered tabletop anchor")
	await capture("04-eating")
	advance(1.0)
	var saved := snapshot()
	for row: Dictionary in saved.session.night_orders.guests:
		if int(row.id) == id:
			row.position = [294, 225]
	game.apply_save_dict(saved)
	first = find_guest(id)
	check(game.stock[0] == 4 and game.cash == cash and orders.eating_count() == 1
		and first.position == game.seats.seat_position(first_seat) and game.seats.seat_status(first_seat) == 2,
		"An older position reloads on the new seat with the pending bill and no second deduction")
	advance(2.95)
	check(game.cash == cash, "Payment remains pending until four seconds")
	advance(0.1)
	check(game.cash == cash + expected and game.served == 1,
		"Four seconds later one sale reaches the till and daily ledger")
	var floor_cost: float = game.recipe_raw_cost(0) + 1.75
	check(is_equal_approx(game.cost_of_goods_sold, floor_cost), "The paid meal uses the FIFO cost captured before serving")
	var promoted := find_guest(int(sixth.id))
	var still_waiting := find_guest(int(seventh.id))
	check(int(promoted.seat_id) == first_seat and promoted.location == 1 and not promoted.arrived and still_waiting.location == 2,
		"The oldest waiting guest reserves the released table; the next stays in the lounge")
	check(not game.seats._leaving.is_empty(), "Paid guest begins an exit route")
	second = orders.seated_at(second_seat)
	check(not second.is_empty(), "Second diner is still waiting after reload")
	await move_to(game.seats.serve_position(second_seat))
	key(KEY_E)
	check(int(second.bill.tip_percent) == 10 and int(second.bill.reward) == roundi(full_price * 1.1), "Second correct serve within eight seconds gets a 10% tip")
	var third_eating: Dictionary = orders.seated_at(third_seat)
	await move_to(game.seats.serve_position(third_seat))
	key(KEY_E)
	check(int(third_eating.bill.tip_percent) == 20 and int(third_eating.bill.reward) == roundi(full_price * 0.6 * 1.2),
		"Third serve combines burnt quality with the 20% combo tip")
	var fourth_eating: Dictionary = orders.seated_at(fourth_seat)
	await move_to(game.seats.serve_position(fourth_seat))
	key(KEY_E)
	check(int(fourth_eating.bill.tip_percent) == 30, "Fourth correct serve reaches the 30% tip cap")
	await move_to(config.SHOP_DOOR - Vector2(0, 8))
	key(KEY_E)
	check(game.room == "market" and game.hotbar_controller.carried_recipe() == regular_dish, "Leaving the shop preserves the equipped serving and active diners")
	await move_to(config.CAT_POS)
	var cat_cash: int = game.cash
	var cat_stock: int = game.stock[0]
	key(KEY_E)
	check(game.cat_fed_today and game.stock[0] == cat_stock - 1 and game.cash == cat_cash, "Feeding the street cat consumes the held serving without counting a sale")

	key(KEY_G)
	key(KEY_ENTER)
	check(game.game_finished and not game.settlement_open and orders.eating_count() == 3, "Closing stops admission and keeps the remaining meals in progress")
	var closing_save := snapshot()
	game.apply_save_dict(closing_save)
	advance(4.1)
	check(game.settlement_open and game.served == 4 and orders.active_customers.is_empty(), "Closing save resumes all three payments before opening the summary")
	var final_cash: int = game.cash
	advance(3.0)
	check(game.cash == final_cash and game.served == 4, "Paid guests cannot settle twice")

	game._start_next_day()
	game._begin_night_market()
	prepare(0, [0], [1.0])
	game._finish_stocking_and_start_service()
	orders._arrival_in = 99.0
	advance(8.0)
	first = orders.active_customers.front()
	first_seat = int(first.seat_id)
	check(first.arrived, "The next shift produces a fresh seated guest")
	first.patience = 0.03
	var before_rep: int = game.reputation
	advance(0.05)
	check(game.lost_customers == 1 and game.reputation == before_rep - 2 and orders.seated_at(first_seat).is_empty() and game.seats.seat_status(first_seat) == 0,
		"Running out of patience frees the seat and applies exactly −2 rep")
	var legacy := snapshot()
	legacy.session.erase("night_orders")
	legacy.session["spawned_customers"] = 2
	legacy.session["service_room"] = "shop"
	legacy.session["queue"] = [{"order": {"likes": 0, "name": "旧客人", "patience": 1, "patience_max": 2}, "seat_index": 1, "has_arrived": true}]
	game.apply_save_dict(legacy)
	check(orders.spawned == 2 and orders.seated_at(1).name == "旧客人" and orders.seated_at(1).patience > 0.0, "V3 table orders restore and keep the occupied seat")
	quit(failures)

func find_guest(id: int) -> Dictionary:
	for guest: Dictionary in orders.active_customers:
		if int(guest.id) == id:
			return guest
	return {}
