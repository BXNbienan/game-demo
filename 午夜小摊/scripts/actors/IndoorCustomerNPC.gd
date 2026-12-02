extends "res://scripts/actors/customer_actor.gd"

const Icons := preload("res://scripts/ui/DishIcons.gd")
const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
var _question_until := 0.0
var _shown_once := false
var _was_seated := false
var _sit_tween: Tween

func display(guest: Dictionary, target: bool) -> void:
	super.display(guest, target)
	var leaving := bool(guest.get("leaving", false))
	var seated: bool = guest.arrived and int(guest.seat_id) >= 0 and not leaving
	if _shown_once and seated and not _was_seated:
		_body_lift = -5.0
		_sit_tween = create_tween()
		_sit_tween.tween_property(self, "_body_lift", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	elif not seated and is_instance_valid(_sit_tween):
		_sit_tween.kill()
		_body_lift = 0.0
	_was_seated = seated
	_shown_once = true
	if leaving:
		modulate.a = float(guest.exit_fade)

func flash_question() -> void:
	_question_until = _walk_clock + 1.3

func _draw() -> void:
	if _guest.is_empty():
		return
	if _target:
		for i in range(-7, 8):
			var y := roundf(sqrt(maxf(0.0, 1.0 - pow(i / 8.0, 2))) * 3.0)
			draw_rect(Rect2(i, y, 1, 1), Retro.GOLD_TEXT)
			draw_rect(Rect2(i, -y, 1, 1), Retro.GOLD_TEXT)
	super._draw()
	if _guest.get("leaving", false):
		var time := float(_guest.feedback_time)
		if time > 0.0:
			_caption(String(_guest.feedback), -34.0 - (1.65 - time) * 12.0, Color("#fff0d6"), 8)
		return
	if not _guest.arrived:
		return
	if _guest.location == NightOrderManager.Location.INDOOR_SEATED:
		if is_instance_valid(_sit_tween) and _sit_tween.is_running():
			return
		if _walk_clock < _question_until:
			_caption("?", -39, Retro.GOLD_TEXT, 12)
		else:
			_order_bubble()
	elif _guest.location == NightOrderManager.Location.INDOOR_WAITING_SEAT:
		_caption("等位", -34, Retro.GOLD_TEXT, 7)
	elif _guest.location == NightOrderManager.Location.EATING:
		var bite := int(_walk_clock * 6.0) % 3
		draw_rect(Rect2(2 + bite * 2, -14 - bite, 2, 2), Color("#f6d78e"))

func _order_bubble() -> void:
	var center_y := -47.0 if not _target else -55.0
	var box := Rect2(-13, center_y, 26, 23)
	draw_style_box(Retro.box("plaque"), box)
	draw_rect(Rect2(-2, box.end.y - 1, 4, 3), Retro.OUTLINE)
	draw_texture_rect(Icons.icon(String(_guest.recipe_id)), Rect2(-10, center_y - 1, 20, 20), false)
	var fraction := clampf(float(_guest.patience) / float(_guest.max_patience), 0.0, 1.0)
	var warm := Color("#e4b447")
	var bar := warm.lerp(Color("#7ca45f"), (fraction - 0.5) * 2.0) if fraction > 0.5 else Color("#bc3a2c").lerp(warm, fraction * 2.0)
	draw_rect(Rect2(-10, center_y + 17, 20, 3), Color("#23150e"))
	draw_rect(Rect2(-10, center_y + 17, ceilf(20.0 * fraction), 3), bar)

func _caption(label: String, y: float, ink: Color, text_size: int) -> void:
	var font: Font = _game_font()
	var width := ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x) + 8.0
	draw_style_box(Retro.box("plaque"), Rect2(-width * 0.5, roundf(y), width, text_size + 5))
	draw_string(font, Vector2(-width * 0.5, roundf(y) + text_size), label, HORIZONTAL_ALIGNMENT_CENTER, width, text_size, ink)

func _game_font() -> Font:
	var main := get_tree().current_scene
	if main != null and main.get("chinese_ui_font") is Font:
		return main.chinese_ui_font
	return ThemeDB.fallback_font
