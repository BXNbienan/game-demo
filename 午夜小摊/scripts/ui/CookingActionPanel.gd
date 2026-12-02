extends Control
## 只负责料理台的显示和点选。制作、火候、库存及定价仍由经营系统维护。

signal recipe_selected(index: int)

const Heat = preload("res://scripts/systems/CookingHeat.gd")
const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const ROW_TOP := 30
const ROW_HEIGHT := 18
const LIST_WIDTH := 156
const TEXT := Retro.INK
const MUTED := Retro.MUTED
const GOLD := Retro.RED_INK
const GREEN := Retro.JADE_INK
const RED := Retro.RED_INK
const STYLE_NAMES := {"grill": "炙烤 · 烤网", "pot": "慢煮 · 汤锅", "pan": "爆炒 · 平底锅"}

@onready var stage: Node2D = $Stage
var _game: Node2D
var _shake: Tween
var _camera_origin := Vector2.ZERO

func bind_game(game: Node2D) -> void:
	_game = game
	recipe_selected.connect(_game.select_kitchen_dish)
	_game.cooking.cook_started.connect(_on_started)
	_game.cooking.cook_flipped.connect(_on_flipped)
	_game.cooking.cook_finished.connect(_on_finished)
	_game.cooking.cook_restored.connect(_on_restored)
	_sync()

func _process(_delta: float) -> void:
	if is_instance_valid(_game):
		_sync()
		if visible:
			queue_redraw()

func _sync() -> void:
	visible = _game.kitchen_panel_visible()
	var cooking: bool = _game.cooking_item >= 0
	var index: int = _game.cooking_item if cooking else _game.selected_item
	_show_recipe(index, cooking)

func _show_recipe(index: int, active: bool) -> void:
	var recipe: Dictionary = _game.item_data(index)
	var color := Color("#d4b376")
	if not recipe.produce.is_empty():
		color = GameData.FARM_CROPS[int(recipe.produce[0])].color
	stage.setup_dish(String(recipe.cook_style), color, active)

func _on_started(index: int) -> void:
	_show_recipe(index, true)
	stage.drop_in(_game.cooking_time_scale)

func _on_flipped(_grade: int) -> void:
	if _game.kitchen_panel_visible():
		stage.flip(_game.cooking_time_scale)

func _on_finished(index: int, grade: int, servings: int) -> void:
	if not _game.kitchen_panel_visible():
		return
	_show_recipe(index, false)
	var result: String = _game.cooking.grade_feedback(grade)
	if servings == 2:
		result += " · ×2 份"
	stage.show_product(grade, result)
	_shake_screen()

func _on_restored() -> void:
	stage.reset_effects()
	_reset_shake()

func _shake_screen() -> void:
	_reset_shake()
	_camera_origin = _game.camera.offset
	_shake = create_tween()
	for displacement in [Vector2(2, -1), Vector2(-2, 1), Vector2(1, 0), Vector2.ZERO]:
		_shake.tween_property(_game.camera, "offset", _camera_origin + displacement, 0.045)

func _reset_shake() -> void:
	if _shake != null and _shake.is_running():
		_shake.kill()
		_game.camera.offset = _camera_origin

func _gui_input(event: InputEvent) -> void:
	if not is_instance_valid(_game):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position
		var row_count: int = _game.dish_page_end() - _game.dish_page_start()
		if Rect2(9, ROW_TOP, LIST_WIDTH - 4, ROW_HEIGHT * row_count).has_point(point):
			recipe_selected.emit(_game.dish_page_start() + floori((point.y - ROW_TOP) / ROW_HEIGHT))
			accept_event()

func _draw() -> void:
	if not is_instance_valid(_game):
		return
	Retro.sheet(self, Rect2(Vector2.ZERO, size), 20)
	draw_rect(Rect2(163, 30, 1, 109), Retro.RULE)
	_text("料理台", Vector2(14, 22), 13, Retro.GOLD_TEXT)
	var label := "菜谱  /  预计售价"
	_text(label, Vector2(60, 21), 8, Retro.SEAL_TEXT)
	_text("%d/%d" % [_game.dish_page + 1, _game.dish_page_count()], Vector2(132, 21), 8, Retro.SEAL_TEXT, 21, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_recipes()
	_draw_controls()

func _draw_recipes() -> void:
	var start: int = _game.dish_page_start()
	for index in range(start, _game.dish_page_end()):
		var recipe: Dictionary = _game.item_data(index)
		var row_y := ROW_TOP + (index - start) * ROW_HEIGHT
		var selected: bool = index == _game.selected_item
		var unlocked := GameConfig.is_unlocked(recipe, _game.reputation)
		var fill := Retro.RECESS if selected else Color("#EADBC2") if index % 2 == 0 else Retro.PAPER
		draw_rect(Rect2(9, row_y, LIST_WIDTH - 4, ROW_HEIGHT - 1), fill)
		if selected:
			draw_rect(Rect2(9, row_y, 2, ROW_HEIGHT - 1), Retro.SEAL)
		_text(str(index - start + 1), Vector2(14, row_y + 8), 8, GOLD if selected else MUTED)
		_text(String(recipe.name), Vector2(25, row_y + 8), 9, TEXT if unlocked else MUTED)
		var price := roundi(_game.serve.price_for(String(recipe.id), _game.next_serving_quality(index)))
		_text("¥%d" % price, Vector2(127, row_y + 8), 8, GOLD if unlocked else MUTED, 26, HORIZONTAL_ALIGNMENT_RIGHT)
		var stock: int = _game.stock[index]
		var status := "库存 %d" % stock if unlocked else "口碑 %d" % recipe.unlock_reputation
		_text(status, Vector2(90, row_y + 8), 8, GREEN if stock > 0 else MUTED, 35, HORIZONTAL_ALIGNMENT_RIGHT)
		var x := 15.0
		for row: Dictionary in _game.cooking.ingredient_rows(index):
			var ingredient := "%s×%d" % [row.name, row.amount]
			var available := int(row.available) >= int(row.amount)
			x += _text(ingredient, Vector2(x, row_y + 16), 8, TEXT if available else Color("#8C7863")) + 4.0

func _draw_controls() -> void:
	var cooking: bool = _game.cooking_item >= 0
	var index: int = _game.cooking_item if cooking else _game.selected_item
	var recipe: Dictionary = _game.item_data(index)
	var style := String(recipe.cook_style)
	var heat: RefCounted = _game.cooking.heat
	var hold_target: float = heat.gold_hold_target() if cooking else Heat.GOLD_HOLD_SECONDS
	_text(String(recipe.name), Vector2(170, 22), 11, Retro.GOLD_TEXT)
	var boost: bool = heat.hot if cooking else _game.cooking.hot_ready
	if boost:
		_text("手气火热", Vector2(279, 22), 9, Retro.GOLD_TEXT)
	_text(STYLE_NAMES[style], Vector2(325, 21), 9, Retro.SEAL_TEXT, 109, HORIZONTAL_ALIGNMENT_RIGHT)
	if not cooking:
		if not GameConfig.is_unlocked(recipe, _game.reputation):
			_text("口碑 %d 解锁" % recipe.unlock_reputation, Vector2(174, 125), 11, MUTED)
			return
		var double_stove: bool = _game.game_state.has_double_stove()
		if double_stove:
			hold_target *= _game.game_state.STOVE_TIME_SCALE
		var action := "Enter 1 份 · Shift+Enter 2 份" if double_stove else "Enter 开灶"
		_text(action, Vector2(174, 123), 10, GOLD)
		var weather_bonus: float = _game.daily_forecast.get_price_multiplier(String(recipe.id))
		if weather_bonus > 1.0:
			_text("风向溢价 +%d%%" % roundi((weather_bonus - 1.0) * 100.0), Vector2(320, 123),
				9, GREEN, 116, HORIZONTAL_ALIGNMENT_RIGHT)
		var hint := "金区轻点起锅，或长按稳火 %.2f 秒。" % hold_target if style == "pot" else "空格两次，一次%s，一次起锅。" % ("颠勺" if style == "pan" else "翻面")
		_text(hint, Vector2(174, 136), 9, MUTED, 263)
		return
	if heat.legacy:
		_text("锅里的菜快好了 · %.1f 秒" % _game.cooking_time_remaining, Vector2(174, 125), 10, MUTED)
		return
	var guide := ""
	if heat.lock > 0.0:
		guide = "食材入锅…" if heat.stage == 0 else "%s · 准备起锅" % _game.cooking.cooking_quality_label(heat.grade)
	elif style == "pot":
		guide = "稳火 %.2f / %.2f 秒" % [heat.gold_seconds, hold_target] if heat.held else "轻点起锅 / 长按稳火"
	else:
		var action := "颠勺" if style == "pan" else "翻面"
		guide = "1 / 2 · 空格%s" % action if heat.stage == 0 else "2 / 2 · 空格起锅"
	_text(guide, Vector2(174, 115), 8, GOLD)
	var time := "%.1f 秒" % _game.cooking_time_remaining
	if _game.cooking_batch_size == 2:
		time = "双灶 ×2 · " + time
	_text(time, Vector2(330, 115), 8, MUTED, 106, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_gauge(Rect2(174, 120, 261, 7), heat)
	if style == "pot" and heat.held:
		draw_style_box(Retro.box("well"), Rect2(174, 132, 261, 4))
		var filled := floorf(261 * minf(1.0, heat.gold_seconds / hold_target))
		if filled >= 2:
			draw_style_box(Retro.box("heat"), Rect2(174, 132, filled, 4))
	else:
		_text("标准", Vector2(253, 136), 8, GREEN)
		_text("完美", Vector2(294, 136), 8, GOLD)
		_text("焦糊", Vector2(416, 136), 8, RED)

func _draw_gauge(rect: Rect2, heat: RefCounted) -> void:
	draw_style_box(Retro.box("well"), rect.grow(2.0))
	draw_rect(rect, Color("#A54938"))
	var standard := Heat.STANDARD_HALF_WIDTH
	draw_rect(Rect2(rect.position + Vector2(roundf(rect.size.x * (0.5 - standard)), 0),
		Vector2(roundf(rect.size.x * 2.0 * standard), rect.size.y)), Color("#568567"))
	var gold: float = heat.gold_half_width()
	draw_rect(Rect2(rect.position + Vector2(roundf(rect.size.x * (0.5 - gold)), 0),
		Vector2(roundf(rect.size.x * 2.0 * gold), rect.size.y)), Retro.GOLD)
	var x := roundf(rect.position.x + rect.size.x * heat.cursor)
	draw_rect(Rect2(x - 2, rect.position.y - 2, 4, rect.size.y + 4), Retro.OUTLINE)
	draw_rect(Rect2(x - 1, rect.position.y - 2, 2, rect.size.y + 4), Retro.SEAL_TEXT)

func _text(value: String, point: Vector2, font_size: int, color: Color,
		width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var font := Retro.font_for(self)
	draw_string(font, point, value, align, width, font_size, color)
	return font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
