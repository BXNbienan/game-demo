extends RefCounted
## Shared masonry, woodwork and practical lights for the farm and night market.

const Pixel := preload("res://scripts/world/pastoral_art.gd")
const INK := Color("#292024")
const ROOF := Color("#4d525c")
const WOOD := Color("#61442f")
const BRASS := Color("#c6a475")

static var _halo_texture: ImageTexture

static func roof(c: CanvasItem, left: int, right: int, eaves: int, rows: int, tint: Color = ROOF) -> void:
	var ridge_y := eaves - rows * 6
	for row in range(rows):
		var inset := (rows - row - 1) * 2
		var x0 := left + inset
		var x1 := right - inset
		var y := ridge_y + row * 6
		Pixel.box(c, x0 - 2, y, x1 - x0 + 4, 6, INK)
		Pixel.box(c, x0, y, x1 - x0, 5, tint.darkened(0.27))
		for x in range(left, x1 - 6, 8):
			if x < x0:
				continue
			var seed := posmod(x * 11 + row * 47 + x * row, 29)
			var tile := tint.lerp(Color("#928573") if seed < 8 else Color("#71848c"), 0.12 + seed%5*0.035)
			tile = tile.darkened(row * 0.011)
			Pixel.box(c, x+1, y, 5, 4, tile)
			Pixel.box(c, x+1, y+1, 1, 3, tile.lightened(0.26))
			Pixel.box(c, x+5, y+1, 1, 3, tile.darkened(0.22))
			Pixel.box(c, x+2, y+4, 4, 2, tile.darkened(0.25))
			Pixel.box(c, x+2, y+4, 3, 1, tile.lightened(0.14))
			Pixel.box(c, x+3, y+5, 2, 1, tile.darkened(0.40))
			if seed < 7:
				Pixel.box(c, x+2, y+2, 1, 1, Color("#b3a18c", 0.46))
		Pixel.box(c, x0-2, y, 2, 5, tint.lightened(0.24))
		Pixel.box(c, x1, y+1, 2, 4, tint.lightened(0.12))
	var ridge_inset := (rows - 1) * 2
	var ridge_left := left + ridge_inset - 3
	var ridge_width := right - left - ridge_inset * 2 + 6
	Pixel.box(c, ridge_left, ridge_y - 3, ridge_width, 4, INK)
	Pixel.box(c, ridge_left + 1, ridge_y - 3, ridge_width - 2, 1, tint.lightened(0.35))
	for x in range(ridge_left+7, ridge_left+ridge_width-5, 9):
		Pixel.box(c, x, ridge_y-2, 1, 2, tint.lightened(0.16))
	for x in [ridge_left-2, ridge_left+ridge_width-5]:
		Pixel.box(c, x, ridge_y-6, 7, 4, INK)
		Pixel.box(c, x+1, ridge_y-6, 5, 2, tint.lightened(0.40))
		Pixel.box(c, x+3, ridge_y-8, 3, 3, tint.lightened(0.22))
	Pixel.box(c, left-4, eaves, right-left+8, 4, INK)
	Pixel.box(c, left-3, eaves, right-left+6, 1, tint.lightened(0.21))
	for x in range(left+2, right-4, 8):
		Pixel.box(c, x, eaves+1, 4, 1, tint.lightened(0.15))
		Pixel.box(c, x+1, eaves+2, 3, 1, tint.darkened(0.15))

static func bricks(c: CanvasItem, r: Rect2, tint: Color, span: int = 13, height: int = 6) -> void:
	c.draw_rect(r, tint.darkened(0.42))
	var rows := ceili(r.size.y / height)
	for row in range(rows):
		var y := r.position.y + row * height
		var offset := (row % 2) * floori(span * 0.5)
		for col in range(-1, ceili(r.size.x / span) + 1):
			var x := r.position.x + col * span + offset
			var edge := maxf(r.position.x, x)
			var width := minf(r.end.x, x + span - 1) - edge
			if width < 1:
				continue
			var h := posmod(col * 23 + row * 47 + col * row, 21)
			var base := tint.lightened(h * 0.009) if h < 13 else tint.darkened((h - 12) * 0.018)
			var course_height := minf(height - 1, r.end.y - y)
			Pixel.box(c, edge, y, width, course_height, base)
			Pixel.box(c, edge + 1, y, maxf(1.0, width - 2), 1, base.lightened(0.19))
			if width >= 5 and course_height >= 4:
				var nick := edge + 2 + h%int(width-3)
				Pixel.box(c, nick, y+2, 1, 1, base.lightened(0.14))
				Pixel.box(c, nick-1, y+3, 2, 1, base.darkened(0.14))
				if h < 7:
					Pixel.box(c, edge, y, 1, 1, base.darkened(0.34))
					Pixel.box(c, edge+1, y+1, 1, 1, base.darkened(0.16))

static func lattice(c: CanvasItem, area: Rect2, lit: bool = false) -> void:
	c.draw_rect(area.grow(2), INK)
	c.draw_rect(area, WOOD)
	var paper := area.grow(-2)
	for row in range(int(paper.size.y)):
		var ratio := float(row)/maxf(paper.size.y-1, 1.0)
		var shade := Color("#e1b675").lerp(Color("#956b4d"), ratio) if lit else Color("#695845").darkened(ratio*0.24)
		Pixel.box(c, paper.position.x, paper.position.y+row, paper.size.x, 1, shade)
	var grid := Color("#624633")
	for x in range(int(paper.position.x)+2, int(paper.end.x)-1, 5):
		Pixel.box(c, x, paper.position.y, 1, paper.size.y, grid)
		Pixel.box(c, x+1, paper.position.y+1, 1, paper.size.y-2, Color("#efc791", 0.29))
		Pixel.box(c, x-1, paper.position.y+2, 2, 1, grid)
		Pixel.box(c, x-1, paper.end.y-3, 2, 1, grid)
	for y in [paper.position.y+4, paper.end.y-5]:
		Pixel.box(c, paper.position.x, y, paper.size.x, 1, grid)
		Pixel.box(c, paper.position.x, y+1, paper.size.x, 1, Color("#f2cf99", 0.25))
	Pixel.box(c, area.position.x - 2, area.end.y, area.size.x + 4, 3, INK)
	Pixel.box(c, area.position.x - 1, area.end.y, area.size.x + 2, 1, BRASS.darkened(0.28))

static func halo(c: CanvasItem, p: Vector2, radii: Vector2, tint: Color) -> void:
	if _halo_texture == null:
		var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
		for y in range(64):
			for x in range(64):
				var radius := (Vector2(x, y) - Vector2(31.5, 31.5)).length() / 31.5
				var alpha := pow(maxf(0.0, 1.0 - radius), 2.1)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
		_halo_texture = ImageTexture.create_from_image(img)
	c.draw_texture_rect(_halo_texture, Rect2(p - radii, radii * 2.0), false, tint)

static func lantern(c: CanvasItem, p: Vector2, red: bool = true, radius: int = 9) -> void:
	var color := Color("#f76631") if red else Color("#f6bf71")
	halo(c, p+Vector2(0, 3), Vector2(radius*6.4, radius*5.4), Color(color, 0.49))
	Pixel.box(c, p.x-1, p.y-radius-8, 2, 8, INK)
	_disc(c,p,radius+1,radius+2,Color("#391e19"))
	var paper_edge := Color("#a93a26") if red else Color("#ae763d")
	var rib := Color("#822b22") if red else Color("#97643b")
	for y in range(-radius, radius+1):
		var curve := sqrt(maxf(0.0, 1.0-pow(float(y)/(radius+1), 2.0)))
		var half := roundi(radius*curve)
		var inner := maxi(1, half-2)
		Pixel.box(c, p.x-half, p.y+y, half*2+1, 1, paper_edge)
		Pixel.box(c, p.x-inner, p.y+y, inner*2+1, 1, paper_edge.lerp(color, curve))
		var center := inner-2
		if center >= 0:
			var glow := color.lerp(Color("#ffd984"), 0.39*curve if red else 0.59*curve)
			Pixel.box(c, p.x-center-1, p.y+y, center*2+2, 1, glow)
		if red and absi(y+1) < radius-3:
			Pixel.box(c, p.x-2, p.y+y, 2+int(absi(y) < radius/2.0), 1, color.lerp(Color("#ffd590"), 0.72*curve))
		for side in [-1, 1]:
			var x := roundi(side*half*0.60)
			Pixel.box(c, p.x+x, p.y+y, 1, 1, Color(rib, 0.46))
			if half >= 7:
				Pixel.box(c, p.x+side*(half-1), p.y+y, 1, 1, Color(rib, 0.52))
	Pixel.box(c, p.x-4, p.y-radius-2, 8, 2, WOOD.darkened(0.34))
	Pixel.box(c, p.x-3, p.y-radius-2, 6, 1, BRASS.darkened(0.24))
	Pixel.box(c, p.x-4, p.y+radius, 8, 2, Color("#6c3c28"))
	Pixel.box(c, p.x-3, p.y+radius+1, 6, 1, BRASS.darkened(0.20))
	for x in [-2, 0, 2]:
		Pixel.box(c, p.x + x, p.y + radius + 2, 1, 4 + absi(x), color.darkened(0.25))

static func _disc(c: CanvasItem, p: Vector2, rx: int, ry: int, tint: Color) -> void:
	for y in range(-ry+1,ry):
		var half := maxi(1,roundi(rx*sqrt(1.0-pow(float(y)/ry,2.0))))
		Pixel.box(c,p.x-half,p.y+y,half*2+1,1,tint)

static func crate(c: CanvasItem, area: Rect2) -> void:
	c.draw_rect(Rect2(area.position + Vector2(2, 3), area.size), Color(INK, 0.42))
	c.draw_rect(area, INK)
	c.draw_rect(area.grow(-1), Color("#835738"))
	for y in range(int(area.position.y) + 2, int(area.end.y) - 2, 4):
		Pixel.box(c, area.position.x + 2, y, area.size.x - 4, 1, Color("#b28252"))
		Pixel.box(c, area.position.x + 2, y + 2, area.size.x - 4, 1, WOOD)
	for x in [area.position.x + 2, area.end.x - 4]:
		Pixel.box(c, x, area.position.y + 1, 2, area.size.y - 2, Color("#a5764e"))

static func crock(c: CanvasItem, p: Vector2, tint: Color, radius: int = 7) -> void:
	Pixel.oval(c, p + Vector2(2, 2), radius + 2, 3, Color(INK, 0.4))
	Pixel.oval(c, p + Vector2(0, -6), radius, radius, INK)
	Pixel.oval(c, p + Vector2(-1, -6), radius - 1, radius - 1, tint)
	Pixel.box(c, p.x - radius + 3, p.y - radius - 1, 2, radius - 1, tint.lightened(0.32))
	Pixel.oval(c, p + Vector2(0, -radius - 3), maxi(2, radius - 2), 3, tint.darkened(0.35))
	Pixel.box(c, p.x - radius + 3, p.y - radius - 4, radius + 1, 1, tint.lightened(0.26))

static func bowls(c: CanvasItem, p: Vector2, count: int, ceramic: Color) -> void:
	Pixel.oval(c, p + Vector2(1, 1), 9, 3, Color(INK, 0.45))
	for i in range(count):
		var y := p.y - i * 3
		Pixel.box(c, p.x - 6, y - 3, 12, 4, INK)
		Pixel.box(c, p.x - 7, y - 4, 14, 2, ceramic)
		Pixel.box(c, p.x - 5, y - 2, 10, 1, ceramic.darkened(0.22))
	Pixel.box(c, p.x - 4, p.y - (count - 1) * 3 - 4, 8, 1, ceramic.lightened(0.32))

static func steamer(c: CanvasItem, p: Vector2, radius: int, open: bool = false) -> void:
	Pixel.oval(c, p + Vector2(0, 2), radius + 2, 4, Color(INK, 0.48))
	Pixel.box(c, p.x - radius, p.y - 15, radius * 2, 14, INK)
	Pixel.oval(c, p, radius, 5, INK)
	for y in [-13, -8, -3]:
		Pixel.oval(c, p + Vector2(0, y), radius - 1, 5, Color("#90613c"))
		Pixel.oval(c, p + Vector2(-1, y - 2), radius - 2, 4, Color("#b28152"))
		for dx in range(-radius + 3, radius - 2, 4):
			Pixel.box(c, p.x + dx, p.y + y, 1, 2, Color("#8b603d"))
	Pixel.oval(c, p + Vector2(0, -15), radius, 6, Color("#5d412d"))
	Pixel.oval(c, p + Vector2(0, -15), radius - 2, 5, Color("#c49d67"))
	if open:
		for dx in [-6, 0, 6]:
			Pixel.oval(c, p + Vector2(dx, -16 + posmod(dx, 4)), 4, 3, Color("#efdeb0"))
			Pixel.box(c, p.x + dx, p.y - 18 + posmod(dx, 4), 1, 1, Color("#fff3cd"))
	else:
		for dx in range(-radius + 5, radius - 4, 3):
			Pixel.box(c, p.x + dx, p.y - 17, 1, 5, Color("#a2784f"))
		Pixel.box(c, p.x - 3, p.y - 17, 6, 2, Color("#714c30"))
