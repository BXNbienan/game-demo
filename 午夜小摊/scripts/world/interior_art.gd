extends RefCounted
## Shared three-quarter-view furniture and room finishes.
const Art = preload("res://scripts/world/pastoral_art.gd")
const INK := Color("#503428")
const WOOD := Color("#976039")
const EDGE := Color("#d39b5d")

static func room(c: CanvasItem, size: Vector2, floor_y: int, wallpaper: Color, trim: Color) -> void:
	c.draw_rect(Rect2(0,0,size.x,floor_y),wallpaper)
	for x in range(6,int(size.x),12):
		Art.box(c,x,0,1,floor_y-16,wallpaper.darkened(0.08))
		for y in range(11,floor_y-20,20):
			Art.box(c,x+3,y+(x%3)*3,2,2,wallpaper.lightened(0.15))
	Art.box(c,0,floor_y-24,size.x,24,trim.darkened(0.15))
	Art.box(c,0,floor_y-25,size.x,3,trim.lightened(0.14))
	for x in range(12,int(size.x)-16,24):
		Art.box(c,x,floor_y-20,21,15,trim)
		Art.box(c,x+1,floor_y-19,18,1,trim.lightened(0.18))
		Art.box(c,x+2,floor_y-8,17,1,trim.darkened(0.24))
	Art.box(c,0,floor_y-4,size.x,4,INK)
	for x in [0,size.x-9]:
		Art.box(c,x,0,9,floor_y+5,INK)
		Art.box(c,x+1,0,3,floor_y+1,trim)

static func rug(c: CanvasItem, r: Rect2, thread: Color) -> void:
	c.draw_rect(r,thread.darkened(0.45))
	c.draw_rect(r.grow(-2),thread)
	c.draw_rect(r.grow(-5),thread.lightened(0.18),false,1)
	c.draw_rect(r.grow(-8),thread.darkened(0.12))
	for x in range(int(r.position.x)+11,int(r.end.x)-10,9):
		for y in range(int(r.position.y)+12,int(r.end.y)-10,8):
			Art.box(c,x+(y%3),y,3,1,thread.lightened(0.21))
			Art.box(c,x+(y%3)+1,y-1,1,3,thread.lightened(0.21))
	for x in range(int(r.position.x)+4,int(r.end.x)-3,4):
		Art.box(c,x,r.end.y,2,2,Color("#ddc49a"))

static func table(c: CanvasItem, r: Rect2, cloth: Color) -> void:
	Art.box(c,r.position.x+3,r.end.y-3,r.size.x-1,9,Color("#4b302c",0.27))
	for x in [r.position.x+4,r.end.x-9]:
		Art.box(c,x,r.end.y-11,5,14,INK)
		Art.box(c,x+1,r.end.y-8,2,10,WOOD)
	Art.box(c,r.position.x,r.position.y,r.size.x,r.size.y-2,INK)
	Art.box(c,r.position.x+2,r.position.y+1,r.size.x-4,r.size.y-10,EDGE)
	Art.box(c,r.position.x+3,r.position.y+3,r.size.x-6,r.size.y-13,Color("#b77d4a"))
	for y in range(int(r.position.y)+7,int(r.end.y)-9,5):
		Art.box(c,r.position.x+5,y,r.size.x-10,1,Color("#9e683e"))
	Art.box(c,r.position.x+1,r.end.y-9,r.size.x-2,5,WOOD)
	Art.box(c,r.get_center().x-10,r.position.y+2,20,r.size.y-6,cloth.darkened(0.24))
	Art.box(c,r.get_center().x-9,r.position.y+2,18,r.size.y-11,cloth)
	for x in [-7,7]:
		Art.box(c,r.get_center().x+x,r.position.y+4,1,r.size.y-14,cloth.lightened(0.35))
	tea(c,r.get_center()+Vector2(-4,-4))

static func tea(c: CanvasItem, p: Vector2) -> void:
	Art.oval(c,p+Vector2(0,2),7,3,Color("#5e4540",0.42))
	Art.box(c,p.x-4,p.y-3,8,6,Color("#f1d7ae"))
	Art.box(c,p.x+4,p.y-2,2,3,Color("#e0c298"))
	Art.box(c,p.x-3,p.y-2,6,2,Color("#859158"))
	Art.box(c,p.x-2,p.y+2,4,1,Color("#ba936f"))

static func cupboard(c: CanvasItem, r: Rect2) -> void:
	Art.box(c,r.position.x+3,r.end.y-2,r.size.x,7,Color("#4b302c",0.28))
	c.draw_rect(r,INK)
	Art.box(c,r.position.x+2,r.position.y+2,r.size.x-4,5,EDGE)
	for y in [r.position.y+9,r.position.y+29]:
		Art.box(c,r.position.x+4,y,r.size.x-8,15,Color("#67462c"))
		for i in range(4):
			var tint: Color = [Color("#9a675f"),Color("#a29e6c"),Color("#dfae70"),Color("#638989")][i]
			var x: float = r.position.x+7+i*9
			var top: float = y+2+i%3*2
			Art.box(c,x,top,6,y+14-top,tint)
			Art.box(c,x,top,6,1,tint.lightened(0.34))
		Art.box(c,r.position.x+2,y+14,r.size.x-4,2,EDGE)
	Art.box(c,r.position.x+2,r.end.y-14,r.size.x-4,11,WOOD)
	Art.box(c,r.get_center().x-4,r.end.y-11,8,2,Color("#e4b477"))

static func bed(c: CanvasItem, p: Vector2) -> void:
	var x := p.x - 34
	var y := p.y - 26
	Art.box(c,x+3,y+46,65,12,Color("#4b302c",0.3))
	Art.box(c,x,y-5,68,15,INK)
	Art.box(c,x+4,y-6,60,5,EDGE)
	Art.box(c,x+5,y-2,58,13,WOOD)
	Art.box(c,x+3,y+5,62,48,INK)
	Art.box(c,x+6,y+6,56,43,Color("#eadaca"))
	Art.box(c,x+13,y+9,40,10,Color("#faf0d7"))
	Art.box(c,x+16,y+9,34,2,Color("#fff8e5"))
	Art.box(c,x+6,y+23,56,26,Color("#825c79"))
	for row in range(3):
		for col in range(7):
			var px := x+7+col*8
			var py := y+23+row*8
			Art.box(c,px,py,7,7,Color("#b9757d") if (row+col)%2==0 else Color("#ce9a88"))
			Art.box(c,px+1,py+1,5,1,Color("#ebbd99"))
	Art.box(c,x+3,y+49,62,6,WOOD)
	Art.box(c,x+4,y+49,60,1,EDGE)
	for dx in [4,59]:
		Art.box(c,x+dx,y+53,5,4,INK)

static func hearth(c: CanvasItem, p: Vector2, time: float) -> void:
	Art.box(c,p.x-23,p.y-15,46,33,INK)
	for row in range(3):
		for col in range(4):
			Art.box(c,p.x-21+col*11,p.y-14+row*7,10,6,Color("#91736b") if (row+col)%2==0 else Color("#795c57"))
	Art.box(c,p.x-12,p.y-7,24,18,Color("#3b3032"))
	Art.box(c,p.x-9,p.y+5,18,3,Color("#754335"))
	for i in range(3):
		var flame := 4+roundi(sin(time*7.0+i*2)*2)
		Art.box(c,p.x-7+i*5,p.y+5-flame,4,flame,Color("#de7842"))
		Art.box(c,p.x-6+i*5,p.y+3,2,2,Color("#ffd083"))
	Art.box(c,p.x-22,p.y+12,44,4,Color("#a48070"))
