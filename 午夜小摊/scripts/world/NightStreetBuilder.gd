extends "res://scripts/world/MapCameraSetup.gd"

const L := preload("res://scripts/world/OutdoorMapLayout.gd")
const Terrain := preload("res://scripts/world/OutdoorMapArt.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const Art := preload("res://scripts/world/pastoral_art.gd")
const MarketArt := preload("res://scripts/world/market_art.gd")
const Town := preload("res://scripts/world/RiversideQuarter.gd")
const SLATE: Array[Color] = [Color("#434952"), Color("#4c4f56"), Color("#514e52"), Color("#444955")]
const PLAZA: Array[Color] = [Color("#5e605f"), Color("#555963"), Color("#57575d"), Color("#615e5b")]
const CRATES := [Rect2(704, 194, 19, 19), Rect2(730, 199, 17, 15), Rect2(757, 189, 23, 21)]
const LIGHTS := [Vector2(678, 229), Vector2(771, 235), Vector2(319, 249), Vector2(114, 289)]
const PUDDLES := [Vector2(143, 239), Vector2(296, 286), Vector2(392, 223), Vector2(511, 248),
	Vector2(602, 281), Vector2(706, 252), Vector2(737, 146), Vector2(70, 326)]
const HAWTHORN_CART := Vector2(137, 212)

func _ready() -> void:
	super._ready()
	ground.draw.connect(_paint_ground)
	add_sorted_prop("WestGateArch", L.MARKET_GATE, func(c: CanvasItem) -> void: Terrain.arch(c, L.MARKET_GATE, "夜市", true))
	add_sorted_prop("ForecastNotice", L.MARKET_BOARD, func(c: CanvasItem) -> void: Terrain.board(c, L.MARKET_BOARD, "夜市风向"))
	add_sorted_prop("HawthornCart", HAWTHORN_CART, func(c: CanvasItem) -> void: MarketArt.hawthorn_cart(c, HAWTHORN_CART))
	for p in LIGHTS:
		add_sorted_prop("StoneLantern", p, func(c: CanvasItem) -> void: Terrain.stone_light(c, p), Vector2i(10, 3))
	for r in CRATES:
		add_sorted_prop("Crates", Vector2(r.get_center().x, r.end.y), func(c: CanvasItem) -> void: Street.crate(c, r))
	Town.add_props(self)
	ground.queue_redraw()

func collision_footprints() -> Array[Rect2]:
	var rects: Array[Rect2] = [Rect2(L.MARKET_BOARD - Vector2(17, 4), Vector2(34, 5))]
	rects.append(Rect2(HAWTHORN_CART - Vector2(16, 8), Vector2(32, 9)))
	for side in [-1, 1]:
		rects.append(Rect2(L.MARKET_GATE + Vector2(side * 26 - 7, -6), Vector2(14, 7)))
	for p in LIGHTS:
		rects.append(Rect2(p - Vector2(10, 5), Vector2(20, 5)))
	for r in CRATES:
		rects.append(Rect2(r.position.x, r.end.y - 7, r.size.x, 7))
	rects.append_array(Town.footprints(map_pixel_size().x))
	for landmark in $WorldYSort/TownLandmarks.get_children():
		if landmark.solid_width > 0:
			rects.append(landmark.footprint())
	return rects

func shop_door_position() -> Vector2:
	return $Triggers/ShopDoorMarker.global_position

func _paint_ground() -> void:
	var old_quarter := Rect2(0, 0, 800, 384)
	Terrain.paving(ground, old_quarter, SLATE)
	Terrain.paving(ground, L.pixels(L.STREET_ROAD_CELLS).intersection(old_quarter), PLAZA)
	for y in [208, 285]:
		Art.box(ground, 0, y, old_quarter.size.x, 2, Color("#34363e"))
		for x in range(0, int(old_quarter.size.x), 23):
			Art.box(ground, x, y - 1, 20, 1, Color("#929084", 0.48))
	Town.draw_ground(ground, map_pixel_size())
	for i in range(PUDDLES.size()):
		var p: Vector2 = PUDDLES[i]
		var width := 11 + posmod(i*13, 16)
		Art.oval(ground, p, width, 4+i%3, Color("#3e4d58"))
		Art.oval(ground, p-Vector2(2, 1), width-3, 3+i%2, Color("#52636d"))
		Art.box(ground, p.x-width+4, p.y-2, width-4, 1, Color("#798487"))
		var reflection := Color("#c68f65") if i in [0, 2, 4, 5] else Color("#859293")
		for band in range(3):
			var dx := (i*3 + band*5)%7 - 3
			Art.box(ground, p.x+dx, p.y-2+band*2, 9-band*3, 1, Color(reflection, 0.76-band*0.12))
	for p in LIGHTS:
		Street.halo(ground, p+Vector2(0, 3), Vector2(50, 19), Color("#edb46d", 0.44))
	for p in [Vector2(196, 145), Vector2(287, 144), Vector2(412, 148), Vector2(592, 147),
			Vector2(173, 213), Vector2(358, 215), Vector2(604, 220)]:
		Street.halo(ground, p, Vector2(54, 26), Color("#f5a660", 0.53))
	zone_label(L.pixels(L.WEST_GATE_CELLS), "西口")
	zone_label(L.pixels(L.NORTH_STREET_CELLS), "邻居商铺")
	zone_label(L.pixels(L.FOOD_STREET_CELLS), "美食街")
	zone_label(L.pixels(L.CAT_CORNER_CELLS), "烟火角")
	zone_label(L.pixels(L.FOREGROUND_CELLS), "南街小集")
