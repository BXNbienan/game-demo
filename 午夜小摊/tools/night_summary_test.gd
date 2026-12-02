extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")
## 账单、实际成交、未来预告、跨日转场和仓储回归。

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

func click(button: Button) -> void:
	var p := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = p
		event.global_position = p
		event.pressed = pressed
		root.push_input(event, true)

func sell(index: int) -> void:
	var guest: Dictionary = OrdersFixture.seat_carrying(game, index)
	game.orders._last_serve = -100.0
	key(KEY_E)
	OrdersFixture.advance(game, 4.05)

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name + ".png"))

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.player.set_physics_process(false)
	var ledger: Node = game.daily_stats
	var forecast: Node = game.daily_forecast
	var panel: Control = game.night_summary
	var catalog: Node = root.get_node("GameConfig")
	var valid := {}
	for row: Dictionary in forecast.EVENTS:
		valid[row.id] = true
		for id: String in row.recipes:
			check(catalog.calc_sell_price(id, 0, row.weather) > 0, "Forecast recipe exists: " + id)
	check(valid.size() >= 6, "At least six unique configured forecasts")
	var first_plan: Dictionary = forecast.tomorrow(1)
	check(first_plan == forecast.tomorrow(1) and valid.has(first_plan.event), "Actual random forecast is stable when reopened")
	game.reputation = 52
	ledger.begin_day(game.reputation)
	game.cash = 100
	game._buy_seeds()
	var covered := Vector2i(5, 15)
	var uncovered := Vector2i(9, 16)
	game.farm_tiles[covered] = {"crop": 2, "growth": 0, "watered": true, "plant_cost": 4.0}
	game.farm_tiles[uncovered] = {"crop": 2, "growth": 0, "watered": false, "plant_cost": 4.0}
	game.farm_tiles[Vector2i(5, 16)] = {"crop": -1, "growth": 0, "watered": false, "plant_cost": 0.0}
	game.game_state.grant_upgrade("sprinkler")
	game.farm.place_sprinkler(Vector2i(5, 16))
	game._begin_night_market()
	game.enter_room("shop")
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.camera.global_position = game.player.global_position
	game.requested_stock_qty = 2
	game._buy_stock()
	check(ledger.seed_spend == 2 and ledger.auxiliary_spend == 10 and game.purchase_spend == 12, "Seed and auxiliary shopping record actual cash separately")
	game.produce_stock[0] = 1
	game.produce_cost_stock[0].append(1.25)
	game._open_kitchen_panel()
	key(KEY_ENTER)
	game._update_cooking(0.38)
	game.cooking.heat.cursor = 0.5
	key(KEY_SPACE)
	game._update_cooking(0.30)
	game.cooking.heat.cursor = 0.5
	key(KEY_SPACE)
	check(ledger.perfect == 1 and game.stock[0] == 1, "Real kitchen produces a perfect badge count")
	game.stock[0] += 1
	game.stock[6] = 1
	game.quality_stock[6] = [2]
	game.cooked_produce_cost_stock[6] = [2.5]
	game.service_started = true
	for index in [0, 0, 6]:
		sell(index)
	check(ledger.served == 3 and ledger.revenue == 57 and is_equal_approx(ledger.food_cost, 20.75), "Three sales record revenue and exact batch costs once")
	var book: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(book)
	check(ledger.dishes["grilled_rice_ball"].sold == 2 and ledger.seed_spend == 2 and ledger.reputation_start == 52,
		"Live save restores the notebook details, not only aggregate counters")

	forecast.preview = {"night": 2, "weather": "rain", "event": "bath_full"}
	key(KEY_G)
	key(KEY_ENTER)
	check(game.settlement_open and panel.visible and panel.report.cash_net == 45
		and panel.report.best_seller.name == "烤饭团" and panel.report.best_profit.name == "关东煮拼盘",
		"Manual closing opens ledger with independent bestseller, gross and cash-net calculations")
	check(panel.forecast.title == "月见汤屋客满" and panel.forecast.weather == "雨夜"
		and forecast.get_price_multiplier("hot_soup") == 1.0, "Tomorrow's premium is visible, but not active tonight")
	check(is_zero_approx(float(panel.displayed.revenue)), "Ledger digits start at zero")
	check(not panel.evaluation_seal.visible, "The evaluation stamp waits for the ledger to finish rolling")
	await create_timer(1.20).timeout
	check(roundi(panel.displayed.revenue) == 57 and roundi(panel.displayed.cash_net) == 45
		and roundi(panel.displayed.reputation_now) == game.reputation, "Sequential Tween reaches the real final values")
	await create_timer(0.27).timeout
	check(panel.evaluation_seal.visible and panel.evaluation_seal.seal_text == "兴旺"
		and panel.evaluation_seal.scale.is_equal_approx(Vector2.ONE), "Ledger lands the medium-profit seal after the roll")
	await capture("01-night-summary")

	var saved: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	forecast.preview.clear()
	game.apply_save_dict(saved)
	check(game.settlement_open and panel.visible and forecast.preview.event == "bath_full" and panel.report.served == 3,
		"Reloading a closed checkpoint preserves tomorrow's preview and tonight's receipt")
	check(not panel.evaluation_seal.visible, "Reopening the ledger starts a fresh stamp animation")
	click(panel.next_day)
	check(game.sleep_phase == 4 and game.night == 1 and panel.next_day.disabled, "Button starts a guarded fade instead of skipping the display")
	key(KEY_ENTER)
	game._update_sleep(0.21)
	check(game.sleep_fade > 0.0 and game.sleep_fade < 1.0 and game.room == "shop", "World changes only once the fade reaches black")
	game._update_sleep(0.30)
	check(game.room == "farm" and game.day_time_minutes == 480 and game.night == 2
		and game.farm_tiles[covered].growth == 1 and game.farm_tiles[covered].watered
		and game.farm_tiles[uncovered].growth == 0 and not game.farm_tiles[uncovered].watered,
		"Dawn grows yesterday's watered plants, then irrigates only the sprinkler coverage")
	game._update_sleep(0.60)
	check(ledger.served == 0 and ledger.seed_spend == 0 and ledger.reputation_start == game.reputation
		and game.sleep_phase == 0 and not panel.visible, "New day resets stats and receipt and fades back in")
	await process_frame
	await process_frame
	var badge: Control = game.farm_forecast_badge
	check(badge.visible and forecast.current.event == "bath_full" and game.forecast_weather().id == "rain", "Farm badge uses the same promoted forecast")
	click(badge._button)
	check(badge._card.visible, "Farm forecast icon opens a compact current-event card")
	await capture("02-farm-forecast")

	var morning: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(morning)
	game._begin_night_market()
	check(game.weather().id == "rain" and forecast.get_price_multiplier("hot_soup") == 1.25
		and game.price_for_item(1, 1) == 20, "Saved forecast is applied in the next market quote")
	game.stock[1] = 1
	sell(1)
	check(ledger.revenue == 20 and ledger.dishes.hot_soup.revenue == 20, "Actual sale uses the advertised bath-house premium")

	forecast.current = {"night": 2, "weather": "clear", "event": "grill_shortage"}
	game.reputation = 50
	game.regular_visits.clear()
	game.regular_favorites.clear()
	game.rng.seed = 6825
	var rolls := 0
	for i in range(200):
		if game.pick_favorite("", "热食") == 4:
			rolls += 1
	check(forecast.get_demand_multiplier("veggie_roll") == 2.0 and rolls in range(61, 111),
		"Shortage doubles the offered dish’s weight in actual guest preference draws")
	game.service_started = true
	game.game_time_minutes = 23 * 60 + 59
	game.service.tick_night_clock(0.20)
	check(game.game_time_minutes == 0 and not game.settlement_open, "Midnight rolls over without closing early")
	game.enter_room("tea_house")
	game.game_time_minutes = 119
	game.orders.advance(0.20)
	check(game.settlement_open and panel.visible and game.game_time_minutes == 120 and game.guests_unserved_at_close > 0,
		"02:00 forces a receipt and ends lingering service even inside a neighbor's shop")
	quit(failures)
