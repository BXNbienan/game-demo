extends Node
## 料理动作、原料消耗和成品入库。动画由 CookingActionPanel 监听。

signal cook_started(item_index: int)
signal cook_flipped(grade: int)
signal cook_finished(item_index: int, grade: int, servings: int)
signal cook_restored

const Heat = preload("res://scripts/systems/CookingHeat.gd")

var game: Node2D
var heat := Heat.new()
var perfect_streak := 0
var hot_ready := false

func _ready() -> void:
	game = get_parent()

# 现有背包仍以自种作物、辅料两张表索引。合并配方中的重复项。
func ingredient_rows(index: int, servings: int = 1) -> Array[Dictionary]:
	var item: Dictionary = game.item_data(index)
	var rows: Array[Dictionary] = []
	_append_ingredient_rows(rows, item.produce, GameData.FARM_CROPS, game.produce_stock)
	_append_ingredient_rows(rows, item.raw, GameData.RAW_ITEMS, game.raw_stock)
	for row: Dictionary in rows:
		row.amount *= servings
	return rows

func _append_ingredient_rows(rows: Array[Dictionary], recipe: Array, catalog: Array, stock: Array[int]) -> void:
	var counts := {}
	for index: int in recipe:
		counts[index] = int(counts.get(index, 0)) + 1
	for index: int in counts:
		rows.append({"name": catalog[index].name, "amount": counts[index], "available": stock[index]})

func _start_cooking(servings: int = 1) -> void:
	if not game._near_prep_station():
		game.panel_feedback = "请走到灶台或店内备菜台前。"
		game.show_toast(game.panel_feedback, true)
		game.play_sfx("error")
		return
	if game.cooking_item >= 0:
		return
	if servings < 1 or servings > 2:
		return
	if servings == 2 and not game.game_state.has_double_stove():
		game.show_toast("双灶台升级后可批量制作。", true)
		game.play_sfx("error")
		return
	var index: int = game.selected_item
	var item: Dictionary = game.item_data(index)
	if not GameConfig.is_unlocked(item, game.reputation):
		game.panel_feedback = "%s需要口碑 %d 才能制作。" % [item.name, item.unlock_reputation]
		game.show_toast(game.panel_feedback, true)
		game.play_sfx("error")
		return
	if not GameConfig.can_cook(item.id, game.inventory_counts(), servings, game.max_total_stock()):
		for row: Dictionary in ingredient_rows(index, servings):
			if int(row.available) < int(row.amount):
				game.panel_feedback = "%s不足，需要 %d 份。" % [row.name, row.amount]
				game.show_toast(game.panel_feedback, true)
				game.play_sfx("error")
				return
		game.panel_feedback = "仓位不足 · 按 I 整理库存。"
		game.show_toast(game.panel_feedback, true)
		game.play_sfx("error")
		return

	game.cooking_batch_size = servings
	game.cooking_produce_cost = _consume_recipe(item)
	game.cooking_extra_produce_cost = _consume_recipe(item) if servings == 2 else 0.0
	game.cooking_item = index
	game.cooking_room = game.room
	game.cooking_time_scale = game.game_state.STOVE_TIME_SCALE if game.game_state.has_double_stove() else 1.0
	game.cooking_time_total = (float(item.prep_seconds) + 4.8) * game.cooking_time_scale
	game.cooking_time_remaining = game.cooking_time_total
	game.cooking_timing_attempted = false
	game.cooking_quality = Heat.STANDARD
	game.cooking_visual_clock = 0.0
	game.cooking_flash_timer = 0.0
	heat.begin(String(item.cook_style), hot_ready, float(item.perfect_zone_width), game.cooking_time_scale)
	hot_ready = false
	game.panel_feedback = "正在制作 %s ×%d。" % [item.name, servings]
	game.last_result = game.panel_feedback
	game.play_sfx("cook_start")
	cook_started.emit(index)

func _consume_recipe(item: Dictionary) -> float:
	var cost := 0.0
	for crop: int in item.produce:
		game.produce_stock[crop] -= 1
		if not game.produce_cost_stock[crop].is_empty():
			cost += float(game.produce_cost_stock[crop].pop_front())
	for raw: int in item.raw:
		game.raw_stock[raw] -= 1
	return cost

func _can_control_heat() -> bool:
	return game.cooking_item >= 0 and game.room == game.cooking_room and game.kitchen_panel_visible() and game._near_prep_station()

func _attempt_cooking_timing() -> void:
	if not _can_control_heat():
		return
	match heat.press():
		Heat.Action.FLIPPED:
			game.cooking_timing_attempted = true
			game.cooking_quality = heat.grade
			game.cooking_flash_timer = 0.36
			game.panel_feedback = "第一次判定 · %s" % cooking_quality_label(heat.grade)
			game.play_sfx("cook_flip")
			cook_flipped.emit(heat.grade)
		Heat.Action.FINISHED:
			_complete(heat.grade)

func release_timing() -> bool:
	if not heat.held:
		return false
	if not _can_control_heat():
		heat.cancel_hold()
		return false
	if heat.release():
		_complete(heat.grade)
	return true

func _update_cooking(delta: float) -> void:
	if game.cooking_item < 0:
		return
	if not _can_control_heat():
		heat.cancel_hold()
	var step := minf(delta, game.cooking_time_remaining)
	game.cooking_time_remaining = maxf(0.0, game.cooking_time_remaining - step)
	if heat.advance(step):
		_complete(heat.grade)
	elif game.cooking_time_remaining <= 0.0:
		var grade := int(game.cooking_quality) if heat.legacy else Heat.BURNT
		_complete(grade)

func finish_for_closing() -> void:
	if game.cooking_item >= 0:
		var grade := int(game.cooking_quality) if game.cooking_timing_attempted else Heat.STANDARD
		_complete(grade)

func _complete(grade: int) -> void:
	var index: int = game.cooking_item
	var servings: int = game.cooking_batch_size
	heat.cancel_hold()
	game.cooking_item = -1
	game.cooking_time_remaining = 0.0
	game.cooking_time_total = 0.0
	game.stock[index] += servings
	for _portion in range(servings):
		game.quality_stock[index].append(grade)
	game.cooked_produce_cost_stock[index].append(game.cooking_produce_cost)
	if servings == 2:
		game.cooked_produce_cost_stock[index].append(game.cooking_extra_produce_cost)
	game.cooking_produce_cost = 0.0
	game.cooking_extra_produce_cost = 0.0
	game.cooking_batch_size = 1
	game.cooking_time_scale = 1.0
	game.cooked_today += servings
	if grade == Heat.PERFECT:
		game.perfect_cooks_today += 1
		perfect_streak += 1
		hot_ready = perfect_streak % 3 == 0
		game.play_sfx("cook_perfect")
		if hot_ready:
			game.play_sfx("hot_streak", 1.0, -2.0)
	else:
		perfect_streak = 0
		hot_ready = false
		if grade >= Heat.STANDARD:
			game.good_cooks_today += servings
			game.play_sfx("cook_standard")
		else:
			game.play_sfx("cook_burnt")
	game.panel_feedback = "%s ×%d · %s" % [game.item_data(index).name, servings, grade_feedback(grade)]
	if hot_ready:
		game.panel_feedback += " · 手气火热"
	game.last_result = game.panel_feedback
	if not game.kitchen_panel_visible() and not game.game_finished:
		game.show_toast("%s已出锅 ×%d · %s" % [game.item_data(index).name, servings, cooking_quality_label(grade)])
	game.cooking_timing_attempted = false
	game.cooking_quality = Heat.STANDARD
	game.cooking_visual_clock = 0.0
	game.cooking_flash_timer = 0.0
	cook_finished.emit(index, grade, servings)
	NightOrderManager.try_finish_shift()

func cooking_quality_label(grade: int) -> String:
	if grade >= Heat.PERFECT:
		return "完美"
	return "焦糊" if grade == Heat.BURNT else "标准"

func grade_feedback(grade: int) -> String:
	if grade >= Heat.PERFECT:
		return "完美火候 · 售价×1.3 · 口碑+2"
	return "烤焦了 · 售价×0.6" if grade == Heat.BURNT else "标准成品"

func action_save() -> Dictionary:
	return {"heat": heat.to_save_dict(), "streak": perfect_streak, "hot_ready": hot_ready}

func restore_action(data: Dictionary) -> void:
	perfect_streak = maxi(0, int(data.get("streak", 0)))
	hot_ready = bool(data.get("hot_ready", false))
	var recipe: Dictionary = game.item_data(game.cooking_item)
	var saved_heat: Dictionary = data.get("heat", {})
	heat.restore(saved_heat, String(recipe.cook_style), float(recipe.perfect_zone_width), game.cooking_time_scale)
	cook_restored.emit()
