extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")

var failures := 0
var game: Node2D

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	print("PASS " if condition else "FAIL ", description)
	if not condition:
		failures += 1

func new_game(night: int) -> void:
	if is_instance_valid(game):
		game.free()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.night = night
	game._begin_night_market()
	await process_frame

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_input(event)

func click(button: Button) -> void:
	var position := button.get_global_transform_with_canvas() * (button.size * 0.5)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		event.global_position = position
		root.push_input(event, true)
	await process_frame

func settle_guest() -> void:
	var guest: Dictionary = game.orders.active_customers.front()
	var data := root.get_node("GameData")
	var index: int = data.dish_index(String(guest.recipe_id))
	OrdersFixture.seat_carrying(game, index, guest)
	game.serve.serve_table(int(guest.seat_id))
	OrdersFixture.advance(game, 4.05)

func run() -> void:
	await process_frame
	await new_game(1)
	var ui := game.get_node("UILayer/GameUI")
	check(not ui.close_shop_button.visible, "Closing button is hidden before opening")
	game.stock[0] = 1
	game._finish_stocking_and_start_service()
	settle_guest()
	game.orders.spawn_customer("grilled_rice_ball")
	await process_frame
	check(game.total_ready_stock() == 0 and ui.close_shop_button.visible, "Button remains available when the stall runs out")
	await click(ui.close_shop_button)
	check(game.close_confirmation_open and ui.close_shop_confirm.visible, "Real mouse click opens confirmation")
	key(KEY_ESCAPE)
	check(not game.close_confirmation_open and not game.settlement_open and game.served == 1, "Cancel preserves service and current sales")
	key(KEY_G)
	await process_frame
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(args[0])
	await click(ui.close_shop_confirm)
	check(game.settlement_open and game.guests_unserved_at_close == 6 and game.lost_customers == 0 and game.queue_count() == 0, "Manual closing settles out-of-stock night without extra penalties")
	var closing_cash: int = game.cash
	key(KEY_ENTER)
	game._update_sleep(1.0)
	game._update_sleep(1.0)
	check(game.room == "farm" and game.night == 2 and game.cash == closing_cash, "Enter advances to the next day with tonight's revenue")

	await new_game(1)
	game.enter_room("shop")
	game.stock[0] = 1
	game._finish_stocking_and_start_service()
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.produce_stock[0] = 1
	game.raw_stock[0] = 1
	game.selected_item = 0
	game._start_cooking()
	game.cooking_quality = 2
	game.cooking_timing_attempted = true
	key(KEY_G)
	key(KEY_ENTER)
	check(game.settlement_open and game.cooking_item < 0 and game.stock[0] == 2 and game.quality_stock[0].back() == 2, "Closing at the stove preserves the dish and its earned grade")
	key(KEY_ENTER)
	game._update_sleep(1.0)
	game._update_sleep(1.0)
	check(game.stock[0] == 2 and game.cooking_item < 0, "Next day keeps the cooked dish")

	for night in [2, 3]:
		await new_game(night)
		var expected: int = game.total_customers()
		game.stock[0] = 4
		game.stock[2] = 3
		game._finish_stocking_and_start_service()
		for i in range(expected):
			settle_guest()
			if i + 1 < expected:
				check(not game.settlement_open, "No premature closing after %d of %d guests" % [i + 1, expected])
				game.orders.spawn_customer("grilled_rice_ball" if i < 3 else "lemon_tea")
		check(game.settlement_open and game.served == expected and game.guests_unserved_at_close == 0, "Weather night auto-settles after %d guests" % expected)

	await new_game(2)
	game.enter_room("shop")
	var expected: int = game.total_customers()
	game.stock[0] = 4
	game.stock[2] = 3
	game._finish_stocking_and_start_service()
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.produce_stock[0] = 1
	game.raw_stock[0] = 1
	game.selected_item = 0
	game._start_cooking()
	for i in range(expected):
		settle_guest()
		if i + 1 < expected:
			game.orders.spawn_customer("grilled_rice_ball" if i < 3 else "lemon_tea")
	check(not game.settlement_open and game.cooking_item >= 0, "Last guest does not discard a cooking dish")
	game._update_cooking(game.cooking_time_remaining)
	check(game.settlement_open and game.cooking_item < 0, "Weather night auto-settles after the pot finishes")
	quit(1 if failures else 0)
