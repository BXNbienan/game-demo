extends RefCounted
## Physical footprints in world pixels. Plants and path markings remain walkable.
const Home := preload("res://scripts/world/FarmhouseInterior.gd")
const KITCHEN_SHELF := Rect2(30,61,192,29)

static func footprint(bounds: Rect2, depth: float) -> Rect2:
	return Rect2(bounds.position.x, bounds.end.y - depth, bounds.size.x, depth)

static func rectangle_footprint(collider: CollisionShape2D) -> Rect2:
	var rectangle := collider.shape as RectangleShape2D
	var size := rectangle.size * collider.global_scale.abs()
	return Rect2(collider.global_position - size * 0.5, size)

static func home(size: Vector2, level: int) -> Array[Rect2]:
	return Home.footprints(size, level)

static func shop() -> Array[Rect2]:
	var size := GameData.SHOP_MAP
	var door := GameData.SHOP_DOOR
	var result: Array[Rect2] = [
		Rect2(0,0,size.x,64),
		Rect2(0,0,14,size.y),
		Rect2(size.x-14,0,14,size.y),
		Rect2(0,size.y-13,door.x-24,13),
		Rect2(door.x+24,size.y-13,size.x-door.x-24,13),
		footprint(GameData.SHOP_PREP_BENCH, 13),
		footprint(KITCHEN_SHELF, 10),
		footprint(GameData.SHOP_STOVE, 13),
		footprint(GameData.SHOP_BAR, 12),
		footprint(GameData.SHOP_BILLIARDS, 18),
		footprint(GameData.SHOP_LOUNGE_BENCH, 10),
		footprint(GameData.SHOP_COFFEE_TABLE, 8),
	]
	result.append_array(GameData.SHOP_KITCHEN_DIVIDERS)
	return result
