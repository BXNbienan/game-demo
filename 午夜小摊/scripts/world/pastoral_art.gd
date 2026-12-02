extends RefCounted
## Original hand-coded pastoral pixel art. All geometry uses logical pixel units.
static func box(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(roundf(x),roundf(y),w,h),col)

static func oval(c: CanvasItem, p: Vector2, rx: int, ry: int, col: Color) -> void:
	for y in range(-ry, ry + 1, 2):
		var half := floori(sqrt(maxf(0,1-pow(float(y)/ry,2))) * rx / 2) * 2
		if half > 0: box(c,p.x-half,p.y+y,half*2,2,col)

static func grass(c: CanvasItem, size: Vector2, view: Rect2) -> void:
	c.draw_rect(Rect2(Vector2.ZERO,size),Color("#78a44c"))
	for y in range(maxi(0,int(view.position.y/12))*12,int(minf(size.y,view.end.y)),12):
		for x in range(maxi(0,int(view.position.x/12))*12,int(minf(size.x,view.end.x)),12):
			var h := posmod(x*31+y*17+x*y,101)
			var px := x + h % 9
			var py := y + h % 7
			if h < 66:
				box(c,px,py,1,3,Color("#5c893f"))
				box(c,px+2,py-1,1,4,Color("#92b754"))
				box(c,px-2,py+2,5,1,Color("#6a9742"))
			elif h > 94:
				box(c,px,py,3,2,Color("#b7c474"))
	for p in [Vector2(470,221),Vector2(620,221),Vector2(610,327),Vector2(620,429),Vector2(52,472)]:
		for i in range(9):
			var x: float = p.x+i*4
			var y: float = p.y+posmod(i*7,11)
			box(c,x,y,1,5,Color("#3d783f"))
			box(c,x-2,y+2,4,1,Color("#568b3d"))
			box(c,x-2,y-2,5,3,Color("#e9a6a2") if i%3==0 else Color("#f2d78a"))
			box(c,x-1,y-3,3,5,Color("#f4c4b0") if i%3==0 else Color("#ffe9a7"))
			box(c,x,y-1,1,1,Color("#b6793e"))

static func path(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r,Color("#9f8c50"))
	c.draw_rect(r.grow(-2),Color("#c9ac70"))
	c.draw_rect(r.grow(-4),Color("#d7bc80"))
	for y in range(int(r.position.y)+5,int(r.end.y)-4,9):
		for x in range(int(r.position.x)+5,int(r.end.x)-4,11):
			var h := posmod(x*7+y*11,13)
			if h < 4: box(c,x,y,2+h,1,Color("#ae915c"))
	for y in range(int(r.position.y)+3,int(r.end.y)-2,13):
		box(c,r.position.x,y,2,3,Color("#789947"))
		box(c,r.end.x-2,y+3,2,3,Color("#789947"))

static func tree(c: CanvasItem, p: Vector2) -> void:
	var variant := posmod(int(p.x*3+p.y*7),5)
	var mossy := variant in [0,3]
	var shade := Color("#3a5239") if not mossy else Color("#505b35")
	var leaf := Color("#536d45") if not mossy else Color("#737d43")
	var sun := Color("#8c9f60") if not mossy else Color("#b2aa64")
	for side in [-1,1]:
		var root := p+Vector2(side*13,11)
		c.draw_line(p+Vector2(0,-3),root,Color("#4b3a2b"),4)
		c.draw_line(p+Vector2(0,-5),root-Vector2(1,1),Color("#926e45"),2)
		c.draw_line(p+Vector2(0,-14),p+Vector2(side*20,-45),Color("#503b2b"),7)
		c.draw_line(p+Vector2(-1,-14),p+Vector2(side*20-1,-45),Color("#8c6843"),3)
	box(c,p.x-7,p.y-41,14,52,Color("#4d382a"))
	box(c,p.x-5,p.y-42,9,54,Color("#86603c"))
	box(c,p.x-4,p.y-36,2,44,Color("#b68b56"))
	for i in range(8):
		box(c,p.x-5+i%4*2,p.y-31+i*5,1,2+i%3,Color("#61432f"))
	var lobes := [Vector2(-27,-42),Vector2(-7,-36),Vector2(16,-35),Vector2(29,-47),
		Vector2(-27,-59),Vector2(-5,-58),Vector2(17,-60),Vector2(-11,-75),Vector2(12,-73)]
	for i in range(lobes.size()):
		var q: Vector2 = p+lobes[i]+Vector2(posmod(i*13+variant,6)-3,posmod(i*7+variant,5))
		oval(c,q,19+i%4,13+i%3,Color("#394532"))
		oval(c,q+Vector2(0,-1),18+i%4,12+i%3,shade)
		oval(c,q+Vector2(-2,-3),17,9,leaf)
		for j in range(32):
			var dx := posmod(j*17+i*7+variant,37)-18
			var dy := posmod(j*j*9+j*7+i*7+variant*3,22)-12
			if dx*dx+dy*dy*2 > 320:
				continue
			var twig := q+Vector2(dx,dy)
			var tint := leaf.lerp(sun, 0.26 if dy > 1 else 0.65)
			if j % 5 == 0 and dy < -1:
				tint = sun
			box(c,twig.x,twig.y+1,4+j%2,2,shade)
			box(c,twig.x+1,twig.y-1,3+j%2,1,tint)
			box(c,twig.x,twig.y,3,1,tint.darkened(0.09))
			if j % 3 == 0:
				box(c,twig.x+2,twig.y-2,1,1,tint.lightened(0.13))

static func well(c: CanvasItem, p: Vector2) -> void:
	oval(c,p+Vector2(3,12),26,9,Color("#465039",0.38))
	oval(c,p+Vector2(0,9),21,7,Color("#3e3e37"))
	box(c,p.x-20,p.y-10,40,20,Color("#4d4c47"))
	for row in range(4):
		for col in range(4):
			var x := p.x-18+col*9+row%2*2
			var y := p.y-8+row*5
			var tint := Color("#818075") if (row+col)%2==0 else Color("#6f7068")
			box(c,x,y,8,4,tint)
			box(c,x+1,y,6,1,tint.lightened(0.22))
	oval(c,p+Vector2(0,-11),22,9,Color("#464640"))
	oval(c,p+Vector2(0,-11),21,8,Color("#929084"))
	oval(c,p+Vector2(0,-11),15,5,Color("#344b52"))
	box(c,p.x-8,p.y-13,13,1,Color("#7d9c94"))
	for dx in [-18,15]:
		box(c,p.x+dx,p.y-35,4,29,Color("#775135"))
		box(c,p.x+dx,p.y-34,1,27,Color("#bf8e51"))
	for row in range(5):
		var y := p.y-48+row*3
		box(c,p.x-18-row,y,36+row*2,4,Color("#513d30"))
		box(c,p.x-17-row,y,34+row*2,2,Color("#896746"))
		for x in range(-14-row,15+row,6):
			box(c,p.x+x,y,1,3,Color("#ad8556"))
	box(c,p.x,p.y-31,1,21,Color("#d6bf82"))
	box(c,p.x-5,p.y-12,10,9,Color("#956440"))

static func window(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(r,Color("#76513b"))
	c.draw_rect(r.grow(-3),Color("#e6c18a"))
	c.draw_rect(r.grow(-5),Color("#8bb7ae"))
	box(c,r.position.x+6,r.position.y+6,r.size.x-12,7,Color("#b7dac2"))
	box(c,r.position.x+r.size.x/2-2,r.position.y+3,4,r.size.y-6,Color("#efd39e"))
	box(c,r.position.x+3,r.position.y+r.size.y/2,r.size.x-6,3,Color("#efd39e"))
	for side in [r.position.x+2,r.end.x-16]:
		box(c,side,r.position.y+2,14,r.size.y-4,Color("#e3ad8c"))
		for i in range(3): box(c,side+2+i*4,r.position.y+3,1,r.size.y-6,Color("#f7cdaa"))
	box(c,r.position.x-3,r.end.y,r.size.x+6,4,Color("#ac7c4d"))

static func backdrop(c: CanvasItem, size: Vector2) -> void:
	box(c,0,0,size.x,120,Color("#263140"))
	for house in [{"x":18,"w":166,"roof":Color("#4f7777")},{"x":196,"w":164,"roof":Color("#936752")},{"x":462,"w":168,"roof":Color("#686486")}]:
		var x: int = house.x
		var w: int = house.w
		var roof: Color = house.roof
		box(c,x,48,w,72,Color("#927557"))
		for row in range(9):
			box(c,x+4,51+row*8,w-8,6,Color("#a58964") if row%2==0 else Color("#947657"))
			box(c,x+5,51+row*8,w-10,1,Color("#b79b71"))
		for row in range(6):
			var inset := 14-row*4
			box(c,x+inset,10+row*7,w-inset*2,7,roof.darkened(0.13))
			box(c,x+inset,10+row*7,w-inset*2,5,roof)
			box(c,x+inset,10+row*7,w-inset*2,1,roof.lightened(0.2))
			for tx in range(x+inset+row%2*8,x+w-inset,15): box(c,tx,11+row*7,1,5,roof.darkened(0.22))
		box(c,x-7,52,w+14,5,Color("#443b35"))
		for wx in [x+9,x+w-43]:
			box(c,wx,83,32,28,Color("#534632"))
			box(c,wx+3,86,26,21,Color("#e1b978"))
			box(c,wx+5,87,21,6,Color("#ffe1a0"))
			box(c,wx+15,85,2,23,Color("#7a5e3e"))
			box(c,wx+2,97,28,2,Color("#7a5e3e"))
		box(c,x,116,w,4,Color("#645747"))

static func crop(c: CanvasItem, p: Vector2, id: String, tint: Color) -> void:
	oval(c,p+Vector2(1,10),13,4,Color("#493e27",0.27))
	match id:
		"rice":
			for i in range(5):
				var x: float = p.x-11+i*5
				var y: float = p.y-9-posmod(i*3,8)
				box(c,x,y,1,p.y+8-y,Color("#74863c"))
				for j in range(4):
					box(c,x-2+j%2*3,y+j*3,3,2,Color("#ebc858") if j%2==0 else Color("#ffe187"))
		"vegetable":
			for offset in [Vector2(-7,1),Vector2(7,-3),Vector2(0,-9)]:
				var q: Vector2 = p+offset
				oval(c,q,7,6,Color("#3d773c"))
				oval(c,q+Vector2(-1,-2),5,4,Color("#86b957"))
				box(c,q.x-2,q.y-4,2,6,Color("#b5d775"))
				box(c,q.x+1,q.y-1,4,1,Color("#5b9748"))
		"lemon":
			box(c,p.x-2,p.y-16,4,24,Color("#8b6939"))
			oval(c,p+Vector2(0,-10),13,12,Color("#387c42"))
			oval(c,p+Vector2(-3,-14),10,8,Color("#65a74a"))
			for offset in [Vector2(-8,-11),Vector2(5,-18),Vector2(6,-4)]:
				var q: Vector2 = p+offset
				oval(c,q,4,3,Color("#eab940"))
				box(c,q.x-2,q.y-2,3,2,Color("#fff18b"))
		"radish":
			for offset in [Vector2(-7, 1), Vector2(6, -3)]:
				var q: Vector2 = p + offset
				box(c, q.x - 4, q.y - 5, 8, 6, Color("#497640"))
				box(c, q.x - 2, q.y - 7, 4, 6, Color("#84ad55"))
				box(c, q.x - 3, q.y, 7, 6, Color("#e5dbc9"))
				box(c, q.x - 2, q.y + 1, 4, 5, Color("#fbf1dd"))
				box(c, q.x - 1, q.y + 6, 2, 3, Color("#c9ac8f"))
		"shiitake":
			for offset in [Vector2(-7, 2), Vector2(5, 1), Vector2(0, -7)]:
				var q: Vector2 = p + offset
				box(c, q.x - 2, q.y + 2, 4, 6, Color("#dcc4a4"))
				oval(c, q, 7, 4, Color("#724935"))
				oval(c, q + Vector2(-1, -1), 5, 3, Color("#a97558"))
				box(c, q.x - 3, q.y - 2, 3, 1, Color("#c79c75"))
		"chili":
			box(c, p.x - 1, p.y - 12, 3, 20, Color("#4e7a3a"))
			oval(c, p + Vector2(-7, -6), 7, 4, Color("#64974b"))
			oval(c, p + Vector2(7, -9), 7, 4, Color("#73a84e"))
			for offset in [Vector2(-6, -5), Vector2(7, -7), Vector2(3, 1)]:
				var q: Vector2 = p + offset
				box(c, q.x - 2, q.y, 5, 5, Color("#cb5940"))
				box(c, q.x - 1, q.y + 1, 3, 4, Color("#ee7b54"))
				box(c, q.x, q.y + 5, 2, 3, Color("#a43b33"))
		_:
			box(c, p.x - 1, p.y - 12, 2, 21, Color("#556437"))
			for offset in [Vector2(-7,-3), Vector2(6,-5), Vector2(0,-10)]:
				var q: Vector2 = p + offset
				oval(c, q+Vector2(0,-3), 7, 5, Color("#73884f"))
				oval(c, q, 6, 5, tint.darkened(0.22))
				oval(c, q-Vector2(1,1), 4, 3, tint)
				box(c, q.x-3, q.y-2, 3, 1, tint.lightened(0.4))
