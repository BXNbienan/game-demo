extends RefCounted
## Garden pieces below use their own footing, so a player can pass beneath a
## willow canopy, walk through the moon gate and reach either tea table.
const Pixel := preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const Map := preload("res://scripts/world/MapCameraSetup.gd")
const Neighborhood := preload("res://scripts/world/neighborhood.gd")
const MarketArt := preload("res://scripts/world/market_art.gd")
const MOON_GATE := Vector2(116,150)
const COURTYARD_WALLS := [Rect2(39,22,54,18), Rect2(99,19,36,18),
		Rect2(1018,159,43,20), Rect2(1159,161,39,19)]
const TABLES := [Vector2(50,109),Vector2(98,71)]
const WILLOWS := [Vector2(26,103),Vector2(149,56),Vector2(736,99),Vector2(877,380),
		Vector2(187,458),Vector2(490,464),Vector2(1025,516),Vector2(1247,566)]
const ROCKS := [Vector2(28,146),Vector2(166,99),Vector2(766,77),
		Vector2(848,333),Vector2(900,396),Vector2(402,593),Vector2(1158,546)]
const TEA_HEDGES := [Vector2(31,61),Vector2(62,50),Vector2(129,43),
		Vector2(64,144),Vector2(159,122),Vector2(746,135),Vector2(862,315),
		Vector2(899,325),Vector2(1013,274),Vector2(1060,263),Vector2(1193,233),
		Vector2(535,608),Vector2(567,616),Vector2(665,607),Vector2(883,620)]

static func draw_ground(c: CanvasItem) -> void:
	# A swept limestone patio nestled in the crook of the west wall.
	var patio := PackedVector2Array([Vector2(20,77),Vector2(61,54),Vector2(119,50),
		Vector2(146,73),Vector2(148,110),Vector2(127,127),Vector2(84,136),
		Vector2(48,128),Vector2(23,115)])
	c.draw_colored_polygon(patio,Color("#7f7961"))
	for i in range(230):
		var p := Vector2(22+posmod(i*61,124),51+posmod(i*i*17+i*23,85))
		if Geometry2D.is_point_in_polygon(p,patio):
			Pixel.box(c,p.x,p.y,2+i%3,1,Color("#969073") if i%3 else Color("#696c5d"))
	# Irregular stepping stones connect the gate with the two places to sit.
	for p in [Vector2(116,149),Vector2(115,139),Vector2(108,130),Vector2(96,122),
			Vector2(85,115),Vector2(73,109),Vector2(105,104),Vector2(101,93),Vector2(98,83)]:
		Pixel.oval(c,p+Vector2(0,1),7,3,Color("#67675b"))
		Pixel.oval(c,p,7,3,Color("#a69f85"))
		Pixel.box(c,p.x-3,p.y-1,4,1,Color("#c2b79c"))
	for p in ROCKS:
		Pixel.oval(c,p,14,5,Color("#425448"))
	for p in TEA_HEDGES:
		Pixel.oval(c,p+Vector2(1,1),17,5,Color("#415447"))

static func add_props(map: Map) -> void:
	map.add_sorted_prop("TeaGardenMoonGate", MOON_GATE, func(c: CanvasItem) -> void: _gate(c, MOON_GATE))
	for wall: Rect2 in COURTYARD_WALLS:
		map.add_sorted_prop("GardenWall", Vector2(wall.get_center().x,wall.end.y),
			func(c: CanvasItem) -> void: _courtyard_wall(c,wall))
	var flowers := _stall_point("flower_shop")
	var produce := _stall_point("produce_shop")
	map.add_sorted_prop("FlowerStand", flowers, func(c: CanvasItem) -> void: _flower_stand(c,flowers), Vector2i(19,4))
	map.add_sorted_prop("ProduceBaskets", produce, func(c: CanvasItem) -> void: _produce_baskets(c,produce), Vector2i(21,4))
	var flower_front: Rect2 = Neighborhood.shop_data("flower_shop").front
	var produce_front: Rect2 = Neighborhood.shop_data("produce_shop").front
	var left := Vector2(flower_front.end.x-2, flower_front.position.y-1)
	var right := produce_front.position + Vector2(4,-1)
	map.add_sorted_prop("LanternAlley", Vector2(left.x, flower_front.end.y), func(c: CanvasItem) -> void:
		MarketArt.draw_cord(c, left, right, 14.0, 2))
	for p: Vector2 in TABLES:
		map.add_sorted_prop("GardenTeaTable", p, func(c: CanvasItem) -> void: _tea_table(c,p),Vector2i(14,3))
	for p: Vector2 in WILLOWS:
		map.add_sorted_prop("Willow",p,func(c: CanvasItem) -> void: _willow(c,p),Vector2i(19,5))
	for p: Vector2 in ROCKS:
		map.add_sorted_prop("GardenStone",p,func(c: CanvasItem) -> void: _rock(c,p))
	for p: Vector2 in TEA_HEDGES:
		map.add_sorted_prop("TeaHedge",p,func(c: CanvasItem) -> void: _hedge(c,p))

static func footprints() -> Array[Rect2]:
	var feet: Array[Rect2] = [Rect2(MOON_GATE+Vector2(-49,-5),Vector2(35,7)),
		Rect2(MOON_GATE+Vector2(14,-5),Vector2(26,7))]
	for wall: Rect2 in COURTYARD_WALLS:
		feet.append(Rect2(wall.position.x, wall.end.y-4, wall.size.x, 5))
	for p: Vector2 in TABLES:
		feet.append(Rect2(p-Vector2(12,4),Vector2(24,6)))
		for side in [-1,1]:
			feet.append(Rect2(p+Vector2(side*21-4,-2),Vector2(8,5)))
	for p: Vector2 in WILLOWS:
		feet.append(Rect2(p-Vector2(4,5),Vector2(9,6)))
	for p: Vector2 in ROCKS:
		feet.append(Rect2(p-Vector2(9,4),Vector2(18,5)))
	for p: Vector2 in TEA_HEDGES:
		feet.append(Rect2(p-Vector2(12,4),Vector2(24,5)))
	for id in ["flower_shop", "produce_shop"]:
		feet.append(Rect2(_stall_point(id)-Vector2(18,5),Vector2(36,7)))
	return feet

static func _courtyard_wall(c: CanvasItem, wall: Rect2) -> void:
	c.draw_rect(wall,Color("#b2ae98"))
	Street.bricks(c,Rect2(wall.position.x,wall.end.y-5,wall.size.x,5),Color("#737871"),10,4)
	var cx := roundf(wall.get_center().x)
	var cy := roundf(wall.get_center().y)
	Pixel.box(c,cx-7,cy-4,14,8,Color("#747b70"))
	Pixel.box(c,cx-6,cy-3,12,6,Color("#46564e"))
	for x in [-4,0,4]:
		Pixel.box(c,cx+x,cy-3,1,6,Color("#aaa792"))
	Pixel.box(c,cx-6,cy,12,1,Color("#aaa792"))
	Street.roof(c,int(wall.position.x)-1,int(wall.end.x)+1,int(wall.position.y),1)

static func _stall_point(id: String) -> Vector2:
	var front: Rect2 = Neighborhood.shop_data(id).front
	return Vector2(front.position.x+19, front.end.y+11)

static func _flower_stand(c: CanvasItem, p: Vector2) -> void:
	Pixel.box(c,p.x-17,p.y-6,36,6,Color("#503d32"))
	Pixel.box(c,p.x-19,p.y-8,40,3,Color("#987450"))
	for i in range(3):
		var pot := p+Vector2(-11+i*11,-9)
		Street.crock(c,pot,Color("#ac7656") if i%2 else Color("#668682"),5)
		for k in range(5):
			var bud := pot+Vector2(k*2-5,-10-posmod(i*3+k*7,8))
			c.draw_line(pot-Vector2(0,4),bud,Color("#647c51"),1)
			Pixel.box(c,bud.x-2,bud.y,5,2,Color("#be8993") if i != 1 else Color("#ceb76e"))
			Pixel.box(c,bud.x,bud.y-1,2,2,Color("#efd5b2"))

static func _produce_baskets(c: CanvasItem, p: Vector2) -> void:
	for side in [-1,1]:
		var at := p+Vector2(side*10,0)
		Street.crate(c,Rect2(at-Vector2(10,12),Vector2(20,13)))
		for i in range(7):
			var veg := at+Vector2(i%4*4-6, -14+i/4*3)
			Pixel.oval(c,veg,3,3,Color("#78935f") if side < 0 else Color("#dec9a3"))
			Pixel.box(c,veg.x-1,veg.y-4,2,3,Color("#9fa773") if side < 0 else Color("#67875e"))
			Pixel.box(c,veg.x-1,veg.y-2,2,1,Color("#c2c79a"))

static func _gate(c: CanvasItem, p: Vector2) -> void:
	var plaster := Color("#ccc5ae")
	var sidewall := Color("#b2af9d")
	for side in [-1,1]:
		var start: int = -49 if side < 0 else 23
		var span: int = 26 if side < 0 else 17
		Pixel.box(c,p.x+start,p.y-24,span,25,sidewall)
		Street.bricks(c,Rect2(p.x+start,p.y-6,span,7),Color("#777a73"),9,4)
		Street.roof(c,int(p.x)+start-1,int(p.x)+start+span+1,int(p.y)-23,2)
	# Render the arched opening in two halves to keep the passage transparent.
	for y in range(-43,1):
		var distance := y+20
		var hollow := 15 if y > -8 else floori(sqrt(maxf(0,19*19-distance*distance)))
		if y <= -39:
			hollow = 0
		for side in [-1,1]:
			var x := -24 if side < 0 else hollow
			var shade := plaster if y < -4 else sidewall.darkened(0.17)
			Pixel.box(c,p.x+x,p.y+y,24-hollow,1,shade)
			if hollow > 0:
				Pixel.box(c,p.x+(-hollow-2 if side < 0 else hollow),p.y+y,2,1,Color("#787a72"))
	Street.roof(c,int(p.x)-27,int(p.x)+27,int(p.y)-42,2)
	for x in [-34,32]:
		Pixel.box(c,p.x+x-4,p.y-19,8,9,Color("#5c625c"))
		Pixel.box(c,p.x+x-3,p.y-17,6,1,Color("#b7aa88"))
		Pixel.box(c,p.x+x-1,p.y-19,1,8,Color("#b7aa88"))

static func _tea_table(c: CanvasItem,p: Vector2) -> void:
	for side in [-1,1]:
		var x: float = p.x + side*21
		Pixel.box(c,x-3,p.y-4,6,7,Color("#51473d"))
		Pixel.oval(c,Vector2(x,p.y-4),5,2,Color("#b6aa8e"))
	Pixel.box(c,p.x-4,p.y-11,8,12,Color("#898a7c"))
	Pixel.oval(c,p,7,2,Color("#777d70"))
	Pixel.oval(c,p-Vector2(0,10),14,5,Color("#73766a"))
	Pixel.oval(c,p-Vector2(0,12),14,5,Color("#b5ad93"))
	var pot := p+Vector2(-2,-15)
	Pixel.oval(c,pot,4,3,Color("#6f4d3b"))
	Pixel.box(c,pot.x-2,pot.y-4,4,1,Color("#b98c60"))
	Pixel.box(c,pot.x-6,pot.y-2,3,1,Color("#624937"))
	for x in [-7,7]:
		Pixel.box(c,p.x+x-1,p.y-14,3,3,Color("#63817e"))
		Pixel.box(c,p.x+x-1,p.y-14,3,1,Color("#ced2b9"))

static func _willow(c: CanvasItem,p: Vector2) -> void:
	var bark := Color("#514d41")
	c.draw_line(p,p+Vector2(-3,-23),bark,7)
	c.draw_line(p+Vector2(-3,-17),p+Vector2(9,-35),bark,4)
	c.draw_line(p+Vector2(-2,-14),p+Vector2(-13,-29),bark,4)
	Pixel.box(c,p.x-1,p.y-13,2,11,Color("#807254"))
	var crown := p-Vector2(1,32)
	Pixel.oval(c,crown+Vector2(0,3),20,11,Color("#354e46"))
	for i in range(8):
		var at := crown+Vector2(-17+i*5,posmod(i*7,5)-3)
		Pixel.oval(c,at,7,6+posmod(i,3),Color("#586f50") if i%2 else Color("#667c55"))
	for i in range(22):
		var pt := crown+Vector2(-22+i*2,-6+posmod(i*5+int(p.x),7))
		var length := 4+posmod(i*17+int(p.x),20)
		for j in range(0,length,3):
			var drift := floori(j*0.13) * (1 if i%2 else -1)
			Pixel.box(c,pt.x+drift,pt.y+j,2,4,Color("#71875b") if (i+j)%3 else Color("#849566"))
			Pixel.box(c,pt.x+drift+1,pt.y+j+2,2,1,Color("#536f50"))

static func _rock(c: CanvasItem,p: Vector2) -> void:
	var outline := PackedVector2Array([p+Vector2(-12,-2),p+Vector2(-10,-9),p+Vector2(-6,-10),
		p+Vector2(-4,-18),p+Vector2(1,-22),p+Vector2(5,-20),p+Vector2(4,-15),
		p+Vector2(8,-12),p+Vector2(6,-7),p+Vector2(12,-6),p+Vector2(11,0),p+Vector2(-6,1)])
	c.draw_colored_polygon(outline,Color("#64716c"))
	c.draw_polyline(outline,Color("#46544e"),1)
	Pixel.box(c,p.x-2,p.y-18,3,7,Color("#8b9887"))
	Pixel.box(c,p.x+1,p.y-11,4,3,Color("#46594e"))
	Pixel.box(c,p.x-5,p.y-6,3,2,Color("#a2ab94"))
	Pixel.box(c,p.x+7,p.y-3,3,1,Color("#a1a58b"))

static func _hedge(c: CanvasItem,p: Vector2) -> void:
	for i in range(5):
		var at := p+Vector2(-11+i*6,-3-posmod(i*3+int(p.x),5))
		Pixel.oval(c,at,6,5,Color("#354c43"))
		Pixel.oval(c,at-Vector2(1,2),6,4,Color("#5b7353"))
		Pixel.box(c,at.x-3,at.y-5,3,1,Color("#8a966a"))
		Pixel.box(c,at.x,at.y-2,2,2,Color("#708760"))
