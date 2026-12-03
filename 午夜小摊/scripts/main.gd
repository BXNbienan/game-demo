extends Node2D

const WorldLayout = preload("res://scripts/world/world_layout.gd")
const Farmhouse := preload("res://scripts/world/FarmhouseInterior.gd")
const HOME_STATIONS := {
	"door": "[E] 出门", "bed": "[E] 睡觉", "storage": "[E] 开箱",
	"water": "[E] 补水", "hearth": "[E] 做菜", "prep": "[E] 备菜", "tea": "[E] 看农事",
	"seeds": "[E] 订种子", "forecast": "[E] 看风向", "upgrade": "[E] 装修",
}
const HOME_REACH := 23.0
const Neighborhood = preload("res://scripts/world/neighborhood.gd")
const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const FollowCamera := preload("res://scripts/world/StardewCamera2D.gd")
const SEED_PAGE_SIZE := 6
## 主控制器：持有全局状态、串起各个系统、处理流程与键盘输入。
## 具体规则在 scripts/systems/ 下；本文件只保留状态、流程与转发。

@onready var farm: Node = $FarmSystem
@onready var farm_tools: Node2D = $FarmToolController
@onready var farm_hotbar: Control = $UILayer/Hotbar
@onready var seed_panel: Control = $UILayer/SeedPanel
@onready var cooking_action_panel: Control = $UILayer/CookingActionPanel
@onready var cooking: Node = $CookingSystem
@onready var market: Node = $MarketSystem
@onready var service: Node = $ServiceSystem
@onready var orders: Node = NightOrderManager
@onready var seats: Node = $SeatManager
@onready var indoor_pathfinder: Node = $IndoorPathfinder
@onready var dining_zone: Node2D = $WorldYSort/DiningZone
@onready var serve: Node = $ServeSystem
@onready var hotbar_controller: Node = $HotbarController
@onready var street: Node = $StreetSystem
@onready var pause_menu: Node = $UILayer/PauseMenu
@onready var proximity_prompts: Node2D = $ProximityPrompts
@onready var juice: Node2D = $JuiceEffects
@onready var toast_manager: Control = $UILayer/ToastManager
@onready var hotkey_help: Control = $UILayer/HotkeyHelp
@onready var daily_stats: Node = get_node("/root/DailyStats")
@onready var daily_forecast: Node = get_node("/root/DailyForecastManager")
@onready var night_summary: Control = $UILayer/NightSummaryPanel
@onready var farm_forecast_badge: Control = $UILayer/FarmForecastBadge
@onready var game_state: Node = get_node("/root/GameState")
@onready var upgrade_shop: Control = $UILayer/UpgradeShopPanel

@onready var world_y_sort: Node2D = $WorldYSort
@onready var farm_map: Node2D = $WorldYSort/FarmMap
@onready var night_street: Node2D = $WorldYSort/NightStreet
@onready var neighborhood_view: Node2D = $WorldYSort/NightStreet/WorldYSort/Neighborhood
@onready var player: CharacterBody2D = $WorldYSort/Player
@onready var camera: FollowCamera = $WorldYSort/Player/Camera2D
@export var chinese_ui_font: Font

# 每个房间一套墙，切换房间时只打开当前房间那套
var room_walls: Dictionary = {}

# Finished dishes are the only items that can be served. Raw ingredient packs
# must be purchased and manually cooked at the prep station first.
# 库存数组按数据表动态建：成品按菜品数，作物按作物数，辅料按辅料数
var stock: Array[int] = []            # 成品（每道菜一格）
var raw_stock: Array[int] = []        # 采购来的辅料（海苔 / 汤底 / 茶底）
var produce_stock: Array[int] = []    # 自种作物（稻米 / 蔬菜 / 柠檬）
var produce_cost_stock: Array = []    # FIFO unit costs for farm produce used in recipes
var cooked_produce_cost_stock: Array = [] # crop cost attached to each finished serving
var quality_stock: Array = []         # 每道菜的成品火候队列
var selected_raw: int = 0             # 采购面板当前选中的辅料
var cooking_produce_cost: float = 0.0

# Daytime cottage farm. The first three plots start with harvestable crops so the
# first night is playable; crops harvested later enter produce_stock and are
# consumed by the corresponding recipes at the stall.
var home_mode: bool = true
var farm_day: int = 1
var day_time_minutes: int = 8 * 60
var day_minute_fraction: float = 0.0
var selected_crop: int = 0
var selected_bag_crop: int = 0
var requested_seed_qty: int = 1
var seed_stock: Array[int] = [] # starter seed packets（按作物数）
var seed_cost_queue: Array = []
var farm_tiles: Dictionary = {}   # Vector2i -> {crop, growth, watered, plant_cost}
var farm_feedback: String = "用 1–9 选择农具和种子，面向田格按 E。"
var cooking_item: int = -1
var cooking_room := "shop"
var cooking_batch_size := 1
var cooking_extra_produce_cost := 0.0
var cooking_time_scale := 1.0
var cooking_time_remaining: float = 0.0
var cooking_time_total: float = 0.0
var cooked_today: int = 0
# Quality is attached to each finished serving (FIFO), so the cooking mini-game
# affects the exact dish later served rather than a global temporary score.
var cooking_timing_attempted: bool = false
var cooking_quality: int = 0
var cooking_visual_clock: float = 0.0
var cooking_flash_timer: float = 0.0
var perfect_cooks_today: int:
	get: return daily_stats.perfect
	set(value): daily_stats.perfect = value
var good_cooks_today: int = 0
var cash: int = 40
var reputation: int = 50
var served: int:
	get: return daily_stats.served
	set(value): daily_stats.served = value
var lost_customers: int = 0
var transaction_attempts: int = 0
var revenue_total: int:
	get: return daily_stats.revenue
	set(value): daily_stats.revenue = value
var cost_of_goods_sold: float:
	get: return daily_stats.food_cost
	set(value): daily_stats.food_cost = value
var purchase_spend: int:
	get: return daily_stats.purchase_spend
	set(value): daily_stats.purchase_spend = value
# Extra service metrics used by the daily settlement panel.
var preferred_item_sales: int = 0
var discount_sales_count: int = 0
var premium_sales_count: int = 0
var refused_offers_count: int = 0
var night: int = 1
var night_start_cash: int = 40
var game_time_minutes: int = 20 * 60
var game_minute_fraction: float = 0.0
var settlement_open: bool = false
const DISH_PAGE_SIZE := 6
var dish_page := 0
var selected_item: int = 0
var price_tier: int = 1          # 兼容旧存档：读档时灌进 menu_tiers
## 菜单定价：每道菜一个档位（0 亲民 / 1 标准 / 2 溢价），一夜之内有效
var menu_tiers: Array[int] = []
## 常客：顾客名 -> 来过几次；常客会记住自己固定点的那道菜
var regular_visits: Dictionary = {}
var regular_favorites: Dictionary = {}
const REGULAR_THRESHOLD := 2
## 顾客点单随机数（测试里可以固定种子）
var rng := RandomNumberGenerator.new()
var requested_stock_qty: int = 1
var panel_open: bool = false
var panel_mode: String = "sale"
var stock_return_mode := ""
var inventory_open := false
var inventory_selected := 0
var inventory_quantity := 1
var inventory_confirming := false
var inventory_feedback := ""
var panel_feedback: String = ""
var last_result: String = "窗口或吧台按 B 买辅料，进厨房按 C 做菜。"
var game_finished: bool = false
# Customers and the in-game clock remain paused during the stocking phase.
var service_started: bool = false
var close_confirmation_open := false
var guests_unserved_at_close := 0
var billiards_time := 0.0

# Queue order is front (closest to the stall) to back.

# 当前房间：farm / home / market / shop
var room: String = "farm"
# 小屋装修状态
var house_style: int = 0
var house_level: int = 1
# 睡觉过场：0 不睡，1 淡出，2 今日小结（等玩家翻页），3 淡入
var sleep_phase: int = 0
const NIGHT_CHECKOUT_FADE := 4
var sleep_fade: float = 0.0
var sleep_hold: float = 0.0
var sleep_from_bed: bool = false
var sleep_summary: Dictionary = {}
# 每天清零的统计
var harvested_today: Array = []
var planted_today: int = 0

# 当晚天气，以及每天只能触发一次的街面互动
var weather_index: int = 0
var cat_petted_today: bool = false
var cat_fed_today := false
var gift_given_today: bool = false

func item_data(index: int) -> Dictionary:
	return GameData.ITEMS[clampi(index, 0, GameData.ITEMS.size() - 1)]

func recipe_raw_cost(index: int) -> int:
	var cost := 0
	for raw: int in item_data(index).raw:
		cost += int(GameData.RAW_ITEMS[raw].cost)
	return cost

func next_serving_cost(index: int) -> float:
	var cost := float(recipe_raw_cost(index))
	if stock[index] > 0:
		if not cooked_produce_cost_stock[index].is_empty():
			cost += float(cooked_produce_cost_stock[index][0])
	elif cooking_item == index:
		cost += cooking_produce_cost
	else:
		var offsets := {}
		for crop: int in item_data(index).produce:
			var offset: int = offsets.get(crop, 0)
			if offset < produce_cost_stock[crop].size():
				cost += float(produce_cost_stock[crop][offset])
			offsets[crop] = offset + 1
	return cost

func format_money(amount: float) -> String:
	var cents := roundi(amount * 100.0)
	return "%.0f" % (cents / 100.0) if cents % 100 == 0 else "%.2f" % (cents / 100.0)

func crop_data(index: int) -> Dictionary:
	return GameData.FARM_CROPS[clampi(index, 0, GameData.FARM_CROPS.size() - 1)]

func menu_tier(item_index: int) -> int:
	if item_index < 0 or item_index >= menu_tiers.size():
		return 1
	return menu_tiers[item_index]

func set_menu_tier(item_index: int, tier: int) -> void:
	if item_index < 0 or item_index >= menu_tiers.size():
		return
	menu_tiers[item_index] = clampi(tier, 0, GameData.PRICE_MULTIPLIERS.size() - 1)
	price_tier = menu_tiers[item_index]

func menu_price(item_index: int) -> int:
	return price_for_item(item_index, menu_tier(item_index))

## 从「符合需求类别」的菜里随机挑一道；常客优先沿用他上次点的那道
func pick_favorite(customer_name: String, need: String) -> int:
	if is_regular(customer_name) and regular_favorites.has(customer_name):
		var favorite := int(regular_favorites[customer_name])
		if favorite >= 0 and favorite < GameData.ITEMS.size() and (stock[favorite] > 0 or GameConfig.is_unlocked(GameData.ITEMS[favorite], reputation)):
			return favorite
	var pool := GameData.dishes_for_need(need, reputation)
	if pool.is_empty():
		return 0
	var weighted: Array[int] = []
	for index in pool:
		for entry in range(roundi(daily_forecast.get_demand_multiplier(GameData.ITEMS[index].id))):
			weighted.append(index)
	return weighted[rng.randi_range(0, weighted.size() - 1)]

func remember_favorite(customer_name: String, item_index: int) -> void:
	regular_favorites[customer_name] = item_index

func compose_quote(style: String, dish: String) -> String:
	match style:
		"熟客":
			return "老样子，%s。" % dish
		"精打细算":
			return "来份%s，别太贵。" % dish
		"赶时间":
			return "%s就好，快点。" % dish
		"口味优先":
			return "今晚想吃%s。" % dish
		"随和旅人":
			return "听说%s不错，来一份。" % dish
		"饭量大":
			return "来%s，分量足一点。" % dish
		"慢条斯理":
			return "%s，慢慢来。" % dish
	return "来一份%s。" % dish

func is_regular(customer_name: String) -> bool:
	return int(regular_visits.get(customer_name, 0)) >= REGULAR_THRESHOLD

func register_visit(customer_name: String) -> void:
	regular_visits[customer_name] = int(regular_visits.get(customer_name, 0)) + 1

func price_multiplier(index: int) -> float:
	return GameData.PRICE_MULTIPLIERS[clampi(index, 0, GameData.PRICE_MULTIPLIERS.size() - 1)]

func price_label(index: int) -> String:
	return GameData.PRICE_LABELS[clampi(index, 0, GameData.PRICE_LABELS.size() - 1)]

func price_for_item(item_index: int, tier: int) -> int:
	return quote_for_quality(item_index, tier, 0)

func next_serving_quality(index: int) -> int:
	return 0 if quality_stock[index].is_empty() else int(quality_stock[index][0])

func serving_price(index: int, tier: int) -> int:
	return quote_for_quality(index, tier, next_serving_quality(index))

func quote_for_quality(index: int, tier: int, quality: int) -> int:
	var recipe: Dictionary = item_data(index)
	return GameConfig.calc_sell_price(recipe.id, quality, weather(), price_multiplier(tier), daily_forecast.get_price_multiplier(recipe.id))

func map_size() -> Vector2:
	if Neighborhood.has_room(room):
		return Neighborhood.INTERIOR_SIZE
	match room:
		"farm":
			return farm_map.map_pixel_size()
		"home":
			return GameData.HOME_ROOM_MAPS[clampi(house_level - 1, 0, GameData.HOME_ROOM_MAPS.size() - 1)]
		"market":
			return night_street.map_pixel_size()
		"shop":
			return GameData.SHOP_MAP
	return GameData.FARM_MAP

func is_daytime() -> bool:
	return room == "farm" or room == "home"

func home_door_pos() -> Vector2:
	return home_station_point("door")

func home_upgrade_pos() -> Vector2:
	return home_station_point("upgrade")

func house_bed_pos() -> Vector2:
	return Farmhouse.anchor(GameData.HOME_ROOM_MAPS[house_level - 1], "bed")

func house_bed_point() -> Vector2:
	return home_station_point("bed")

func home_station_point(id: String) -> Vector2:
	return Farmhouse.approach(GameData.HOME_ROOM_MAPS[house_level - 1], id)

func has_bed() -> bool:
	return house_level >= 1

func is_sleeping() -> bool:
	return sleep_phase != 0

func close_sleep_summary() -> void:
	if sleep_phase == 2:
		sleep_phase = 3

func sleep_to_next_day() -> void:
	if sleep_phase != 0 or not is_daytime() or not has_bed():
		return
	begin_sleep(true)

func begin_sleep(from_bed: bool = false) -> void:
	if sleep_phase != 0 or not is_daytime():
		return
	if service_started:
		show_toast("夜市还在营业，收摊后再休息。", true)
		return
	if cooking_item >= 0:
		show_toast("灶上还有菜，起锅后再歇息。", true)
		return
	toast_manager.dismiss()
	inventory_open = false
	if from_bed and not has_bed():
		return
	sleep_from_bed = from_bed
	panel_open = false
	settlement_open = false
	sleep_phase = 1
	sleep_fade = 0.0
	sleep_hold = 0.35
	play_sfx("sleep")

func _build_day_summary() -> Dictionary:
	var harvest: Array = harvested_today.duplicate()
	return {
		"day": farm_day,
		"harvest": harvest,
		"planted": planted_today,
		"served": served,
		"revenue": revenue_total,
		"cost": cost_of_goods_sold,
		"profit": revenue_total - cost_of_goods_sold,
		"cooked": cooked_today,
		"perfect": perfect_cooks_today,
		"cash": cash,
		"reputation": reputation,
	}

func _reset_daily_counters() -> void:
	harvested_today.resize(GameData.FARM_CROPS.size())
	harvested_today.fill(0)
	planted_today = 0
	daily_stats.begin_day(reputation)
	cooked_today = 0
	good_cooks_today = 0
	discount_sales_count = 0
	premium_sales_count = 0
	refused_offers_count = 0

func _update_sleep(delta: float) -> void:
	match sleep_phase:
		0:
			return
		1:
			sleep_fade = minf(1.0, sleep_fade + delta * 2.6)
			if sleep_fade >= 1.0:
				_apply_sleep()
				sleep_phase = 2
		2:
			# 停在这一页，等玩家按 Enter 翻页
			return
		3:
			sleep_fade = maxf(0.0, sleep_fade - delta * 2.0)
			if sleep_fade <= 0.0:
				sleep_phase = 0
		NIGHT_CHECKOUT_FADE:
			sleep_fade = minf(1.0, sleep_fade + delta * 2.4)
			if sleep_fade >= 1.0:
				_start_next_day()
				sleep_phase = 3

func _apply_sleep() -> void:
	# 先把昨天的数据记下来，再清算、加天数
	sleep_summary = _build_day_summary()
	_reset_daily_counters()
	farm_day += 1
	farm.advance_day(forecast_weather())
	farm.water_from_sprinkler()
	day_time_minutes = 8 * 60
	day_minute_fraction = 0.0
	if sleep_from_bed:
		room = "home"
		player.position = house_bed_point()
	else:
		room = "farm"
		player.position = GameData.HOME_SPAWN
	home_mode = true
	_apply_wall_mode()
	farm_feedback = "第 %d 天早上。屋里睡一觉，天就亮了。" % farm_day
	last_result = farm_feedback

func house_style_data() -> Dictionary:
	return GameData.HOUSE_STYLES[clampi(house_style, 0, GameData.HOUSE_STYLES.size() - 1)]

func weather() -> Dictionary:
	return GameData.WEATHERS[clampi(weather_index, 0, GameData.WEATHERS.size() - 1)]

func forecast_weather() -> Dictionary:
	if int(daily_forecast.current.get("night", 0)) == night:
		for entry: Dictionary in GameData.WEATHERS:
			if entry.id == daily_forecast.current.weather:
				return entry
	return GameData.WEATHERS[posmod(night - 1, GameData.WEATHERS.size())]

func _activate_forecast() -> void:
	var fallback: Dictionary = GameData.WEATHERS[posmod(night - 1, GameData.WEATHERS.size())]
	daily_forecast.enter_night(night, fallback.id)
	weather_index = GameData.WEATHERS.find(forecast_weather())

func weather_name() -> String:
	return String(weather().get("name", "晴"))

func weather_desc() -> String:
	return String(weather().get("desc", ""))

func total_customers() -> int:
	# 天气差的时候到场的人会少一些，但每个人的预算更高。
	return maxi(1, GameData.CUSTOMERS.size() + int(weather().get("customer_delta", 0)))

func completed_customers() -> int:
	return served + lost_customers

func queue_count() -> int:
	return orders.active_customers.size() - orders.eating_count()

func total_stock() -> int:
	# Reserve the finished serving's slot while it is still on the stove.
	var total := cooking_batch_size if cooking_item >= 0 else 0
	for amount in stock:
		total += amount
	for amount in raw_stock:
		total += amount
	for amount in produce_stock:
		total += amount
	return total

func inventory_counts() -> Dictionary:
	var inventory := {}
	for i in range(GameData.FARM_CROPS.size()):
		inventory[GameData.FARM_CROPS[i].id] = produce_stock[i]
	for i in range(GameData.RAW_ITEMS.size()):
		inventory[GameData.RAW_ITEMS[i].id] = raw_stock[i]
	for i in range(GameData.ITEMS.size()):
		inventory[GameData.ITEMS[i].id] = stock[i]
	return inventory

func inventory_size() -> int:
	return GameData.FARM_CROPS.size() + GameData.RAW_ITEMS.size() + GameData.ITEMS.size()

func inventory_entry(index: int) -> Dictionary:
	if index < GameData.FARM_CROPS.size():
		return {"name": GameData.FARM_CROPS[index].name, "stock": produce_stock,
			"index": index, "queues": [produce_cost_stock[index]]}
	index -= GameData.FARM_CROPS.size()
	if index < GameData.RAW_ITEMS.size():
		return {"name": GameData.RAW_ITEMS[index].name, "stock": raw_stock,
			"index": index, "queues": []}
	index -= GameData.RAW_ITEMS.size()
	return {"name": GameData.ITEMS[index].name, "stock": stock,
		"index": index, "queues": [quality_stock[index], cooked_produce_cost_stock[index]]}

func _handle_inventory_key(keycode: int) -> void:
	if keycode == KEY_I or (keycode == KEY_ESCAPE and not inventory_confirming):
		inventory_open = false
		return
	var entry := inventory_entry(inventory_selected)
	var count: int = entry.stock[entry.index]
	if inventory_confirming:
		match keycode:
			KEY_ESCAPE:
				inventory_confirming = false
			KEY_ENTER, KEY_KP_ENTER:
				var amount := mini(count, inventory_quantity)
				entry.stock[entry.index] -= amount
				for queue: Array in entry.queues:
					for i in range(mini(amount, queue.size())):
						queue.pop_front()
				inventory_feedback = "已丢弃 %s ×%d，可用仓位 %d 格。" % [entry.name, amount, stock_space_left()]
				if panel_open and panel_mode == "stock":
					panel_feedback = inventory_feedback
				inventory_quantity = mini(inventory_quantity, maxi(1, count - amount))
				inventory_confirming = false
		return
	match keycode:
		KEY_UP, KEY_DOWN:
			var step := -1 if keycode == KEY_UP else 1
			inventory_selected = posmod(inventory_selected + step, inventory_size())
			inventory_quantity = 1
			inventory_feedback = ""
		KEY_LEFT:
			inventory_quantity = maxi(1, inventory_quantity - 1)
		KEY_RIGHT:
			inventory_quantity = clampi(inventory_quantity + 1, 1, maxi(1, count))
		KEY_ENTER, KEY_KP_ENTER:
			if count > 0:
				inventory_confirming = true

func is_player_input_blocked() -> bool:
	return panel_open or inventory_open or settlement_open or close_confirmation_open or sleep_phase != 0 or hotkey_help.expanded

func world_prompts_allowed() -> bool:
	return not is_player_input_blocked() and not farm_tools.placing_sprinkler and not pause_menu.visible and not get_tree().paused

func _audio() -> Node:
	return get_node_or_null("/root/AudioManager")

func play_sfx(sound: String, pitch_override: float = -1.0, volume_offset_db: float = 0.0, min_gap_ms: int = 24) -> void:
	var audio := _audio()
	if audio != null:
		audio.play(sound, pitch_override, volume_offset_db, min_gap_ms)

func play_combo_coin(combo: int) -> void:
	var audio := _audio()
	if audio != null:
		audio.play_combo_coin(combo)

func sync_ambience() -> void:
	var audio := _audio()
	if audio != null:
		var weather_id := String(weather().get("id", "clear"))
		audio.set_ambience(audio.ambience_for_room(room, weather_id))

func show_toast(message: String, warning: bool = false) -> void:
	if sleep_phase == 0 and not close_confirmation_open and not pause_menu.visible and not hotkey_help.expanded:
		toast_manager.show_message(message, warning)

func _set_hotkey_help(expanded: bool) -> void:
	hotkey_help.set_expanded(expanded)
	if expanded:
		cooking.heat.cancel_hold()
		toast_manager.dismiss()

func total_ready_stock() -> int:
	var total := 0
	for amount in stock:
		total += amount
	return total

func item_total_stock(index: int) -> int:
	var new_servings := max_total_stock()
	for row: Dictionary in cooking.ingredient_rows(index):
		new_servings = mini(new_servings, floori(float(row.available) / int(row.amount)))
	return stock[index] + new_servings

func item_recipe(item_index: int) -> Dictionary:
	return GameData.ITEMS[clampi(item_index, 0, GameData.ITEMS.size() - 1)]

## 按数据表把库存数组建成正确的长度（读档、进游戏各调一次）
func _init_stock_arrays() -> void:
	var item_count: int = GameData.ITEMS.size()
	var crop_count: int = GameData.FARM_CROPS.size()
	var raw_count: int = GameData.RAW_ITEMS.size()
	stock = []
	stock.resize(item_count)
	quality_stock = []
	quality_stock.resize(item_count)
	cooked_produce_cost_stock = []
	cooked_produce_cost_stock.resize(item_count)
	for i in range(item_count):
		quality_stock[i] = []
		cooked_produce_cost_stock[i] = []
	raw_stock = []
	raw_stock.resize(raw_count)
	produce_stock = []
	produce_stock.resize(crop_count)
	produce_cost_stock = []
	produce_cost_stock.resize(crop_count)
	for i in range(crop_count):
		produce_cost_stock[i] = []
	seed_stock = []
	seed_stock.resize(crop_count)
	seed_cost_queue.resize(crop_count)
	for i in range(crop_count):
		seed_stock[i] = 2 if GameConfig.is_unlocked(GameData.FARM_CROPS[i], 0) else 0
		seed_cost_queue[i] = [0.0, 0.0] if seed_stock[i] > 0 else []
	harvested_today.resize(crop_count)
	harvested_today.fill(0)

func stock_space_left() -> int:
	return maxi(0, max_total_stock() - total_stock())

func max_total_stock() -> int:
	return game_state.get_storage_limit()

func max_item_stock() -> int:
	return game_state.get_seasoning_buy_limit()

func _ready() -> void:
	Retro.apply_to_root($UILayer, chinese_ui_font)
	Retro.apply_to_root($ProximityPrompts, chinese_ui_font)
	Retro.apply_to_root($JuiceEffects, chinese_ui_font)
	seed_panel.bind_game(self)
	game_state.reset()
	upgrade_shop.bind_game(self)
	daily_stats.begin_day(reputation)
	daily_forecast.new_campaign()
	_activate_forecast()
	night_summary.advance_requested.connect(request_night_sleep)
	farm_forecast_badge.bind_game(self)
	_init_stock_arrays()
	orders.bind_game(self)
	player.bind_game(self)
	player.movement_step.connect(_on_player_movement_step)
	menu_tiers = []
	menu_tiers.resize(GameData.ITEMS.size())
	for i in range(menu_tiers.size()):
		menu_tiers[i] = 1
	rng.randomize()
	seats.configure(dining_zone, indoor_pathfinder)
	neighborhood_view.game = self
	_build_walls()
	var shop_footprints: Array[Rect2] = []
	for body: StaticBody2D in room_walls["shop"]:
		shop_footprints.append(WorldLayout.rectangle_footprint(body.get_child(0)))
	var feet: Rect2 = WorldLayout.rectangle_footprint(player.get_node("CollisionShape2D"))
	feet.position -= player.global_position
	indoor_pathfinder.rebuild(GameData.SHOP_MAP, feet.grow(0.5), shop_footprints)
	# 开局在白天的小屋；前三块地直接是成熟作物，保证第一晚有原料可用。
	_setup_farm()
	home_mode = true
	player.position = GameData.HOME_SPAWN
	_apply_wall_mode()
	_connect_farm_toolbar()
	cooking_action_panel.bind_game(self)
	# 从标题界面点了「继续 / 读取」进来时，这里把那一档套上去
	var manager := _save_manager()
	if manager != null and manager.pending_load_slot >= 0:
		var slot: int = manager.pending_load_slot
		manager.pending_load_slot = -1
		if manager.load_from_slot(slot):
			last_result = "已读取槽位 %d 的存档。" % slot
			show_toast(last_result)
	sync_ambience()
	# 开局不刷顾客，备菜完成开张后才会陆续进场。

func _process(delta: float) -> void:
	hotkey_help.visible = sleep_phase == 0 and not close_confirmation_open and not pause_menu.visible
	if close_confirmation_open or hotkey_help.expanded:
		return
	billiards_time = maxf(0.0, billiards_time - delta)
	if cooking_item >= 0:
		cooking_visual_clock += delta
		cooking_flash_timer = maxf(0.0, cooking_flash_timer - delta)
		# The world-space pot has pixel steam, heat and ingredient effects.
	# Cooking continues in real time. Closing the panel does not cancel the dish.
	if sleep_phase != 0:
		_update_sleep(delta)
		return
	if not settlement_open and cooking_item >= 0:
		_update_cooking(delta)
	if is_daytime() and not service_started:
		_update_day_clock(delta)

func _can_use_farm_tools() -> bool:
	return room == "farm" and not is_player_input_blocked() and not pause_menu.visible and not get_tree().paused

func _connect_farm_toolbar() -> void:
	farm.restore_seed_slots(null)
	hotbar_controller.bind_bar(farm_hotbar)
	farm_hotbar.seed_bag_requested.connect(_open_seed_bag)
	farm_tools.selection_changed.connect(farm_hotbar.set_selection)
	farm_tools.water_changed.connect(farm_hotbar.set_water)
	# FarmSystem 是 Main 土地与背包的适配器。工具栏不持有 farm_tiles 或 seed_stock。
	farm_tools.tool_requested.connect(farm.apply_tool)
	farm.tool_applied.connect(farm_tools.on_tool_applied)
	farm.seed_slots_changed.connect(farm_hotbar.set_seed_slots)
	farm_tools.configure(player, _can_use_farm_tools, farm.tile_at, farm.tile_rect,
		farm.tool_issue, farm_map.near_farm_water)
	farm_tools.configure_sprinklers(farm.sprinkler_issue, game_state.sprinklers_available)
	farm_tools.sprinkler_requested.connect(farm.place_sprinkler)
	farm_tools.sprinkler_mode_changed.connect(farm_hotbar.set_sprinkler_mode)
	farm.publish_seed_counts()

func seed_panel_visible() -> bool:
	return is_daytime() and panel_open and panel_mode in ["seeds", "seed_bag"] and not inventory_open and sleep_phase == 0

func _open_seed_orders() -> void:
	panel_open = true
	panel_mode = "seeds"
	requested_seed_qty = 1
	farm_tools.refresh_enabled()
	play_sfx("ui_open")

func seed_selection() -> int:
	return selected_bag_crop if panel_mode == "seed_bag" else selected_crop

func seed_page() -> int:
	return floori(float(seed_selection()) / SEED_PAGE_SIZE)

func seed_page_count() -> int:
	return ceili(float(GameData.FARM_CROPS.size()) / SEED_PAGE_SIZE)

func _select_seed(index: int) -> void:
	if panel_mode == "seed_bag":
		selected_bag_crop = index
	else:
		selected_crop = index

func step_seed_page(step: int) -> void:
	if seed_panel_visible():
		_select_seed(posmod(seed_page() + step, seed_page_count()) * SEED_PAGE_SIZE)
		play_sfx("ui_switch")

func select_seed_page_row(row: int) -> void:
	var index := seed_page() * SEED_PAGE_SIZE + row
	if seed_panel_visible() and row >= 0 and row < SEED_PAGE_SIZE and index < GameData.FARM_CROPS.size():
		_select_seed(index)
		play_sfx("ui_click")

func _open_seed_bag() -> void:
	if not _can_use_farm_tools():
		return
	farm_tools.cancel_sprinkler_placement()
	var id: String = farm.seed_id_for_slot(farm_tools.selected_slot)
	var index := GameData.crop_index(id)
	if index >= 0:
		selected_bag_crop = index
	panel_open = true
	panel_mode = "seed_bag"
	farm_tools.refresh_enabled()
	play_sfx("ui_open")

func buy_selected_seed() -> void:
	if seed_panel_visible() and panel_mode == "seeds":
		_buy_seeds()

func bind_selected_seed(slot: int) -> void:
	if not seed_panel_visible() or panel_mode != "seed_bag":
		return
	var crop: Dictionary = GameData.FARM_CROPS[selected_bag_crop]
	if farm.bind_seed_slot(slot, String(crop.id)):
		show_toast("%s已装到 %d 号格" % [crop.seed_name, slot + 1])
		play_sfx("ui_click")

func _handle_seed_panel_key(key: InputEventKey) -> void:
	var code := key.keycode
	var bag := panel_mode == "seed_bag"
	if code == KEY_ESCAPE or code == (KEY_Q if bag else KEY_B):
		panel_open = false
		farm_tools.refresh_enabled()
		return
	if code == KEY_UP or code == KEY_DOWN:
		var step := -1 if code == KEY_UP else 1
		_select_seed(posmod(seed_selection() + step, GameData.FARM_CROPS.size()))
		return
	if code in [KEY_TAB, KEY_PAGEUP, KEY_PAGEDOWN]:
		step_seed_page(-1 if code == KEY_PAGEUP or (code == KEY_TAB and key.shift_pressed) else 1)
		return
	var number := 0
	if code >= KEY_1 and code <= KEY_9:
		number = code - KEY_1 + 1
	elif code >= KEY_KP_1 and code <= KEY_KP_9:
		number = code - KEY_KP_1 + 1
	if bag:
		if number >= 4:
			bind_selected_seed(number - 1)
		return
	match code:
		KEY_LEFT: requested_seed_qty = maxi(1, requested_seed_qty - 1)
		KEY_RIGHT: requested_seed_qty = mini(5, requested_seed_qty + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: buy_selected_seed()
		_:
			if number >= 1 and number <= SEED_PAGE_SIZE:
				select_seed_page_row(number - 1)

func game_time_text() -> String:
	var safe_minutes := posmod(day_time_minutes if home_mode and not service_started else game_time_minutes, 24 * 60)
	return "%02d:%02d" % [floori(float(safe_minutes) / 60.0), safe_minutes % 60]

func enter_room(target: String) -> void:
	var previous := room
	if target == room and target != "home":
		return
	farm_tools.cancel_sprinkler_placement()
	room = target
	home_mode = is_daytime()
	inventory_open = false
	panel_open = false
	panel_mode = "sale"
	stock_return_mode = ""
	settlement_open = false
	var spawn := Vector2.ZERO
	match target:
		"farm":
			spawn = GameData.FARM_DOOR + Vector2(0, 18)
			if previous == "market":
				spawn = GameData.Outdoor.FARM_GATE - Vector2(30, 0)
		"home":
			spawn = home_door_pos() + Vector2(0, -30)
		"market":
			spawn = GameData.MARKET_SPAWN
		"shop":
			spawn = GameData.SHOP_SPAWN
	if Neighborhood.has_room(target):
		spawn = Neighborhood.INTERIOR_SPAWN
	if target == "market":
		if Neighborhood.has_room(previous):
			spawn = Neighborhood.shop_data(previous).door + Vector2(0, 6)
			spawn.y = minf(spawn.y, night_street.map_pixel_size().y - 2.0)
		elif previous == "shop":
			spawn = night_street.shop_door_position() + Vector2(0, 12)
	player.position = spawn
	_apply_wall_mode()
	seats.refresh()
	hotbar_controller.refresh()
	if previous != target:
		juice.clear()
		play_sfx("door")
	sync_ambience()


func _on_player_movement_step(direction: Vector2) -> void:
	if room == "farm" and direction.x > 0.0 and farm_map.at_east_road_end(player.global_position):
		if world_prompts_allowed() and not game_finished:
			_begin_night_market()

func _begin_night_market() -> void:
	enter_room("market")
	if service_started or (cooking_item >= 0 and cooking_room == "shop"):
		return
	_activate_forecast()
	orders.reset()
	seats.reset_views()
	panel_open = false
	panel_mode = "stock"
	player.position = GameData.MARKET_SPAWN
	game_time_minutes = 20 * 60
	game_minute_fraction = 0.0
	service_started = false
	game_finished = false
	settlement_open = false
	farm_feedback = ""
	_apply_wall_mode()
	sync_ambience()

func return_through_market_gate() -> void:
	if room == "market" and not game_finished:
		enter_room("farm")

func inspect_forecast() -> void:
	var forecast: Dictionary = daily_forecast.describe(daily_forecast.current, reputation)
	if String(forecast.title).is_empty():
		show_toast("今晚 %s · 街坊照常营业" % forecast.weather)
	elif String(forecast.change).is_empty():
		show_toast("%s · %s" % [forecast.weather, forecast.title])
	else:
		show_toast("%s · %s · %s" % [forecast.weather, forecast.title, forecast.change])

func open_shared_inventory() -> void:
	inventory_open = true
	inventory_selected = 0
	inventory_quantity = 1
	inventory_confirming = false
	inventory_feedback = ""
	play_sfx("ui_open")

func _return_to_home_for_farming() -> void:
	if service_started or cooking_item >= 0:
		return
	enter_room("farm")
	day_time_minutes = 8 * 60
	day_minute_fraction = 0.0
	farm_feedback = "回到农场。1–9 选工具，E 对面前的格子使用。"
	last_result = farm_feedback

func _build_walls() -> void:
	room_walls.clear()
	for name in ["farm", "market", "shop"]:
		room_walls[name] = []
	for i in range(GameData.HOME_ROOM_MAPS.size()):
		room_walls["home_%d" % i] = []
	_add_edge_walls(GameData.SHOP_MAP, room_walls["shop"])
	for i in range(GameData.HOME_ROOM_MAPS.size()):
		_add_edge_walls(GameData.HOME_ROOM_MAPS[i], room_walls["home_%d" % i])
	for data: Dictionary in Neighborhood.HOUSES:
		room_walls[data.id] = []
		_add_edge_walls(Neighborhood.INTERIOR_SIZE, room_walls[data.id])
		for rect: Rect2 in Neighborhood.furniture_rects(String(data.id)):
			_add_wall(rect, room_walls[data.id])
	for footprint in Neighborhood.market_footprints():
		_add_wall(footprint, room_walls["market"])
	# 房间里的实体
	for rect: Rect2 in farm_map.collision_footprints():
		_add_wall(rect, room_walls["farm"])
	for rect: Rect2 in night_street.collision_footprints():
		_add_wall(rect, room_walls["market"])
	for i in range(GameData.HOME_ROOM_MAPS.size()):
		for rect: Rect2 in WorldLayout.home(GameData.HOME_ROOM_MAPS[i], i + 1):
			_add_wall(rect, room_walls["home_%d" % i])
	for rect: Rect2 in WorldLayout.shop(): _add_wall(rect, room_walls["shop"])
	room_walls["shop"].append_array(seats.table_bodies())


func _walls_for_room() -> Array:
	return room_walls.get(_room_wall_key(), [])

func _room_wall_key() -> String:
	return "home_%d" % clampi(house_level - 1, 0, GameData.HOME_ROOM_MAPS.size() - 1) if room == "home" else room

func _add_edge_walls(size: Vector2, bucket: Array) -> void:
	_add_wall(Rect2(-20, -20, size.x + 40, 20), bucket)
	_add_wall(Rect2(-20, size.y, size.x + 40, 20), bucket)
	_add_wall(Rect2(-20, 0, 20, size.y), bucket)
	_add_wall(Rect2(size.x, 0, 20, size.y), bucket)

func _add_wall(rect: Rect2, bucket: Array) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	$WorldCollisions.add_child(body)
	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	shape_node.shape = shape
	body.add_child(shape_node)
	bucket.append(body)

func _apply_wall_mode() -> void:
	dining_zone.visible = room == "shop"
	var active := _walls_for_room()
	for key in room_walls:
		var bucket: Array = room_walls[key]
		for body: StaticBody2D in bucket:
			body.collision_layer = 1 if bucket == active else 0
	farm.set_sprinklers_active(room == "farm")
	farm_map.set_map_active(room == "farm")
	night_street.set_map_active(room == "market")
	_ensure_player_clear()
	player.reset_physics_interpolation()
	camera.offset = Vector2.ZERO
	match room:
		"farm": farm_map.bind_camera(camera)
		"market": night_street.bind_camera(camera)
		_:
			camera.tile_pixel_size = GameData.Outdoor.TILE
			camera.set_map_bounds(Rect2i(Vector2i.ZERO, Vector2i(map_size())))

func _position_is_clear(point: Vector2) -> bool:
	var collision: CollisionShape2D = player.get_node("CollisionShape2D")
	var shape: RectangleShape2D = collision.shape
	var feet := Rect2(point + collision.position - shape.size * 0.5, shape.size).grow(0.5)
	if not Rect2(Vector2.ZERO, map_size()).encloses(feet): return false
	if room == "farm" and farm.sprinkler_blocks(feet):
		return false
	for body: StaticBody2D in _walls_for_room():
		if feet.intersects(WorldLayout.rectangle_footprint(body.get_child(0))): return false
	return true

func _ensure_player_clear() -> void:
	# Old saves and house upgrades may place the feet inside a new footprint.
	if _position_is_clear(player.position): return
	var safe_area := Farmhouse.walk_bounds(map_size()).grow(-8.0) if room == "home" else Rect2(Vector2.ZERO, map_size()).grow(-8.0)
	var origin := player.position.clamp(safe_area.position, safe_area.end)
	for radius in range(0,161,8):
		for offset in [Vector2(0,radius),Vector2(-radius,0),Vector2(radius,0),Vector2(0,-radius),Vector2(-radius,radius),Vector2(radius,radius)]:
			var candidate: Vector2 = origin + offset
			if _position_is_clear(candidate):
				player.position = candidate
				return
	if room == "home":
		player.position = home_door_pos() + Vector2(0, -30)

func use_home_station(id: String) -> bool:
	if room != "home" or is_player_input_blocked() or not HOME_STATIONS.has(id):
		return false
	if player.global_position.distance_to(home_station_point(id)) > HOME_REACH:
		return false
	match id:
		"door": enter_room("farm")
		"bed": sleep_to_next_day()
		"storage": open_shared_inventory()
		"water":
			farm_tools.refill()
			show_toast("水壶已补满 · %d/%d" % [farm_tools.water, farm_tools.WATER_CAPACITY])
		"seeds": _open_seed_orders()
		"forecast": inspect_forecast()
		"upgrade": _open_home_upgrade()
		"hearth", "prep": _open_kitchen_panel()
		"tea":
			show_toast("今日农事 · 可收 %d 块田 · 已备菜 %d 份" % [farm.mature_count(), total_ready_stock()])
	return true

func _handle_room_interact() -> bool:
	if not panel_open and not settlement_open and neighborhood_view.interact():
		return true
	match room:
		"farm":
			if player.global_position.distance_to(farm_map.get_node("Triggers/EastGate").global_position) <= 21:
				_begin_night_market()
				return true
			if player.global_position.distance_to(GameData.FARM_DOOR) <= GameData.FARM_DOOR_RADIUS:
				enter_room("home")
				return true
		"home":
			var nearest := ""
			var closest := HOME_REACH + 0.001
			for id: String in HOME_STATIONS:
				var distance := player.global_position.distance_to(home_station_point(id))
				if distance < closest:
					nearest = id
					closest = distance
			return use_home_station(nearest)
		"market":
			if player.global_position.distance_to(night_street.get_node("Triggers/WestGate").global_position) <= 21:
				return_through_market_gate()
				return true
			if Neighborhood.at_door(player.global_position, night_street.shop_door_position(), GameData.MARKET_SHOP_FRONT, GameData.MARKET_DOOR_RADIUS):
				enter_room("shop")
				return true
		"shop":
			if player.global_position.distance_to(GameData.SHOP_DOOR) <= GameData.SHOP_DOOR_RADIUS:
				enter_room("market")
				return true
			if not panel_open and _near_billiards():
				_play_billiards()
				return true
			var table: int = seats.target_seat()
			if table >= 0 and serve.serve_table(table):
				return true
	return false

func _open_home_upgrade() -> void:
	panel_open = true
	panel_mode = "upgrade"
	play_sfx("ui_open")

func _play_billiards() -> void:
	billiards_time = 1.8
	play_sfx("billiards")
	juice.spawn_billiards(GameData.SHOP_BILLIARDS.get_center())

func dish_page_count() -> int:
	return ceili(float(GameData.ITEMS.size()) / DISH_PAGE_SIZE)

func dish_page_start() -> int:
	return dish_page * DISH_PAGE_SIZE

func dish_page_end() -> int:
	return mini(dish_page_start() + DISH_PAGE_SIZE, GameData.ITEMS.size())

func _show_selected_dish_page() -> void:
	dish_page = floori(float(selected_item) / DISH_PAGE_SIZE)

func _dish_hotkey(keycode: int) -> int:
	var slot := keycode - KEY_1
	var index := dish_page_start() + slot
	if slot < 0 or slot >= DISH_PAGE_SIZE or index >= GameData.ITEMS.size():
		return -1
	return index

func _handle_upgrade_keys(key: InputEventKey) -> void:
	if key.keycode == KEY_ESCAPE or key.keycode == KEY_B:
		panel_open = false
		farm_feedback = "离开装修台。"
		return
	if key.keycode == KEY_1 or key.keycode == KEY_2 or key.keycode == KEY_3:
		_buy_house_style(key.keycode - KEY_1)
	elif key.keycode == KEY_4:
		_buy_house_expansion()

func _buy_house_style(index: int) -> void:
	var style: Dictionary = GameData.HOUSE_STYLES[index]
	if index == house_style:
		farm_feedback = "已经是%s了。" % String(style.name)
		show_toast(farm_feedback)
		play_sfx("error")
		return
	if cash < int(style.cost):
		farm_feedback = "现金不够：%s 需要 ¥%d。" % [String(style.name), int(style.cost)]
		show_toast(farm_feedback, true)
		play_sfx("error")
		return
	cash -= int(style.cost)
	house_style = index
	farm_feedback = "小屋重新装修成%s，花了 ¥%d。" % [String(style.name), int(style.cost)]
	last_result = farm_feedback
	show_toast(farm_feedback)
	play_sfx("buy")
	juice.spawn_sparkles(player.global_position + Vector2(0, -14))

func _buy_house_expansion() -> void:
	if house_level >= GameData.HOME_ROOM_MAPS.size():
		farm_feedback = "小屋已经是最大规模了。"
		show_toast(farm_feedback)
		play_sfx("error")
		return
	var cost: int = int(GameData.HOUSE_EXPAND_COSTS[house_level - 1])
	if cash < cost:
		farm_feedback = "扩建需要 ¥%d，现金不够。" % cost
		show_toast(farm_feedback, true)
		play_sfx("error")
		return
	cash -= cost
	house_level += 1
	player.position = home_door_pos() + Vector2(0, -30)
	_apply_wall_mode()
	farm_feedback = "小屋扩建到 Lv%d，花了 ¥%d。" % [house_level, cost]
	last_result = farm_feedback
	show_toast(farm_feedback)
	play_sfx("buy")
	juice.spawn_sparkles(player.global_position + Vector2(0, -14), Retro.GOLD_TEXT, 10)

func _near_stall() -> bool:
	return room == "market" and player.global_position.distance_to(GameData.STALL_INTERACT) <= GameData.INTERACT_RADIUS

func _near_bar() -> bool:
	return room == "shop" and bar_approach().has_point(player.global_position)

func bar_approach() -> Rect2:
	var bar := GameData.SHOP_BAR
	return Rect2(bar.position.x, bar.end.y, bar.size.x, 39)

func _near_billiards() -> bool:
	return room == "shop" and player.global_position.distance_to(GameData.SHOP_BILLIARDS_INTERACT) <= 32.0

func _near_prep_station() -> bool:
	if room == "home":
		var at := player.global_position
		return at.distance_to(home_station_point("hearth")) <= HOME_REACH or at.distance_to(home_station_point("prep")) <= HOME_REACH
	if room != "shop":
		return false
	var point := player.global_position
	return point.distance_to(GameData.SHOP_PREP_INTERACT) <= 38.0 or point.distance_to(GameData.SHOP_STOVE_INTERACT) <= 38.0

func _open_kitchen_panel() -> void:
	if cooking_item >= 0 and room != cooking_room:
		show_toast("另一处灶上还有菜，起锅后再开火。", true)
		return
	if not _near_prep_station():
		var hint := "进店后走到左上方厨房，在备菜台或灶台按 C。"
		panel_feedback = hint
		last_result = hint
		show_toast("到店内备菜台或灶台旁，再按 C。", true)
		play_sfx("error")
		return
	panel_open = true
	panel_mode = "prep"
	_show_selected_dish_page()
	panel_feedback = "Tab 翻页 · 1–6 / 点击选菜 · Enter 开灶 · Esc 返回"
	if room == "shop":
		panel_feedback += " · B 采购"
	play_sfx("ui_open")

func kitchen_panel_visible() -> bool:
	return room in ["home", "shop"] and panel_open and panel_mode == "prep" and not inventory_open and not game_finished and not close_confirmation_open

func upgrade_shop_visible() -> bool:
	return room == "market" and panel_open and panel_mode == "upgrade_shop" and not inventory_open and not settlement_open and not close_confirmation_open

func open_upgrade_shop() -> bool:
	if room != "market" or is_player_input_blocked():
		return false
	var shop: Dictionary = Neighborhood.shop_data("general_store")
	if not Neighborhood.at_door(player.global_position, shop.door, shop.front, 20.0):
		return false
	panel_open = true
	panel_mode = "upgrade_shop"
	upgrade_shop.open_sheet()
	play_sfx("ui_open")
	return true

func buy_upgrade(id: String) -> bool:
	if not upgrade_shop_visible() or hotkey_help.expanded:
		return false
	var row: Dictionary = game_state.offer(id)
	if row.is_empty():
		return false
	var price: int = row.price
	if price <= 0 or cash < price:
		show_toast("现金不足。" if price > 0 else "这项商品已购满。", true)
		play_sfx("error")
		return false
	if not game_state.grant_upgrade(id):
		return false
	cash -= price
	daily_stats.record_upgrade(price)
	var tip := " · 农场按 P 放置" if id == "sprinkler" else ""
	show_toast("购入 %s · −¥%d%s" % [row.name, price, tip])
	play_sfx("buy")
	juice.spawn_sparkles(player.global_position + Vector2(0, -14), Retro.GOLD_TEXT, 9)
	return true

func select_kitchen_dish(index: int) -> void:
	if kitchen_panel_visible() and cooking_item < 0:
		if selected_item != index:
			play_sfx("ui_switch")
		selected_item = index


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if farm_tools.handle_mouse(event) or hotbar_controller.handle_mouse(event):
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed:
		if key.keycode == KEY_SPACE and cooking.release_timing():
			get_viewport().set_input_as_handled()
		return
	if key.echo:
		return

	if key.keycode == KEY_H and sleep_phase == 0 and not close_confirmation_open:
		_set_hotkey_help(not hotkey_help.expanded)
		get_viewport().set_input_as_handled()
		return
	if hotkey_help.expanded:
		if key.keycode == KEY_ESCAPE:
			_set_hotkey_help(false)
		get_viewport().set_input_as_handled()
		return

	if close_confirmation_open:
		match key.keycode:
			KEY_ESCAPE: cancel_shop_closing()
			KEY_ENTER, KEY_KP_ENTER: confirm_shop_closing()
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_G and can_close_shop():
		request_shop_closing()
		get_viewport().set_input_as_handled()
		return

	# 今日小结：按 Enter 翻到新的一天
	if sleep_phase == 2:
		if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE or key.keycode == KEY_E:
			close_sleep_summary()
		get_viewport().set_input_as_handled()
		return
	if sleep_phase != 0:
		get_viewport().set_input_as_handled()
		return

	# 全局快捷键：F5 存档 / F9 读档（任何界面都生效）
	if key.keycode == KEY_F5:
		_save_now()
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_F9:
		_load_now()
		get_viewport().set_input_as_handled()
		return

	if key.keycode == KEY_ESCAPE and farm_tools.placing_sprinkler and _can_use_farm_tools():
		farm_tools.cancel_sprinkler_placement()
		get_viewport().set_input_as_handled()
		return

	# 没有面板打开时，Esc 叫出暂停菜单
	if key.keycode == KEY_ESCAPE and not panel_open and not inventory_open and not settlement_open:
		_open_pause()
		get_viewport().set_input_as_handled()
		return

	if settlement_open:
		if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER or key.keycode == KEY_SPACE:
			request_night_sleep()
		get_viewport().set_input_as_handled()
		return

	if inventory_open or key.keycode == KEY_I:
		if inventory_open:
			_handle_inventory_key(key.keycode)
		else:
			open_shared_inventory()
		get_viewport().set_input_as_handled()
		return

	# 装修面板
	if panel_open and panel_mode == "upgrade":
		_handle_upgrade_keys(key)
		get_viewport().set_input_as_handled()
		return

	# 门 / 餐桌：E 优先于其他交互
	if key.keycode == KEY_E and not panel_open and not farm_tools.placing_sprinkler and (proximity_prompts.try_interact() or _handle_room_interact()):
		get_viewport().set_input_as_handled()
		return

	if upgrade_shop_visible():
		match key.keycode:
			KEY_ESCAPE: panel_open = false
			KEY_UP: upgrade_shop.select_row(upgrade_shop.selected - 1)
			KEY_DOWN: upgrade_shop.select_row(upgrade_shop.selected + 1)
			KEY_1, KEY_2, KEY_3, KEY_4: upgrade_shop.select_row(key.keycode - KEY_1)
			KEY_ENTER, KEY_KP_ENTER: upgrade_shop.purchase()
			KEY_F: enter_room("general_store")
		get_viewport().set_input_as_handled()
		return

	if Neighborhood.has_room(room):
		get_viewport().set_input_as_handled()
		return
	if kitchen_panel_visible():
		_handle_kitchen_key(key)
		get_viewport().set_input_as_handled()
		return
	# Daytime cottage controls are handled separately from night-market panels.
	if home_mode:
		if seed_panel_visible():
			_handle_seed_panel_key(key)
			get_viewport().set_input_as_handled()
			return
		if room == "home":
			if key.keycode == KEY_C and not panel_open and _near_prep_station():
				_open_kitchen_panel()
			get_viewport().set_input_as_handled()
			return

		if farm_tools.handle_key(key.keycode):
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_Q:
			_open_seed_bag()
		elif key.keycode == KEY_B:
			_open_seed_orders()
		elif key.keycode == KEY_F:
			_begin_night_market()
		elif key.keycode == KEY_T:
			begin_sleep(false)
		get_viewport().set_input_as_handled()
		return

	if panel_open and panel_mode == "menu" and key.keycode in [KEY_TAB, KEY_PAGEUP, KEY_PAGEDOWN]:
		var step := -1 if key.keycode == KEY_PAGEUP else 1
		dish_page = posmod(dish_page + step, dish_page_count())
		get_viewport().set_input_as_handled()
		return

	if panel_open and panel_mode == "menu":
		if key.keycode in [KEY_ESCAPE, KEY_M]:
			panel_open = false
		get_viewport().set_input_as_handled()
		return

	if key.keycode == KEY_C and not game_finished:
		_open_kitchen_panel()
		get_viewport().set_input_as_handled()
		return

	if panel_open:
		if key.keycode == KEY_R and not service_started and cooking_item < 0:
			_return_to_home_for_farming()
		elif panel_mode == "stock":
			if key.keycode in [KEY_ESCAPE, KEY_B]:
				_close_stock_panel()
			elif key.keycode == KEY_F and not service_started:
				_finish_stocking_and_start_service()
			elif key.keycode >= KEY_1 and key.keycode < KEY_1 + GameData.RAW_ITEMS.size():
				selected_raw = key.keycode - KEY_1
				requested_stock_qty = 1
				panel_feedback = "选中辅料：%s（¥%d / 份）。按 Enter 采购。" % [String(GameData.RAW_ITEMS[selected_raw].name), int(GameData.RAW_ITEMS[selected_raw].cost)]
			elif key.keycode == KEY_LEFT:
				requested_stock_qty = maxi(1, requested_stock_qty - 1)
			elif key.keycode == KEY_RIGHT:
				requested_stock_qty = mini(GameData.MAX_PURCHASE_BATCH, requested_stock_qty + 1)
			elif key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_buy_stock()
		get_viewport().set_input_as_handled()
		return

	if game_finished:
		return
	if hotbar_controller.handle_key(key.keycode):
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_R and not service_started and cooking_item < 0:
		_return_to_home_for_farming()
	elif key.keycode == KEY_B and (_near_stall() or _near_bar()):
		_open_stock_panel("")
	elif key.keycode == KEY_M:
		panel_open = true
		panel_mode = "menu"
	elif key.keycode == KEY_F and (_near_stall() or _near_bar()) and not service_started:
		_finish_stocking_and_start_service()
	elif key.keycode == KEY_E and room == "market" and street.near_cat():
		street.interact_cat()
	elif key.keycode == KEY_E and room == "market" and street.near_neighbor():
		street.talk_neighbor()
	else:
		return
	get_viewport().set_input_as_handled()

func _handle_kitchen_key(key: InputEventKey) -> void:
	var dish := _dish_hotkey(key.keycode)
	if dish >= 0:
		select_kitchen_dish(dish)
	elif key.keycode in [KEY_TAB, KEY_PAGEUP, KEY_PAGEDOWN]:
		var step := -1 if key.keycode == KEY_PAGEUP or (key.keycode == KEY_TAB and key.shift_pressed) else 1
		dish_page = posmod(dish_page + step, dish_page_count())
	elif key.keycode == KEY_ESCAPE:
		panel_open = false
	elif key.keycode == KEY_B and room == "shop":
		_open_stock_panel("prep")
	elif key.keycode == KEY_F and room == "shop" and not service_started:
		_finish_stocking_and_start_service()
	elif key.keycode == KEY_R and room == "shop" and not service_started and cooking_item < 0:
		_return_to_home_for_farming()
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_start_cooking(2 if key.shift_pressed else 1)
	elif key.keycode == KEY_SPACE and cooking_item >= 0:
		_attempt_cooking_timing()

func _open_stock_panel(return_mode: String) -> void:
	panel_open = true
	panel_mode = "stock"
	stock_return_mode = return_mode
	requested_stock_qty = 1
	panel_feedback = "选好辅料后按 Enter 采购，按 I 整理库存。"
	play_sfx("ui_open")

func _close_stock_panel() -> void:
	match stock_return_mode:
		"prep":
			panel_mode = "prep"
			panel_feedback = "Tab 翻页 · 1–6 / 点击选菜 · Enter 开灶 · B 采购 · Esc 返回"
		_:
			panel_open = false
	stock_return_mode = ""
	play_sfx("ui_close")

func can_close_shop() -> bool:
	return service_started and not game_finished and not settlement_open

func request_shop_closing() -> void:
	if can_close_shop() and not hotkey_help.expanded:
		inventory_open = false
		toast_manager.dismiss()
		close_confirmation_open = true

func cancel_shop_closing() -> void:
	close_confirmation_open = false

func confirm_shop_closing() -> void:
	if not close_confirmation_open or not can_close_shop():
		return
	_finish_night(true)

func _finish_night(early: bool = false, at_deadline: bool = false) -> void:
	if game_finished:
		return
	game_finished = true
	inventory_open = false
	close_confirmation_open = false
	guests_unserved_at_close = maxi(0, total_customers() - completed_customers() - orders.eating_count()) if early or at_deadline else 0
	if cooking_item >= 0:
		cooking.finish_for_closing()
	panel_open = false
	orders.close_intake()
	if orders.eating_count() == 0:
		finalize_night_summary()
	else:
		show_toast("已停止接客，等客人用完餐后结算。")

func finalize_night_summary() -> void:
	settlement_open = true
	last_result = "第 %d 晚营业结束，查看每日结算。" % night
	toast_manager.dismiss()
	_show_night_summary()

func _show_night_summary() -> void:
	var report: Dictionary = daily_stats.summary(reputation)
	report["night"] = night
	report["time"] = game_time_text()
	var tomorrow: Dictionary = daily_forecast.tomorrow(night)
	night_summary.show_statement(report, daily_forecast.describe(tomorrow, reputation), farm_day + 1)

func request_night_sleep() -> void:
	if not settlement_open or sleep_phase != 0 or hotkey_help.expanded:
		return
	night_summary.next_day.disabled = true
	sleep_fade = 0.0
	sleep_phase = NIGHT_CHECKOUT_FADE
	play_sfx("sleep")

func _start_next_day() -> void:
	# Advance the farm only at dawn, based on whether each planted crop was
	# watered during the previous daytime session.
	farm_day += 1
	night += 1
	cat_petted_today = false
	cat_fed_today = false
	gift_given_today = false
	_advance_farm_day()
	farm.water_from_sprinkler()
	_activate_forecast()
	night_summary.close_statement()

	night_start_cash = cash
	_reset_daily_counters()
	lost_customers = 0
	transaction_attempts = 0
	preferred_item_sales = 0
	game_time_minutes = 20 * 60
	game_minute_fraction = 0.0
	day_time_minutes = 8 * 60
	day_minute_fraction = 0.0
	panel_open = false
	panel_mode = "seeds"
	requested_seed_qty = 1
	service_started = false
	close_confirmation_open = false
	guests_unserved_at_close = 0
	game_finished = false
	settlement_open = false
	room = "farm"
	home_mode = true

	orders.reset()
	seats.reset_views()

	player.position = GameData.HOME_SPAWN
	_apply_wall_mode()
	juice.clear()
	sync_ambience()
	farm_feedback = "第 %d 天：收获成熟作物，给需要生长的田地浇水，再按 F 前往夜市。" % farm_day
	panel_feedback = ""
	last_result = farm_feedback

# ---------------------------------------------------------------------------
# 系统转发：对外保留原来的方法名，内部转交给对应系统。
# ---------------------------------------------------------------------------

func _setup_farm() -> void:
	farm.setup_farm()

func _buy_seeds() -> void:
	farm.buy_seeds()

func _advance_farm_day() -> void:
	farm.advance_day(weather())

func _update_day_clock(delta: float) -> void:
	farm.update_day_clock(delta)

func _start_cooking(servings: int = 1) -> void:
	cooking._start_cooking(servings)

func _attempt_cooking_timing() -> void:
	cooking._attempt_cooking_timing()

func _update_cooking(delta: float) -> void:
	cooking._update_cooking(delta)

func _finish_stocking_and_start_service() -> void:
	market._finish_stocking_and_start_service()

func _buy_stock() -> void:
	market._buy_stock()

# ---------------------------------------------------------------------------
# 存档：把 Main 上需要跨启动保留的状态序列化成普通 Dictionary。
# 新增需要保存的字段时，只需改 to_save_dict / apply_save_dict 两处。
# ---------------------------------------------------------------------------

func _save_manager() -> Node:
	# 用节点查找而不是全局标识符，这样在同一份代码里跑 tools/ 下的测试脚本也能用。
	return get_node_or_null("/root/SaveManager")

func current_save_slot() -> int:
	var manager := _save_manager()
	return manager.current_slot if manager != null else 1

func _open_pause() -> void:
	if pause_menu != null:
		hotkey_help.hide()
		toast_manager.dismiss()
		play_sfx("ui_open")
		pause_menu.open()

func _save_now() -> void:
	var manager := _save_manager()
	var saved: bool = manager != null and manager.save_to_slot(manager.current_slot)
	last_result = "已保存到槽位 %d。" % manager.current_slot if saved else "保存失败，请查看输出面板。"
	farm_feedback = last_result
	show_toast(last_result, not saved)
	play_sfx("buy" if saved else "error")

func _load_now() -> void:
	var manager := _save_manager()
	if manager == null or not manager.slot_exists(manager.current_slot):
		last_result = "当前槽位还没有存档。按 F5 先存一次。"
		farm_feedback = last_result
		show_toast(last_result, true)
		play_sfx("error")
		return
	if manager.load_from_slot(manager.current_slot):
		last_result = "已读取槽位 %d。" % manager.current_slot
		farm_feedback = last_result
		show_toast(last_result)
		play_sfx("ui_open")

func to_save_dict() -> Dictionary:
	var tiles: Array = []
	for cell: Vector2i in farm_tiles:
		var tile: Dictionary = farm_tiles[cell]
		tiles.append({
			"col": cell.x,
			"row": cell.y,
			"crop_id": GameData.crop_id(int(tile.crop)),
			"growth": int(tile.growth),
			"watered": bool(tile.watered),
			"plant_cost": float(tile.get("plant_cost", 0.0)),
		})
	var tool_state: Dictionary = farm_tools.to_save_dict()
	tool_state["seed_slots"] = farm.save_seed_slots()
	return {
		"farm_day": farm_day,
		"night": night,
		"cash": cash,
		"reputation": reputation,
		"stock": stock.duplicate(),
		"raw_stock": raw_stock.duplicate(),
		"produce_stock": _save_crop_values(produce_stock),
		"produce_cost_stock": _save_crop_values(produce_cost_stock),
		"cooked_produce_cost_stock": cooked_produce_cost_stock.duplicate(true),
		"quality_stock": quality_stock.duplicate(true),
		"seed_stock": _save_crop_values(seed_stock),
		"seed_cost_queue": _save_crop_values(seed_cost_queue),
		"farm_tools": tool_state,
		"equipment": game_state.save_data(),
		"farm_tiles": tiles,
		"outdoor_layout": 2,
		"farmhouse_layout": 1,
		"pending_transplants": farm.save_pending_transplants(),
		"home_mode": home_mode,
		"room": room,
		"house_style": house_style,
		"house_level": house_level,
		"menu_tiers": menu_tiers.duplicate(),
		"regular_visits": regular_visits.duplicate(),
		"regular_favorites": regular_favorites.duplicate(),
		"weather_index": weather_index,
		"cat_petted_today": cat_petted_today,
		"cat_fed_today": cat_fed_today,
		"gift_given_today": gift_given_today,
		"session": _save_session(),
	}

const SAVED_COUNTERS := [
	"served", "lost_customers", "transaction_attempts", "revenue_total",
	"cost_of_goods_sold", "purchase_spend", "preferred_item_sales",
	"discount_sales_count", "premium_sales_count", "refused_offers_count",
	"cooked_today", "perfect_cooks_today", "good_cooks_today", "planted_today",
	"guests_unserved_at_close",
]

func _save_session() -> Dictionary:
	var counters := {}
	for counter: String in SAVED_COUNTERS:
		counters[counter] = get(counter)
	return {
		"position": [player.position.x, player.position.y],
		"day_minutes": day_time_minutes,
		"day_partial_minute": day_minute_fraction,
		"night_minutes": game_time_minutes,
		"night_partial_minute": game_minute_fraction,
		"night_start_cash": night_start_cash,
		"daily_stats": daily_stats.save_detail(),
		"forecast": daily_forecast.save_state(),
		"counters": counters,
		"harvested_today": _save_crop_values(harvested_today),
		"service_started": service_started,
		"settlement_open": settlement_open,
		"guests_unserved_at_close": guests_unserved_at_close,
		"night_orders": orders.save_state(),
		"dish_hotbar": hotbar_controller.save_state(),
		"rng_state": str(rng.state),
		"cooking": {
			"item": cooking_item,
			"room": cooking_room,
			"remaining": cooking_time_remaining,
			"total": cooking_time_total,
			"produce_cost": cooking_produce_cost,
			"batch_size": cooking_batch_size,
			"extra_produce_cost": cooking_extra_produce_cost,
			"time_scale": cooking_time_scale,
			"timing_attempted": cooking_timing_attempted,
			"quality": cooking_quality,
			"action": cooking.action_save(),
		},
		"panel": {
			"open": panel_open,
			"mode": panel_mode,
			"stock_return": stock_return_mode,
			"item": selected_item,
			"dish_page": dish_page,
			"raw": selected_raw,
			"crop_id": GameData.crop_id(selected_crop),
			"bag_crop_id": GameData.crop_id(selected_bag_crop),
			"stock_quantity": requested_stock_qty,
			"seed_quantity": requested_seed_qty,
			"feedback": panel_feedback,
			"upgrade_selected": upgrade_shop.selected,
		},
	}

func apply_save_dict(state: Dictionary) -> void:
	farm_day = int(state.get("farm_day", 1))
	night = int(state.get("night", 1))
	cash = int(state.get("cash", 40))
	reputation = int(state.get("reputation", 50))
	_init_stock_arrays()
	var item_count: int = GameData.ITEMS.size()
	var crop_count: int = GameData.FARM_CROPS.size()
	var raw_count: int = GameData.RAW_ITEMS.size()
	stock = _as_int_list(state.get("stock", []), item_count)
	raw_stock = _as_int_list(state.get("raw_stock", []), raw_count)
	produce_stock = _as_int_list(_restore_crop_values(state.get("produce_stock")), crop_count)
	seed_stock = _as_int_list(_restore_crop_values(state.get("seed_stock")), crop_count)
	produce_cost_stock = _restore_stock_queues(_restore_crop_values(state.get("produce_cost_stock"), []), produce_stock)
	cooked_produce_cost_stock = _restore_stock_queues(state.get("cooked_produce_cost_stock"), stock)
	quality_stock = _restore_stock_queues(state.get("quality_stock"), stock)
	seed_cost_queue = _restore_stock_queues(_restore_crop_values(state.get("seed_cost_queue"), []), seed_stock)
	home_mode = bool(state.get("home_mode", true))
	room = String(state.get("room", "farm" if home_mode else "market"))
	if not (room in ["farm", "home", "market", "shop"]) and not Neighborhood.has_room(room):
		room = "farm" if home_mode else "market"
	house_style = clampi(int(state.get("house_style", 0)), 0, GameData.HOUSE_STYLES.size() - 1)
	menu_tiers = _as_int_list(state.get("menu_tiers", []), GameData.ITEMS.size(), 1)
	regular_visits.clear()
	var saved_visits: Variant = state.get("regular_visits", {})
	if typeof(saved_visits) == TYPE_DICTIONARY:
		for key: Variant in saved_visits:
			regular_visits[String(key)] = int(saved_visits[key])
	regular_favorites.clear()
	var saved_favs: Variant = state.get("regular_favorites", {})
	if typeof(saved_favs) == TYPE_DICTIONARY:
		for key: Variant in saved_favs:
			regular_favorites[String(key)] = int(saved_favs[key])
	house_level = clampi(int(state.get("house_level", 1)), 1, GameData.HOME_ROOM_MAPS.size())
	home_mode = is_daytime()
	weather_index = int(state.get("weather_index", 0))
	cat_petted_today = bool(state.get("cat_petted_today", false))
	cat_fed_today = bool(state.get("cat_fed_today", false))
	gift_given_today = bool(state.get("gift_given_today", false))

	var old_layout := int(state.get("outdoor_layout", 0)) < 2
	var equipment: Dictionary = farm.restore_plots(state, _saved_dict(state, "equipment"), old_layout)
	var session := _saved_dict(state, "session")
	game_state.restore_data(equipment, farm_tiles, session.has("forecast"))
	farm.sync_sprinkler_nodes()
	_restore_session(session, old_layout, int(state.get("farmhouse_layout", 0)) < 1)
	var tool_state := _saved_dict(state, "farm_tools")
	farm.restore_seed_slots(tool_state.get("seed_slots"))
	farm_tools.restore_save(tool_state)
	farm_tools.refresh_enabled()
	farm.publish_seed_counts()

func _save_crop_values(values: Array) -> Dictionary:
	var table := {}
	for i in range(GameData.FARM_CROPS.size()):
		table[GameData.crop_id(i)] = values[i]
	return table.duplicate(true)

func _restore_crop_values(value: Variant, fallback: Variant = 0) -> Array:
	var ordered: Array = []
	for crop: Dictionary in GameData.FARM_CROPS:
		if value is Dictionary:
			ordered.append(value.get(crop.id, fallback))
		elif value is Array:
			var legacy: int = GameData.LEGACY_CROP_IDS.find(crop.id)
			ordered.append(value[legacy] if legacy >= 0 and legacy < value.size() else fallback)
		else:
			ordered.append(fallback)
	return ordered

func _saved_dict(state: Dictionary, key: String) -> Dictionary:
	var section: Variant = state.get(key)
	return section if section is Dictionary else {}

func _restore_session(session: Dictionary, old_layout: bool, old_farmhouse: bool) -> void:
	night_summary.close_statement()
	daily_stats.restore_detail(_saved_dict(session, "daily_stats"), reputation, not session.is_empty())
	daily_forecast.restore_state(_saved_dict(session, "forecast"), night, weather().id)
	inventory_open = false
	close_confirmation_open = false
	sleep_phase = 0
	sleep_fade = 0.0
	sleep_summary = {}
	billiards_time = 0.0
	last_result = ""
	toast_manager.dismiss()
	_set_hotkey_help(false)
	orders.reset()
	seats.reset_views()
	day_time_minutes = int(session.get("day_minutes", 8 * 60))
	day_minute_fraction = float(session.get("day_partial_minute", 0.0))
	game_time_minutes = int(session.get("night_minutes", 20 * 60))
	game_minute_fraction = float(session.get("night_partial_minute", 0.0))
	night_start_cash = int(session.get("night_start_cash", cash))
	var counters := _saved_dict(session, "counters")
	for counter: String in SAVED_COUNTERS:
		if counter == "cost_of_goods_sold":
			cost_of_goods_sold = float(counters.get(counter, 0.0))
		else:
			set(counter, int(counters.get(counter, 0)))
	harvested_today = _as_int_list(_restore_crop_values(session.get("harvested_today")), GameData.FARM_CROPS.size())

	var cooking_state := _saved_dict(session, "cooking")
	cooking_item = clampi(int(cooking_state.get("item", -1)), -1, GameData.ITEMS.size() - 1)
	cooking_room = "home" if cooking_state.get("room", "shop") == "home" else "shop"
	cooking_time_remaining = float(cooking_state.get("remaining", 0.0))
	cooking_time_total = float(cooking_state.get("total", 0.0))
	cooking_produce_cost = float(cooking_state.get("produce_cost", 0.0))
	cooking_batch_size = clampi(int(cooking_state.get("batch_size", 1)), 1, 2)
	cooking_extra_produce_cost = float(cooking_state.get("extra_produce_cost", 0.0))
	cooking_time_scale = clampf(float(cooking_state.get("time_scale", 1.0)), 0.65, 1.0)
	cooking_timing_attempted = bool(cooking_state.get("timing_attempted", false))
	cooking_quality = int(cooking_state.get("quality", 0))
	cooking_visual_clock = maxf(0.0, cooking_time_total - cooking_time_remaining)
	cooking_flash_timer = 0.0
	cooking.restore_action(_saved_dict(cooking_state, "action"))

	service_started = bool(session.get("service_started", false))
	settlement_open = bool(session.get("settlement_open", false))
	if session.has("rng_state"):
		rng.state = int(session.rng_state)
	orders.restore_state(_saved_dict(session, "night_orders"), session)
	if old_layout:
		for guest: Dictionary in orders.active_customers:
			if guest.location == NightOrderManager.Location.STREET_WALKING:
				service.start_street_walk(guest)
	hotbar_controller.restore_state(_saved_dict(session, "dish_hotbar"))
	game_finished = settlement_open or orders.closing
	guests_unserved_at_close = int(session.get("guests_unserved_at_close", 0))

	var panel := _saved_dict(session, "panel")
	panel_mode = String(panel.get("mode", "seeds" if home_mode else "stock"))
	panel_open = bool(panel.get("open", false)) and not game_finished and panel_mode not in ["sale", "menu"]
	stock_return_mode = "prep" if String(panel.get("stock_return", "")) == "prep" else ""
	selected_item = clampi(int(panel.get("item", 0)), 0, GameData.ITEMS.size() - 1)
	_show_selected_dish_page()
	dish_page = clampi(int(panel.get("dish_page", dish_page)), 0, dish_page_count() - 1)
	selected_raw = clampi(int(panel.get("raw", 0)), 0, GameData.RAW_ITEMS.size() - 1)
	selected_crop = maxi(0, GameData.crop_index(String(panel.crop_id)) if panel.has("crop_id") else GameData.legacy_crop_index(int(panel.get("crop", 0))))
	selected_bag_crop = maxi(0, GameData.crop_index(String(panel.get("bag_crop_id", ""))))
	requested_stock_qty = int(panel.get("stock_quantity", 1))
	requested_seed_qty = int(panel.get("seed_quantity", 1))
	panel_feedback = String(panel.get("feedback", ""))
	upgrade_shop.select_row(int(panel.get("upgrade_selected", 0)))

	# Version 1 had no position or live session. Its farm and inventory still load normally.
	match room:
		"farm": player.position = GameData.HOME_SPAWN
		"home": player.position = home_door_pos() + Vector2(0, -30)
		"market": player.position = GameData.MARKET_SPAWN
		"shop": player.position = GameData.SHOP_SPAWN
		_: player.position = Neighborhood.INTERIOR_SPAWN
	var saved_position: Variant = session.get("position")
	var changed_interior := room == "home" and old_farmhouse
	if changed_interior:
		panel_open = false
	if saved_position is Array and saved_position.size() == 2 and not changed_interior and (not old_layout or room not in ["farm", "market"]):
		player.position = Vector2(float(saved_position[0]), float(saved_position[1]))
	player.velocity = Vector2.ZERO
	_apply_wall_mode()
	seats.refresh()
	hotbar_controller.refresh()
	juice.clear()
	sync_ambience()
	if settlement_open and not night_summary.visible:
		_show_night_summary()

func _as_int_list(value: Variant, size: int, default_value: int = 0) -> Array[int]:
	var out: Array[int] = []
	out.resize(size)
	out.fill(default_value)
	if value is Array:
		var source: Array = value
		for i in mini(size, source.size()):
			out[i] = int(source[i])
	return out

func _restore_stock_queues(value: Variant, counts: Array[int]) -> Array:
	# Saved queues from older versions may omit units whose cost or quality was
	# unknown. Put those units at the front so new batches keep their own data.
	var source: Array = value if value is Array else []
	var out: Array = []
	for i in range(counts.size()):
		var saved: Array = source[i] if i < source.size() and source[i] is Array else []
		var known_units := mini(counts[i], saved.size())
		var group: Array = []
		group.resize(maxi(0, counts[i] - known_units))
		group.fill(0.0)
		for j in range(known_units):
			group.append(float(saved[j]))
		out.append(group)
	return out
