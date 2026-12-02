extends Node
## The grid uses the same physical furniture footprints and foot box as the player.

const CELL_PX := 8
const CELL := Vector2(CELL_PX, CELL_PX)
const HALF_CELL := CELL * 0.5

var _grid := AStarGrid2D.new()
var _bounds: Rect2
var _feet: Rect2
var _blocked: Array[Rect2] = []
var _grid_blocked: Array[Rect2] = []

func rebuild(size: Vector2, feet: Rect2, footprints: Array[Rect2]) -> void:
	_bounds = Rect2(Vector2.ZERO, size)
	_feet = feet
	_blocked.clear()
	_grid_blocked.clear()
	for rect in footprints:
		# Expand the obstacle into the space where the NPC foot origin cannot be.
		var blocked := Rect2(rect.position - feet.end, rect.size + feet.size)
		_blocked.append(blocked)
		_grid_blocked.append(blocked.grow(CELL_PX * 0.5))

	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((size / CELL).ceil()))
	_grid.cell_size = CELL
	_grid.offset = HALF_CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_grid.update()
	for y in range(_grid.region.size.y):
		for x in range(_grid.region.size.x):
			var id := Vector2i(x, y)
			var point := _grid.get_point_position(id)
			# Reserve half a cell of clearance so every cardinal edge also fits.
			_grid.set_point_solid(id, not _fits(point, _feet.grow(CELL_PX * 0.5), _grid_blocked))

func position_is_clear(point: Vector2) -> bool:
	return _fits(point, _feet, _blocked)

func get_walk_path(from_pos: Vector2, to_pos: Vector2) -> PackedVector2Array:
	if not position_is_clear(from_pos) or not position_is_clear(to_pos):
		return PackedVector2Array()
	if _segment_clear(from_pos, to_pos) and (is_equal_approx(from_pos.x, to_pos.x) or is_equal_approx(from_pos.y, to_pos.y)):
		return PackedVector2Array([to_pos])
	var start := _anchor(from_pos, 3, true)
	var finish := _anchor(to_pos, 3, true)
	if not _grid.is_in_boundsv(start) or not _grid.is_in_boundsv(finish):
		return PackedVector2Array()
	var cells := _grid.get_point_path(start, finish)
	if cells.is_empty():
		return PackedVector2Array()

	var path := PackedVector2Array()
	var previous := from_pos
	for point in cells:
		if point.is_equal_approx(previous):
			continue
		if path.size() >= 2:
			var last := path[-1]
			var before := path[-2]
			if (last - before).normalized().is_equal_approx((point - last).normalized()):
				path[-1] = point
			else:
				path.append(point)
		else:
			path.append(point)
		previous = point
	if not previous.is_equal_approx(to_pos) or path.is_empty():
		path.append(to_pos)
	return path

func recover_position(point: Vector2, fallback: Vector2) -> Vector2:
	if position_is_clear(point):
		return point
	var id := _anchor(point, 8, false)
	return _grid.get_point_position(id) if _grid.is_in_boundsv(id) else fallback

func _fits(point: Vector2, feet: Rect2, blocked: Array[Rect2]) -> bool:
	if not _bounds.encloses(Rect2(point + feet.position, feet.size)):
		return false
	for rect in blocked:
		if rect.has_point(point):
			return false
	return true

func _anchor(point: Vector2, radius: int, needs_connector: bool) -> Vector2i:
	var center := Vector2i((point / CELL).floor())
	var result := Vector2i(-1, -1)
	var best := INF
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var id := Vector2i(x, y)
			if not _grid.is_in_boundsv(id) or _grid.is_point_solid(id):
				continue
			var snapped := _grid.get_point_position(id)
			var distance := snapped.distance_squared_to(point)
			if distance >= best or (needs_connector and not _segment_clear(point, snapped)):
				continue
			best = distance
			result = id
	return result

func _segment_clear(from_pos: Vector2, to_pos: Vector2) -> bool:
	var steps := maxi(1, ceili(from_pos.distance_to(to_pos) / 2.0))
	for i in range(steps + 1):
		if not position_is_clear(from_pos.lerp(to_pos, float(i) / steps)):
			return false
	return true
