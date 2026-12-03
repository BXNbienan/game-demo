extends RefCounted
## Furniture origins are the middle of the front feet, in the same space as the player.
const Pixel := preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")

const WALL_HEIGHT := 78
const INK := Color("#382e2a")
const BEAM := Color("#745039")
const TRIM := Color("#ae825a")
const PORCELAIN := Color("#b1b59b")
const MAIN_FURNITURE := ["hearth", "water", "prep", "pantry", "bed", "wardrobe", "screen",
	"tea", "stool_w", "stool_e", "forecast", "seeds", "storage", "upgrade", "grain", "fern", "boots",
	"kitchen_wall_w", "kitchen_wall_e", "washstand", "farm_tools"]
const EXTRA_FURNITURE := ["weaving", "bookcase"]
const BASES := {
	"hearth": Vector2(62, 14), "water": Vector2(41, 13), "prep": Vector2(72, 11),
	"pantry": Vector2(59, 10), "bed": Vector2(82, 24), "wardrobe": Vector2(50, 13),
	"screen": Vector2(74, 8), "tea": Vector2(75, 15), "stool_w": Vector2(19, 7),
	"stool_e": Vector2(19, 7), "forecast": Vector2(82, 14), "seeds": Vector2(69, 12),
	"storage": Vector2(54, 12), "upgrade": Vector2(76, 13), "grain": Vector2(40, 9),
	"fern": Vector2(15, 7), "boots": Vector2(32, 6), "weaving": Vector2(54, 12),
	"bookcase": Vector2(69, 14),
	"kitchen_wall_w": Vector2(91, 6), "kitchen_wall_e": Vector2(59, 6),
	"washstand": Vector2(36, 10), "farm_tools": Vector2(40, 8),
}

static func walk_bounds(size: Vector2) -> Rect2:
	return Rect2(Vector2(12, WALL_HEIGHT), size - Vector2(24, WALL_HEIGHT + 11))

static func anchor(size: Vector2, id: String) -> Vector2:
	var mid := roundf(size.x * 0.5)
	match id:
		"door": return Vector2(mid, size.y - 19)
		"hearth": return Vector2(75, 139)
		"water": return Vector2(178, 156)
		"prep": return Vector2(97, 211)
		"pantry": return Vector2(227, 103)
		"forecast": return Vector2(mid - 1, 124)
		"tea": return Vector2(mid - 6, roundf(size.y * 0.58))
		"stool_w": return anchor(size, "tea") + Vector2(-60, -10)
		"stool_e": return anchor(size, "tea") + Vector2(60, -10)
		"fern": return Vector2(mid + 82, 118)
		"bed": return Vector2(size.x - 138, 175)
		"wardrobe": return Vector2(size.x - 48, 121)
		"screen": return Vector2(size.x - 208, 213)
		"seeds": return Vector2(136, size.y - 97)
		"grain": return Vector2(58, size.y - 68)
		"upgrade": return Vector2(size.x - 100, size.y - 141)
		"storage": return Vector2(size.x - 170, size.y - 64)
		"boots": return Vector2(mid - 75, size.y - 30)
		"weaving": return Vector2(43, roundf(size.y * 0.59))
		"bookcase": return Vector2(mid - 118, 111)
		"kitchen_wall_w": return Vector2(58, 240)
		"kitchen_wall_e": return Vector2(229, 240)
		"washstand": return Vector2(size.x - 53, 204)
		"farm_tools": return Vector2(53, size.y - 119)
		_: return Vector2.ZERO

static func approach(size: Vector2, id: String) -> Vector2:
	if id == "door":
		return anchor(size, id)
	return anchor(size, id) + Vector2(0, 13)

static func appears(id: String, level: int) -> bool:
	return (id != "weaving" or level >= 2) and (id != "bookcase" or level >= 3)

static func footprints(size: Vector2, level: int) -> Array[Rect2]:
	var floor_area := walk_bounds(size)
	var result: Array[Rect2] = [Rect2(0, 0, size.x, floor_area.position.y),
		Rect2(0, 0, floor_area.position.x, size.y), Rect2(floor_area.end.x, 0, 12, size.y),
		Rect2(0, floor_area.end.y, size.x, 11)]
	for id: String in BASES:
		if appears(id, level):
			var foot: Vector2 = BASES[id]
			result.append(Rect2(anchor(size, id) - Vector2(foot.x * 0.5, foot.y), foot))
	return result

static func paint_ground(c: CanvasItem, size: Vector2, style: String) -> void:
	var oak := Color("#926a49")
	var plaster := Color("#cbb995")
	var indigo := Color("#4b676e")
	if style == "yo":
		oak = Color("#a17b58")
		plaster = Color("#d5bb94")
		indigo = Color("#89725b")
	elif style == "chaya":
		oak = Color("#79664f")
		plaster = Color("#b5b194")
		indigo = Color("#526e60")
	_boards(c, size, oak)
	_wall(c, size, plaster, style)
	_tiles(c, Rect2(13, WALL_HEIGHT, 246, 161))
	_reed_mat(c, Rect2(size.x - 250, 83, 236, 143))
	_mat(c, Rect2(size.x - 189, 94, 113, 109), indigo.darkened(0.12), Color("#bea07b"))
	var tea := anchor(size, "tea")
	_mat(c, Rect2(tea - Vector2(93, 68), Vector2(186, 107)), indigo, Color("#c9aa7a"))
	var center := anchor(size, "door")
	_mat(c, Rect2(center.x - 27, size.y - 70, 54, 54), Color("#83634e"), Color("#cda566"))
	_reed_mat(c, Rect2(24, size.y - 112, 151, 54))
	for x in range(18, int(size.x)-95, 137):
		for row in range(3):
			for col in range(4):
				Pixel.box(c, x+col*10+row*4, WALL_HEIGHT+row*6+2, 8, 5, Color("#ffe7ae", 0.075-row*0.015))
	for x in [0.0, size.x-12]:
		Pixel.box(c, x, WALL_HEIGHT, 12, size.y-WALL_HEIGHT, INK)
		Pixel.box(c, x+2, WALL_HEIGHT, 7, size.y-WALL_HEIGHT-6, BEAM)
		Pixel.box(c, x+8, WALL_HEIGHT, 2, size.y-WALL_HEIGHT-6, TRIM.darkened(0.14))
		for y in range(WALL_HEIGHT+12, int(size.y)-26, 42):
			Pixel.box(c,x+2,y,8,2,INK)
	_threshold(c, size)

static func _boards(c: CanvasItem, size: Vector2, oak: Color) -> void:
	var area := Rect2(Vector2(0, WALL_HEIGHT), size - Vector2(0, WALL_HEIGHT))
	c.draw_rect(area, oak.darkened(0.34))
	for row in range(ceili(area.size.y / 12.0)):
		var x := -posmod(row*23, 47)
		var y := WALL_HEIGHT + row*12
		var col := 0
		while x < size.x:
			var seed := posmod(31*row+43*col+7*col*row, 97)
			var width := 41+seed%29
			var r := Rect2(x, y, width-1, 11).intersection(area)
			var shade := oak.darkened(float(seed%7)/62.0)
			c.draw_rect(r, shade)
			if r.size.x > 15 and r.size.y > 6:
				Pixel.box(c,r.position.x+1,y,r.size.x-2,1,shade.lightened(0.13))
				var cut := 4+seed%maxi(1,int(r.size.x)-14)
				Pixel.box(c,r.position.x+cut,y+4,mini(12,int(r.size.x)-cut),1,shade.darkened(0.13))
				Pixel.box(c,r.position.x+4,y+7,mini(13,int(r.size.x)-6),1,shade.lightened(0.07))
				if seed%5 == 0:
					Pixel.box(c,r.position.x+cut+1,y+3,4,1,shade.darkened(0.15))
			x += width
			col += 1

static func _mat(c: CanvasItem, r: Rect2, dye: Color, reed: Color) -> void:
	c.draw_rect(r, dye.darkened(0.5))
	c.draw_rect(r.grow(-1), dye)
	c.draw_rect(r.grow(-3), reed.darkened(0.12), false, 1)
	c.draw_rect(r.grow(-6), dye.darkened(0.35), false, 1)
	for x in range(int(r.position.x)+8, int(r.end.x)-5, 6):
		for y in [r.position.y+5, r.end.y-6]:
			Pixel.box(c,x,y,3,1,reed)
		Pixel.box(c,x,r.end.y,1,2,reed.darkened(0.2))
	for y in range(int(r.position.y)+12, int(r.end.y)-8, 10):
		for x in range(int(r.position.x)+12+(y%3)*2, int(r.end.x)-8, 13):
			Pixel.box(c,x,y,4,1,dye.lightened(0.13))
			Pixel.box(c,x+1,y-1,1,3,dye.lightened(0.10))
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			var corner := r.get_center() + Vector2(dx, dy) * (r.size * 0.5 - Vector2(9, 9))
			Pixel.box(c,corner.x-2,corner.y-2,5,5,dye.darkened(0.12))
			c.draw_line(corner, corner - Vector2(dx*9, 0), reed, 1)
			c.draw_line(corner, corner - Vector2(0, dy*8), reed, 1)
			Pixel.box(c,corner.x-dx*3-1,corner.y-dy*3-1,3,3,reed.darkened(0.08))

static func _reed_mat(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r, Color("#594837"))
	c.draw_rect(r.grow(-2), Color("#a58c5e"))
	for y in range(int(r.position.y)+3, int(r.end.y)-2, 3):
		Pixel.box(c,r.position.x+2,y,r.size.x-4,1,Color("#bc9e69"))
		for x in range(int(r.position.x)+4+(y%2)*4, int(r.end.x)-3, 8):
			Pixel.box(c,x,y,3,1,Color("#8d7955"))
	for x in [r.position.x+3, r.end.x-6]:
		Pixel.box(c,x,r.position.y,3,r.size.y,Color("#676c54"))

static func _tiles(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r, Color("#4f5b54"))
	var palette := [Color("#779089"), Color("#84988a"), Color("#98a390"), Color("#748c86")]
	for row in range(ceili(r.size.y/14.0)):
		for col in range(ceili(r.size.x/14.0)):
			var box := Rect2(r.position + Vector2(col*14,row*14),Vector2(13,13)).intersection(r)
			var tone: Color = palette[posmod(row*7+col*3+row*col,4)]
			c.draw_rect(box,tone)
			Pixel.box(c,box.position.x,box.position.y,box.size.x,1,tone.lightened(0.12))
			if box.size.x > 6 and box.size.y > 6 and (row+col)%4 == 1:
				Pixel.box(c,box.position.x+2,box.position.y+3,2,1,tone.darkened(0.13))
	Pixel.box(c,r.end.x-3,r.position.y,3,r.size.y,Color("#6a6553"))
	Pixel.box(c,r.position.x,r.end.y-3,r.size.x,3,Color("#b39b71"))

static func _wall(c: CanvasItem, size: Vector2, plaster: Color, style: String) -> void:
	c.draw_rect(Rect2(0,0,size.x,WALL_HEIGHT),plaster)
	for y in range(10,55,7):
		for x in range(13,int(size.x)-15,17):
			var h := posmod(x*41+y*13,19)
			Pixel.box(c,x+h%7,y+h%4,1+h%3,1,plaster.darkened(0.05+h*0.002))
	Street.bricks(c,Rect2(0,56,size.x,22),Color("#897463"),17,6)
	Pixel.box(c,0,54,size.x,4,BEAM)
	Pixel.box(c,0,54,size.x,1,TRIM)
	Pixel.box(c,0,WALL_HEIGHT-3,size.x,4,INK)
	var mid := roundf(size.x*0.5)
	for x in [64.0, 200.0, mid-79.0, mid+70.0, size.x-167, size.x-58]:
		_window(c,Vector2(x,37))
	for x in [5.0,137.0,264.0,mid+2.0,size.x-244,size.x-113,size.x-7]:
		Pixel.box(c,x-4,0,9,WALL_HEIGHT+1,INK)
		Pixel.box(c,x-2,4,5,WALL_HEIGHT-6,BEAM)
		Pixel.box(c,x-2,5,1,WALL_HEIGHT-11,TRIM)
		Pixel.box(c,x-5,13,11,5,BEAM)
		Pixel.box(c,x-8,10,17,4,TRIM.darkened(0.16))
	Pixel.box(c,0,0,size.x,10,INK)
	Pixel.box(c,0,2,size.x,5,BEAM)
	Pixel.box(c,0,7,size.x,1,TRIM)
	for x in [mid-112, mid+113]:
		Street.lantern(c,Vector2(x,26),style != "chaya",6)
	_drying_rail(c)

static func _drying_rail(c: CanvasItem) -> void:
	# The peppers and garlic echo the drying strings under the cottage's outdoor eaves.
	Pixel.box(c,96,18,39,3,INK)
	for i in range(4):
		var x := 100 + i*9
		var top := 21 + i%2*3
		Pixel.box(c,x,20,1,top-19+14,Color("#857056"))
		for j in range(3):
			var px := x-2+j%2*3
			var py := top+3+j*4
			if i < 2:
				Pixel.box(c,px,py,4,5,Color("#974834"))
				Pixel.box(c,px,py,2,3,Color("#cc6b46"))
				Pixel.box(c,px+2,py+4,2,3,Color("#733c31"))
			else:
				Pixel.oval(c,Vector2(px+1,py+2),3,2,Color("#e2c7a0"))
				Pixel.box(c,px+1,py+3,1,2,Color("#a98d66"))

static func _window(c: CanvasItem, p: Vector2) -> void:
	var r := Rect2(p-Vector2(25,16),Vector2(50,32))
	c.draw_rect(r,INK)
	c.draw_rect(r.grow(-2),TRIM)
	c.draw_rect(r.grow(-4),Color("#b4c8ae"))
	for i in range(9):
		var x := r.position.x+5+i*5
		var h := 3+posmod(i*3+int(p.x),7)
		Pixel.box(c,x,r.end.y-4-h,4,h,Color("#909f7d"))
	for x in [-15,-8,0,8,15]:
		Pixel.box(c,p.x+x,p.y-12,2,24,BEAM)
	for y in [-8,5]:
		Pixel.box(c,r.position.x+3,p.y+y,44,2,BEAM)
	Pixel.box(c,r.position.x-2,r.end.y,54,3,INK)
	Pixel.box(c,r.position.x-2,r.end.y,54,1,TRIM)

static func _threshold(c: CanvasItem, size: Vector2) -> void:
	var mid := roundf(size.x*0.5)
	for x in [0.0, mid+28]:
		Pixel.box(c,x,size.y-11,mid-28,11,INK)
		Pixel.box(c,x,size.y-10,mid-28,5,BEAM)
		Pixel.box(c,x,size.y-10,mid-28,1,TRIM)
		Pixel.box(c,x,size.y-5,mid-28,1,BEAM.darkened(0.35))
	Pixel.box(c,mid-29,size.y-11,58,11,Color("#716953"))
	for i in range(3):
		Pixel.box(c,mid-27+i*18,size.y-9,17,7,Color("#b7ac8d"))
		Pixel.box(c,mid-26+i*18,size.y-9,15,1,Color("#d3c6a3"))
	for x in [mid-33,mid+29]:
		Pixel.box(c,x,size.y-25,5,25,INK)
		Pixel.box(c,x+1,size.y-24,2,20,TRIM)
