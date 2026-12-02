extends Control
## 单条短消息。新事件替换旧消息，停留 2 秒后上浮淡出。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const HOLD_SECONDS := 2.0
const FADE_SECONDS := 0.24
const MAX_WIDTH := 306.0
const FONT_SIZE := 9

var message := ""
var _warning := false
var _age := 0.0

func _ready() -> void:
	hide()

func show_message(text: String, warning: bool = false) -> void:
	if text.strip_edges().is_empty():
		return
	message = text.replace("\n", " ").strip_edges()
	_warning = warning
	_age = 0.0
	modulate.a = 1.0
	show()
	queue_redraw()

func dismiss() -> void:
	message = ""
	hide()

func _process(delta: float) -> void:
	if message.is_empty():
		return
	_age += delta
	if _age >= HOLD_SECONDS + FADE_SECONDS:
		dismiss()
	else:
		modulate.a = 1.0 - clampf((_age - HOLD_SECONDS) / FADE_SECONDS, 0.0, 1.0)
		queue_redraw()

func _draw() -> void:
	if message.is_empty():
		return
	var fade := clampf((_age - HOLD_SECONDS) / FADE_SECONDS, 0.0, 1.0)
	var font := Retro.font_for(self)
	var label := message
	while font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x > MAX_WIDTH - 16:
		label = label.left(label.length() - (2 if label.ends_with("…") else 1)) + "…"
	var width := ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x) + 16
	var box := Rect2(roundf((size.x - width) * 0.5), 34 - roundf(fade * 2.0), width, 14)
	draw_style_box(Retro.box("plaque"), box)
	if _warning:
		draw_rect(Rect2(box.position + Vector2(2, 3), Vector2(3, 8)), Retro.SEAL)
	draw_string(font, box.position + Vector2(8, 10), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Retro.GOLD_TEXT)
