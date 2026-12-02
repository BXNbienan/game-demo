extends Node
## 场景布局、顾客和天气。经营配置集中在 GameConfig。

const Config = preload("res://scripts/data/GameConfig.gd")
const Outdoor := preload("res://scripts/world/OutdoorMapLayout.gd")

# ---------------------------------------------------------------- 天气
## 预告决定夜间天气。天气影响到场顾客数和预算。
const WEATHERS := [
	{"id": "clear", "name": "晴", "desc": "夜风和顺，客人来得多", "customer_delta": 0, "budget_delta": 0, "rain": false, "tint": Color("#000000", 0.0)},
	{"id": "rain", "name": "雨", "desc": "雨夜人少，但愿意多花点", "customer_delta": -2, "budget_delta": 2, "rain": true, "tint": Color("#0b1a2a", 0.18)},
	{"id": "cold", "name": "微凉", "desc": "夜里微凉，热食更好卖", "customer_delta": -1, "budget_delta": 3, "rain": false, "tint": Color("#0a1730", 0.14)},
]

# ---------------------------------------------------------------- 玩法数据
const FARM_CROPS := Config.CROPS
## v1/v2 旧档曾保存数组下标。此表只用于旧版读取和默认快捷位。
const LEGACY_CROP_IDS := ["rice", "vegetable", "lemon", "radish", "shiitake", "chili"]
const RAW_ITEMS := Config.AUXILIARIES
const COOKWARE := {"grill": "grill", "boil": "pot", "stir_fry": "pan", "drink": "pot"}

## 给现有的下标库存与顾客系统提供视图。配方、价格等数值仍由 GameConfig 定义。
var ITEMS := _make_recipe_index()

func crop_id(index: int) -> String:
	return String(FARM_CROPS[index].id) if index >= 0 and index < FARM_CROPS.size() else ""

func crop_index(id: String) -> int:
	for index in range(FARM_CROPS.size()):
		if FARM_CROPS[index].id == id:
			return index
	return -1

func legacy_crop_index(index: int) -> int:
	if index < 0 or index >= LEGACY_CROP_IDS.size():
		return -1
	return crop_index(LEGACY_CROP_IDS[index])

func _make_recipe_index() -> Array[Dictionary]:
	var ingredients := {}
	for i in range(FARM_CROPS.size()):
		ingredients[FARM_CROPS[i].id] = {"index": i, "group": "produce"}
	for i in range(RAW_ITEMS.size()):
		ingredients[RAW_ITEMS[i].id] = {"index": i, "group": "raw"}
	var rows: Array[Dictionary] = []
	for recipe: Dictionary in Config.RECIPES:
		var row := recipe.duplicate(true)
		row["cook_style"] = COOKWARE[recipe.cook_type]
		row["fav"] = "饮品" if recipe.cook_type == "drink" else "热食"
		row["produce"] = []
		row["raw"] = []
		for id: String in recipe.ingredients:
			var ingredient: Dictionary = ingredients[id]
			for unit in range(int(recipe.ingredients[id])):
				row[ingredient.group].append(ingredient.index)
		rows.append(row)
	return rows

## 按需求类别取所有可点的菜（给顾客随机偏好用）
func dishes_for_need(need: String, reputation: int = 0) -> Array[int]:
	var out: Array[int] = []
	for i in range(ITEMS.size()):
		if ITEMS[i].fav == need and reputation >= int(ITEMS[i].unlock_reputation):
			out.append(i)
	return out

func dish_index(id: String) -> int:
	for index in range(ITEMS.size()):
		if String(ITEMS[index].id) == id:
			return index
	return -1

func dish_name(item_index: int) -> String:
	return String(ITEMS[clampi(item_index, 0, ITEMS.size() - 1)].name)

const CUSTOMERS := [
	{"name": "夜班护士", "need": "热食", "budget": 20, "likes": 0, "patience": 3, "style": "赶时间", "quote": "麻烦快一点，想吃热的。", "reject_patience_loss": 2, "premium_averse": false},
	{"name": "赶末班车的学生", "need": "饮品", "budget": 15, "likes": 2, "patience": 2, "style": "精打细算", "quote": "来杯划算的饮料。", "reject_patience_loss": 1, "premium_averse": true},
	{"name": "深夜加班族", "need": "热食", "budget": 23, "likes": 1, "patience": 3, "style": "口味优先", "quote": "今晚想喝口热汤。", "reject_patience_loss": 1, "premium_averse": false},
	{"name": "雨夜旅人", "need": "饮品", "budget": 15, "likes": 2, "patience": 2, "style": "随和旅人", "quote": "来杯清爽的柠檬茶。", "reject_patience_loss": 1, "premium_averse": false},
	{"name": "夜钓爱好者", "need": "热食", "budget": 16, "likes": 0, "patience": 3, "style": "熟客", "quote": "老样子，烤饭团。", "reject_patience_loss": 1, "premium_averse": false},
	{"name": "跑夜路的卡车司机", "need": "热食", "budget": 26, "likes": 1, "patience": 3, "style": "饭量大", "quote": "来碗最顶饱的热汤。", "reject_patience_loss": 1, "premium_averse": false},
	{"name": "失眠的作家", "need": "饮品", "budget": 19, "likes": 2, "patience": 2, "style": "慢条斯理", "quote": "来点提神的，别太甜。", "reject_patience_loss": 1, "premium_averse": true},
]
const PRICE_MULTIPLIERS := Config.PRICE_TIERS
const PRICE_LABELS := ["亲民价", "标准价", "溢价"]

const MAX_QUEUE_SIZE := 3
const REPLENISH_DELAY := 1.05
const MAX_TOTAL_STOCK := Config.SHARED_STORAGE_LIMIT
const MAX_ITEM_STOCK := Config.RAW_ITEM_LIMIT
const MAX_PURCHASE_BATCH := Config.MAX_PURCHASE_BATCH

# ---------------------------------------------------------------- 场景布局
## 视角固定 480×270，四个房间：农场 / 小屋内部 / 夜市 / 小摊内部。
const FARM_MAP := Vector2(Outdoor.FARM_SIZE * Outdoor.TILE)
const MARKET_MAP := Vector2(Outdoor.STREET_SIZE * Outdoor.TILE)
const SHOP_MAP := Vector2(720, 448)
## 小屋内部随扩建等级变宽：Lv1 / Lv2 / Lv3
const HOME_ROOM_MAPS := [Vector2(480, 270), Vector2(580, 270), Vector2(680, 270)]

# 白天 · 小屋农场
const HOME_SPAWN := Outdoor.FARM_SPAWN
const HOME_COTTAGE := Outdoor.COTTAGE
const HOME_SEED_BOX := Outdoor.SEED_CHEST
const FARM_DOOR := Outdoor.FARM_DOOR
const FARM_DOOR_RADIUS := 21.0
## 农田网格：10 列 × 6 行，每格 32×32，一共 60 格
const FARM_TILE := Vector2(Outdoor.TILE, Outdoor.TILE)
const FARM_SPRINKLER_COVERAGE := Rect2i(4, 15, 3, 3)
const FARM_SPRINKLER_POS := Vector2(52, 233)
const NIGHT_OPEN_MINUTE := 20 * 60
const NIGHT_SHIFT_MINUTES := 6 * 60

# 小屋内部
const HOME_DOOR_MARGIN := 34.0      # 门在底部中央，离下边缘的距离
const HOME_UPGRADE_POINT := Vector2(0, 208)   # x 由房间宽度推出（靠右）
const HOUSE_UPGRADE_RADIUS := 34.0
const HOUSE_STYLES := [
	{"id": "wa", "name": "田园木屋", "cost": 0, "desc": "暖木地板、格窗与布帘"},
	{"id": "yo", "name": "暖木小屋", "cost": 120, "desc": "木地板 + 吊灯，明亮一点"},
	{"id": "chaya", "name": "茶室", "cost": 260, "desc": "深色木地板 + 挂轴 + 茶具"},
]
const HOUSE_EXPAND_COSTS := [200, 450]        # Lv1→2、Lv2→3
## 扩建到 Lv2 之后屋里才有床，可以睡到第二天
const HOUSE_BED_MIN_LEVEL := 2
const HOUSE_BED_X_OFFSET := 232.0             # 床离右边墙的距离
const HOUSE_BED_RADIUS := 30.0

# 夜晚 · 夜市
const MARKET_SPAWN := Outdoor.MARKET_SPAWN
const MARKET_SHOP_FRONT := Outdoor.MIDNIGHT_FRONT
const STALL_INTERACT := Outdoor.WINDOW
const INTERACT_RADIUS := 46.0
const MARKET_DOOR := Outdoor.MIDNIGHT_DOOR
const MARKET_DOOR_RADIUS := 28.0

# 小摊内部（店内）
const SHOP_SPAWN := Vector2(360, 380)
const SHOP_DOOR := Vector2(360, 436)
const SHOP_DOOR_RADIUS := 26.0
const SHOP_KITCHEN := Rect2(22, 64, 218, 155)
const SHOP_KITCHEN_DIVIDERS := [Rect2(14,64,8,155), Rect2(229,64,11,155), Rect2(22,208,82,11), Rect2(161,208,79,11)]
const SHOP_PREP_BENCH := Rect2(40, 106, 92, 39)
const SHOP_STOVE := Rect2(151, 106, 62, 39)
const SHOP_PREP_INTERACT := Vector2(86, 162)
const SHOP_STOVE_INTERACT := Vector2(182, 162)
const SHOP_BAR := Rect2(371, 117, 305, 35)
const SHOP_BAR_INTERACT := Vector2(520, 171)
const SHOP_BILLIARDS := Rect2(552, 333, 125, 58)
const SHOP_BILLIARDS_INTERACT := Vector2(614, 407)
const SHOP_LOUNGE_BENCH := Rect2(43, 313, 153, 31)
const SHOP_COFFEE_TABLE := Rect2(91, 357, 62, 24)
const SHOP_DINING_RUG := Rect2(232, 185, 395, 207)
const SHOP_TABLE_SIZE := Vector2(52, 30)
const SHOP_INTERACT_RADIUS := 34.0

# 街面互动物件
const NEIGHBOR_INTERACT := Outdoor.NEIGHBOR
const CAT_POS := Outdoor.CAT
const ACTOR_INTERACT_RADIUS := 34.0
