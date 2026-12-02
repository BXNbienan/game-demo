extends Node2D
## Owns dimensions, four edge bodies and the camera activation of an outdoor scene.

const Shadow := preload("res://scripts/world/GroundShadow.gd")
const EDGE_DEPTH := 24

@export_range(1, 128, 1) var tile_size: int = 16
@export var map_size_tiles: Vector2i = Vector2i(45, 30)
@export var show_zone_labels := false

@onready var ground: Node2D = $GroundLayer
@onready var sorting: Node2D = $WorldYSort

func _ready() -> void:
	y_sort_enabled = true
	sorting.y_sort_enabled = true
	var size := map_pixel_size()
	var edges: Array[Rect2] = [
		Rect2(-EDGE_DEPTH, -EDGE_DEPTH, size.x + 2 * EDGE_DEPTH, EDGE_DEPTH),
		Rect2(-EDGE_DEPTH, size.y, size.x + 2 * EDGE_DEPTH, EDGE_DEPTH),
		Rect2(-EDGE_DEPTH, 0, EDGE_DEPTH, size.y),
		Rect2(size.x, 0, EDGE_DEPTH, size.y),
	]
	var names := ["North", "South", "West", "East"]
	for i in range(edges.size()):
		var rectangle := RectangleShape2D.new()
		rectangle.size = edges[i].size
		var collider := CollisionShape2D.new()
		collider.shape = rectangle
		var wall := StaticBody2D.new()
		wall.name = names[i]
		wall.position = edges[i].get_center()
		wall.collision_layer = 0
		wall.collision_mask = 0
		wall.add_child(collider)
		$BoundaryWalls.add_child(wall)

func map_pixel_size() -> Vector2:
	return Vector2(map_size_tiles * tile_size)

func boundary_bodies() -> Array[Node]:
	return $BoundaryWalls.get_children()

func set_map_active(active: bool) -> void:
	visible = active
	for wall: StaticBody2D in boundary_bodies():
		wall.collision_layer = 1 if active else 0

func bind_camera(camera: Camera2D) -> void:
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	if camera.has_method("set_map_bounds"):
		# The project runs its Canvas Items viewport at 480×270, then multiplies by 3.
		camera.tile_pixel_size = tile_size
		camera.visible_columns = 30.0
		camera.set_map_bounds(Rect2i(Vector2i.ZERO, Vector2i(map_pixel_size())))
	else:
		var view := camera.get_viewport_rect().size
		var size := map_pixel_size()
		camera.zoom = Vector2.ONE * maxf(view.x / (30.0 * tile_size), maxf(view.x / size.x, view.y / size.y))
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = int(size.x)
		camera.limit_bottom = int(size.y)
		camera.reset_smoothing()

func add_sorted_prop(label: String, anchor: Vector2, paint: Callable, shadow_size := Vector2i.ZERO) -> Node2D:
	var prop := Node2D.new()
	prop.name = label
	prop.position = anchor
	sorting.add_child(prop, true)
	prop.draw.connect(func() -> void:
		prop.draw_set_transform(-anchor)
		paint.call(prop)
	)
	prop.queue_redraw()
	if shadow_size != Vector2i.ZERO:
		var shadow := Shadow.new()
		shadow.radii = shadow_size
		prop.add_child(shadow)
	return prop

func zone_label(area: Rect2, title: String) -> void:
	if not show_zone_labels:
		return
	ground.draw_rect(area.grow(-1), Color("#ffe0a8"), false, 1.0)
	ground.draw_string(ThemeDB.fallback_font, area.position + Vector2(4, 13), title,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#ffe0a8"))
