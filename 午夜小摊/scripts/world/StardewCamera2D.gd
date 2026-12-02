class_name StardewCamera2D
extends Camera2D
## Camera2D 的 zoom 使用视口逻辑像素。窗口的 Canvas Items 缩放由 Godot 另行乘上。

@export_range(1, 128, 1) var tile_pixel_size := 16
@export_range(8.0, 60.0, 0.5) var visible_columns := 30.0
@export var map_layer: TileMapLayer

var _map_bounds := Rect2i()

func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 6.0
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	process_physics_priority = 20
	limit_smoothed = false
	get_viewport().size_changed.connect(_fit_bounds)
	RenderingServer.frame_pre_draw.connect(_align_canvas)
	make_current()
	if is_instance_valid(map_layer):
		set_map_layer(map_layer)

## map_rect 使用世界像素。程序生成的地图直接传入地图外框。
func set_map_bounds(map_rect: Rect2i) -> void:
	if not map_rect.has_area():
		return
	_map_bounds = map_rect
	limit_left = _map_bounds.position.x
	limit_top = _map_bounds.position.y
	limit_right = _map_bounds.end.x
	limit_bottom = _map_bounds.end.y
	_fit_bounds()

## 正交 TileMapLayer 的 used rect 是格坐标，map_to_local 返回格中心。
func set_map_layer(layer: TileMapLayer) -> void:
	if not is_instance_valid(layer) or layer.tile_set == null:
		return
	var used := layer.get_used_rect()
	if not used.has_area():
		return
	map_layer = layer
	var cell_size := Vector2(layer.tile_set.tile_size)
	var last := used.end - Vector2i.ONE
	var low := layer.map_to_local(used.position) - cell_size * 0.5
	var high := layer.map_to_local(last) + cell_size * 0.5
	var bounds := Rect2(layer.to_global(low), Vector2.ZERO)
	for corner in [Vector2(high.x, low.y), Vector2(low.x, high.y), high]:
		bounds = bounds.expand(layer.to_global(corner))
	tile_pixel_size = maxi(1, roundi(layer.to_global(low + Vector2(cell_size.x, 0)).distance_to(layer.to_global(low))))
	var top_left := Vector2i(bounds.position.floor())
	set_map_bounds(Rect2i(top_left, Vector2i(bounds.end.ceil()) - top_left))

func _fit_bounds() -> void:
	if not _map_bounds.has_area():
		return
	var view := get_viewport_rect().size
	var ideal := view.x / (visible_columns * tile_pixel_size)
	var fill := maxf(view.x / _map_bounds.size.x, view.y / _map_bounds.size.y)
	zoom = Vector2.ONE * maxf(ideal, fill)
	snap_to_target()

func snap_to_target() -> void:
	align()
	reset_smoothing()
	reset_physics_interpolation()
	force_update_scroll()
	_align_canvas()

func _align_canvas() -> void:
	if not is_current() or not _map_bounds.has_area():
		return
	var view := get_viewport()
	var canvas := view.canvas_transform
	# Align the interpolated camera once before drawing, in window pixels.
	# Rounding in canvas units would make every step three pixels at 1440×810.
	var output_scale := view.get_stretch_transform().get_scale()
	var coverage := get_viewport_rect().size
	var lower := coverage - Vector2(_map_bounds.end) * zoom
	var upper := -Vector2(_map_bounds.position) * zoom
	# 偏移也走限制，出锅 Shake 在地图边缘不会露出空白。
	var snapped := ((canvas.origin * output_scale).round() / output_scale).clamp(lower, upper)
	if not canvas.origin.is_equal_approx(snapped):
		canvas.origin = snapped
		view.canvas_transform = canvas
