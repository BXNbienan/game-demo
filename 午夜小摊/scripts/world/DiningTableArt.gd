@tool
extends Node2D

const Art := preload("res://scripts/world/shop_interior.gd")

@export var is_stool := false
@export var stool_color := Color("#aa8156")

func _draw() -> void:
	if is_stool:
		Art.draw_stool(self, Vector2(0, -6), stool_color)
	else:
		var size := GameData.SHOP_TABLE_SIZE
		Art.dining_table(self, Rect2(-size.x * 0.5, -size.y, size.x, size.y))
