extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")
## 检查配置表、纯函数和实际种子箱、采购、料理、报价、旧档入口。
## 可选运行参数为实机截图输出目录。

var game: Node2D
var config: Node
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

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name + ".png"))

func check_catalog() -> void:
	var crop_values := [[2, 1, 2, 0, 0, 0], [3, 1, 1, 0, 0, 0], [4, 2, 2, 2, 0, 0],
		[5, 2, 1, 0, 0, 58], [6, 2, 2, 0, 1, 60], [8, 3, 2, 2, 0, 70]]
	var crop_ids := {}
	for i in range(config.CROPS.size()):
		var crop: Dictionary = config.CROPS[i]
		crop_ids[crop.id] = crop
		check([crop.seed_cost, crop.growth_days, crop.harvest_yield, crop.regrow_days,
			crop.rain_growth_bonus, crop.unlock_reputation] == crop_values[i], "Crop values match the specification for %s" % crop.id)
	check(crop_ids.size() == 6, "Six unique crop IDs")

	var auxiliary_ids := {}
	var aux_values := [[5, 0], [7, 0], [3, 0], [9, 60], [12, 75]]
	for i in range(config.AUXILIARIES.size()):
		var raw: Dictionary = config.AUXILIARIES[i]
		auxiliary_ids[raw.id] = raw
		check([raw.cost, raw.unlock_reputation] == aux_values[i], "Auxiliary values match for %s" % raw.id)
	check(auxiliary_ids.size() == 5, "Five unique auxiliary IDs")

	var recipe_ids := {}
	for recipe: Dictionary in config.RECIPES:
		var crops := 0
		var auxiliaries := 0
		var greatest_gate := 0
		for id: String in recipe.ingredients:
			var amount: int = recipe.ingredients[id]
			if crop_ids.has(id):
				crops += 1
				greatest_gate = maxi(greatest_gate, int(crop_ids[id].unlock_reputation))
			if auxiliary_ids.has(id) and amount == 1:
				auxiliaries += 1
				greatest_gate = maxi(greatest_gate, int(auxiliary_ids[id].unlock_reputation))
			check(amount > 0 and (crop_ids.has(id) or auxiliary_ids.has(id)), "Known ingredient and positive quantity in %s" % recipe.id)
		check(crops in range(1, 4) and auxiliaries == 1 and recipe.unlock_reputation >= greatest_gate and recipe.base_price > 0
			and recipe.cook_type in ["grill", "boil", "stir_fry", "drink"] and config.WEATHER_BONUSES.has(recipe.weather_bonus_tag),
			"Recipe shape, unlock and type are valid for %s" % recipe.id)
		recipe_ids[recipe.id] = true
	check(recipe_ids.size() == 12, "Twelve stable recipe IDs")
	check(config.get_unlocked_recipes(57).size() == 6 and config.get_unlocked_recipes(58).size() == 7
		and config.get_unlocked_recipes(60).size() == 8 and config.get_unlocked_recipes(70).size() == 10
		and config.get_unlocked_recipes(75).size() == 11 and config.get_unlocked_recipes(80).size() == 12,
		"Unlock boundaries match the configured progression")
	var copy: Array[Dictionary] = config.get_unlocked_recipes(0)
	copy[0].ingredients.rice = 99
	check(config.RECIPES[0].ingredients.rice == 1, "Returned recipe dictionaries do not mutate the configuration")

	var ingredients := {"radish": 1, "shiitake": 1, "chili": 1, "butter": 1, "grilled_rice_ball": 36}
	check(config.storage_used(ingredients) == 40 and config.storage_used(ingredients, 1) == 41, "Storage counts crops, raw packs, dishes and reserved servings")
	check(config.can_cook("midnight_butter_hotpot", ingredients) and ingredients.butter == 1 and ingredients.grilled_rice_ball == 36,
		"Cooking can free warehouse space without mutating supplied inventory")
	ingredients.grilled_rice_ball = 40
	check(not config.can_cook("midnight_butter_hotpot", ingredients), "Cooking is blocked when there is still overflow after consumption")
	ingredients.grilled_rice_ball = 0
	ingredients.chili = 0
	check(not config.can_cook("midnight_butter_hotpot", ingredients) and not config.can_cook("missing", ingredients), "Missing ingredient and unknown recipe are rejected")
	check(config.calc_sell_price("oden_platter", 0, "rain") == 25 and config.calc_sell_price("oden_platter", 0, "cold") == 22
		and config.calc_sell_price("midnight_butter_hotpot", 2, {"id": "cold"}) == 44
		and config.calc_sell_price("grilled_rice_ball", -1, "rain") == 7, "Price combines configured weather and existing quality, with integer rounding")

func run() -> void:
	await process_frame
	config = root.get_node("GameConfig")
	check_catalog()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.cash = 100
	var old_state: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	old_state.stock = [1, 2, 0, 0, 0, 0]
	old_state.raw_stock = [3, 4, 5]
	old_state.menu_tiers = [0, 2, 1, 1, 1, 1]
	old_state.quality_stock = [[2], [0, -1], [], [], [], []]
	game.apply_save_dict(old_state)
	check(game.stock[0] == 1 and game.stock[1] == 2 and game.quality_stock[0][0] == 2
		and game.raw_stock == [3, 4, 5, 0, 0] and game.menu_tier(0) == 0 and game.menu_tier(11) == 1,
		"Legacy inventory, quality, and price slots retain their identity")
	check(game.seed_stock == [2, 2, 2, 0, 0, 0], "New farms only start with reputation-zero seeds")

	game.reputation = 57
	key(KEY_B)
	key(KEY_4)
	key(KEY_ENTER)
	check(game.seed_stock[3] == 0 and game.cash == 100 and game.farm_feedback.contains("58"), "Radish seed purchase is locked at 57 reputation")
	await capture("01-seeds")
	game.reputation = 58
	key(KEY_ENTER)
	check(game.seed_stock[3] == 1 and game.cash == 95, "Radish seed unlocks exactly at 58 and costs ¥5")
	key(KEY_ESCAPE)
	game.farm_tiles[Vector2i(4, 17)] = {"crop": 4, "growth": 0, "watered": true, "plant_cost": 6.0}
	game.farm_tiles[Vector2i(5, 17)] = {"crop": 4, "growth": 0, "watered": false, "plant_cost": 6.0}
	game.farm_tiles[Vector2i(6, 17)] = {"crop": 5, "growth": 0, "watered": true, "plant_cost": 8.0}
	game.weather_index = 1
	game._advance_farm_day()
	check(game.farm_tiles[Vector2i(4, 17)].growth == 2 and game.farm_tiles[Vector2i(5, 17)].growth == 1
		and game.farm_tiles[Vector2i(6, 17)].growth == 1, "Rain adds one day of growth to shiitake only")
	game.weather_index = 0
	game._advance_farm_day()
	check(game.farm_tiles[Vector2i(5, 17)].growth == 1, "Unwatered shiitake wait on the next clear night")

	game._begin_night_market()
	game.enter_room("shop")
	game.player.position = GameData.SHOP_BAR_INTERACT
	game.camera.global_position = game.player.global_position
	key(KEY_B)
	key(KEY_4)
	key(KEY_ENTER)
	check(game.selected_raw == 3 and game.raw_stock[3] == 0 and game.panel_feedback.contains("60"), "Fourth hotkey selects locked secret sauce")
	await capture("02-procurement")
	game.reputation = 60
	key(KEY_ENTER)
	check(game.raw_stock[3] == 1 and game.cash == 86, "Secret sauce unlocks at 60 and costs ¥9")
	key(KEY_5)
	key(KEY_ENTER)
	check(game.raw_stock[4] == 0 and game.panel_feedback.contains("75"), "Butter stays locked before reputation 75")
	game.reputation = 75
	key(KEY_ENTER)
	check(game.raw_stock[4] == 1 and game.cash == 74, "Butter costs ¥12 when unlocked")

	key(KEY_ESCAPE)
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.camera.global_position = game.player.global_position
	game.weather_index = 2
	key(KEY_C)
	key(KEY_TAB)
	key(KEY_6)
	check(game.dish_page == 1 and game.selected_item == 11, "The second kitchen page includes the twelfth dish")
	key(KEY_ENTER)
	check(game.cooking_item == -1 and game.raw_stock[4] == 1 and game.panel_feedback.contains("80"), "Locked recipe leaves stocked ingredients alone")
	await capture("03-recipe-lock")
	game.reputation = 80
	game.stock.fill(0)
	game.raw_stock.fill(0)
	game.produce_stock.fill(0)
	game.stock[0] = 36
	game.raw_stock[4] = 1
	for i in range(3, 6):
		game.produce_stock[i] = 1
		game.produce_cost_stock[i] = [float(i - 2) * 0.5]
	check(game.total_stock() == 40 and game.cooking.ingredient_rows(11).size() == 4, "A full warehouse contains all four configured ingredients")
	key(KEY_ENTER)
	check(game.cooking_item == 11 and game.total_stock() == 37 and game.raw_stock[4] == 0
		and game.produce_stock.slice(3) == [0, 0, 0], "Four-ingredient recipe consumes each entry and reserves the serving slot")
	check(is_equal_approx(game.cooking.heat.gold_half_width(), 0.04), "Configured gold-zone width controls the live timing gauge")
	await capture("04-cooking")
	game._update_cooking(0.38)
	game.cooking.heat.cursor = 0.5
	key(KEY_SPACE)
	key(KEY_SPACE, false)
	check(game.stock[11] == 1 and game.serving_price(11, 1) == 44 and is_equal_approx(game.next_serving_cost(11), 15.0),
		"Perfect hotpot gets configured cold-weather price and the exact cost of all four ingredients")
	key(KEY_I)
	await capture("05-inventory")
	key(KEY_ESCAPE)
	var state: Dictionary = JSON.parse_string(JSON.stringify(game.to_save_dict()))
	game.apply_save_dict(state)
	check(game.stock[11] == 1 and game.quality_stock[11][0] == 2 and game.dish_page == 1 and game.selected_item == 11,
		"New recipe, its quality and selected page round-trip through save data")
	var first_guest := String(GameData.CUSTOMERS[0].name)
	game.regular_visits[first_guest] = 2
	game.regular_favorites[first_guest] = 11
	game.daily_forecast.current = {"night": game.night, "weather": "cold", "event": "grocer_hotpot"}
	var guest: Dictionary = game.orders.spawn_customer()
	check(guest.recipe_id == "midnight_butter_hotpot", "Returning customer requests their favorite unlocked hotpot")
	OrdersFixture.seat_carrying(game, 11, guest)
	await capture("06-order")
	game.serve.serve_table(int(guest.seat_id))
	OrdersFixture.advance(game, 4.05)
	check(game.stock[11] == 0 and game.revenue_total == 44 and is_equal_approx(game.cost_of_goods_sold, 15.0),
		"New recipe can be served at its forecast price and settled at its true cost")
	quit(failures)
