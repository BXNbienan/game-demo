extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")
## 跑通实际键盘、料理、报价和存档入口。可选参数是截图输出目录。

var game: Node2D
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		failures += 1

func key(code: Key, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	root.push_input(event, true)

func click(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)

func capture(name: String, delay: float = 0.0) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	if delay > 0.0:
		await create_timer(delay).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name + ".png"))

func start_dish(code: Key) -> void:
	key(code)
	key(KEY_ENTER)
	game._update_cooking(0.38)

func tap_at(cursor: float) -> void:
	game.cooking.heat.cursor = cursor
	key(KEY_SPACE)
	key(KEY_SPACE, false)

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game._begin_night_market()
	game.enter_room("shop")
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.camera.global_position = game.player.global_position
	for index in range(3):
		game.produce_stock[index] = 5
		game.raw_stock[index] = 5
		game.produce_cost_stock[index] = [1.25, 0.0, 0.0, 0.0, 0.0]

	key(KEY_C)
	await process_frame
	await process_frame
	var panel: Control = game.cooking_action_panel
	var stage: Node2D = panel.stage
	var heat: RefCounted = game.cooking.heat
	check(panel.visible and panel.get_global_rect().end.y <= 197.0, "C opens the centered scene above the hotbar safe area")
	click(panel.get_global_rect().position + Vector2(50, panel.ROW_TOP + panel.ROW_HEIGHT * 4 + 8))
	check(game.selected_item == 4, "Clicking the fifth recipe selects the frying pan")
	game.raw_stock[0] = 0
	key(KEY_ENTER)
	check(game.cooking_item == -1 and game.produce_stock[1] == 5 and game.panel_feedback.contains("海苔"), "Missing ingredients block cooking without consuming the crop")
	await capture("01-recipes")
	game.raw_stock[0] = 5

	start_dish(KEY_1)
	check(heat.style == "grill" and game.produce_stock[0] == 4 and game.raw_stock[0] == 4, "Grill consumes ingredients once and uses its own cookware")
	game._update_cooking(0.43 / heat.sweep_speed())
	await capture("02-grill", 0.50)
	check(stage.steam.emitting, "Active cookware emits code-generated CPU particles")
	tap_at(0.5)
	check(heat.stage == 1 and heat.grade == 2 and game.stock[0] == 0, "First gold Space records a flip without finishing")
	tap_at(0.5)
	check(game.stock[0] == 0, "Flip animation rejects an immediate second press")
	var checkpoint: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game._update_cooking(0.30)
	tap_at(0.5)
	check(game.stock[0] == 1 and game.quality_stock[0].back() == 2, "Gold flip and gold finish produce one perfect serving")
	check(stage.product.visible and stage.floating_text.text.contains("售价×1.3"), "Completion displays plated food and matching floating feedback")
	check(stage.perfect_seal.visible and stage.perfect_seal.scale == Vector2(2, 2) and stage.perfect_seal.self_modulate.a == 0.0,
		"Perfect cooking starts the red-seal impact effect")
	await capture("03-perfect", 0.55)
	await create_timer(0.25).timeout
	check(game.camera.offset == Vector2.ZERO, "Completion shake returns the camera to its original offset")
	game.apply_save_dict(checkpoint)
	check(game.cooking_item == 0 and heat.stage == 1 and heat.grade == 2 and game.stock[0] == 0 and game.raw_stock[0] == 4, "Reload restores the first action and already consumed ingredients without duplicating the serving")
	check(not stage.perfect_seal.visible, "Restoring a checkpoint clears the previous cooking seal")
	game._update_cooking(0.30)
	tap_at(0.5)
	check(game.stock[0] == 1 and is_equal_approx(game.cooked_produce_cost_stock[0][0], 1.25), "Resumed action keeps its exact FIFO crop cost")

	start_dish(KEY_2)
	check(heat.style == "pot" and heat.stage == 0, "Soup uses the stock pot and simmer rules")
	tap_at(0.5)
	check(game.stock[1] == 1 and game.quality_stock[1].back() == 2, "A quick gold tap and release finishes the soup perfectly")
	start_dish(KEY_3)
	heat.cursor = 0.40
	key(KEY_SPACE)
	game._update_cooking(1.30)
	check(game.stock[2] == 0 and heat.gold_seconds > 1.0 and heat.gold_seconds < 1.5, "Steering into gold only counts actual continuous gold time")
	await capture("04-simmer", 0.34)
	game._update_cooking(0.31)
	key(KEY_SPACE, false)
	check(game.stock[2] == 1 and game.quality_stock[2].back() == 2, "Holding 1.5 seconds in gold auto-finishes once")
	check(game.cooking.perfect_streak == 3 and game.cooking.hot_ready, "Third consecutive perfect primes the next dish")

	var ready: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(ready)
	start_dish(KEY_5)
	check(heat.style == "pan" and heat.hot and not game.cooking.hot_ready and heat.gold_half_width() > 0.08 and heat.sweep_speed() < 0.60,
		"Loaded streak slows the next dish's cursor and widens its gold zone once")
	tap_at(0.5)
	game._update_cooking(0.30)
	tap_at(0.98)
	check(game.stock[4] == 1 and game.quality_stock[4].back() == -1 and game.cooking.perfect_streak == 0,
		"Red second action burns the pan dish and breaks the streak")
	await capture("05-burnt", 0.44)

	start_dish(KEY_1)
	tap_at(0.34)
	game._update_cooking(0.30)
	tap_at(0.5)
	check(game.stock[0] == 2 and game.quality_stock[0].back() == 0, "One green hit caps the two-action dish at standard")

	start_dish(KEY_2)
	heat.cursor = 0.5
	key(KEY_SPACE)
	game._update_cooking(0.5)
	key(KEY_B)
	game._update_cooking(0.1)
	key(KEY_SPACE, false)
	check(game.panel_mode == "stock" and not heat.held and game.cooking_item == 1, "Opening procurement cancels hold without resolving the dish")
	key(KEY_B)
	check(game.panel_mode == "prep" and game.cooking_item == 1, "Closing procurement returns to the same live pot")
	game._update_cooking(game.cooking_time_remaining)
	check(game.stock[1] == 2 and game.quality_stock[1].back() == -1, "An unattended pot eventually finishes burnt")

	start_dish(KEY_3)
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	old.session.cooking.erase("action")
	old.session.cooking.quality = 1
	old.session.cooking.timing_attempted = true
	game.apply_save_dict(old)
	game._update_cooking(game.cooking_time_remaining)
	check(game.stock[2] == 2 and game.quality_stock[2].back() == 1, "Pre-upgrade in-progress save finishes once with the previously earned quality")

	var first: Dictionary = OrdersFixture.seat_carrying(game, 0)
	var cash_before: int = game.cash
	var reputation_before: int = game.reputation
	game.serve.serve_table(int(first.seat_id))
	OrdersFixture.advance(game, 4.05)
	check(game.cash - cash_before == 16 and game.reputation - reputation_before == 2 and game.revenue_total == 16,
		"Perfect serving sells at 1.3×, earns +2 reputation and books actual revenue")
	check(roundi(game.serve.price_for("grilled_rice_ball", game.next_serving_quality(0))) == 12
		and game.quality_stock[0].front() == 0, "Next standard serving quotes its own FIFO price")
	var burnt: Dictionary = OrdersFixture.seat_carrying(game, 4)
	game.orders._last_serve = -100.0
	check(roundi(game.serve.price_for("veggie_roll", game.next_serving_quality(4))) == 8, "Burnt serving quotes the rounded 0.6× price")
	game.serve.serve_table(int(burnt.seat_id))
	OrdersFixture.advance(game, 4.05)
	check(game.cash - cash_before == 24 and game.revenue_total == 24 and game.stock[4] == 0, "Burnt price reaches cash and the settlement ledger")
	quit(failures)
