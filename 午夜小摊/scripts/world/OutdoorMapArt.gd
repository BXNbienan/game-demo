extends RefCounted

const Art := preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")

static func meadow_texture(size: Vector2i) -> ImageTexture:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	var terrain := FastNoiseLite.new()
	terrain.seed = 3627
	terrain.frequency = 0.024
	terrain.fractal_octaves = 3
	var colors := [Color("#71844c"), Color("#798b50"), Color("#829454"),
		Color("#8c9b56"), Color("#94a05d"), Color("#9da864")]
	for y in range(size.y):
		for x in range(size.x):
			var patch := (terrain.get_noise_2d(x, y) + 0.63) * 4.9
			var dither := 0.18 if (x+y)%2 == 0 else -0.18
			image.set_pixel(x, y, colors[clampi(floori(patch+dither), 0, colors.size()-1)])
	# A fixed seed keeps the brushwork anchored when the map is rebuilt.
	var rng := RandomNumberGenerator.new()
	rng.seed = terrain.seed
	for i in range(roundi(size.x * size.y / 110.0)):
		var x := rng.randi_range(2, size.x-4)
		var y := rng.randi_range(3, size.y-2)
		var base := image.get_pixel(x, y)
		if i % 8 == 0:
			image.set_pixel(x, y, base.darkened(0.22))
			image.set_pixel(x, y-1, base.darkened(0.14))
			image.set_pixel(x+1, y-2, base.lightened(0.13))
			image.set_pixel(x+2, y-3, base.lightened(0.19))
			image.set_pixel(x+1, y, base.darkened(0.16))
		else:
			image.set_pixel(x, y, base.darkened(0.10))
			if i % 3 == 0:
				image.set_pixel(x+1, y, base.darkened(0.08))
	return ImageTexture.create_from_image(image)

static func paving(c: CanvasItem, area: Rect2, colors: Array[Color]) -> void:
	c.draw_rect(area, colors[0].darkened(0.33))
	for row in range(ceili(area.size.y / 8.0)):
		var y := area.position.y + row*8
		var x := area.position.x - (row*13)%21
		var col := 0
		while x < area.end.x:
			var seed := posmod(row*97 + col*53 + row*col*13 + int(area.position.x), 101)
			var span := 13 + seed%16
			var slab := Rect2(x+1,y+1,span-1,7).intersection(area)
			if slab.has_area():
				var base := colors[seed % colors.size()]
				_paving_stone(c, slab, base, seed)
			x += span
			col += 1

static func _paving_stone(c: CanvasItem, r: Rect2, tone: Color, seed: int) -> void:
	c.draw_rect(r, tone)
	if r.size.x < 7 or r.size.y < 6:
		return
	var p := r.position
	var seam := tone.darkened(0.25)
	Art.box(c, p.x, p.y, 1, 1, seam)
	Art.box(c, r.end.x-1, p.y+int(seed%3 == 0), 1, 2, seam)
	Art.box(c, p.x+2, p.y, r.size.x-5, 1, tone.lightened(0.13))
	Art.box(c, p.x+1, r.end.y-1, r.size.x-2, 1, tone.darkened(0.10))
	var chip := p.x + 2 + posmod(seed*7, int(r.size.x)-5)
	Art.box(c, chip, p.y+2, 2+seed%2, 1, tone.lightened(0.08))
	Art.box(c, chip-1, p.y+3, 2, 1, tone.darkened(0.11))
	if seed % 5 < 2:
		var mark := r.end.x-5
		Art.box(c, mark, r.end.y-3, 3, 1, tone.darkened(0.12))
		Art.box(c, mark-2, r.end.y-2, 3, 1, tone.darkened(0.08))

static func planks(c: CanvasItem, area: Rect2) -> void:
	c.draw_rect(area, Color("#4c3526"))
	for row in range(ceili(area.size.y / 7.0)):
		var y := area.position.y + row * 7.0
		for col in range(-1, ceili(area.size.x / 26.0)+1):
			var p := Vector2(area.position.x + col*26 + row%3*9, y)
			var board := Rect2(p + Vector2.ONE, Vector2(25, 6)).intersection(area)
			if board.has_area():
				var seed := posmod(row*7 + col*13, 21)
				var wood := Color("#886142").lightened(0.009 * seed)
				c.draw_rect(board, wood)
				if board.size.x >= 13 and board.size.y >= 5:
					var edge := board.position
					Art.box(c, edge.x+1, edge.y, board.size.x-2, 1, wood.lightened(0.19))
					Art.box(c, edge.x+2, edge.y+2, 4+seed%5, 1, wood.darkened(0.13))
					Art.box(c, edge.x+5, edge.y+3, 7, 1, wood.lightened(0.11))
					Art.box(c, edge.x+2, edge.y+4, 1, 1, wood.darkened(0.31))

static func chest(c: CanvasItem, p: Vector2, green: bool = false) -> void:
	var tint := Color("#63816d") if green else Color("#986640")
	var r := Rect2(p - Vector2(13, 16), Vector2(26, 18))
	c.draw_rect(r, Color("#392a22"))
	c.draw_rect(Rect2(r.position + Vector2(2, 3), Vector2(22, 13)), tint)
	Art.box(c, p.x - 10, p.y - 12, 20, 1, tint.lightened(0.32))
	Art.box(c, p.x - 12, p.y - 7, 24, 2, Color("#503f32"))
	Art.box(c, p.x - 2, p.y - 8, 4, 6, Color("#d3b979"))
	Art.box(c, p.x - 1, p.y - 6, 2, 2, Color("#4b3b2c"))

static func board(c: CanvasItem, p: Vector2, heading: String) -> void:
	for x in [-16, 14]:
		Art.box(c, p.x + x, p.y - 28, 3, 28, Color("#533a29"))
	c.draw_rect(Rect2(p - Vector2(21, 31), Vector2(42, 22)), Color("#62452d"))
	c.draw_rect(Rect2(p - Vector2(19, 29), Vector2(38, 18)), Color("#313d39"))
	c.draw_string(ThemeDB.fallback_font, p + Vector2(-18, -18), heading, HORIZONTAL_ALIGNMENT_CENTER, 36, 7, Color("#ebdfb8"))
	for i in range(2):
		Art.box(c, p.x - 12 + i * 4, p.y - 15 + 2 * i, 20 - i * 7, 1, Color("#b7b49b", 0.7))

static func arch(c: CanvasItem, p: Vector2, heading: String, night: bool) -> void:
	for dx in [-26, 26]:
		var pole := p + Vector2(dx, 0)
		Art.box(c, pole.x - 5, pole.y - 43, 10, 43, Color("#332720"))
		Art.box(c, pole.x - 3, pole.y - 42, 5, 38, Color("#a05e3b"))
		Art.box(c, pole.x - 7, pole.y - 6, 14, 6, Color("#6f7167"))
		if night:
			Street.lantern(c, pole - Vector2(0, 20), true, 6)
	Street.roof(c, roundi(p.x) - 36, roundi(p.x) + 36, roundi(p.y) - 42, 4)
	Art.box(c, p.x - 24, p.y - 40, 48, 16, Color("#79522e"))
	Art.box(c, p.x - 22, p.y - 38, 44, 12, Color("#4c3228"))
	c.draw_string(ThemeDB.fallback_font, p + Vector2(-22, -29), heading, HORIZONTAL_ALIGNMENT_CENTER, 44, 9, Color("#f3d39c"))

static func stone_light(c: CanvasItem, p: Vector2) -> void:
	Art.oval(c, p+Vector2(3, -1), 14, 4, Color("#25252e", 0.37))
	Art.box(c, p.x - 10, p.y - 5, 20, 5, Color("#77786e"))
	Art.box(c, p.x-9, p.y-5, 17, 2, Color("#a69c86"))
	Art.box(c, p.x-8, p.y-1, 18, 1, Color("#4c5050"))
	Art.box(c, p.x-5, p.y-17, 10, 13, Color("#6a6b63"))
	Art.box(c, p.x-4, p.y-16, 6, 10, Color("#928875"))
	Art.box(c, p.x-3, p.y-13, 1, 4, Color("#aa9a81"))
	Art.box(c, p.x-7, p.y-24, 14, 8, Color("#50473e"))
	Art.box(c, p.x-5, p.y-23, 10, 6, Color("#b47743"))
	Art.box(c, p.x-4, p.y-22, 8, 3, Color("#f3d191"))
	Art.box(c, p.x-1, p.y-23, 1, 6, Color("#866247"))
	Art.box(c, p.x-8, p.y-17, 16, 2, Color("#88816e"))
	Art.box(c, p.x-11, p.y-28, 22, 4, Color("#676760"))
	Art.box(c, p.x-10, p.y-28, 18, 1, Color("#a39a83"))
	Art.box(c, p.x-9, p.y-25, 18, 1, Color("#54514d"))
	Art.box(c, p.x-7, p.y-31, 14, 3, Color("#8a897c"))
	Art.box(c, p.x-5, p.y-33, 10, 2, Color("#a39b84"))
