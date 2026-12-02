extends RefCounted
## Decor for the expanded restaurant. Footprints are shared with WorldLayout.
const Art = preload("res://scripts/world/pastoral_art.gd")
const Room = preload("res://scripts/world/interior_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const Layout := preload("res://scripts/world/world_layout.gd")
const INK := Color("#332522")
const WOOD := Color("#77503a")
const EDGE := Color("#b9865d")

static func background(c: CanvasItem, size: Vector2) -> void:
	_floor(c,size)
	Room.room(c,size,64,Color("#654b3e"),Color("#573829"))
	var kitchen := GameData.SHOP_KITCHEN
	for y in range(int(kitchen.position.y),int(kitchen.end.y),12):
		for x in range(int(kitchen.position.x),int(kitchen.end.x),12):
			var h := posmod(x*17+y*31+x*y,17)
			var pair := (floori(x/12.0)+floori(y/12.0))%2
			var color := Color("#42655f") if pair==0 else Color("#818d71") if h<13 else Color("#b6a574")
			color = color.lightened(h*0.008)
			Art.box(c,x,y,mini(12,int(kitchen.end.x)-x),mini(12,int(kitchen.end.y)-y),color.darkened(0.24))
			Art.box(c,x,y,mini(11,int(kitchen.end.x)-x),mini(11,int(kitchen.end.y)-y),color)
	for x in [76,177,297,697]:
		glass(c,Rect2(x-25,15,50,33))
	_utensil_rail(c, Vector2(107, 24))
	_fish_print(c, Rect2(471, 11, 73, 32))
	var dining := GameData.SHOP_DINING_RUG
	_woven_rug(c, Rect2(dining.position, Vector2(dining.size.x, 110)), Color("#773f3d"), Color("#b98563"))
	_woven_rug(c, Rect2(303, 306, 238, 86), Color("#773f3d"), Color("#b98563"))
	_woven_rug(c, Rect2(23,293,198,111), Color("#524447"), Color("#a78a6c"))
	_woven_rug(c, Rect2(548,313,143,105), Color("#485b51"), Color("#9e9a74"))
	_woven_rug(c, Rect2(336,410,48,34), Color("#485d62"), Color("#928e79"))
	for x in [419,467,515,563,611,650]:
		var p := Vector2(x,GameData.SHOP_BAR.end.y+10)
		draw_stool(c,p,Color("#995c3a"))
	_kitchen_shelf(c, Layout.KITCHEN_SHELF)
	Art.box(c,0,size.y-13,336,13,INK)
	Art.box(c,384,size.y-13,size.x-384,13,INK)
	Art.box(c,0,size.y-13,336,2,EDGE.darkened(0.25))
	Art.box(c,384,size.y-13,size.x-384,2,EDGE.darkened(0.25))
	Art.box(c,336,size.y-13,48,13,Color("#6b4b3e"))
	Art.box(c,339,size.y-10,42,6,Color("#b38360"))
	Art.box(c,331,size.y-20,6,20,INK)
	Art.box(c,383,size.y-20,6,20,INK)
	Art.box(c,337,size.y-20,46,3,EDGE)

static func _floor(c: CanvasItem, size: Vector2) -> void:
	var floor_area := Rect2(Vector2(0, 64), size-Vector2(0, 64))
	c.draw_rect(floor_area, Color("#443028"))
	var palette := [Color("#80563f"), Color("#855941"), Color("#8a5e46"), Color("#76503b"), Color("#8e654c")]
	for row in range(ceili(floor_area.size.y/12.0)):
		var y := floor_area.position.y+row*12
		var x := -posmod(row*23, 37)
		var col := 0
		while x < size.x:
			var seed := posmod(row*31+col*47+row*col*3, 53)
			var length := 37+seed%24
			var plank := Rect2(x,y,length-1,11).intersection(floor_area)
			if plank.has_area():
				_floorboard(c, plank, palette[seed%palette.size()], seed)
			x += length
			col += 1

static func _floorboard(c: CanvasItem, board: Rect2, wood: Color, seed: int) -> void:
	c.draw_rect(board, wood)
	if board.size.x < 16 or board.size.y < 9:
		return
	var p := board.position
	Art.box(c, p.x+1, p.y, board.size.x-2, 1, wood.lightened(0.10))
	Art.box(c, p.x+1, board.end.y-1, board.size.x-2, 1, wood.darkened(0.11))
	Art.box(c, p.x+2, p.y+3, 1, 1, wood.darkened(0.31))
	Art.box(c, p.x+2, p.y+8, 1, 1, wood.darkened(0.28))
	for i in range(4):
		var offset := 4 + posmod(seed*13+i*17, int(board.size.x)-12)
		var length := minf(5+posmod(seed+i*5, 13), board.size.x-offset-1)
		var y := p.y+3+i*2
		var tone := wood.lightened(0.095) if i == 1 else wood.darkened(0.10)
		Art.box(c, p.x+offset, y, length, 1, tone)
		if length >= 6:
			Art.box(c, p.x+offset+3, y-1, length-5, 1, Color(tone, 0.65))
	if seed < 13 and board.size.x > 27:
		var knot := p+Vector2(board.size.x-10,6)
		Art.box(c, knot.x-5, knot.y-1, 8, 3, wood.darkened(0.12))
		Art.box(c, knot.x-3, knot.y, 4, 1, wood.darkened(0.28))
		Art.box(c, knot.x-5, knot.y+2, 8, 1, wood.lightened(0.13))

static func _woven_rug(c: CanvasItem, area: Rect2, base: Color, thread: Color) -> void:
	Art.box(c, area.position.x+1, area.position.y+2, area.size.x+2, area.size.y+1, Color(INK, 0.46))
	c.draw_rect(area, base.darkened(0.47))
	c.draw_rect(area.grow(-2), base)
	c.draw_rect(area.grow(-3), thread.darkened(0.16), false, 1)
	c.draw_rect(area.grow(-7), thread.darkened(0.28), false, 1)
	c.draw_rect(area.grow(-9), base.darkened(0.12))
	for x in range(int(area.position.x)+6, int(area.end.x)-6):
		if x%5 < 3:
			for y in [area.position.y+5,area.end.y-6]:
				Art.box(c, x, y, 1, 1, thread)
		if x%3 == 0:
			Art.box(c, x, area.end.y, 1, 1+x%2, thread)
	for y in range(int(area.position.y)+6, int(area.end.y)-6, 4):
		for x in [area.position.x+5,area.end.x-6]:
			Art.box(c, x, y, 1, 2, thread)
	for y in range(int(area.position.y)+15, int(area.end.y)-12, 12):
		var offset := 7 * (floori((y-area.position.y)/12.0)%2)
		for x in range(int(area.position.x)+14+offset,int(area.end.x)-12,14):
			var tone := base.lerp(thread, 0.42)
			Art.box(c, x-2, y, 5, 1, tone)
			Art.box(c, x-1, y-1, 3, 3, tone)
			Art.box(c, x, y, 1, 1, base.darkened(0.31))

static func draw_stool(c: CanvasItem, p: Vector2, tint: Color) -> void:
	Art.oval(c,p+Vector2(0,5),10,4,Color(INK,0.43))
	for x in [-6,4]:
		Art.box(c,p.x+x,p.y-3,2,9,INK)
		Art.box(c,p.x+x,p.y+1,1,4,tint.darkened(0.24))
	Art.box(c,p.x-5,p.y+3,11,1,INK)
	Art.oval(c,p-Vector2(0,3),9,5,INK)
	Art.oval(c,p-Vector2(1,4),8,4,tint)
	Art.box(c,p.x-5,p.y-6,8,1,tint.lightened(0.22))

static func _kitchen_shelf(c: CanvasItem, r: Rect2) -> void:
	bench(c,r,Color("#8e603c"))
	Street.steamer(c,Vector2(r.position.x+58,r.position.y+12),11)
	Street.steamer(c,Vector2(r.position.x+84,r.position.y+12),11,true)
	for i in [0,1,5,7]:
		Street.bowls(c,Vector2(r.position.x+14+i*22,r.position.y+13),2+i%3,Color("#d4c49c"))
	Street.crock(c,Vector2(r.end.x-14,r.position.y+13),Color("#687e77"),6)

static func dining_table(c: CanvasItem, r: Rect2) -> void:
	var p := r.get_center()
	var top := Rect2(r.position-Vector2(0,12),r.size+Vector2(0,12))
	bench(c,top,Color("#a1704c"))
	Art.box(c, top.position.x+3, top.position.y+3, top.size.x-6, 1, Color("#c49464"))
	Art.box(c, top.end.x-15, top.position.y+15, 9, 1, Color("#b1855a"))
	Art.box(c, top.end.x-10, top.position.y+16, 6, 1, Color("#8b5d43"))
	Art.box(c, top.position.x+4, top.end.y-8, 1, 1, Color("#b69066"))
	Art.box(c, top.end.x-6, top.end.y-8, 1, 1, Color("#b69066"))
	for dx in [-17,14]:
		Street.bowls(c,p+Vector2(dx,-1),1,Color("#dbc5a0"))
	var q := p-Vector2(0,10)
	Art.oval(c,q+Vector2(1,2),8,5,INK)
	Art.oval(c,q,6,4,Color("#c8b18d"))
	Art.box(c,q.x-2,q.y-5,4,2,Color("#eee1be"))
	Art.box(c,q.x-7,q.y-1,3,2,Color("#b9a38c"))
	Art.box(c,q.x+5,q.y-3,3,4,Color("#9f8c75"))
	Room.tea(c,p+Vector2(12,-19))
	Room.tea(c,p+Vector2(-13,-19))
	Art.box(c, p.x-20, p.y-10, 4, 5, Color("#718b80"))
	for offset in [0, 3]:
		var end := p + Vector2(-11, -6+offset)
		c.draw_line(end-Vector2(12, 3), end, Color("#e1bb81"), 1)

static func _utensil_rail(c: CanvasItem, p: Vector2) -> void:
	Art.box(c, p.x, p.y, 39, 4, INK)
	Art.box(c, p.x+1, p.y, 37, 1, EDGE)
	for dx in [5, 17, 30]:
		Art.box(c, p.x+dx, p.y-1, 2, 3, Color("#cfa568"))
		Art.box(c, p.x+dx, p.y+3, 2, 10, Color("#c2a077"))
	# Soup ladle, perforated skimmer and cleaver hang at different heights.
	Art.oval(c, p+Vector2(6,15), 5, 4, INK)
	Art.oval(c, p+Vector2(6,14), 4, 3, Color("#b8b7a0"))
	Art.box(c, p.x+4, p.y+13, 4, 1, Color("#d9d6bc"))
	Art.oval(c, p+Vector2(18,17), 5, 5, Color("#9e8c6c"))
	for hole in [Vector2(16,15), Vector2(19,16), Vector2(17,18)]:
		Art.box(c, p.x+hole.x, p.y+hole.y, 1, 1, WOOD)
	Art.box(c, p.x+29, p.y+11, 8, 8, INK)
	Art.box(c, p.x+30, p.y+11, 6, 7, Color("#9ba9a0"))
	Art.box(c, p.x+35, p.y+12, 1, 6, Color("#d5cfb0"))

static func _fish_print(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r, INK)
	c.draw_rect(r.grow(-1), EDGE.darkened(0.18))
	c.draw_rect(r.grow(-3), Color("#ded0a9"))
	c.draw_rect(r.grow(-5), Color("#c3b28e"), false, 1)
	var p := r.get_center().round() + Vector2(0, 1)
	var ink := Color("#49665f")
	Art.oval(c, p, 15, 6, ink)
	for i in range(6):
		Art.box(c, p.x-20+i, p.y-6+i, 2, 13-2*i, ink)
	Art.box(c, p.x-7, p.y-7, 9, 2, ink)
	Art.box(c, p.x-4, p.y+4, 6, 3, ink)
	Art.box(c, p.x+8, p.y-3, 2, 2, Color("#e4d6af"))
	for i in range(4):
		Art.box(c, p.x-8+i*3, p.y-1+i%2, 2, 1, Color("#92a18a"))
	Art.box(c, r.end.x-14, r.end.y-12, 6, 6, Color("#a74b38"))
	Art.box(c, r.end.x-12, r.end.y-10, 2, 2, Color("#dfba85"))

static func glass(c: CanvasItem, area: Rect2) -> void:
	c.draw_rect(area,INK)
	c.draw_rect(area.grow(-3),Color("#3c5663"))
	Art.box(c,area.position.x+5,area.position.y+5,area.size.x-10,2,Color("#718592"))
	Art.box(c,area.get_center().x-1,area.position.y+3,2,area.size.y-6,WOOD)
	Art.box(c,area.position.x+3,area.get_center().y,area.size.x-6,2,WOOD)
	Art.box(c,area.position.x-3,area.end.y-1,area.size.x+6,4,EDGE.darkened(0.18))

static func divider(c: CanvasItem, area: Rect2) -> void:
	c.draw_rect(area,INK)
	if area.size.x > 20:
		Street.bricks(c, area.grow(-1), Color("#795041"), 17, 4)
	else:
		Art.box(c,area.position.x+1,area.position.y+1,area.size.x-2,area.size.y-4,WOOD)
		Art.box(c,area.position.x+1,area.position.y+1,area.size.x-2,2,EDGE)

static func bench(c: CanvasItem, area: Rect2, surface: Color) -> void:
	c.draw_rect(Rect2(area.position+Vector2(3,4),area.size),Color("#4b302c",0.3))
	c.draw_rect(area,INK)
	Art.box(c,area.position.x+2,area.position.y+2,area.size.x-4,area.size.y-16,surface)
	Art.box(c,area.position.x+2,area.position.y+2,area.size.x-4,2,surface.lightened(0.3))
	for x in range(int(area.position.x)+5,int(area.end.x)-7,11):
		Art.box(c,x,area.position.y+6+posmod(x,5),5+x%3,1,surface.darkened(0.17))
	Art.box(c,area.position.x+2,area.end.y-14,area.size.x-4,4,surface.darkened(0.2))
	for x in range(int(area.position.x)+4,int(area.end.x)-8,18):
		Art.box(c,x,area.end.y-9,15,6,WOOD)
		Art.box(c,x+5,area.end.y-8,5,1,EDGE)

static func prep(c: CanvasItem, area: Rect2) -> void:
	bench(c,area,Color("#9d6d44"))
	var p := area.position
	Art.box(c,p.x+10,p.y+7,24,14,Color("#748886"))
	Art.box(c,p.x+12,p.y+9,20,10,Color("#45606a"))
	Art.box(c,p.x+19,p.y+4,5,3,Color("#cad0be"))
	Art.box(c,p.x+46,p.y+6,32,16,Color("#e6b579"))
	Art.box(c,p.x+47,p.y+7,30,2,Color("#f5d298"))
	Art.box(c,p.x+55,p.y+12,8,4,Color("#73a15c"))
	Art.box(c,p.x+65,p.y+12,7,4,Color("#d87c57"))
	Art.box(c,p.x+58,p.y+13,5,1,Color("#aac279"))
	Art.box(c,p.x+67,p.y+13,5,1,Color("#eba575"))
	Art.box(c,p.x+77,p.y+8,5,10,Color("#a6a49a"))
	Art.box(c,p.x+78,p.y+17,3,6,INK)
	Street.crock(c,p+Vector2(7,18),Color("#8a5745"),4)

static func stove(c: CanvasItem, area: Rect2) -> void:
	bench(c,area,Color("#626a70"))
	var p := area.position
	for x in [p.x+15,p.x+46]:
		Art.oval(c,Vector2(x,p.y+13),10,7,Color("#30313a"))
		Art.oval(c,Vector2(x,p.y+13),7,4,Color("#ac6951"))
	Art.box(c,p.x+8,area.end.y-13,area.size.x-16,9,Color("#45414a"))
	for x in [p.x+17,p.x+27,p.x+37,p.x+47]:
		Art.box(c,x,area.end.y-11,3,3,EDGE)

static func bar(c: CanvasItem, area: Rect2) -> void:
	bench(c,area,Color("#9b603f"))
	var p := area.position
	Art.box(c,p.x+7,p.y+8,area.size.x-14,1,Color("#936047"))
	for x in [p.x+41,p.x+80,p.x+137,p.x+181,p.x+238,p.x+268]:
		Room.tea(c,Vector2(x,p.y+13))
	Art.box(c,p.x+11,p.y+8,19,13,Color("#7b675a"))
	Art.box(c,p.x+13,p.y+8,12,5,Color("#c6a97d"))
	Street.crock(c,Vector2(area.end.x-9,p.y+17),Color("#65786f"),5)
	_bar_accounts(c, p+Vector2(94, 4))

static func _bar_accounts(c: CanvasItem, p: Vector2) -> void:
	# Open thread-bound ledger and a five-rod counting frame beside the till.
	Art.box(c, p.x, p.y+2, 18, 11, Color("#354c50"))
	Art.box(c, p.x+1, p.y+1, 16, 10, Color("#e2cc9d"))
	Art.box(c, p.x+9, p.y+1, 1, 10, Color("#9b7954"))
	for i in range(3):
		Art.box(c, p.x+3, p.y+3+i*2, 4+i%2, 1, Color("#9a8a6e"))
	Art.box(c, p.x+13, p.y+7, 3, 3, Color("#b14f3c"))
	Art.box(c, p.x+19, p.y, 20, 13, INK)
	Art.box(c, p.x+20, p.y+1, 18, 11, Color("#a16e47"))
	Art.box(c, p.x+21, p.y+2, 16, 9, Color("#513933"))
	for i in range(5):
		var x := p.x+22+i*3
		Art.box(c, x, p.y+2, 1, 9, Color("#cbab76"))
		Art.box(c, x-1, p.y+2+i%2, 3, 2, Color("#d19358"))
		Art.box(c, x-1, p.y+7+i%3, 3, 2, Color("#b27547"))
	Art.box(c, p.x+20, p.y+5, 18, 1, Color("#ac8357"))

static func bar_shelves(c: CanvasItem) -> void:
	for x in [385,472,559]:
		Art.box(c,x,65,78,39,INK)
		Art.box(c,x+3,68,72,33,Color("#6a4940"))
		for row in range(2):
			for bottle in range(7):
				var tint: Color = [Color("#748c67"),Color("#d59a55"),Color("#8b777e")][(bottle+row)%3]
				var y := 73+row*15
				Art.box(c,x+6+bottle*10,y,6,8,tint)
				Art.box(c,x+8+bottle*10,y-2,2,2,tint.lightened(0.22))
				Art.box(c,x+6+bottle*10,y+3,6,2,Color("#d9bc88"))
			Art.box(c,x+3,81+row*15,72,2,EDGE)
		for i in range(3):
			var p := Vector2(x+16+i*22,65)
			if (x+i)%2:
				Street.crock(c,p,Color("#8d5140"))
			else:
				Street.bowls(c,p,2+i%2,Color("#c8ba98"))

static func lounge(c: CanvasItem, area: Rect2) -> void:
	c.draw_rect(area,INK)
	Art.box(c,area.position.x+3,area.position.y+3,area.size.x-6,14,Color("#764d3c"))
	Art.box(c,area.position.x+3,area.position.y+3,area.size.x-6,2,Color("#a57552"))
	for x in range(int(area.position.x)+7,int(area.end.x)-10,36):
		var tint: Color = [Color("#a46452"),Color("#b4864f"),Color("#96654e"),Color("#85806a")][posmod(floori(x/36.0),4)]
		var rect := Rect2(x,area.position.y+9+posmod(x,3),mini(31,int(area.end.x)-x-5),16)
		c.draw_rect(rect,INK)
		c.draw_rect(rect.grow(-2),tint)
		Art.box(c,rect.position.x+3,rect.position.y+2,rect.size.x-7,1,tint.lightened(0.23))
	Art.box(c,area.position.x+4,area.end.y-4,area.size.x-8,3,WOOD)

static func billiards(c: CanvasItem, area: Rect2, remaining: float) -> void:
	var p := area.position
	bench(c,area,Color("#a46f50"))
	c.draw_rect(Rect2(p+Vector2(8,7),area.size-Vector2(16,21)),Color("#35685c"))
	c.draw_rect(Rect2(p+Vector2(11,10),area.size-Vector2(22,26)),Color("#518374"))
	for x in [p.x+9,area.get_center().x,area.end.x-9]:
		for y in [p.y+8,area.end.y-15]:
			Art.oval(c,Vector2(x,y),5,4,INK)
	var progress := clampf(1.0-remaining/1.8,0,1)
	var motion := sin(progress*PI) if remaining > 0.0 else 0.0
	for i in range(6):
		var tint: Color = [Color("#eddca9"),Color("#d77c54"),Color("#c4a356"),Color("#67a9b7"),Color("#9c798e"),Color("#b86460")][i]
		var ball := p+Vector2(30+i*11+motion*(9-i*2),25+i%3*5+motion*(i%3-1)*10)
		Art.oval(c,ball,4,3,INK)
		Art.oval(c,ball-Vector2(0,1),3,2,tint)
	if remaining <= 0.0:
		for offset in [0,13]:
			var start := p+Vector2(59-offset,17+offset)
			var finish := p+Vector2(108,12+offset*2)
			c.draw_line(start+Vector2(0,1),finish+Vector2(0,1),INK,2)
			c.draw_line(start,finish,Color("#bc9a70"),1)
			c.draw_line(start.lerp(finish,0.65),finish,Color("#6d4d3b"),2)

