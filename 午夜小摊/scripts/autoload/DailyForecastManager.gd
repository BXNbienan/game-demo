extends Node
## 预告一次生成并存档，预告中的规则只在对应的营业夜生效。

const Config := preload("res://scripts/data/GameConfig.gd")
const WEATHER_NAMES := {"clear": "晴夜", "rain": "雨夜", "cold": "微凉夜"}
const EVENTS := [
	{"id": "bath_full", "weather": "rain", "title": "月见汤屋客满",
		"recipes": ["hot_soup", "oden_platter", "hot_sour_lemon_soup"], "crops": ["vegetable", "radish", "lemon"], "price": 1.25, "demand": 1.0},
	{"id": "grill_shortage", "weather": "clear", "title": "老王烤串进货不足",
		"recipes": ["veggie_roll", "grilled_shiitake"], "crops": ["vegetable", "shiitake"], "price": 1.0, "demand": 2.0},
	{"id": "tea_late", "weather": "cold", "title": "青叶茶馆延长营业",
		"recipes": ["warm_lemon_drink", "tea_rice"], "crops": ["lemon", "rice"], "price": 1.20, "demand": 1.0},
	{"id": "grocer_hotpot", "weather": "cold", "title": "灯下杂货推荐暖食",
		"recipes": ["hot_soup", "midnight_butter_hotpot", "butter_shiitake_rice"], "crops": ["vegetable", "radish", "shiitake"], "price": 1.20, "demand": 1.0},
	{"id": "flowers_shelter", "weather": "rain", "title": "晚风花铺设了避雨摊",
		"recipes": ["lemon_tea", "grilled_shiitake"], "crops": ["lemon", "shiitake"], "price": 1.0, "demand": 2.0},
	{"id": "sweet_stroll", "weather": "clear", "title": "桂花甜铺带来散步客",
		"recipes": ["lemon_tea", "grilled_rice_ball"], "crops": ["lemon", "rice"], "price": 1.15, "demand": 1.0},
]

var current: Dictionary = {}
var preview: Dictionary = {}
var _seed := 0

func new_campaign() -> void:
	_seed = randi()
	current.clear()
	preview.clear()

func enter_night(night: int, fallback_weather: String) -> void:
	if int(current.get("night", 0)) == night:
		return
	if int(preview.get("night", 0)) == night:
		current = preview
		preview = {}
	else:
		current = {"night": night, "weather": fallback_weather, "event": ""}

func tomorrow(after_night: int) -> Dictionary:
	var number := after_night + 1
	if int(preview.get("night", 0)) != number:
		var rng := RandomNumberGenerator.new()
		rng.seed = _seed + number * 7919
		var event: Dictionary = EVENTS[rng.randi_range(0, EVENTS.size() - 1)]
		preview = {"night": number, "weather": event.weather, "event": event.id}
	return preview.duplicate()

func _event(plan: Dictionary) -> Dictionary:
	for row: Dictionary in EVENTS:
		if row.id == plan.get("event", ""):
			return row
	return {}

func get_price_multiplier(recipe_id: String) -> float:
	var event := _event(current)
	return float(event.price) if not event.is_empty() and recipe_id in event.recipes else 1.0

func get_demand_multiplier(recipe_id: String) -> float:
	var event := _event(current)
	return float(event.demand) if not event.is_empty() and recipe_id in event.recipes else 1.0

func describe(plan: Dictionary, reputation: int) -> Dictionary:
	var event := _event(plan)
	var names := PackedStringArray()
	for id: String in event.get("recipes", []):
		for recipe: Dictionary in Config.RECIPES:
			if recipe.id == id:
				names.append(String(recipe.name))
	var crops := PackedStringArray()
	for id: String in event.get("crops", []):
		for crop: Dictionary in Config.CROPS:
			if crop.id == id and reputation >= int(crop.unlock_reputation):
				crops.append(String(crop.name))
	var price := float(event.get("price", 1.0))
	var change := ""
	if price > 1.0:
		change = "售价 +%d%%" % roundi((price - 1.0) * 100.0)
	elif float(event.get("demand", 1.0)) > 1.0:
		change = "点单权重 ×%s" % str(event.demand)
	return {
		"weather_id": plan.get("weather", "clear"),
		"weather": WEATHER_NAMES.get(plan.get("weather", "clear"), "晴夜"),
		"title": String(event.get("title", "")), "change": change,
		"dishes": " / ".join(names), "crops": " / ".join(crops),
	}

func save_state() -> Dictionary:
	return {"seed": _seed, "current": current.duplicate(), "preview": preview.duplicate()}

func restore_state(data: Dictionary, night: int, fallback_weather: String) -> void:
	new_campaign()
	_seed = int(data.get("seed", _seed))
	var saved_current: Variant = data.get("current")
	var saved_preview: Variant = data.get("preview")
	if saved_current is Dictionary:
		current = saved_current.duplicate()
	if saved_preview is Dictionary and int(saved_preview.get("night", 0)) == night + 1:
		preview = saved_preview.duplicate()
	enter_night(night, fallback_weather)
