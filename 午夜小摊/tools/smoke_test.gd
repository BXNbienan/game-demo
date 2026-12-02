extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")

## 冒烟测试：不靠人工点键盘，直接把一整天的流程跑一遍并断言关键数值。
## 用法（需要真实渲染才能截图，建议不要加 --headless）：
##   godot --path . -s res://tools/smoke_test.gd
## 全部通过时退出码为 0，有断言失败时为 1，方便接进 CI 或 bat 脚本。

var failures: Array[String] = []
var checks: int = 0
var shot_index: int = 0
var game: Node = null
var saves: Node = null

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("  ok   ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)

func use_farm_slot(number: Key) -> void:
	for code in [number, KEY_E]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = true
		game._unhandled_input(event)

func snap(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path := "user://shots/smoke_%02d_%s.png" % [shot_index, tag]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	img.save_png(path)
	shot_index += 1
	print("  shot ", ProjectSettings.globalize_path(path))

func _run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	saves = root.get_node_or_null("SaveManager")
	check(saves != null, "SaveManager 自动加载存在")
	await process_frame
	await process_frame

	print("[1] 初始状态")
	check(game.home_mode == true, "开局处于白天小屋")
	check(game.farm_tiles.size() == 6, "开局有 6 格已开垦的地")
	check(game.farm.tilled_count() == 6, "农田统计：已开垦 6 格")
	check(game.farm.mature_count() == 3, "农田统计：成熟 3 格")
	check(game.cash == 40, "初始现金 40")
	check(game.produce_stock == [0, 0, 0, 0, 0, 0], "作物库存为空")
	await snap("home_start")

	print("[2] 收获 / 买种子 / 开垦 / 播种 / 浇水")
	var cell := Vector2i(4, 15)
	game.player.position = game.farm.tile_center(cell) + Vector2(0, 16)
	game.player.facing_name = "up"
	check(game.farm_tools.target_cell() == cell, "识别角色朝向的格子")
	use_farm_slot(KEY_3)
	check(game.produce_stock[0] == 2, "收获稻米 ×2")
	check(int(game.farm_tiles[cell].crop) == -1, "收获后格子变空")
	await snap("after_harvest")

	game.selected_crop = 0
	game.requested_seed_qty = 1
	game._buy_seeds()
	check(game.seed_stock[0] == 3, "买到 1 包稻种（2→3）")
	check(game.cash == 38, "买种子扣 ¥2")

	use_farm_slot(KEY_4)
	check(int(game.farm_tiles[cell].crop) == 0, "播种稻米成功")
	check(game.seed_stock[0] == 2, "播种消耗 1 包稻种")
	use_farm_slot(KEY_2)
	check(bool(game.farm_tiles[cell].watered), "浇水成功")

	# 空地要先开垦才能播种
	var raw_cell := Vector2i(11, 22)
	game.player.position = game.farm.tile_center(raw_cell) - Vector2(0, 16)
	game.player.facing_name = "down"
	use_farm_slot(KEY_1)
	check(game.farm_tiles.has(raw_cell), "草地可以先开垦")
	check(game.farm.tilled_count() == 7, "开垦后总数 +1")

	print("[3] 跨天生长")
	game.player.position = game.farm.tile_center(cell)
	game._advance_farm_day()
	check(int(game.farm_tiles[cell].growth) == 1, "浇过水的格子生长 +1")
	check(not bool(game.farm_tiles[cell].watered), "跨天后浇水状态重置")
	await snap("after_day")

	print("[4] 进入夜市并采购")
	game._begin_night_market()
	check(not game.home_mode, "切换到夜市")
	check(game.panel_mode == "stock", "默认打开采购页")

	# 交互点是否还够得着（地图改版后最容易出问题的就是这里）
	game.player.position = GameData.STALL_INTERACT + Vector2(0, 20)
	check(game._near_stall(), "站在柜台前能触发摊位交互")
	check(not game._near_prep_station(), "街上不能使用厨房")
	game.player.position = GameData.MARKET_SPAWN
	await snap("market_open")

	game.selected_item = 0
	game.requested_stock_qty = 1
	var cash_before: int = game.cash
	game._buy_stock()
	check(game.raw_stock[0] == 1, "买到 1 份海苔辅料")
	check(game.cash == cash_before - 5, "采购扣 ¥5")

	print("[5] 制作成品")
	game.enter_room("shop")
	game.player.position = GameData.SHOP_PREP_INTERACT
	check(game._near_prep_station(), "店内备菜台可以制作")
	game._open_kitchen_panel()
	game._start_cooking()
	check(game.cooking_item == 0, "开始制作烤饭团")
	check(game.produce_stock[0] == 1, "消耗 1 份自种稻米")
	check(game.raw_stock[0] == 0, "消耗 1 份海苔辅料")
	for wait in [0.38, 0.30]:
		game._update_cooking(wait)
		game.cooking.heat.cursor = 0.34
		game._attempt_cooking_timing()
	check(game.stock[0] == 1, "成品入库存 1 份")
	check(game.cooking_item == -1, "制作计时归零")

	print("[6] 开张 / 顾客入场 / 上菜")
	game.enter_room("market")
	game._finish_stocking_and_start_service()
	check(game.service_started, "开始营业")
	check(game.orders.active_customers.size() == 1, "第一位顾客在街上入场")
	game.orders._arrival_in = 99.0
	OrdersFixture.advance(game, 8.0)
	game.enter_room("shop")
	var first_guest: Dictionary = game.orders.active_customers.front()
	var seat := int(first_guest.seat_id)
	check(not game.orders.seated_at(seat).is_empty(), "顾客从正门进店落座")
	await snap("customer_arrived")

	game.hotbar_controller.refresh()
	game.player.position = game.seats.serve_position(seat)
	var cash_pre_sale: int = game.cash
	check(game.serve.serve_table(seat), "桌边端对客人点的菜")
	OrdersFixture.advance(game, 4.05)
	check(game.served == 1, "成交 1 单")
	check(game.stock[0] == 0, "成品库存扣减")
	check(game.cash == cash_pre_sale + 12, "按标准价收入 ¥12")

	print("[7] 存档 / 读档")
	check(saves.save_to_slot(1), "写入槽位 1")
	check(saves.slot_exists(1), "槽位文件存在")
	check(bool(saves.slot_info(1).exists), "槽位摘要可读")
	var cash_at_save: int = game.cash
	var tiles_at_save: int = game.farm_tiles.size()
	game.cash = 1
	game.farm_tiles.clear()
	check(saves.load_from_slot(1), "读取槽位 1")
	check(game.cash == cash_at_save, "现金从存档恢复")
	check(game.farm_tiles.size() == tiles_at_save, "农田格子从存档恢复")
	check(game.farm_day == 1, "天数从存档恢复")

	print("[8] 进入第二天")
	game._start_next_day()
	check(game.farm_day == 2, "天数 +1")
	check(game.home_mode, "回到白天小屋")
	check(game.served == 0, "当日成交清零")
	await snap("day_two")

	print("[9] 天气与街面互动")
	game.night = 2
	game.daily_forecast.current = {"event": "bath_full", "night": 2, "weather": "rain"}
	game._begin_night_market()
	check(game.weather_name() == "雨", "第 2 晚是雨夜")
	check(game.total_customers() == GameData.CUSTOMERS.size() - 2, "雨夜到场顾客减少 2 位")
	var rain_customer: Dictionary = game.orders.spawn_customer("hot_soup")
	check(not rain_customer.is_empty(), "雨夜第一位顾客进场")
	check(roundi(game.serve.price_for("hot_soup", 0)) == 20, "雨夜风向提高热汤售价")

	var rep_before: int = game.reputation
	game.player.position = GameData.CAT_POS + Vector2(0, 8)
	check(game.street.near_cat(), "能走到猫身边")
	game.street.pet_cat()
	check(game.reputation == mini(100, rep_before + 2), "摸猫口碑 +2")
	var rep_petted: int = game.reputation
	game.street.pet_cat()
	check(game.reputation == rep_petted, "同一天摸猫不会重复加口碑")

	game.stock[0] = 2
	game.player.position = GameData.NEIGHBOR_INTERACT + Vector2(0, 8)
	check(game.street.near_neighbor(), "能走到邻居摊前")
	game.street.talk_neighbor()
	check(game.stock[0] == 1, "送礼消耗一份成品")
	check(game.reputation == mini(100, rep_petted + 3), "送礼口碑 +3")
	await snap("street_weather")

	print("")
	if failures.is_empty():
		print("PASS  %d/%d 项断言通过" % [checks, checks])
	else:
		print("FAIL  %d/%d 项失败：" % [failures.size(), checks])
		for f in failures:
			print("   - ", f)
	quit(0 if failures.is_empty() else 1)
