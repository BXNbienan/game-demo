extends Node2D
## 料理台的全部颜色、像素形状与动画。可在 Inspector 给三种锅具换贴图。

@export var grill_texture: Texture2D
@export var pot_texture: Texture2D
@export var pan_texture: Texture2D

@onready var rig: Node2D = $Rig
@onready var cookware: Node2D = $Rig/Cookware
@onready var ingredients: Node2D = $Rig/Ingredients
@onready var steam: CPUParticles2D = $Rig/Steam
@onready var product: Node2D = $Product
@onready var floating_text: Label = $FloatingFeedback
@onready var perfect_seal: Control = $PerfectSeal

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const SIZE := Vector2(270, 76)
const RIG_HOME := Vector2(136, 50)
const PRODUCT_HOME := Vector2(136, 37)

var _style := "grill"
var _food := Color("#dba96c")
var _active := false
var _clock := 0.0
var _motion: Tween
var _finish_motion: Tween
var _grade := 0

func _ready() -> void:
	cookware.draw.connect(_paint_cookware)
	ingredients.draw.connect(_paint_ingredients)
	product.draw.connect(_paint_product)
	var pixel := Image.create_empty(3, 3, false, Image.FORMAT_RGBA8)
	pixel.fill(Color.WHITE)
	steam.texture = ImageTexture.create_from_image(pixel)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color("#e8efce", 0.65), Color("#cadbd2", 0.42), Color("#9cbdcd", 0.0)])
	steam.color_ramp = ramp
	reset_effects()

func setup_dish(style: String, food: Color, active: bool) -> void:
	if style != _style or food != _food:
		_style = style
		_food = food
		cookware.queue_redraw()
		ingredients.queue_redraw()
		steam.color = Color("#e8ecff") if style == "pot" else Color("#efcca0")
	if active != _active:
		_active = active
		steam.emitting = active and is_visible_in_tree()
		ingredients.visible = active
		queue_redraw()
		cookware.queue_redraw()

func _process(delta: float) -> void:
	steam.emitting = _active and is_visible_in_tree()
	if _active and is_visible_in_tree():
		_clock += delta
		queue_redraw()
		if _style == "pot":
			cookware.queue_redraw()

func reset_effects() -> void:
	if _motion != null:
		_motion.kill()
	if _finish_motion != null:
		_finish_motion.kill()
	product.hide()
	floating_text.hide()
	perfect_seal.reset_stamp()
	perfect_seal.hide()
	ingredients.visible = _active
	rig.position = RIG_HOME
	ingredients.position = Vector2.ZERO
	ingredients.rotation = 0.0
	ingredients.scale = Vector2.ONE

func drop_in(time_scale: float = 1.0) -> void:
	reset_effects()
	ingredients.position = Vector2(-15, -34)
	ingredients.show()
	_motion = create_tween().set_trans(Tween.TRANS_QUAD)
	_motion.set_speed_scale(1.0 / time_scale)
	_motion.tween_property(ingredients, "position", Vector2(-5, -11), 0.21).set_ease(Tween.EASE_IN)
	_motion.tween_property(ingredients, "position", Vector2.ZERO, 0.17).set_ease(Tween.EASE_OUT)

func flip(time_scale: float = 1.0) -> void:
	if _motion != null:
		_motion.kill()
	_motion = create_tween()
	_motion.set_speed_scale(1.0 / time_scale)
	_motion.set_parallel(true)
	_motion.tween_property(rig, "position", RIG_HOME + Vector2(0, -7), 0.11)
	_motion.tween_property(ingredients, "position", Vector2(6, -27), 0.13)
	_motion.tween_property(ingredients, "rotation", PI * 0.85, 0.15)
	_motion.chain().tween_property(rig, "position", RIG_HOME, 0.16)
	_motion.parallel().tween_property(ingredients, "position", Vector2.ZERO, 0.16)
	_motion.parallel().tween_property(ingredients, "rotation", TAU, 0.16)
	_motion.chain().tween_property(ingredients, "rotation", 0.0, 0.0)

func show_product(grade: int, line: String) -> void:
	reset_effects()
	_grade = grade
	ingredients.hide()
	product.position = PRODUCT_HOME + Vector2(0, 9)
	product.show()
	product.queue_redraw()
	floating_text.text = line
	floating_text.position = Vector2(8, 13)
	floating_text.modulate = Color("#ffe390") if grade >= 2 else (Color("#ffac93") if grade < 0 else Color("#b9ebc4"))
	floating_text.show()
	if grade >= 2:
		perfect_seal.play_stamp_anim()
	_finish_motion = create_tween()
	_finish_motion.tween_property(product, "position", PRODUCT_HOME + Vector2(0, -13), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_finish_motion.parallel().tween_property(floating_text, "position:y", 2.0, 0.45)
	_finish_motion.chain().tween_property(product, "position", PRODUCT_HOME, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_finish_motion.chain().tween_interval(1.0)
	_finish_motion.chain().tween_property(floating_text, "modulate:a", 0.0, 0.28)
	_finish_motion.parallel().tween_property(perfect_seal, "self_modulate:a", 0.0, 0.28)
	_finish_motion.chain().tween_callback(floating_text.hide)
	_finish_motion.chain().tween_callback(product.hide)
	_finish_motion.chain().tween_callback(perfect_seal.hide)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Retro.OUTLINE)
	draw_rect(Rect2(2, 2, 266, 50), Color("#785637"))
	for row in range(3):
		for col in range(-1, 10):
			var left := maxi(2, 2 + col * 30 + (row % 2) * 15)
			var right := mini(268, 2 + (col + 1) * 30 + (row % 2) * 15)
			if right - left > 1:
				draw_rect(Rect2(left, 3 + row * 16, right - left - 1, 15),
					Color("#9D7650") if (row + col) % 3 == 0 else Color("#8B6545"))
	draw_rect(Rect2(2, 51, 266, 22), Color("#6C422B"))
	draw_rect(Rect2(2, 51, 266, 3), Color("#BA8657"))
	draw_rect(Rect2(2, 71, 266, 3), Retro.PLAQUE)
	for x in range(8, 266, 21):
		draw_rect(Rect2(x, 56 + (x % 4) * 3, 12, 1), Color("#845639"))
	_paint_props()
	_block(self, Rect2(83, 63, 106, 8), "#30231C")
	_block(self, Rect2(87, 48, 98, 21), "#5F4E46")
	_block(self, Rect2(87, 48, 98, 3), "#977C63")
	_block(self, Rect2(90, 54, 92, 12), "#41352C")
	_block(self, Rect2(95, 66, 75, 2), "#635247")
	_block(self, Rect2(172, 58, 6, 6), "#B78A61")
	_block(self, Rect2(174, 59, 2, 3), "#F1BB79")
	_block(self, Rect2(104, 55, 63, 10), "#271D19")
	if _active:
		for i in range(8):
			var height := 3 + posmod(floori(_clock * 18.0) + i * 7, 6)
			var x := 110 + i * 7
			_block(self, Rect2(x, 62 - height, 5, height), "#bd5236")
			_block(self, Rect2(x + 1, 63 - height, 3, maxi(1, height - 2)), "#f4a14d")
			_block(self, Rect2(x + 2, 61, 1, 2), "#ffe290")
	else:
		_block(self, Rect2(126, 60, 19, 2), "#6F402B")
	draw_rect(Rect2(Vector2.ONE, SIZE - Vector2(2, 2)), Retro.BEVEL, false, 1.0)

func _paint_props() -> void:
	_block(self, Rect2(15, 12, 53, 3), "#B88D62")
	_block(self, Rect2(17, 15, 48, 2), "#4F3C36")
	_block(self, Rect2(27, 17, 2, 12), "#B2A08E")
	_block(self, Rect2(23, 28, 9, 4), "#94A19C")
	_block(self, Rect2(49, 17, 2, 13), "#AD8F6F")
	_block(self, Rect2(46, 28, 7, 8), "#BF906D")
	_block(self, Rect2(23, 57, 39, 12), "#382A25")
	_block(self, Rect2(24, 55, 37, 12), "#A36E48")
	_block(self, Rect2(27, 57, 31, 7), "#C08A55")
	for i in range(5):
		_block(self, Rect2(30 + i * 5, 58 + (i % 2) * 2, 4, 3), "#97B270" if i % 2 == 0 else "#DAAD76")
	for i in range(3):
		var x := 213 + i * 13
		var y := 43 - (i % 2) * 6
		_block(self, Rect2(x, y, 9, 17 + (i % 2) * 6), "#3c3335")
		_block(self, Rect2(x + 1, y + 4, 7, 11 + (i % 2) * 6), ["#a6734d", "#bc8d55", "#7a936e"][i])
		_block(self, Rect2(x, y, 9, 3), "#c89762")
		_block(self, Rect2(x + 2, y + 8, 5, 4), "#e4bd83")

func _paint_cookware() -> void:
	var replacement := grill_texture
	if _style == "pot":
		replacement = pot_texture
	elif _style == "pan":
		replacement = pan_texture
	if replacement != null:
		cookware.draw_texture(replacement, Vector2(0, -12) - replacement.get_size() * 0.5)
		return
	match _style:
		"pot":
			_block(cookware, Rect2(-38, -15, 76, 6), "#181d29")
			_block(cookware, Rect2(-28, -21, 56, 27), "#191f29")
			_block(cookware, Rect2(-25, -16, 50, 19), "#586571")
			_block(cookware, Rect2(-22, -5, 44, 7), "#454b57")
			_block(cookware, Rect2(-29, -22, 58, 8), "#98a2a2")
			_block(cookware, Rect2(-24, -20, 48, 4), "#ad734b" if _active else "#424753")
			_block(cookware, Rect2(-22, -12, 2, 11), "#848f93")
			if _active:
				var bubbles := floori(_clock * 11.0)
				for i in range(4):
					cookware.draw_rect(Rect2(-21 + posmod(bubbles * 3 + i * 11, 39), -19 + i % 2, 2, 1), Color("#ffd39b"))
		"pan":
			_block(cookware, Rect2(19, -11, 41, 7), "#1d222d")
			_block(cookware, Rect2(34, -10, 25, 3), "#ad7954")
			_block(cookware, Rect2(-30, -18, 60, 15), "#222735")
			_block(cookware, Rect2(-26, -21, 52, 16), "#839098")
			_block(cookware, Rect2(-24, -19, 48, 11), "#343741")
			_block(cookware, Rect2(-19, -16, 39, 6), "#4b4442")
			_block(cookware, Rect2(-26, -8, 52, 4), "#62616c")
		_:
			_block(cookware, Rect2(-35, -18, 70, 15), "#1d222b")
			_block(cookware, Rect2(-32, -19, 64, 13), "#555862")
			for i in range(9):
				_block(cookware, Rect2(-28 + i * 7, -19, 2, 12), "#a1a3a3")
			_block(cookware, Rect2(-34, -7, 68, 4), "#73707b")
			_block(cookware, Rect2(-41, -14, 8, 4), "#849493")
			_block(cookware, Rect2(33, -14, 8, 4), "#849493")

func _paint_ingredients() -> void:
	for i in range(3):
		var p := Vector2(-13 + i * 12, -19 + i % 2 * 3)
		ingredients.draw_rect(Rect2(p, Vector2(9, 5)), _food.darkened(0.27))
		ingredients.draw_rect(Rect2(p + Vector2(1, -1), Vector2(7, 4)), _food)
		ingredients.draw_rect(Rect2(p + Vector2(2, -1), Vector2(4, 1)), _food.lightened(0.29))

func _paint_product() -> void:
	_block(product, Rect2(-29, 14, 58, 5), "#251f28")
	_block(product, Rect2(-31, 8, 62, 8), "#c5cac0")
	_block(product, Rect2(-26, 8, 52, 5), "#f8ecd5")
	var cooked := _food.darkened(0.63) if _grade < 0 else _food.lightened(0.10)
	if _style == "pot":
		_block(product, Rect2(-17, -13, 34, 22), "#725044")
		_block(product, Rect2(-16, -14, 32, 7), "#e4ae72")
		_block(product, Rect2(-13, -12, 26, 4), "#a5684a")
		product.draw_rect(Rect2(-9, -12, 17, 2), cooked)
		_block(product, Rect2(-12, 1, 24, 5), "#965c4a")
	elif _style == "pan":
		for i in range(3):
			var x := -20 + i * 13
			_block(product, Rect2(x, -7 + i % 2 * 3, 12, 14), "#5b6344")
			product.draw_rect(Rect2(x + 1, -6 + i % 2 * 3, 10, 6), cooked)
	else:
		for i in range(5):
			var width := 7 + i * 6
			product.draw_rect(Rect2(-floori(width * 0.5), -13 + i * 4, width, 4), cooked)
		_block(product, Rect2(-9, -1, 18, 9), "#424538")

func _block(target: CanvasItem, rect: Rect2, color: String) -> void:
	target.draw_rect(rect, Color(color))
