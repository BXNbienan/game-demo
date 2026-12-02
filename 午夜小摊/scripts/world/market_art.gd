extends RefCounted
## Street-facing pixel storefronts. The facade ends at the building's collision baseline.
const Art = preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const INK := Color("#25212a")
const TRIM := Color("#59402f")
const LIGHT := Color("#ffe1a0")
static func counter_stools(wall: Rect2) -> Array[float]:
	var result: Array[float] = []
	for offset in [26, 65, 109, 155, 194]:
		result.append(wall.position.x + offset)
	return result

static func storefront(c: CanvasItem, wall: Rect2, door: Vector2, title: String, accent: Color, kind: String) -> void:
	var left := wall.position.x
	var top := wall.position.y
	var right := wall.end.x
	var base := wall.end.y
	var plaster := Color("#80776b").lerp(accent, 0.16)
	var wide := kind == "midnight"
	Street.bricks(c, wall, plaster)
	Street.bricks(c, Rect2(left, base-12, wall.size.x, 12), Color("#686765"), 15)
	for x in [left, right-5]:
		Art.box(c, x, top, 5, wall.size.y-1, INK)
		Art.box(c, x+1, top+3, 2, wall.size.y-5, TRIM.lightened(0.14))
		Art.box(c, x+1, top+7, 1, wall.size.y-15, Color("#ae825e", 0.40))
		Art.box(c, x, base-9, 5, 2, Color("#837768"))
	Art.box(c, left, top, wall.size.x, 4, INK)
	if wide:
		_counterfront(c, wall, door.x)
		_awning(c, wall)
		_counter_valance(c, Vector2(left+20, top+8))
	else:
		var roof_rows := 5 if kind in ["sweets", "flowers", "produce"] else (6 if kind == "grill" else 7)
		Street.roof(c, int(left)-4, int(right)+4, int(top)+2, roof_rows,
			Street.ROOF.lerp(accent, 0.13))
	_door(c,door.x,base,accent)
	match kind:
		"midnight":
			for x in [left+7, right-7]:
				Street.lantern(c, Vector2(x, top+9), true, 8)
			_sign(c, Vector2(left+wall.size.x*0.46,top-12), title, accent, 100, true)
		"general":
			_display(c, Rect2(left+8,base-35,32,27),accent,"general")
			_display(c, Rect2(door.x+21,base-40,right-door.x-29,33),accent,"general")
			_sign(c, Vector2(wall.get_center().x,top-7), title, Color("#994932"), 73)
		"tea", "bath":
			for x in [door.x-54,door.x+22]:
				Street.lattice(c, Rect2(x,base-36,29,23), true)
			Street.lantern(c, Vector2(left+8,top+13), false, 6)
			Street.lantern(c, Vector2(right-8,top+13), false, 6)
			if kind == "tea":
				Street.steamer(c, Vector2(left+16,base-2), 10)
			else:
				_curtain(c, door.x, base)
			_sign(c, Vector2(wall.get_center().x,top-7), title, accent, 72)
		_:
			var window_height := minf(35, wall.size.y - 5)
			_display(c, Rect2(left+13,base-7-window_height,door.x-left-37,window_height),accent,kind)
			for x in [left+7,right-7]:
				Street.lantern(c, Vector2(x,top+14), true, 7)
			_sign(c, Vector2(wall.get_center().x,top-9), title, accent, 76, kind == "grill")

static func _counter_valance(c: CanvasItem, start: Vector2) -> void:
	for i in range(5):
		var p := start + Vector2(i*15, 0)
		var h := 9 + i%2
		Art.box(c, p.x, p.y, 14, h, INK)
		Art.box(c, p.x+1, p.y, 12, h-1, Color("#46636c"))
		Art.box(c, p.x+2, p.y, 2, h-2, Color("#688085"))
		Art.box(c, p.x+3, p.y+h-3, 8, 1, Color("#abb8a4"))
		Art.box(c, p.x+5, p.y+3, 4, 1, Color("#c9c8a8"))
		Art.box(c, p.x+4, p.y+4, 1, 2, Color("#c9c8a8"))
		Art.box(c, p.x+9, p.y+4, 1, 2, Color("#c9c8a8"))

static func hawthorn_cart(c: CanvasItem, foot: Vector2) -> void:
	Art.oval(c, foot+Vector2(4, 1), 21, 5, Color(INK, 0.38))
	# The canopy and poles stand behind the skewers.
	for dx in [-17, 15]:
		Art.box(c, foot.x+dx, foot.y-42, 3, 33, INK)
		Art.box(c, foot.x+dx+1, foot.y-41, 1, 31, Color("#b18a55"))
	for row in range(5):
		Art.box(c, foot.x-14-row*2, foot.y-49+row*2, 29+row*4, 3, INK)
	for row in range(5):
		var x := foot.x-13-row*2
		var y := foot.y-48+row*2
		Art.box(c, x, y, 27+row*4, 2, Color("#637d7b").darkened(row*0.035))
		for fold in [-1, 0, 1]:
			Art.box(c, foot.x+fold*(8+row)+row%2, y, 2, 2, Color("#84938a"))
	for i in range(5):
		var x := foot.x-22+i*9
		var cloth := Color("#536f72") if i%2 == 0 else Color("#a69c7c")
		Art.box(c, x, foot.y-39, 9, 4, cloth.darkened(0.22))
		Art.box(c, x+1, foot.y-39, 7, 3, cloth)
	# Glazed hawthorns on bamboo skewers, splayed from a straw holder.
	var holder := foot + Vector2(-6,-18)
	for i in range(5):
		var tip := holder + Vector2((i-2)*5, -13-(i%3)*2)
		c.draw_line(holder, tip-Vector2(0, 1), Color("#e3c184"), 1)
		for j in range(3):
			var fruit := holder.lerp(tip, 0.44+j*0.26).round()
			Art.box(c, fruit.x-2, fruit.y-2, 4, 4, Color("#762e27"))
			Art.box(c, fruit.x-2, fruit.y-2, 3, 3, Color("#c05035"))
			Art.box(c, fruit.x-1, fruit.y-2, 1, 1, Color("#ffce89"))
	Art.oval(c, holder+Vector2(0, 2), 6, 4, Color("#ba915a"))
	Art.box(c, holder.x-5, holder.y+1, 10, 1, Color("#e7bb74"))
	Art.box(c, foot.x-19, foot.y-16, 39, 11, INK)
	Art.box(c, foot.x-18, foot.y-15, 37, 3, Color("#c1935e"))
	Art.box(c, foot.x-16, foot.y-11, 33, 6, Color("#905743"))
	Art.box(c, foot.x-15, foot.y-9, 27, 1, Color("#b77150"))
	Art.box(c, foot.x+5, foot.y-21, 8, 4, Color("#cfbb8a"))
	Art.box(c, foot.x+7, foot.y-22, 6, 1, Color("#ebd8a1"))
	Art.box(c, foot.x+17, foot.y-14, 9, 2, Color("#977354"))
	Art.box(c, foot.x+13, foot.y-6, 3, 7, INK)
	var wheel := foot + Vector2(-9,-3)
	Art.oval(c, wheel, 7, 7, INK)
	Art.oval(c, wheel, 5, 5, Color("#9c7b55"))
	Art.oval(c, wheel, 4, 4, Color("#493c36"))
	for slope in [-1, 1]:
		c.draw_line(wheel-Vector2(3, 3*slope), wheel+Vector2(3, 3*slope), Color("#a4845d"), 1)
	Art.box(c, wheel.x-4, wheel.y, 9, 1, Color("#c39b67"))
	Art.box(c, wheel.x, wheel.y-4, 1, 9, Color("#c39b67"))
	Art.box(c, wheel.x-1, wheel.y-1, 3, 3, Color("#e2ba7c"))

static func draw_cord(c: CanvasItem, left: Vector2, right: Vector2, sag: float, count: int) -> void:
	var last := left
	for i in range(1, 17):
		var t := i / 16.0
		var p := (left.lerp(right, t) + Vector2(0, 4 * sag * t * (1 - t))).round()
		c.draw_line(last, p, INK, 1)
		last = p
	for i in range(count):
		var t := (i + 1.0) / (count + 1.0)
		var p := (left.lerp(right, t) + Vector2(0, 12 + 4 * sag * t * (1 - t))).round()
		Street.lantern(c, p, true, 8)

static func _awning(c: CanvasItem, wall: Rect2) -> void:
	var y := int(wall.position.y)-24
	var x := int(wall.position.x)-6
	var width := int(wall.size.x)+12
	Art.box(c, x, y, width, 36, INK)
	var fabrics := [Color("#796854"), Color("#836f56"), Color("#697272"), Color("#756653"), Color("#5d626a")]
	for i in range(13):
		var left := x + roundi(i*width/13.0)
		var right := x + roundi((i+1)*width/13.0)
		var length := 31 + posmod(i*29,5)
		var cloth: Color = fabrics[i%fabrics.size()]
		var band_width := right-left-1
		Art.box(c,left+1,y+3,band_width,length,cloth)
		for fold in range(7):
			var s := y+3+fold*4
			var drift := floori(fold*0.6)
			Art.box(c,left+5-drift,s,3,4,cloth.lightened(0.15))
			Art.box(c,right-5-drift,s,3,4,cloth.darkened(0.16))
		Art.box(c,left+2,y+length+1,band_width-2,2,cloth.darkened(0.34))
		for stitch in range(left+4,right-2,3):
			Art.box(c,stitch,y+length,1,1,cloth.lightened(0.22))
		for thread in range(6):
			var px := left+3+posmod(i*13+thread*11, band_width-4)
			var py := y+6+posmod(thread*13+i*7, 22)
			Art.box(c,px,py,2+thread%3,1,cloth.darkened(0.13) if thread%2 else cloth.lightened(0.12))
		if i in [1, 6, 10]:
			Art.box(c,left+5,y+14,11,8,cloth.darkened(0.24))
			for stitch in range(4):
				Art.box(c,left+6+stitch*2,y+15,1,1,cloth.lightened(0.27))
	Art.box(c, x-1, y, width+2, 4, INK)
	Art.box(c, x+2, y+1, width-4, 1, Street.BRASS.darkened(0.39))

static func _counterfront(c: CanvasItem, wall: Rect2, door_x: float) -> void:
	var x := wall.position.x+10
	var y := wall.end.y-49
	var width := door_x-x-21
	Art.box(c, x, y-6, width, 41, INK)
	Art.box(c, x+3, y-5, width-6, 35, Color("#624635"))
	Art.box(c, x+3, y+8, width-6, 3, Color("#b68b58"))
	Art.box(c, x+4, y+11, width-8, 18, Color("#43312a"))
	for i in range(9):
		Street.bowls(c, Vector2(x+72+i*17,y+9),2+i%3,Color("#9e9c8c") if i%3 else Color("#686d67"))
	Street.steamer(c, Vector2(x+18,y+33),13)
	Street.steamer(c, Vector2(x+47,y+33),14,true)
	for i in range(6):
		var ceramic := Color("#cfbc99") if i%3 == 0 else Color("#9c6655") if i%3 == 1 else Color("#9cabb0")
		Street.bowls(c, Vector2(x+75+i*19,y+33),2+i%4,ceramic)
	var pan := Vector2(x+width-21,y+26)
	Art.oval(c, pan, 13, 7, INK)
	Art.oval(c, pan-Vector2(1,1), 10, 4, Color("#b99167"))
	for i in range(5):
		Art.box(c, pan.x-7+i*3,pan.y-2+i%2,2,1,Color("#e5c694"))
	Art.box(c, x-3, y+33, width+6, 5, Color("#ce9b65"))
	Art.box(c, x-3, y+38, width+6, 4, INK)
	Art.box(c, x, y+42, width, 7, Color("#5b4f43"))
	for sx in counter_stools(wall):
		var foot := wall.end.y+10
		Art.box(c,sx-6,foot-7,2,9,INK)
		Art.box(c,sx+4,foot-7,2,9,INK)
		Art.box(c,sx-6,foot-3,11,1,Color("#9c6c4a"))
		Art.oval(c,Vector2(sx,foot-9),9,4,INK)
		Art.oval(c,Vector2(sx-1,foot-10),7,3,Color("#b98658"))

static func _curtain(c: CanvasItem, x: float, base: float) -> void:
	Art.box(c, x-12, base-22, 24, 20, Color("#342728"))
	for offset in [-12, 2]:
		Art.box(c,x+offset,base-37,10,22,Color("#ad907a"))
		Art.box(c,x+offset+1,base-35,2,17,Color("#866a58"))
		Art.box(c,x+offset+8,base-35,1,20,Color("#c3a58a"))

static func _door(c: CanvasItem, x: float, base: float, accent: Color) -> void:
	Art.box(c,x-17,base-40,34,40,INK)
	Art.box(c,x-15,base-37,30,37,Color("#594031").lerp(accent,0.19))
	Art.box(c,x-12,base-35,24,34,Color("#7b583b").lerp(accent,0.13))
	Art.box(c,x-10,base-32,20,12,INK)
	Street.lattice(c,Rect2(x-9,base-32,18,13),true)
	for dx in [-8,-2,4,9]:
		Art.box(c,x+dx,base-17,1,14,TRIM.lightened(0.34))
	Art.box(c,x+6,base-17,4,3,Color("#ebc17d"))
	Art.box(c,x+7,base-17,2,1,LIGHT)
	Art.box(c,x-19,base-2,38,4,Color("#776b5f"))
	Art.box(c,x-21,base+2,42,3,Color("#b19a76"))
	Art.box(c,x-18,base+5,36,2,Color("#776b5f"))

static func _display(c: CanvasItem, area: Rect2, accent: Color, kind: String) -> void:
	c.draw_rect(area.grow(3),INK)
	c.draw_rect(area,Color("#4c382e"))
	for row in range(2):
		var shelf := area.position.y+12+row*12
		var col := 0
		for x in range(int(area.position.x)+3,int(area.end.x)-10,10):
			goods(c,Vector2(x,shelf),kind,col+row)
			col += 1
		Art.box(c,area.position.x,shelf,area.size.x,2,Color("#a97a4e"))
	Art.box(c,area.position.x-4,area.end.y-3,area.size.x+8,3,Color("#d4a36b"))
	Art.box(c,area.position.x-4,area.end.y,area.size.x+8,4,TRIM)
	Art.box(c,area.position.x-3,area.position.y-3,area.size.x+6,3,accent.darkened(0.24))

static func goods(c: CanvasItem, p: Vector2, kind: String, index: int) -> void:
	match kind:
		"general":
			var tint: Color = [Color("#917051"),Color("#a76047"),Color("#6f7d5b"),Color("#ac9461"),Color("#647a7c")][index%5]
			Art.box(c,p.x,p.y-7,8,7,tint.darkened(0.31))
			Art.box(c,p.x+1,p.y-6,6,5,tint)
			Art.box(c,p.x+2,p.y-4,4,2,tint.lightened(0.34))
		"flowers":
			Art.box(c,p.x+1,p.y-5,6,5,Color("#b88061"))
			Art.box(c,p.x+3,p.y-14,2,10,Color("#7b9c59"))
			Art.box(c,p.x,p.y-15,8,5,Color("#e59eb0") if index%2==0 else LIGHT)
		"produce":
			Art.box(c,p.x,p.y-7,10,7,Color("#52382f"))
			Art.box(c,p.x+1,p.y-8,8,5,Color("#d68e59") if index%2==0 else Color("#9da664"))
		"grill":
			Art.box(c,p.x+2,p.y-12,1,11,Color("#d6ae74"))
			Art.box(c,p.x,p.y-12,6,3,Color("#d78955"))
			Art.box(c,p.x,p.y-8,6,3,Color("#b25e49"))
		"midnight":
			match index % 4:
				0, 1:
					Art.box(c,p.x+1,p.y-8,8,7,Color("#f3d4a3"))
					Art.box(c,p.x+2,p.y-9,6,2,Color("#ffe3b3"))
					Art.box(c,p.x+3,p.y-4,4,3,Color("#506151"))
				2:
					Art.box(c,p.x,p.y-6,11,5,Color("#bd7863"))
					Art.box(c,p.x-1,p.y-7,13,2,Color("#f3cb94"))
				3:
					Art.box(c,p.x+2,p.y-9,6,8,Color("#ad9a5f"))
					Art.box(c,p.x+2,p.y-10,7,2,LIGHT)
					Art.box(c,p.x+8,p.y-7,2,3,Color("#d4ab70"))
		_:
			Art.box(c,p.x,p.y-4,10,4,Color("#633d30"))
			Art.box(c,p.x+1,p.y-8,8,6,Color("#f3d4a3"))
			Art.box(c,p.x+2,p.y-9,5,2,Color("#ffe3b3"))
			Art.box(c,p.x+3,p.y-5,4,3,Color("#cd8a6a"))

static func _sign(c: CanvasItem, p: Vector2, title: String, accent: Color, width: int, lit: bool = false) -> void:
	var left := roundf(p.x-width/2.0)
	Art.box(c,left-2,p.y-5,width+4,23,INK)
	var frame := Color("#ad633b") if lit else Street.BRASS.darkened(0.36)
	var panel := Color("#ebbc79") if lit else accent.darkened(0.36)
	Art.box(c,left,p.y-3,width,19,frame)
	Art.box(c,left+2,p.y-1,width-4,15,panel)
	Art.box(c,left+3,p.y-2,width-6,1,frame.lightened(0.28))
	Art.box(c,left+2,p.y+13,width-4,1,panel.darkened(0.16))
	for x in [left+3,left+width-5]:
		Art.box(c,x,p.y+1,2,2,frame.lightened(0.34))
		Art.box(c,x,p.y+11,2,2,frame.darkened(0.25))
	c.draw_string(ThemeDB.fallback_font,Vector2(left,p.y+11),title,HORIZONTAL_ALIGNMENT_CENTER,width,11,
		Color("#54321c") if lit else LIGHT)
