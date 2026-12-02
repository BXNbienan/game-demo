extends RefCounted
## Fixed farm features and the small patterns that give the landscape texture.
const Art = preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
static func cottage(c: CanvasItem, r: Rect2) -> void:
	var x := r.position.x
	var right := r.end.x
	var eaves := r.position.y+44
	var foot := r.end.y
	var center := r.get_center().x
	Street.bricks(c,Rect2(x,eaves,r.size.x,foot-eaves),Color("#a09986"))
	Street.bricks(c,Rect2(x,foot-26,r.size.x,26),Color("#6f716b"),12,7)
	for edge in [x,right-9]:
		Street.bricks(c,Rect2(edge,eaves,9,foot-eaves),Color("#997260"),8,6)
	Art.box(c,x,eaves+1,r.size.x,6,Color("#393034",0.84))
	Street.roof(c,int(x)-8,int(right)+8,int(eaves),8)
	for window_x in [x+16, right-49]:
		Street.lattice(c,Rect2(window_x,eaves+17,32,25),true)
	Art.box(c,center-16,eaves+13,32,foot-eaves-13,Street.INK)
	Art.box(c,center-13,eaves+16,26,foot-eaves-18,Color("#7a583b"))
	Street.lattice(c,Rect2(center-10,eaves+21,20,17),true)
	for k in range(4):
		Art.box(c,center-11+k*6,foot-26,1,23,Color("#a27a4e"))
	Art.box(c,center+7,foot-22,3,2,Street.BRASS)
	Art.box(c,center-18,foot-3,36,5,Color("#454344"))
	Art.box(c,center-20,foot+1,40,4,Color("#8e8270"))
	for i in range(4):
		var p := Vector2(center-9+(i%2)*12+i,foot+8+i*4)
		Art.oval(c,p,5+i%2,2,Color("#9f8a6b"))
	for i in range(3):
		_dry_bundle(c,Vector2(x+8+i*7,eaves+11),Color("#a84e3d"),i)
		_dry_bundle(c,Vector2(right-31+i*8,eaves+10),Color("#d8aa62"),i)
	Street.crock(c,Vector2(x+18,foot-1),Color("#98604a"))
	Street.crock(c,Vector2(x+32,foot-1),Color("#586c6d"),6)
	for i in range(6):
		var p := Vector2(right-45+i*5,foot-3)
		Art.box(c,p.x,p.y-10-i%3*4,4,10+i%3*4,Color("#614331"))
		Art.box(c,p.x+1,p.y-9-i%3*4,2,8+i%3*4,Color("#ae8259"))

## A woven sieve on a low trestle. Small red peppers curl; the grain forms a pale mound.
static func drying_tray(c: CanvasItem, foot: Vector2, peppers: bool) -> void:
	var bowl := foot - Vector2(0, 11)
	Art.oval(c, foot + Vector2(2, 1), 16, 4, Color("#392d26", 0.34))
	for dx in [-12, 10]:
		Art.box(c, foot.x+dx, foot.y-10, 3, 11, Color("#513c2d"))
		Art.box(c, foot.x+dx, foot.y-8, 1, 7, Color("#b18857"))
	Art.box(c, foot.x-9, foot.y-4, 20, 2, Color("#765039"))
	Art.oval(c, bowl+Vector2.DOWN, 18, 8, Color("#4e3928"))
	Art.oval(c, bowl, 17, 7, Color("#dfa968"))
	Art.oval(c, bowl, 15, 5, Color("#aa794b"))
	for dx in range(-12, 13, 4):
		Art.box(c, bowl.x+dx, bowl.y-2, 1, 5, Color("#ca995e"))
		Art.box(c, bowl.x+dx, bowl.y+5, 2, 1, Color("#e8bb7b"))
	for i in range(13):
		var row := floori(i / 5.0)
		var p := bowl + Vector2(-10 + (i%5)*4 + row%2, -3 + row*2)
		if peppers:
			Art.box(c, p.x, p.y, 3, 2, Color("#953e31"))
			Art.box(c, p.x+1, p.y-1, 2, 1, Color("#df7351"))
			Art.box(c, p.x-1, p.y, 1, 1, Color("#566341"))
		else:
			Art.box(c, p.x, p.y, 3, 2, Color("#c49a55"))
			Art.box(c, p.x+i%2, p.y, 2, 1, Color("#f0d592"))

static func meadow(c: CanvasItem, origin: Vector2, seed: int) -> void:
	var petals := Color("#e8dda9") if seed % 3 else Color("#d9ac98")
	for tuft in range(14):
		var p := origin + Vector2(posmod(tuft*17 + seed*11, 41)-20, posmod(tuft*tuft + seed*tuft*3, 17)-8)
		var h := 3 + posmod(tuft*3 + seed, 5)
		Art.box(c, p.x-3, p.y, 7, 2, Color("#677849"))
		Art.box(c, p.x, p.y-h, 1, h+1, Color("#536944"))
		Art.box(c, p.x-2, p.y-3, 2, 3, Color("#849353"))
		Art.box(c, p.x+1, p.y-3, 2, 2, Color("#a2ab64"))
		if tuft % 3 == 0:
			Art.box(c, p.x-2, p.y-h-1, 5, 1, petals)
			Art.box(c, p.x, p.y-h-2, 2, 3, petals)
			Art.box(c, p.x, p.y-h-1, 1, 1, Color("#c49044"))

static func cattails(c: CanvasItem, base: Vector2) -> void:
	for i in range(5):
		var p := base + Vector2(i*3-6, (i*3)%4)
		var h := 9 + (i*7)%11
		c.draw_line(p, p + Vector2(-3, -h+3), Color("#667740"), 1)
		Art.box(c, p.x, p.y-h, 1, h, Color("#536643"))
		Art.box(c, p.x-3, p.y-h+4, 1, 4, Color("#a0a45c"))
		if i % 2 == 0:
			Art.box(c, p.x-1, p.y-h-4, 3, 6, Color("#795333"))
			Art.box(c, p.x-1, p.y-h-4, 1, 4, Color("#b28e58"))

static func _dry_bundle(c: CanvasItem, p: Vector2, tint: Color, index: int) -> void:
	Art.box(c,p.x,p.y-3,1,6,Street.INK)
	for i in range(5+index%2):
		var x := p.x-2+posmod(i*7+index,4)
		Art.box(c,x,p.y+i*3,3,4,tint.darkened(0.21))
		Art.box(c,x,p.y+i*3,2,3,tint.lightened(float(i%3)*0.1))

static func bamboo(c: CanvasItem, p: Vector2) -> void:
	Art.oval(c,p+Vector2(4,4),25,7,Color("#434d32",0.38))
	for i in range(7):
		var x := p.x-17+i*5
		var height := 29+posmod(i*17+int(p.y),19)
		var y := p.y-height
		Art.box(c,x,y,4,height,Color("#324635"))
		Art.box(c,x+1,y,2,height,Color("#6f854b"))
		for node in range(int(y)+7,int(p.y),7):
			Art.box(c,x,node,4,1,Color("#3e5238"))
		for leaf in range(3):
			var q := Vector2(x+(-5 if (i+leaf)%2 else 5),y+5+leaf*9)
			var direction := -1 if (i+leaf)%2 else 1
			c.draw_line(Vector2(x+2,q.y+6),q,Color("#354e38"),1)
			for tip in range(3):
				c.draw_line(q,q+Vector2((3+tip*2)*direction,-5+tip*3),Color("#547047"),2)
				Art.box(c,q.x+tip*direction,q.y-tip,2,1,Color("#91a45c"))

static func fence(c: CanvasItem, r: Rect2, vertical: bool = false) -> void:
	if vertical:
		for y in range(int(r.position.y),int(r.end.y)-1,10):
			_post(c,Vector2(r.position.x+1,y-5))
			Art.box(c,r.position.x+1,y,3,8,Color("#9b794b"))
		return
	Art.box(c,r.position.x,r.position.y+1,r.size.x,8,Color("#554b36",0.55))
	for h in [-7,1]:
		Art.box(c,r.position.x,r.position.y+h,r.size.x,3,Color("#594632"))
		Art.box(c,r.position.x,r.position.y+h,r.size.x,1,Color("#af925d"))
	for x in range(int(r.position.x),int(r.end.x)-1,11):
		_post(c,Vector2(x,r.position.y-10))
		if x+9<int(r.end.x):
			c.draw_line(Vector2(x+3,r.position.y+1),Vector2(x+9,r.position.y-5),Color("#917347"),1)

static func _post(c: CanvasItem, p: Vector2) -> void:
	Art.box(c,p.x-1,p.y-1,5,18,Color("#47382b"))
	Art.box(c,p.x,p.y,3,15,Color("#b79660"))
	Art.box(c,p.x,p.y,1,14,Color("#d4b57b"))
	for y in [4,10]:
		Art.box(c,p.x-1,p.y+y,5,1,Color("#675033"))
