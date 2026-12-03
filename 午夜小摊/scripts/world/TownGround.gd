extends RefCounted
## A small set of repeating, world-aligned materials keeps the lanes continuous
## across intersections. All routes below use feet coordinates, in world pixels.
const Pixel := preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const TILE := Vector2i(96, 72)
const GARDEN := &"garden"
const ALLEY := &"alley"
const MAIN := &"main"
const BUFF := &"buff"
const GRAVEL := &"gravel"
var tiles: Dictionary = {}

func _init() -> void:
	tiles[GARDEN] = _garden_material()
	tiles[ALLEY] = _stone_material(Color("#454d53"), 14, 6, 12)
	tiles[MAIN] = _stone_material(Color("#676466"), 22, 9, 43)
	tiles[BUFF] = _stone_material(Color("#8d806c"), 16, 8, 14)
	tiles[GRAVEL] = _gravel_material()

func _stone_material(base: Color, width: int, height: int, seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var image := Image.create_empty(TILE.x, TILE.y, false, Image.FORMAT_RGB8)
	image.fill(base.darkened(0.18))
	for y in range(0, TILE.y, height):
		var x := -rng.randi_range(0, width)
		while x < TILE.x:
			var span := width + rng.randi_range(-5, 6)
			var tone := base.lightened(rng.randf_range(0.0, 0.07)).darkened(rng.randf_range(0.0, 0.10))
			var left := maxi(0, x + 1)
			var right := mini(x + span, TILE.x)
			if right > left:
				image.fill_rect(Rect2i(left, y + 1, right-left, height-1), tone)
				if right - left > 5:
					image.fill_rect(Rect2i(left+1, y+1, right-left-3, 1), tone.lightened(0.09))
					var grain := rng.randi_range(left+1, right-4)
					image.fill_rect(Rect2i(grain, y+3, 2, 1), tone.darkened(0.09))
			x += span
	return ImageTexture.create_from_image(image)

func _garden_material() -> ImageTexture:
	var image := Image.create_empty(TILE.x, TILE.y, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 93
	noise.frequency = 0.045
	var base := Color("#3e5448")
	for y in range(TILE.y):
		for x in range(TILE.x):
			var shade := noise.get_noise_2d(x,y)
			image.set_pixel(x, y, base.lightened(maxf(0,shade)*0.13).darkened(maxf(0,-shade)*0.19))
	var rng := RandomNumberGenerator.new()
	rng.seed = 75
	for i in range(220):
		var x := rng.randi_range(1, TILE.x-4)
		var y := rng.randi_range(2, TILE.y-2)
		var tint := image.get_pixel(x,y)
		image.fill_rect(Rect2i(x,y,2,1), tint.lightened(0.1))
		if i % 7 == 0:
			image.fill_rect(Rect2i(x+2,y-2,1,2), tint.lightened(0.16))
	return ImageTexture.create_from_image(image)

func _gravel_material() -> ImageTexture:
	var image := Image.create_empty(TILE.x,TILE.y,false,Image.FORMAT_RGB8)
	image.fill(Color("#867760"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	for i in range(420):
		var p := Vector2i(rng.randi_range(1,TILE.x-3),rng.randi_range(1,TILE.y-2))
		var light := i % 3 == 0
		image.fill_rect(Rect2i(p,Vector2i(2 if light else 1,1)),Color("#96876b") if light else Color("#786d5a"))
	return ImageTexture.create_from_image(image)

func patch(c: CanvasItem, points: PackedVector2Array, material: StringName) -> void:
	var uv := PackedVector2Array()
	for p in points:
		uv.append(p / Vector2(TILE))
	c.draw_polygon(points, PackedColorArray([Color.WHITE]), uv, tiles[material])

func lane(c: CanvasItem, waypoints: PackedVector2Array, width: int, material: StringName) -> void:
	var points := PackedVector2Array([waypoints[0]])
	for i in range(1, waypoints.size()-1):
		var turn := waypoints[i]
		var enter := turn.move_toward(waypoints[i-1], minf(18.0, turn.distance_to(waypoints[i-1])*0.28))
		var leave := turn.move_toward(waypoints[i+1], minf(18.0, turn.distance_to(waypoints[i+1])*0.28))
		points.append(enter)
		points.append((enter + turn*2 + leave)*0.25)
		points.append(leave)
	points.append(waypoints[-1])
	# Miter joins keep a constant clear walking width around each bend.
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(points.size()):
		var previous := points[maxi(0, i-1)]
		var next := points[mini(points.size()-1, i+1)]
		var incoming := (points[i]-previous).normalized()
		var outgoing := (next-points[i]).normalized()
		var normal := (incoming + outgoing).normalized().orthogonal()
		var tangent := outgoing if outgoing != Vector2.ZERO else incoming
		var shift := normal * (width * 0.5 / maxf(0.5,normal.dot(tangent.orthogonal())))
		left.append((points[i]+shift).round())
		right.append((points[i]-shift).round())
	right.reverse()
	left.append_array(right)
	patch(c, left, material)

func draw(c: CanvasItem, size: Vector2) -> void:
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	c.draw_texture_rect(tiles[GARDEN], Rect2(Vector2.ZERO, size), true)
	# Old shop block: muted back lanes, warm worn paving in front of the counters.
	patch(c,[Vector2(126,22),Vector2(656,16),Vector2(696,55),Vector2(692,127),Vector2(746,142),Vector2(770,201),Vector2(810,227),Vector2(802,292),Vector2(718,300),Vector2(692,387),Vector2(537,395),Vector2(403,383),Vector2(282,399),Vector2(84,388),Vector2(68,324),Vector2(2,300),Vector2(0,215),Vector2(85,192),Vector2(122,159)],ALLEY)
	lane(c,[Vector2(-5,244),Vector2(90,239),Vector2(155,251),Vector2(289,251),Vector2(411,234),Vector2(584,242),Vector2(696,259),Vector2(790,258),Vector2(855,241),Vector2(923,240)],54,MAIN)
	lane(c,[Vector2(126,355),Vector2(116,285),Vector2(101,235),Vector2(113,177),Vector2(123,121),Vector2(88,99),Vector2(21,98)],26,BUFF)
	lane(c,[Vector2(123,121),Vector2(173,143),Vector2(679,144),Vector2(704,186),Vector2(737,230)],20,MAIN)
	lane(c,[Vector2(321,241),Vector2(329,206),Vector2(330,145)],19,BUFF)
	lane(c,[Vector2(490,238),Vector2(480,280),Vector2(474,326),Vector2(479,385),Vector2(465,420)],25,MAIN)
	lane(c,[Vector2(72,381),Vector2(216,383),Vector2(270,387),Vector2(356,400),Vector2(422,401),Vector2(497,386),Vector2(609,371),Vector2(662,368),Vector2(743,399)],30,MAIN)
	lane(c,[Vector2(267,383),Vector2(270,418),Vector2(272,462)],30,BUFF)
	# The playhouse forecourt is a cut-corner stone carpet opening towards the main street.
	lane(c,[Vector2(740,385),Vector2(777,350),Vector2(779,291),Vector2(808,257),Vector2(810,206),Vector2(804,144),Vector2(823,93)],25,ALLEY)
	patch(c,[Vector2(842,166),Vector2(985,164),Vector2(1011,192),Vector2(1028,239),Vector2(994,279),Vector2(971,307),Vector2(884,307),Vector2(850,282),Vector2(828,243),Vector2(829,195)],MAIN)
	var carpet := PackedVector2Array([Vector2(850,177),Vector2(982,177),Vector2(1000,197),Vector2(1008,239),Vector2(980,268),Vector2(963,291),Vector2(895,291),Vector2(862,269),Vector2(844,242),Vector2(841,202)])
	patch(c,carpet,BUFF)
	carpet.append(carpet[0])
	c.draw_polyline(carpet, Color("#d2b183"), 2)
	lane(c,[Vector2(1094,118),Vector2(1099,165),Vector2(1047,190),Vector2(1000,218)],28,BUFF)
	lane(c,[Vector2(1004,220),Vector2(1100,222),Vector2(1162,242),Vector2(1193,275),Vector2(1192,343),Vector2(1168,383),Vector2(1136,425)],33,ALLEY)
	lane(c,[Vector2(1244,118),Vector2(1238,162),Vector2(1202,193),Vector2(1162,242)],23,GRAVEL)
	lane(c,[Vector2(947,285),Vector2(963,321),Vector2(953,354),Vector2(928,398),Vector2(944,435),Vector2(944,465)],31,BUFF)
	lane(c,[Vector2(1097,362),Vector2(1044,365),Vector2(1005,345),Vector2(951,345)],21,GRAVEL)
	patch(c,[Vector2(1038,116),Vector2(1170,115),Vector2(1173,140),Vector2(1154,176),Vector2(1127,190),Vector2(1062,183),Vector2(1042,163)],GRAVEL)
	patch(c,[Vector2(1059,336),Vector2(1181,337),Vector2(1210,352),Vector2(1256,362),Vector2(1265,391),Vector2(1245,411),Vector2(1184,410),Vector2(1101,393),Vector2(1061,379)],GRAVEL)
	# North towpath, south promenade and a quieter winding gravel walk through the gardens.
	lane(c,[Vector2(-8,435),Vector2(105,424),Vector2(172,428),Vector2(267,437),Vector2(384,415),Vector2(521,422),Vector2(639,438),Vector2(755,423),Vector2(841,435),Vector2(942,432),Vector2(1093,415),Vector2(1170,432),Vector2(1288,426)],26,ALLEY)
	lane(c,[Vector2(-8,535),Vector2(92,541),Vector2(191,549),Vector2(270,535),Vector2(367,537),Vector2(457,552),Vector2(588,549),Vector2(709,536),Vector2(809,546),Vector2(945,540),Vector2(1096,544),Vector2(1202,533),Vector2(1288,543)],25,MAIN)
	lane(c,[Vector2(248,523),Vector2(272,543),Vector2(303,574),Vector2(375,598),Vector2(481,586),Vector2(533,566),Vector2(636,581),Vector2(740,605),Vector2(827,593),Vector2(923,569),Vector2(949,536),Vector2(956,515)],19,GRAVEL)
	lane(c,[Vector2(938,542),Vector2(990,550),Vector2(1040,575),Vector2(1098,581),Vector2(1169,589),Vector2(1243,566),Vector2(1288,556)],20,GRAVEL)
	for point in [Vector2(272,453),Vector2(944,451),Vector2(272,522),Vector2(944,523)]:
		c.draw_texture_rect(tiles[BUFF],Rect2(point-Vector2(19,12),Vector2(38,24)),true)
