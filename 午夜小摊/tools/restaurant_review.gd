extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")

var failures := 0
var game: Node2D

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	game._unhandled_input(event)

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await physics_frame
	game.set_process(false)
	game._begin_night_market()
	game.produce_stock[0] = 2
	game.player.position = Vector2(212,214)
	key(KEY_C)
	check(not game.panel_open,"Old exterior prep position cannot open kitchen")
	game.player.position = GameData.STALL_INTERACT
	key(KEY_B)
	key(KEY_C)
	check(game.panel_open and game.panel_mode == "stock","Outdoor stock menu cannot bypass kitchen location")
	key(KEY_ESCAPE)
	game.player.position = GameData.MARKET_DOOR
	key(KEY_E)
	check(game.room == "shop" and game.player.position == GameData.SHOP_SPAWN,"Market door opens the enlarged restaurant")
	game.player.position = GameData.SHOP_BAR_INTERACT
	key(KEY_B)
	key(KEY_ENTER)
	check(game.raw_stock[0] == 1,"Bar can buy cooking supplies")
	key(KEY_ESCAPE)
	game.player.position = GameData.SHOP_PREP_INTERACT
	key(KEY_C)
	check(game.panel_open and game.panel_mode == "prep","Prep bench opens the kitchen menu")
	game.player.position = GameData.SHOP_BAR_INTERACT
	key(KEY_ENTER)
	check(game.cooking_item < 0 and game.raw_stock[0] == 1,"Moving away prevents remote cooking")
	game.player.position = GameData.SHOP_STOVE_INTERACT
	key(KEY_C)
	key(KEY_ENTER)
	check(game.cooking_item == 0 and game.raw_stock[0] == 0,"Stove starts cooking and consumes the recipe")
	game._update_cooking(1.25)
	key(KEY_SPACE)
	check(game.cooking_timing_attempted and game.cooking.heat.stage == 1,"First Space flips the food")
	game._update_cooking(0.80)
	key(KEY_SPACE)
	check(game.stock[0] == 1,"Finished dish reaches shared stock")
	key(KEY_ESCAPE)
	game.player.position = GameData.SHOP_BILLIARDS_INTERACT
	key(KEY_E)
	check(game.billiards_time > 0.0 and not game.panel_open,"Billiards corner is interactive")
	game.player.position = GameData.SHOP_BAR_INTERACT
	key(KEY_F)
	check(game.service_started and game.orders.active_customers.front().location == 0, "Opening at the bar starts arrivals on the street")
	game.player.position = GameData.SHOP_DOOR
	key(KEY_E)
	game.orders._arrival_in = 99.0
	OrdersFixture.advance(game, 8.0)
	game.seats.refresh()
	var guest: Dictionary = game.orders.active_customers.front()
	check(guest.arrived, "Guest is seated at a reserved table")
	check(game.room == "market" and not guest.is_empty() and game.seats.actor_for(int(guest.id)) == null, "Diners enter the shop while the player visits the street")
	game.player.position = GameData.MARKET_DOOR
	key(KEY_E)
	check(game.seats.actor_for(int(guest.id)).visible, "Diner restores at table upon entering")
	game.player.position = game.seats.serve_position(int(guest.seat_id))
	key(KEY_E)
	check(guest.location == 3 and not game.panel_open, "Dining table accepts the selected dish directly")
	quit(1 if failures else 0)
