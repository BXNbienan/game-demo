extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")

## 界面流程测试：标题 → 开始游戏 → 存档 → 回标题 → 读取 → 状态还原。
## 用法: godot --path . -s res://tools/flow_test.gd

var failures: Array[String] = []
var checks: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("  ok   ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)

func _wait(frames: int = 4) -> void:
	for i in range(frames):
		await process_frame

func _run() -> void:
	await process_frame
	var saves: Node = root.get_node_or_null("SaveManager")
	check(saves != null, "SaveManager 已加载")

	# 先清空槽位，保证从干净状态开始
	for i in range(1, saves.SLOT_COUNT + 1):
		saves.delete_slot(i)

	print("[1] 标题界面 → 开始游戏")
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(4)
	check(current_scene != null and current_scene.name == "MainMenu", "当前场景是标题界面")
	var menu: Node = current_scene
	var slot_used: int = saves.first_empty_slot()
	check(slot_used == 1, "第一个空槽位是 1")
	menu._on_start_pressed()
	await _wait(5)
	check(current_scene.name == "Main", "进入游戏主场景")

	var game: Node = current_scene
	check(game.current_save_slot() == 1, "当前存档槽位是 1")
	check(game.home_mode, "新开一局在白天小屋")

	print("[2] 游戏中存档")
	game.cash = 777
	game.farm_day = 4
	check(saves.save_to_slot(1), "写入槽位 1")
	var info: Dictionary = saves.slot_info(1)
	check(bool(info.exists) and int(info.cash) == 777, "槽位摘要里现金是 777")

	print("[3] 暂停菜单")
	saves.delete_slot(1)
	game._open_pause()
	check(paused, "打开暂停后游戏树暂停")
	game.pause_menu._on_save()
	check(saves.slot_exists(1), "暂停菜单里的保存按钮能写档")
	game.pause_menu.close()
	check(not paused, "关闭暂停后恢复运行")

	print("[4] 回标题 → 继续游戏")
	change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _wait(4)
	var menu2: Node = current_scene
	check(saves.latest_slot() == 1, "最近存档是槽位 1")
	menu2._on_continue_pressed()
	await _wait(5)
	check(current_scene.name == "Main", "继续游戏回到主场景")
	var game2: Node = current_scene
	check(game2.cash == 777, "读档后现金恢复为 777")
	check(game2.farm_day == 4, "读档后天数恢复为 4")

	print("[5] 小屋：进门 / 装修 / 扩建")
	game2.enter_room("farm")
	check(game2.room == "farm", "回到农场")
	game2.player.position = GameData.FARM_DOOR
	check(game2._handle_room_interact(), "站在门口按 E 能进门")
	check(game2.room == "home", "进入小屋内部")
	var style_before: int = game2.house_style
	game2.cash = 500
	game2._buy_house_style(1)
	check(game2.house_style == 1 and game2.cash == 380, "换装修扣钱")
	var level_before: int = game2.house_level
	var width_before: float = game2.map_size().x
	game2._buy_house_expansion()
	check(game2.house_level == level_before + 1, "扩建等级 +1")
	check(game2.map_size().x > width_before, "扩建后房间变宽")
	check(game2.cash == 180, "扩建扣 ¥200")
	game2.player.position = game2.home_door_pos()
	check(game2._handle_room_interact(), "屋内门口按 E 能出门")
	check(game2.room == "farm", "回到农场室外")

	print("[6] 小摊店内：进店 / 客人入座 / 端菜结算")
	game2._begin_night_market()
	game2.player.position = GameData.MARKET_DOOR
	check(game2._handle_room_interact(), "摊位正门按 E 能进店")
	check(game2.room == "shop", "进入小摊店内")
	game2.stock[0] = 1
	var guest_at_table: Dictionary = OrdersFixture.seat_carrying(game2, 0)
	check(game2.orders.seated_at(int(guest_at_table.seat_id)) == guest_at_table, "客人坐到分配的桌位")
	var cash_before: int = game2.cash
	check(game2._handle_room_interact() and not game2.panel_open, "走到桌边按 E 直接上菜")
	check(game2.cash == cash_before, "吃完才付款")
	OrdersFixture.advance(game2, 4.05)
	check(game2.cash > cash_before and game2.served == 1, "店内账单结算且成交数 +1")
	game2.player.position = GameData.SHOP_DOOR
	check(game2._handle_room_interact(), "店门口按 E 能回街上")
	check(game2.room == "market", "回到夜市街面")

	print("[7] 床与睡觉")
	game2.service_started = false
	game2.orders.reset()
	game2.enter_room("home")
	check(game2.house_level >= 2, "小屋已扩建，有床")
	check(game2.has_bed(), "扩建后判定为有床")
	game2.player.position = game2.house_bed_point()
	var day_before: int = game2.farm_day
	check(game2._handle_room_interact(), "床边按 E 开始睡觉")
	check(game2.sleep_phase != 0, "进入睡觉过场")
	game2._apply_sleep()
	check(game2.farm_day == day_before + 1, "睡醒后天数 +1")
	check(game2.sleep_phase != 0, "过场还在播")
	check(not game2.sleep_summary.is_empty(), "生成了今日小结")
	check(int(game2.sleep_summary.get("day", 0)) == day_before, "小结记的是昨天")
	check(int(game2.sleep_summary.get("cash", -1)) == game2.cash, "小结里的现金和当前一致")
	game2.sleep_phase = 2
	game2.close_sleep_summary()
	check(game2.sleep_phase == 3, "翻页后开始淡入")

	print("[8] 常客")
	game2.sleep_phase = 0
	game2._begin_night_market()
	game2.regular_visits.clear()
	check(not game2.is_regular("夜钓爱好者"), "没来过不算常客")
	game2.register_visit("夜钓爱好者")
	game2.register_visit("夜钓爱好者")
	check(game2.is_regular("夜钓爱好者"), "来过两次算常客")
	game2.stock[0] = 3
	var returning: Dictionary = OrdersFixture.seat_carrying(game2, 0)
	returning.name = "夜钓爱好者"
	var rep: int = game2.reputation
	game2.serve.serve_table(int(returning.seat_id))
	OrdersFixture.advance(game2, 4.05)
	check(game2.reputation == rep + 2, "常客标准菜多加 1 点口碑")

	print("[9] 新菜：茶泡饭（稻米 + 茶底）")
	game2.enter_room("shop")
	game2.player.position = GameData.SHOP_STOVE_INTERACT
	game2.produce_stock[0] = 2   # 稻米
	game2.raw_stock[2] = 2       # 茶底
	game2.stock[3] = 0
	game2.selected_item = 3
	game2.cooking_item = -1
	game2._start_cooking()
	check(game2.cooking_item == 3, "茶泡饭开始制作")
	check(game2.produce_stock[0] == 1 and game2.raw_stock[2] == 1, "按配方各扣 1 份稻米和茶底")
	check(game2.cooking_produce_cost >= 0.0, "记录了作物成本")
	game2.cooking_item = -1
	game2.cooking_time_remaining = 0.0
	game2.stock[3] = 1
	var newcomer: Dictionary = OrdersFixture.seat_carrying(game2, 3)
	game2.orders._last_serve = -100.0
	var cash_before_new: int = game2.cash
	game2.serve.serve_table(int(newcomer.seat_id))
	OrdersFixture.advance(game2, 4.05)
	check(game2.cash - cash_before_new == 14, "茶泡饭按标准价卖 ¥14")

	print("[10] 顾客偏好从已解锁菜品中抽取")
	var data: Node = root.get_node_or_null("GameData")
	check(data.dishes_for_need("热食", 0).size() == 4, "初始热食类有 4 道菜")
	check(data.dishes_for_need("饮品", 0).size() == 2, "初始饮品类有 2 道菜")
	var hot_pool: Array = data.dishes_for_need("热食", game2.reputation)
	game2.rng.seed = 20261104
	var seen := {}
	var all_in_pool := true
	for i in range(40):
		var fav: int = game2.pick_favorite("测试客人", "热食")
		seen[fav] = true
		if not hot_pool.has(fav):
			all_in_pool = false
	check(all_in_pool, "随机偏好都在热食菜里")
	check(seen.size() >= 3, "40 次里至少覆盖 3 道热食")

	# 常客固定口味
	game2.regular_visits["测试客人"] = 2
	game2.remember_favorite("测试客人", 3)
	check(game2.pick_favorite("测试客人", "热食") == 3, "常客固定点同一道菜")
	check(game2.is_regular("测试客人"), "测试客人已是常客")

	game2.orders.reset()
	var guest: Dictionary = game2.orders.spawn_customer()
	var guest_pool: Array = data.dishes_for_need("热食", game2.reputation)
	check(guest_pool.has(data.dish_index(String(guest.recipe_id))), "进场客人的偏好符合他的需求类别")

	print("[11] 删除槽位")
	check(saves.slot_exists(1), "槽位 1 存在")
	saves.delete_slot(1)
	check(not saves.slot_exists(1), "槽位 1 已删除")

	print("")
	if failures.is_empty():
		print("PASS  %d/%d 项断言通过" % [checks, checks])
	else:
		print("FAIL  %d/%d 项失败：" % [failures.size(), checks])
		for f in failures:
			print("   - ", f)
	quit(0 if failures.is_empty() else 1)
