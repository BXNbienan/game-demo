@tool
extends Marker2D
## Seat IDs combine the table's stable ID and this local slot number.

@export_range(0, 1) var slot := 0
@export_enum("down", "up", "left", "right") var facing := "down"

@onready var dish_anchor: Marker2D = $DishAnchor
@onready var serve_point: Marker2D = $ServePoint
