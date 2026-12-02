extends Node2D

func set_foot_active(active: bool) -> void:
	$Foot.collision_layer = 1 if active else 0

func foot_rect() -> Rect2:
	var foot: CollisionShape2D = $Foot/CollisionShape2D
	var shape: RectangleShape2D = foot.shape
	return Rect2(foot.global_position - shape.size * 0.5, shape.size)

func _draw() -> void:
	draw_set_transform(Vector2(0,-4))
	draw_rect(Rect2(-8, 2, 16, 3), Color("#50382a", 0.66))
	draw_rect(Rect2(-6, -1, 12, 5), Color("#3e4e48"))
	draw_rect(Rect2(-4, -2, 8, 3), Color("#81978d"))
	draw_rect(Rect2(-2, -9, 4, 9), Color("#405f6c"))
	draw_rect(Rect2(-6, -11, 12, 4), Color("#57798c"))
	draw_rect(Rect2(-5, -11, 10, 1), Color("#bbddd0"))
	draw_rect(Rect2(-6, -8, 2, 2), Color("#182d43"))
	draw_rect(Rect2(4, -8, 2, 2), Color("#182d43"))
