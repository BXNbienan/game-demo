extends Control
## 在农场角落查看今晚将生效的、昨夜已经预告过的风向。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")

var _game: Node2D
var _button: Button
var _card: Control

func bind_game(game: Node2D) -> void:
	_game = game
	_button = Button.new()
	_button.position = Vector2(428, 32)
	_button.focus_mode = Control.FOCUS_NONE
	_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_button.text = "预告"
	_button.add_theme_font_size_override("font_size", 8)
	_button.pressed.connect(_toggle)
	add_child(_button)
	_button.size = Vector2(44, 14)
	_card = Control.new()
	_card.position = Vector2(215, 50)
	_card.size = Vector2(257, 58)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.hide()
	_card.draw.connect(_draw_card)
	add_child(_card)
	hide()

func _process(_delta: float) -> void:
	if not is_instance_valid(_game):
		return
	visible = _game.room == "farm" and _game.world_prompts_allowed() and not String(_game.daily_forecast.current.get("event", "")).is_empty()
	if not visible:
		_card.hide()
	elif _card.visible:
		_card.queue_redraw()

func _toggle() -> void:
	_card.visible = not _card.visible
	_card.queue_redraw()

func _draw_card() -> void:
	var data: Dictionary = _game.daily_forecast.describe(_game.daily_forecast.current, _game.reputation)
	Retro.sheet(_card, Rect2(Vector2.ZERO, _card.size), 15)
	_line("今晚 " + data.weather + "  ·  " + data.title, 18, Retro.GOLD_TEXT)
	_line(data.change + " · " + data.dishes, 35, Retro.INK)
	_line("建议多种  " + (data.crops if not String(data.crops).is_empty() else "已解锁的日常作物"), 48, Retro.JADE_INK)

func _line(value: String, y: float, color: Color) -> void:
	_card.draw_string(Retro.font_for(self), Vector2(12, y), value, HORIZONTAL_ALIGNMENT_LEFT, 233, 9, color)
