extends "res://scripts/world/MapCameraSetup.gd"

const L := preload("res://scripts/world/OutdoorMapLayout.gd")
const FarmArt := preload("res://scripts/world/farm_art.gd")
const Art := preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const Terrain := preload("res://scripts/world/OutdoorMapArt.gd")
const STONE: Array[Color] = [Color("#888b7a"), Color("#92927d"), Color("#777f73"), Color("#838776")]
const TREES := [Vector2(31, 90), Vector2(24, 139), Vector2(227, 67), Vector2(108, 43),
	Vector2(44, 298), Vector2(30, 396), Vector2(109, 445), Vector2(228, 448), Vector2(563, 65),
	Vector2(606, 91), Vector2(567, 446), Vector2(661, 427), Vector2(418, 437)]
const WILLOW := Vector2(641, 323)
const BAMBOO := [Vector2(631, 150), Vector2(664, 148), Vector2(700, 154), Vector2(706, 224),
	Vector2(680, 269), Vector2(668, 377), Vector2(628, 424), Vector2(522, 431)]
## Keep both arch pillars on the north verge so both rows of paving are walkable.
const GATE_ARCH_FOOT := L.FARM_GATE - Vector2(0, 28)
const YARD_FENCES := [Rect2(49, 58, 3, 99), Rect2(216, 59, 3, 96), Rect2(50, 157, 66, 3), Rect2(140, 157, 79, 3)]
const YARD_JARS := [Vector2(71, 113), Vector2(95, 117), Vector2(194, 137)]
const WOODPILE := Rect2(163, 93, 44, 20)
const DRYING_TRAYS := [Vector2(97, 142), Vector2(137, 112)]
const FLOWER_PATCHES := [Vector2(49, 226), Vector2(225, 265), Vector2(260, 247), Vector2(292, 239),
	Vector2(242, 372), Vector2(335, 306), Vector2(417, 340), Vector2(530, 247), Vector2(650, 365)]
const FISH_POOLS := [Vector2(547, 316), Vector2(566, 357)]
@onready var pond_life := Node2D.new()
var pond_time := 0.0
var grass_texture: ImageTexture

func _ready() -> void:
	super._ready()
	grass_texture = Terrain.meadow_texture(Vector2i(map_pixel_size()))
	ground.draw.connect(_paint_ground)
	pond_life.name = "PondFish"
	ground.add_child(pond_life)
	pond_life.draw.connect(_paint_fish)
	for r in L.field_fences() + YARD_FENCES:
		_add_fence(r)
	for p in TREES:
		add_sorted_prop("Tree", p + Vector2(0, 12), func(c: CanvasItem) -> void:
			Art.tree(c, p)
		, Vector2i(21, 6))
	for p in BAMBOO:
		add_sorted_prop("Bamboo", p, func(c: CanvasItem) -> void: FarmArt.bamboo(c, p))
	add_sorted_prop("Willow", WILLOW, _paint_willow, Vector2i(16, 5))
	add_sorted_prop("Farmhouse", Vector2(L.FARM_DOOR.x, L.COTTAGE.end.y),
		func(c: CanvasItem) -> void: FarmArt.cottage(c, L.COTTAGE), Vector2i(65, 6))
	add_sorted_prop("StoneWell", L.WELL_FOOT.get_center() + Vector2(0, 7),
		func(c: CanvasItem) -> void: Art.well(c, L.WELL), Vector2i(18, 4))
	_add_chest("SeedChest", L.SEED_CHEST, true)
	_add_chest("StorageChest", L.STORE_CHEST)
	_add_chest("DockChest", L.POND_CHEST)
	add_sorted_prop("ForecastBoard", L.FARM_BOARD,
		func(c: CanvasItem) -> void: Terrain.board(c, L.FARM_BOARD, "夜市风向"))
	add_sorted_prop("BambooGate", GATE_ARCH_FOOT, func(c: CanvasItem) -> void: Terrain.arch(c, GATE_ARCH_FOOT, "往夜市", false))
	for p in YARD_JARS:
		add_sorted_prop("ClayJar", p, func(c: CanvasItem) -> void: Street.crock(c, p - Vector2(0, 7), Color("#996246"), 8))
	add_sorted_prop("Firewood", Vector2(WOODPILE.get_center().x, WOODPILE.end.y), _paint_firewood)
	for i in range(DRYING_TRAYS.size()):
		var foot: Vector2 = DRYING_TRAYS[i]
		add_sorted_prop("DryingTray", foot, func(c: CanvasItem) -> void: FarmArt.drying_tray(c, foot, i == 0))
	ground.queue_redraw()

func is_farmable_tile(cell: Vector2i) -> bool:
	return L.is_farmable_tile(cell)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var last_frame := floori(pond_time * 8.0)
	pond_time = fmod(pond_time + delta, TAU * 4.0)
	if floori(pond_time * 8.0) != last_frame:
		pond_life.queue_redraw()

func _paint_fish() -> void:
	for i in range(FISH_POOLS.size()):
		var t := pond_time * (0.75 if i == 0 else 0.5) + i * 2.0
		var center: Vector2 = (FISH_POOLS[i] + Vector2(sin(t)*11.0, sin(2.0*t)*3.0)).round()
		var dx := 1 if cos(t) >= 0 else -1
		var tail_y := roundi(sin(pond_time*4.0 + i))
		var tail := center + Vector2(-4*dx, tail_y)
		var back := Color("#ba8d65") if i == 0 else Color("#94aaa0")
		Art.box(pond_life, center.x-3, center.y-1, 7, 3, Color("#426e70"))
		Art.box(pond_life, center.x-3, center.y-2, 7, 3, back)
		Art.box(pond_life, center.x+dx, center.y-2, 2, 1, Color("#cfb99a"))
		Art.box(pond_life, tail.x, tail.y-1, 2, 2, back.darkened(0.15))
		Art.box(pond_life, tail.x-2*dx, tail.y-2, 1, 3, back)
		Art.box(pond_life, tail.x-4*dx, tail.y+2, 3, 1, Color("#9bc0b0", 0.55))

func at_east_road_end(world_pos: Vector2) -> bool:
	var road := L.pixels(L.FARM_ROAD_CELLS)
	var foot := to_local(world_pos)
	return road.has_point(foot) and foot.x >= road.end.x - tile_size * 0.5

func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i((to_local(world_pos) / float(L.TILE)).floor())

func tile_rect(cell: Vector2i) -> Rect2:
	return Rect2(to_global(Vector2(cell * L.TILE)), Vector2(L.TILE, L.TILE))

func near_farm_water(point: Vector2) -> bool:
	if L.WELL_FOOT.grow(19).has_point(point):
		return true
	for band in L.pond_bands():
		if band.grow(15).has_point(point):
			return true
	return false

func collision_footprints() -> Array[Rect2]:
	var rects := L.field_fences()
	rects.append_array(YARD_FENCES)
	rects.append_array(L.pond_bands())
	rects.append_array([Rect2(L.COTTAGE.position.x, L.COTTAGE.end.y - 33, L.COTTAGE.size.x, 33),
		L.WELL_FOOT, Rect2(WOODPILE.position.x, WOODPILE.end.y - 8, WOODPILE.size.x, 8),
		Rect2(L.FARM_BOARD - Vector2(17, 4), Vector2(34, 5))])
	for p in TREES:
		rects.append(Rect2(p + Vector2(-6, 4), Vector2(12, 8)))
	for p in BAMBOO:
		rects.append(Rect2(p + Vector2(-8, -5), Vector2(16, 8)))
	rects.append(Rect2(WILLOW + Vector2(-6, -6), Vector2(12, 7)))
	for p in YARD_JARS + [L.SEED_CHEST, L.STORE_CHEST, L.POND_CHEST]:
		rects.append(Rect2(p - Vector2(11, 4), Vector2(22, 6)))
	for p in DRYING_TRAYS:
		rects.append(Rect2(p - Vector2(12, 5), Vector2(24, 6)))
	for side in [-1, 1]:
		rects.append(Rect2(GATE_ARCH_FOOT + Vector2(side * 26 - 7, -6), Vector2(14, 7)))
	return rects

func _add_chest(label: String, p: Vector2, green := false) -> void:
	add_sorted_prop(label, p + Vector2(0, 2), func(c: CanvasItem) -> void: Terrain.chest(c, p, green), Vector2i(12, 4))

func _add_fence(r: Rect2) -> void:
	if r.size.y > r.size.x:
		for y in range(int(r.position.y), int(r.end.y), 10):
			var segment := Rect2(r.position.x, y, r.size.x, minf(10, r.end.y - y))
			add_sorted_prop("Fence", Vector2(r.get_center().x, segment.end.y),
				func(c: CanvasItem) -> void: FarmArt.fence(c, segment, true))
	else:
		add_sorted_prop("Fence", Vector2(r.get_center().x, r.end.y), func(c: CanvasItem) -> void: FarmArt.fence(c, r))

func _paint_ground() -> void:
	ground.draw_texture(grass_texture, Vector2.ZERO)
	var courtyard := L.pixels(L.COTTAGE_YARD_CELLS)
	ground.draw_rect(courtyard.grow(-3), Color("#b29969"))
	for i in range(92):
		var p := courtyard.position + Vector2(7 + posmod(i * 83, 250), 6 + posmod(i * 37, 130))
		Art.box(ground, p.x, p.y, 2 + i % 3, 1, Color("#806f52", 0.25))
	Terrain.planks(ground, L.pixels(L.DRYING_YARD_CELLS).grow(-3))
	_paint_dock_path()
	for lane in [L.FARM_ROAD_CELLS, Rect2i(7, 13, 2, 11), Rect2i(3, 18, 10, 2),
			Rect2i(21, 9, 3, 2), Rect2i(37, 10, 7, 1), Rect2i(27, 20, 2, 2)]:
		var path := L.pixels(lane)
		ground.draw_rect(path.grow(2).intersection(Rect2(Vector2.ZERO, map_pixel_size())), Color("#938a60", 0.54))
		Terrain.paving(ground, path, STONE)
	for bed: Rect2i in L.FARM_BEDS:
		ground.draw_rect(L.pixels(bed), Color("#a47d51"))
	for cell in L.farmable_cells():
		var r := L.pixels(Rect2i(cell, Vector2i.ONE))
		ground.draw_rect(r.grow(-1), Color("#826344"))
		ground.draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(10, 9)), Color("#8e6d49"))
	for i in range(FLOWER_PATCHES.size()):
		FarmArt.meadow(ground, FLOWER_PATCHES[i], i)
	_paint_pond()
	Terrain.planks(ground, L.DOCK)
	zone_label(L.pixels(L.DRYING_YARD_CELLS), "农具晾晒院")
	zone_label(courtyard, "农家瓦房小院")
	zone_label(L.pixels(L.FARM_GATE_CELLS), "竹林牌坊")
	zone_label(L.pixels(L.POND_CELLS), "荷花池")
	for i in range(L.FARM_BEDS.size()):
		zone_label(L.pixels(L.FARM_BEDS[i]), ["A", "B", "C", "D"][i])

func _paint_pond() -> void:
	var banks := L.pond_bands()
	for band in banks:
		ground.draw_rect(band.grow(3), Color("#a08d61"))
	for band in banks:
		ground.draw_rect(band, Color("#648d7e"))
		var inset := 5 + roundi(2.0*sin(band.position.y*0.13))
		var shallow := band.grow_individual(-inset, 0, -inset, 0)
		if shallow.has_area():
			ground.draw_rect(shallow, Color("#5b8e89"))
		var depth := 1.0 - absf(band.get_center().y - L.POND_CENTER.y) / 59.0
		if depth > 0.0:
			var inner := band.grow_individual(-11.0/depth, 0, -15.0/depth, 0)
			if inner.has_area():
				ground.draw_rect(inner, Color("#4c8083"))
	for p in [Vector2(501, 322), Vector2(518, 304), Vector2(536, 363), Vector2(569, 333), Vector2(591, 381), Vector2(615, 319)]:
		Art.oval(ground, p, 10, 5, Color("#466843"))
		Art.oval(ground, p - Vector2(1, 1), 8, 4, Color("#779250"))
		Art.box(ground, p.x, p.y - 5, 4, 4, Color("#df9a9a"))
		Art.box(ground, p.x + 1, p.y - 6, 2, 2, Color("#f1c4a9"))
	for i in range(27):
		var p := L.POND_CENTER + Vector2(posmod(i * 29, 108) - 54, posmod(i * 53, 93) - 46)
		Art.box(ground, p.x, p.y, 4 + i % 8, 1, Color("#95b5a1", 0.36))
	for p in [Vector2(492, 302), Vector2(502, 389), Vector2(586, 407)]:
		FarmArt.cattails(ground, p)
	for p in [Vector2(518, 303), Vector2(613, 318)]:
		Art.box(ground, p.x-4, p.y-2, 8, 3, Color("#b66b71"))
		Art.box(ground, p.x-3, p.y-4, 2, 4, Color("#e7a0a1"))
		Art.box(ground, p.x+1, p.y-5, 2, 4, Color("#f2b5ac"))
		Art.box(ground, p.x-1, p.y-2, 3, 2, Color("#ecd09a"))

func _paint_dock_path() -> void:
	for row in range(14):
		var y := 211 + row * 8
		var x := 452 - roundi(sin(row * 0.23) * 13.0)
		Art.box(ground, x - 5, y, 31, 8, Color("#929051"))
		Art.box(ground, x - 1, y, 23, 8, Color("#a09962"))
		var pebble := x + posmod(row * 19, 20)
		Art.box(ground, pebble, y + 3, 3 + row % 2, 2, Color("#c1ad78", 0.78))

func _paint_firewood(c: CanvasItem) -> void:
	for y in range(3):
		for x in range(4):
			var p := WOODPILE.position + Vector2(x * 9 + y * 2, 6 + y * 5)
			Art.box(c, p.x, p.y - 2, 13, 6, Color("#604332"))
			Art.oval(c, p + Vector2(2, 0), 3, 3, Color("#c39155"))

func _paint_willow(c: CanvasItem) -> void:
	Art.box(c, WILLOW.x - 5, WILLOW.y - 36, 10, 35, Color("#59422f"))
	Art.box(c, WILLOW.x - 1, WILLOW.y - 32, 3, 31, Color("#896140"))
	Art.oval(c, WILLOW - Vector2(2, 35), 29, 20, Color("#3d6244"))
	Art.oval(c, WILLOW - Vector2(7, 40), 24, 16, Color("#648646"))
	for i in range(12):
		var x := WILLOW.x - 29 + i * 5
		var top := WILLOW.y - 39 + posmod(i * 11, 13)
		var length := 21 + posmod(i * 7, 11)
		Art.box(c, x, top, 3, length, Color("#507849"))
		Art.box(c, x + 1, top + 1, 1, length - 5, Color("#85a855"))
