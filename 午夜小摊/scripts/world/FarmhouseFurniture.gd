extends RefCounted
## Each piece is drawn from its front feet, at the same scale as the market furniture.
const P := preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const Room := preload("res://scripts/world/interior_art.gd")
const Shop := preload("res://scripts/world/shop_interior.gd")

const INK := Color("#382c29")
const OAK := Color("#865d43")
const HONEY := Color("#b38457")
const BRASS := Color("#cba466")
const PAPER := Color("#dac69a")
const GLAZE := Color("#93aba2")
const INDIGO := Color("#526c7c")
const EARTH := Color("#a05d49")

static func paint(c: CanvasItem, id: String, style: String, clock: float, cooking: bool) -> void:
	var textile := INDIGO
	if style == "chaya":
		textile = Color("#526e60")
	elif style == "yo":
		textile = Color("#a76a56")
	match id:
		"bed": _bed(c, textile)
		"hearth": _hearth(c, clock, cooking)
		"water": _water_crock(c)
		"tea": _tea_table(c, textile)
		"storage": _chest(c)
		"forecast": _forecast(c)
		"seeds": _seed_dresser(c)
		"upgrade": _workshop(c)
		"screen": _folding_screen(c)
		"wardrobe": _wardrobe(c)
		"prep":
			Shop.prep(c, Rect2(-42, -33, 85, 33))
		"bookcase": Room.cupboard(c, Rect2(-30, -62, 60, 61))
		"pantry": _pantry(c)
		"stool_w", "stool_e":
			Shop.draw_stool(c, Vector2(0, -5), HONEY)
		"grain":
			_basket(c, Vector2(-10, -1), 11)
			_basket(c, Vector2(9, 0), 9)
		"boots":
			Shop.bench(c, Rect2(-18,-18,36,18), OAK)
			for x in [-10, 0]:
				P.box(c,x,-24,6,8,INK)
				P.box(c,x+1,-25,5,2,BRASS)
				P.box(c,x-2,-19,7,3,Color("#535653"))
		"fern": _fern(c)
		"weaving": _loom(c, textile)
		"kitchen_wall_w", "kitchen_wall_e":
			_kitchen_partition(c, 91 if id == "kitchen_wall_w" else 59)
		"washstand": _washstand(c, textile)
		"farm_tools": _tool_rack(c)

static func _pantry(c: CanvasItem) -> void:
	P.box(c,-30,-55,60,55,INK)
	P.box(c,-27,-51,54,47,Color("#563e31"))
	for x in [-28,25]:
		P.box(c,x,-56,3,56,OAK)
		P.box(c,x,-55,1,50,HONEY)
	for level in [-54,-29,-6]:
		P.box(c,-29,level,58,4,OAK)
		P.box(c,-29,level,58,1,HONEY)
	Street.steamer(c, Vector2(-15,-56), 9)
	Street.bowls(c, Vector2(11,-55), 3, GLAZE)
	for x in [-17,0,16]:
		Street.crock(c,Vector2(x,-32),EARTH if x == 0 else Color("#778576"),6)
		P.box(c,x-2,-39,4,4,PAPER)
		P.box(c,x-1,-38,2,2,EARTH)
	Street.bowls(c, Vector2(-11,-8), 3, GLAZE)
	Street.crock(c,Vector2(11,-8),Color("#936144"),7)

static func _kitchen_partition(c: CanvasItem, width: int) -> void:
	var left := -floori(width * 0.5)
	Street.bricks(c, Rect2(left, -19, width, 19), Color("#806c59"), 12, 5)
	P.box(c,left,-21,width,3,INK)
	P.box(c,left,-23,width,3,HONEY)
	for x in [left, left + width - 5]:
		P.box(c,x,-27,5,26,OAK)
		P.box(c,x+1,-26,1,24,HONEY)
		P.box(c,x-1,-28,7,3,INK)
		P.box(c,x,-28,5,1,BRASS)
	if width > 65:
		Street.bowls(c, Vector2(left+16,-24), 3, GLAZE)
		Street.crock(c, Vector2(left+39,-25), EARTH, 5)

static func _washstand(c: CanvasItem, dye: Color) -> void:
	Shop.bench(c, Rect2(-18,-23,36,23), OAK)
	P.oval(c,Vector2(-3,-24),13,5,INK)
	P.oval(c,Vector2(-3,-26),13,4,Color("#c6d1b4"))
	P.oval(c,Vector2(-3,-27),10,3,Color("#72938e"))
	P.box(c,-9,-28,7,1,Color("#b6cabb"))
	P.box(c,8,-21,7,15,dye)
	P.box(c,8,-9,7,1,PAPER)

static func _tool_rack(c: CanvasItem) -> void:
	P.box(c,-19,-33,38,5,INK)
	P.box(c,-18,-32,36,2,HONEY)
	for x in [-15,13]:
		P.box(c,x,-32,4,32,OAK)
		P.box(c,x,-31,1,28,HONEY)
	c.draw_line(Vector2(-14,-2),Vector2(-6,-44),Color("#593e2c"),3)
	c.draw_line(Vector2(-14,-2),Vector2(-6,-43),HONEY,1)
	P.box(c,-10,-43,15,2,Color("#687573"))
	P.box(c,1,-43,5,7,Color("#909a8a"))
	c.draw_line(Vector2(3,-3),Vector2(12,-40),HONEY,2)
	for i in range(5):
		P.box(c,7+i*2,-46+posmod(i,2),1,7,Color("#97a294"))
	P.box(c,7,-40,9,2,Color("#616f68"))
	_basket(c,Vector2(12,0),9)

static func _bed(c: CanvasItem, dye: Color) -> void:
	# Raised timber bed, indigo patchwork quilt and rolled buckwheat pillows.
	P.oval(c, Vector2(1,-1), 43, 6, Color("#42382d",0.29))
	P.box(c,-44,-81,88,19,INK)
	P.box(c,-42,-79,84,11,OAK)
	P.box(c,-42,-80,83,2,HONEY)
	for i in range(6):
		P.box(c,-34+i*12,-76,8,4,HONEY)
		P.box(c,-32+i*12,-76,4,2,BRASS)
	P.box(c,-43,-68,86,62,INK)
	P.box(c,-40,-67,80,57,OAK)
	P.box(c,-37,-65,74,50,PAPER)
	for x in [-33, 4]:
		P.box(c,x,-63,29,12,Color("#afaa92"))
		P.box(c,x+1,-64,27,9,Color("#e8d6b0"))
		P.box(c,x+4,-62,2,6,Color("#b59a77"))
	P.box(c,-37,-49,74,39,dye.darkened(0.3))
	P.box(c,-36,-49,72,34,dye)
	P.box(c,-36,-49,72,5,dye.lightened(0.28))
	for row in range(3):
		for col in range(7):
			var p := Vector2(-31+col*10+(row%2)*3,-39+row*9)
			P.box(c,p.x-2,p.y,5,1,Color("#c4c9aa"))
			P.box(c,p.x,p.y-2,1,5,Color("#d2c79d"))
			P.box(c,p.x+1,p.y+1,1,1,dye.lightened(0.18))
	P.box(c,-43,-11,86,9,INK)
	P.box(c,-41,-10,82,5,OAK)
	P.box(c,-40,-10,80,1,HONEY)
	for x in [-43,36]:
		P.box(c,x,-13,7,13,INK)
		P.box(c,x+2,-12,3,10,OAK)
		P.box(c,x+1,-14,5,2,BRASS)
	# Tied-back indigo bed curtains hang from a carved timber rail.
	for side in [-1, 1]:
		var x: int = side * 41
		P.box(c,x-2,-96,4,87,INK)
		P.box(c,x-1,-94,2,78,HONEY)
		for row in range(21):
			var span := 14 - floori(row * 0.5)
			var start := x if side < 0 else x-span
			P.box(c,start,-94+row,span,1,dye.darkened(0.16))
			P.box(c,start+1,-94+row,1,1,dye.lightened(0.25))
		P.box(c,x-2,-73,5,2,BRASS)
		P.box(c,x,-71,2,7,EARTH)
	P.box(c,-46,-99,92,7,INK)
	P.box(c,-45,-98,90,3,HONEY)
	for x in range(-38,40,8):
		P.box(c,x,-93,5,3,OAK)
		P.box(c,x+2,-92,1,2,BRASS)

static func _hearth(c: CanvasItem, clock: float, cooking: bool) -> void:
	P.box(c,-31,-36,62,36,INK)
	Street.bricks(c,Rect2(-30,-22,60,20),Color("#8d6b56"),12,5)
	P.box(c,-31,-36,62,13,Color("#b8aa87"))
	P.box(c,-30,-36,60,2,PAPER)
	P.box(c,-30,-24,61,3,Color("#776a55"))
	P.oval(c,Vector2(-5,-31),15,6,INK)
	P.oval(c,Vector2(-5,-32),13,4,Color("#727778"))
	P.oval(c,Vector2(-5,-32),10,3,Color("#424547"))
	P.box(c,-24,-34,6,2,INK)
	P.box(c,7,-34,6,2,INK)
	Street.steamer(c,Vector2(20,-32),7)
	P.box(c,-18,-15,23,13,INK)
	P.box(c,-16,-3,18,2,Color("#b66942"))
	for i in range(4):
		var h := (7 if cooking else 3) + posmod(floori(clock*7.0)+i*3,4)
		P.box(c,-15+i*4,-3-h,3,h,Color("#d77842"))
		P.box(c,-15+i*4,-4,2,2,Color("#eebd70"))
	for dx in [12, 16, 21]:
		P.box(c,dx,-9,3,7,OAK)
		P.box(c,dx,-9,2,2,HONEY)
	if cooking:
		for i in range(3):
			var rise := fposmod(clock*9.0+i*5,16.0)
			P.box(c,-11+i*5+roundf(sin(clock*2+i)*2),-35-floorf(rise),2,3,Color("#f0e3c4",(1.0-rise/16.0)*0.65))

static func _water_crock(c: CanvasItem) -> void:
	P.oval(c,Vector2.ZERO,19,4,Color("#3b3930",0.29))
	P.oval(c,Vector2(-2,-14),17,14,Color("#495952"))
	P.oval(c,Vector2(-3,-17),16,12,GLAZE.darkened(0.13))
	P.oval(c,Vector2(-2,-26),16,6,INK)
	P.oval(c,Vector2(-2,-27),15,5,Color("#b5c4aa"))
	P.oval(c,Vector2(-2,-27),12,3,Color("#53808a"))
	P.box(c,-10,-28,8,1,Color("#aac8bd"))
	P.box(c,-15,-20,2,8,Color("#bec7a9"))
	c.draw_line(Vector2(3,-24),Vector2(16,-38),HONEY,2)
	P.oval(c,Vector2(4,-25),4,2,Color("#cbaa70"))

static func _tea_table(c: CanvasItem, dye: Color) -> void:
	Room.table(c, Rect2(-38,-36,76,33), dye)
	Street.crock(c, Vector2(6,-24), GLAZE, 5)
	P.box(c,1,-32,9,2,INK)
	P.box(c,4,-34,3,2,GLAZE)
	P.box(c,10,-28,5,2,GLAZE)
	Room.tea(c, Vector2(-21,-25))
	Room.tea(c, Vector2(20,-18))
	P.box(c,11,-29,10,2,HONEY)
	P.box(c,-26,-17,16,7,Color("#514438"))
	P.box(c,-26,-18,8,7,PAPER)
	P.box(c,-18,-18,7,6,Color("#c4ac84"))
	for x in [-24,-21,-16,-14]:
		P.box(c,x,-17,1,3,Color("#86735b"))

static func _chest(c: CanvasItem) -> void:
	var r := Rect2(-28,-30,56,29)
	Street.crate(c,r)
	P.box(c,-29,-29,58,11,INK)
	P.box(c,-28,-29,56,8,HONEY)
	P.box(c,-25,-31,50,3,OAK)
	for x in [-21,15]:
		P.box(c,x,-30,5,28,Color("#565751"))
		P.box(c,x+1,-28,1,24,Color("#91a094"))
		for y in [-26,-19,-5]:
			P.box(c,x+2,y,2,2,BRASS)
	P.box(c,-4,-21,8,8,INK)
	P.box(c,-3,-20,6,6,BRASS)
	P.box(c,-1,-18,2,3,INK)

static func _forecast(c: CanvasItem) -> void:
	Shop.bench(c,Rect2(-41,-32,82,32),OAK)
	P.box(c,-30,-69,52,38,INK)
	P.box(c,-28,-67,48,34,HONEY)
	P.box(c,-26,-65,44,29,Color("#546960"))
	P.box(c,-23,-62,13,18,PAPER)
	P.box(c,-21,-59,7,1,OAK)
	for y in range(-57,-47,3):
		P.box(c,-21,y,8,1,Color("#aa8f70"))
	P.oval(c,Vector2(7,-56),4,4,Color("#dbb36b"))
	for i in range(3):
		P.box(c,-5,-49+i*3,9+i*2,1,GLAZE)
	P.box(c,-17,-23,22,12,PAPER)
	P.box(c,-14,-21,14,1,OAK)
	P.box(c,-15,-18,9,1,OAK)
	Street.crock(c, Vector2(19,-21), GLAZE, 5)
	for x in [17,20,22]:
		P.box(c,x,-34-(x%3),1,11,INK)

static func _seed_dresser(c: CanvasItem) -> void:
	P.box(c,-35,-41,70,41,INK)
	P.box(c,-34,-41,68,8,HONEY)
	P.box(c,-33,-40,66,2,PAPER.darkened(0.11))
	for row in range(2):
		for col in range(4):
			var p := Vector2(-32+col*16,-31+row*14)
			P.box(c,p.x,p.y,15,12,OAK)
			P.box(c,p.x+2,p.y+1,11,2,HONEY)
			P.box(c,p.x+4,p.y+4,7,4,PAPER)
			P.box(c,p.x+6,p.y+9,3,1,BRASS)
	for i in range(3):
		P.box(c,-28+i*7,-51+i%2,8,11,Color("#ad9267"))
		P.box(c,-27+i*7,-49+i%2,6,7,PAPER)
		P.box(c,-25+i*7,-47+i%2,2,3,Color("#687f55"))
	_basket(c,Vector2(18,-41),8)

static func _basket(c: CanvasItem, p: Vector2, r: int) -> void:
	P.oval(c,p-Vector2(0,r*0.6),r,roundi(r*0.6),OAK)
	P.oval(c,p-Vector2(0,r),r,4,HONEY)
	P.oval(c,p-Vector2(0,r+1),r-2,3,Color("#d6b474"))
	for i in range(-r+3,r-2,3):
		P.box(c,p.x+i,p.y-r-1+posmod(i,3),2,1,Color("#a17e48"))
		P.box(c,p.x+i,p.y-r+4,1,3,HONEY)

static func _workshop(c: CanvasItem) -> void:
	Shop.bench(c,Rect2(-39,-35,78,35),Color("#a27a55"))
	P.box(c,-36,-60,71,22,INK)
	P.box(c,-34,-58,67,18,OAK)
	for x in [-25, -12, 3, 17]:
		var y: int = -54 + posmod(x,3)
		P.box(c,x,y,2,13,HONEY)
		P.box(c,x-2,y,6,4,Color("#9aaba1"))
	P.box(c,-27,-29,24,11,PAPER)
	for x in [-25,-18,-12]:
		P.box(c,x,-27,2,6,Color("#87998f"))
	P.box(c,6,-24,17,2,Color("#6e7568"))
	P.box(c,5,-25,5,4,HONEY)
	Street.crock(c,Vector2(27,-24),EARTH,4)

static func _wardrobe(c: CanvasItem) -> void:
	P.box(c,-25,-72,50,71,INK)
	P.box(c,-27,-73,54,5,HONEY)
	for side in range(2):
		var x := -22+side*22
		P.box(c,x,-65,20,52,OAK)
		P.box(c,x+2,-63,16,45,HONEY)
		P.box(c,x+3,-62,14,43,OAK)
		for y in [-57,-39]:
			P.box(c,x+4,y,12,2,Color("#9f7650"))
		P.box(c,x+(15 if side == 0 else 2),-39,3,6,BRASS)
	P.box(c,-22,-10,44,5,OAK)
	for x in [-23,18]:
		P.box(c,x,-5,5,5,INK)

static func _folding_screen(c: CanvasItem) -> void:
	for i in range(3):
		var x := -36+i*24
		var y := -42+posmod(i,2)*3
		P.box(c,x,y,25,38,INK)
		P.box(c,x+2,y+2,21,32,HONEY)
		P.box(c,x+4,y+4,17,27,PAPER)
		for j in range(2):
			var b := Vector2(x+7+j*7,y+27)
			c.draw_line(b,b+Vector2(2,-14-j*3),Color("#7c8a68"),1)
			for k in range(3):
				P.box(c,b.x-2+k%2*4,b.y-3-k*4,4,2,Color("#929977"))
		P.box(c,x,y+37,3,-y-37,INK)

static func _fern(c: CanvasItem) -> void:
	Street.crock(c,Vector2(0,-4),GLAZE,8)
	for i in range(9):
		var tip := Vector2(-16+i*4,-22-absf(sin(i*1.7))*11)
		c.draw_line(Vector2(0,-14),tip,Color("#65785d"),2)
		P.oval(c,tip,4,2,Color("#8b9e74"))

static func _loom(c: CanvasItem, dye: Color) -> void:
	for x in [-25,21]:
		P.box(c,x,-41,5,41,INK)
		P.box(c,x+1,-40,2,36,HONEY)
	P.box(c,-27,-43,54,5,OAK)
	P.box(c,-25,-30,50,3,HONEY)
	for x in range(-20,20,3):
		P.box(c,x,-39,1,31,PAPER)
	P.box(c,-20,-23,40,13,dye)
	for y in [-20,-16]:
		P.box(c,-20,y,40,2,GLAZE)
	P.box(c,-23,-7,46,5,OAK)
