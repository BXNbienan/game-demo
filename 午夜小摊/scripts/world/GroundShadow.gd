@tool
class_name GroundShadow
extends Node2D
## 挂在物体脚底。以实心像素横条画椭圆，也可切换为矩形落影。

@export var radii := Vector2i(8, 3):
	set(value):
		radii = Vector2i(maxi(1, value.x), maxi(1, value.y))
		queue_redraw()
@export var tint := Color(0.1, 0.08, 0.14, 0.32):
	set(value):
		tint = value
		queue_redraw()
@export var rectangular := false:
	set(value):
		rectangular = value
		queue_redraw()

func _ready() -> void:
	z_index = -1

func _draw() -> void:
	if rectangular:
		draw_rect(Rect2(-Vector2(radii), Vector2(radii * 2)), tint)
		return
	for y in range(-radii.y, radii.y):
		var height := (float(y) + 0.5) / radii.y
		var half := maxi(1, roundi(radii.x * sqrt(1.0 - height * height)))
		draw_rect(Rect2(-half, y, half * 2, 1), tint)
