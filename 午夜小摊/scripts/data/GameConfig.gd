extends Node
## 经营数值的唯一配置源。ID 是存档与配方使用的稳定键。
## 作物用 ID 保存，显示顺序可调整。辅料与菜谱的旧下标需要保持。

const SHARED_STORAGE_LIMIT := 40
const RAW_ITEM_LIMIT := 10
const MAX_PURCHASE_BATCH := 5
const PRICE_TIERS := [0.8, 1.0, 1.35]

const WEATHER_BONUSES := {
	"none": {"weather": "", "multiplier": 1.0},
	"rain_comfort": {"weather": "rain", "multiplier": 1.15},
	"cold_warm": {"weather": "cold", "multiplier": 1.20},
}

const CROPS := [
	{"id": "rice", "name": "稻米", "seed_name": "稻种", "seed_cost": 2, "growth_days": 1,
		"harvest_yield": 2, "regrow_days": 0, "rain_growth_bonus": 0, "unlock_reputation": 0, "color": Color("#d8c16f")},
	{"id": "vegetable", "name": "蔬菜", "seed_name": "菜种", "seed_cost": 3, "growth_days": 1,
		"harvest_yield": 1, "regrow_days": 0, "rain_growth_bonus": 0, "unlock_reputation": 0, "color": Color("#74a85d")},
	{"id": "lemon", "name": "柠檬", "seed_name": "柠檬苗", "seed_cost": 4, "growth_days": 2,
		"harvest_yield": 2, "regrow_days": 2, "rain_growth_bonus": 0, "unlock_reputation": 0, "color": Color("#d9d75e")},
	{"id": "radish", "name": "白萝卜", "seed_name": "白萝卜种", "seed_cost": 5, "growth_days": 2,
		"harvest_yield": 1, "regrow_days": 0, "rain_growth_bonus": 0, "unlock_reputation": 58, "color": Color("#f0ece1")},
	{"id": "shiitake", "name": "香菇", "seed_name": "香菇菌包", "seed_cost": 6, "growth_days": 2,
		"harvest_yield": 2, "regrow_days": 0, "rain_growth_bonus": 1, "unlock_reputation": 60, "color": Color("#ae826f")},
	{"id": "chili", "name": "辣椒", "seed_name": "辣椒苗", "seed_cost": 8, "growth_days": 3,
		"harvest_yield": 2, "regrow_days": 2, "rain_growth_bonus": 0, "unlock_reputation": 70, "color": Color("#ed7258")},
]

const AUXILIARIES := [
	{"id": "nori", "name": "海苔", "cost": 5, "unlock_reputation": 0},
	{"id": "stock", "name": "汤底", "cost": 7, "unlock_reputation": 0},
	{"id": "tea_base", "name": "茶底", "cost": 3, "unlock_reputation": 0},
	{"id": "secret_sauce", "name": "秘制酱", "cost": 9, "unlock_reputation": 60},
	{"id": "butter", "name": "黄油块", "cost": 12, "unlock_reputation": 75},
]

# ingredients 的键为作物或辅料 ID，值为每份用量。金区宽度是整条火候条的比例。
const RECIPES := [
	{"id": "grilled_rice_ball", "name": "烤饭团", "ingredients": {"rice": 1, "nori": 1},
		"base_price": 12, "cook_type": "grill", "perfect_zone_width": 0.11,
		"weather_bonus_tag": "none", "unlock_reputation": 0, "prep_seconds": 2.6},
	{"id": "hot_soup", "name": "热汤", "ingredients": {"vegetable": 1, "stock": 1},
		"base_price": 16, "cook_type": "boil", "perfect_zone_width": 0.11,
		"weather_bonus_tag": "none", "unlock_reputation": 0, "prep_seconds": 4.2},
	{"id": "lemon_tea", "name": "柠檬茶", "ingredients": {"lemon": 1, "tea_base": 1},
		"base_price": 10, "cook_type": "drink", "perfect_zone_width": 0.11,
		"weather_bonus_tag": "none", "unlock_reputation": 0, "prep_seconds": 1.8},
	{"id": "tea_rice", "name": "茶泡饭", "ingredients": {"rice": 1, "tea_base": 1},
		"base_price": 14, "cook_type": "boil", "perfect_zone_width": 0.11,
		"weather_bonus_tag": "none", "unlock_reputation": 0, "prep_seconds": 3.0},
	{"id": "veggie_roll", "name": "蔬菜卷", "ingredients": {"vegetable": 1, "nori": 1},
		"base_price": 13, "cook_type": "stir_fry", "perfect_zone_width": 0.11,
		"weather_bonus_tag": "none", "unlock_reputation": 0, "prep_seconds": 2.2},
	{"id": "warm_lemon_drink", "name": "柠檬暖饮", "ingredients": {"lemon": 1, "stock": 1},
		"base_price": 11, "cook_type": "drink", "perfect_zone_width": 0.11,
		"weather_bonus_tag": "none", "unlock_reputation": 0, "prep_seconds": 2.0},
	{"id": "oden_platter", "name": "关东煮拼盘", "ingredients": {"radish": 1, "vegetable": 1, "stock": 1},
		"base_price": 22, "cook_type": "boil", "perfect_zone_width": 0.12,
		"weather_bonus_tag": "rain_comfort", "unlock_reputation": 58, "prep_seconds": 4.2},
	{"id": "grilled_shiitake", "name": "秘制烤香菇", "ingredients": {"shiitake": 1, "secret_sauce": 1},
		"base_price": 22, "cook_type": "grill", "perfect_zone_width": 0.10,
		"weather_bonus_tag": "cold_warm", "unlock_reputation": 60, "prep_seconds": 2.8},
	{"id": "spicy_vegetables", "name": "辣炒时蔬", "ingredients": {"vegetable": 1, "chili": 1, "secret_sauce": 1},
		"base_price": 24, "cook_type": "stir_fry", "perfect_zone_width": 0.09,
		"weather_bonus_tag": "cold_warm", "unlock_reputation": 70, "prep_seconds": 3.0},
	{"id": "hot_sour_lemon_soup", "name": "酸辣柠檬汤", "ingredients": {"lemon": 1, "chili": 1, "stock": 1},
		"base_price": 23, "cook_type": "boil", "perfect_zone_width": 0.10,
		"weather_bonus_tag": "rain_comfort", "unlock_reputation": 70, "prep_seconds": 4.0},
	{"id": "butter_shiitake_rice", "name": "黄油菌菇饭", "ingredients": {"rice": 1, "shiitake": 1, "butter": 1},
		"base_price": 26, "cook_type": "stir_fry", "perfect_zone_width": 0.09,
		"weather_bonus_tag": "rain_comfort", "unlock_reputation": 75, "prep_seconds": 3.5},
	{"id": "midnight_butter_hotpot", "name": "深夜黄油焖锅",
		"ingredients": {"radish": 1, "shiitake": 1, "chili": 1, "butter": 1},
		"base_price": 28, "cook_type": "boil", "perfect_zone_width": 0.08,
		"weather_bonus_tag": "cold_warm", "unlock_reputation": 80, "prep_seconds": 4.6},
]

const QUALITY_PERFECT_MULTIPLIER := 1.3
const QUALITY_BURNT_MULTIPLIER := 0.6

var _recipes_by_id := _index_by_id(RECIPES)
var _stock_ids := _index_by_id(CROPS + AUXILIARIES + RECIPES)

func _index_by_id(records: Array) -> Dictionary:
	var result := {}
	for record: Dictionary in records:
		result[record.id] = record
	return result

## inventory 为 ID -> 数量的共享仓储快照。制作消耗原料，并为一份成品腾出仓位。
## 口碑由调用方通过 get_unlocked_recipes 或 is_unlocked 单独检查。
func can_cook(recipe_id: String, inventory: Dictionary, servings: int = 1, limit: int = SHARED_STORAGE_LIMIT) -> bool:
	var recipe: Dictionary = _recipes_by_id.get(recipe_id, {})
	if recipe.is_empty() or servings <= 0:
		return false
	var consumed := 0
	for id: String in recipe.ingredients:
		var amount: int = int(recipe.ingredients[id]) * servings
		if int(inventory.get(id, 0)) < amount:
			return false
		consumed += amount
	return storage_used(inventory) - consumed + servings <= limit

func get_unlocked_recipes(reputation: int) -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = []
	for recipe: Dictionary in RECIPES:
		if is_unlocked(recipe, reputation):
			unlocked.append(recipe.duplicate(true))
	return unlocked

func is_unlocked(record: Dictionary, reputation: int) -> bool:
	return reputation >= int(record.unlock_reputation)

## quality 使用现有档位：负数焦糊，0/1 标准，2 或以上完美。
## weather 可传天气 ID 或含 id 的天气字典。省略 tier_multiplier 即按标准菜单档。
func calc_sell_price(recipe_id: String, quality: int, weather: Variant,
		tier_multiplier: float = 1.0, event_multiplier: float = 1.0) -> int:
	var recipe: Dictionary = _recipes_by_id.get(recipe_id, {})
	if recipe.is_empty():
		return 0
	var listed_price := roundi(float(recipe.base_price) * tier_multiplier)
	var quality_factor := QUALITY_PERFECT_MULTIPLIER if quality >= 2 else (QUALITY_BURNT_MULTIPLIER if quality < 0 else 1.0)
	return roundi(listed_price * quality_factor * weather_multiplier(String(recipe.weather_bonus_tag), weather) * event_multiplier)

func weather_multiplier(tag: String, weather: Variant) -> float:
	var rule: Dictionary = WEATHER_BONUSES.get(tag, WEATHER_BONUSES.none)
	return float(rule.multiplier) if String(rule.weather) == _weather_id(weather) else 1.0

func _weather_id(weather: Variant) -> String:
	return String(weather.get("id", "")) if weather is Dictionary else str(weather)

func crop_growth_step(crop: Dictionary, watered: bool, weather: Variant) -> int:
	var bonus := int(crop.rain_growth_bonus) if _weather_id(weather) == "rain" else 0
	return int(watered) + bonus

## 种子不占共享仓位。reserved 用于已扣料、尚未入库的成品。
func storage_used(inventory: Dictionary, reserved: int = 0) -> int:
	var total := maxi(0, reserved)
	for id: Variant in inventory:
		if _stock_ids.has(id):
			total += maxi(0, int(inventory[id]))
	return total

func storage_space_left(used: int) -> int:
	return maxi(0, SHARED_STORAGE_LIMIT - used)
