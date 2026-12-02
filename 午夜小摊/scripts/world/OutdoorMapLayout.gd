extends RefCounted
## Coordinates are in world pixels unless the name ends in CELLS.

const TILE := 16
const FARM_SIZE := Vector2i(45, 30)
const STREET_SIZE := Vector2i(80, 40)
const FARM_ROAD_CELLS := Rect2i(2, 11, 43, 2)
const DRYING_YARD_CELLS := Rect2i(3, 2, 11, 9)
const COTTAGE_YARD_CELLS := Rect2i(15, 2, 17, 9)
const FARM_GATE_CELLS := Rect2i(36, 9, 9, 5)
const POND_CELLS := Rect2i(29, 15, 14, 13)
const FARM_BEDS := [
	Rect2i(4, 15, 3, 3), Rect2i(9, 15, 3, 3),
	Rect2i(4, 20, 3, 3), Rect2i(9, 20, 3, 3),
]

const COTTAGE := Rect2(286, 40, 144, 110)
const FARM_DOOR := Vector2(358, 154)
const FARM_SPAWN := Vector2(126, 205)
const FARM_GATE := Vector2(682, 193)
const FARM_BOARD := Vector2(258, 149)
const SEED_CHEST := Vector2(435, 152)
const STORE_CHEST := Vector2(474, 153)
const WELL := Vector2(480, 102)
const WELL_FOOT := Rect2(462, 108, 36, 14)
const POND_CENTER := Vector2(559, 342)
const POND_RADIUS := Vector2(88, 70)
const POND_CHEST := Vector2(463, 310)
const DOCK := Rect2(450, 317, 26, 48)

const WEST_GATE_CELLS := Rect2i(2, 11, 7, 6)
const NORTH_STREET_CELLS := Rect2i(10, 2, 32, 8)
const FOOD_STREET_CELLS := Rect2i(10, 10, 29, 7)
const STREET_ROAD_CELLS := Rect2i(0, 13, STREET_SIZE.x, 5)
const CAT_CORNER_CELLS := Rect2i(42, 12, 6, 5)
const FOREGROUND_CELLS := Rect2i(6, 19, 39, 5)
const MARKET_GATE := Vector2(86, 236)
const MARKET_BOARD := Vector2(42, 251)
const MARKET_SPAWN := Vector2(125, 251)
const MIDNIGHT_FRONT := Rect2(352, 160, 270, 48)
const MIDNIGHT_DOOR := Vector2(597, 218)
const WINDOW := Vector2(470, 228)
const NEIGHBOR := Vector2(206, 226)
const CAT := Vector2(740, 238)
const CUSTOMER_ENTRY := Vector2(783, 269)
const CUSTOMER_LANE_Y := 269.0

static func pixels(zone: Rect2i) -> Rect2:
	return Rect2(Vector2(zone.position * TILE), Vector2(zone.size * TILE))

static func is_farmable_tile(cell: Vector2i) -> bool:
	for bed: Rect2i in FARM_BEDS:
		if bed.has_point(cell):
			return true
	return false

static func farmable_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	# Read the two pens in a row from west to east before continuing south.
	for y in range(15, 23):
		for x in range(4, 12):
			var cell := Vector2i(x, y)
			if is_farmable_tile(cell):
				cells.append(cell)
	return cells

static func field_fences() -> Array[Rect2]:
	var fences: Array[Rect2] = []
	for bed: Rect2i in FARM_BEDS:
		var r := pixels(bed)
		fences.append_array([
			Rect2(r.position.x - 3, r.position.y, 3, r.size.y),
			Rect2(r.end.x, r.position.y, 3, r.size.y),
			Rect2(r.position.x - 3, r.position.y - 4, 19, 3),
			Rect2(r.end.x - 16, r.position.y - 4, 19, 3),
			Rect2(r.position.x - 3, r.end.y, 19, 3),
			Rect2(r.end.x - 16, r.end.y, 19, 3),
		])
	return fences

static func pond_bands() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for y in range(-68, 69, 4):
		var half := floorf(sqrt(1.0 - pow(float(y) / POND_RADIUS.y, 2.0)) * POND_RADIUS.x)
		result.append(Rect2(POND_CENTER + Vector2(-half, y), Vector2(2.0 * half, 4)))
	return result
