class_name RedSealBadge
extends Control
## 盖章和文字由代码绘制。方印可选竖排，圆印适合 HUD。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")

@export var seal_text: String = "大吉":
	set(value):
		seal_text = value.left(2)
		queue_redraw()
@export var vertical := false:
	set(value):
		vertical = value
		queue_redraw()
@export var round_seal := false:
	set(value):
		round_seal = value
		queue_redraw()
@export_range(-20.0, 20.0, 0.5) var tilt_degrees := -4.0

var _stamp: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(_center_pivot)
	_center_pivot()
	rotation_degrees = tilt_degrees

func _center_pivot() -> void:
	pivot_offset = size * 0.5

func play_stamp_anim() -> void:
	reset_stamp()
	show()
	scale = Vector2(2, 2)
	self_modulate.a = 0.0
	_stamp = create_tween().set_parallel(true)
	_stamp.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_stamp.tween_property(self, "self_modulate:a", 1.0, 0.18)
	_stamp.chain().tween_callback(_play_stamp_sfx)
	_stamp.chain().tween_property(self, "rotation_degrees", tilt_degrees + 4.0, 0.045)
	_stamp.chain().tween_property(self, "rotation_degrees", tilt_degrees - 2.0, 0.05)
	_stamp.chain().tween_property(self, "rotation_degrees", tilt_degrees, 0.06)

func _play_stamp_sfx() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("stamp", 1.0, 0.0, 40)

func reset_stamp() -> void:
	if _stamp != null:
		_stamp.kill()
		_stamp = null
	scale = Vector2.ONE
	self_modulate.a = 1.0
	rotation_degrees = tilt_degrees

func _draw() -> void:
	var w := floori(size.x)
	var h := floori(size.y)
	if w < 7 or h < 7:
		return
	if round_seal:
		_disc(w, h, 0, Retro.SEAL)
		_disc(w, h, 2, Retro.SEAL_TEXT)
		_disc(w, h, 3, Retro.SEAL)
	else:
		draw_rect(Rect2(0, 1, w, h - 2), Retro.SEAL)
		draw_rect(Rect2(1, 0, w - 2, h), Retro.SEAL)
		draw_rect(Rect2(2, 2, w - 4, h - 4), Retro.SEAL_TEXT, false, 1, false)
	for point in [Vector2(1, floorf(h * 0.33)), Vector2(w - 2, floorf(h * 0.65)),
			Vector2(floorf(w * 0.28), 1), Vector2(floorf(w * 0.67), h - 2)]:
		draw_rect(Rect2(point, Vector2.ONE), Color(Retro.SEAL_TEXT, 0.55))
	var font := Retro.font_for(self)
	var rows := seal_text.length() if vertical else 1
	var cols := 1 if vertical else maxi(1, seal_text.length())
	var font_size := maxi(5, mini((w - 5) / cols, (h - 4) / maxi(1, rows)))
	var ascent := font.get_ascent(font_size)
	var height := font.get_height(font_size)
	var line_height := mini(font_size + 1, floori(height))
	var y := (h - height - (rows - 1) * line_height) * 0.5 + ascent
	for row in range(rows):
		var value := seal_text.substr(row, 1) if vertical else seal_text
		draw_string(font, Vector2(0, roundf(y + row * line_height)), value, HORIZONTAL_ALIGNMENT_CENTER, w,
			font_size, Retro.SEAL_TEXT)

func _disc(w: int, h: int, inset: int, color: Color) -> void:
	var radius_x := w * 0.5 - inset
	var radius_y := h * 0.5 - inset
	for y in range(inset, h - inset):
		var height := (y + 0.5 - h * 0.5) / radius_y
		var half_width := radius_x * sqrt(maxf(0.0, 1.0 - height * height))
		var left := ceili(w * 0.5 - half_width - 0.5)
		draw_rect(Rect2(left, y, w - 2 * left, 1), color)
