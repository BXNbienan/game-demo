extends RefCounted
## The east square, residential lanes and the two banks of the old dye canal.
const Pixel := preload("res://scripts/world/pastoral_art.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const Terrain := preload("res://scripts/world/OutdoorMapArt.gd")
const Setup := preload("res://scripts/world/MapCameraSetup.gd")
const INK := Color("#292932")
const STAGE := Vector2(920, 179)
const PAVILION := Vector2(1174, 605)
const BRIDGES := [272, 944]
const HALF_BRIDGE := 24
const CANAL_TOP := 462
const CANAL_BOTTOM := 510
const HOMES := [Rect2(1032, 66, 128, 58), Rect2(1180, 74, 87, 53), Rect2(1068, 290, 112, 56)]
const TREES := [Vector2(824,89), Vector2(1003,94), Vector2(1151,66), Vector2(1238,47),
	Vector2(1237,223), Vector2(1042,337), Vector2(1229,358), Vector2(19,431),
	Vector2(473,445), Vector2(814,440), Vector2(1211,445), Vector2(55,596),
	Vector2(178,618), Vector2(425,612), Vector2(614,611), Vector2(827,613), Vector2(1252,609)]
const BENCHES := [Vector2(841,302), Vector2(1002,302), Vector2(570,435),
	Vector2(664,435), Vector2(528,580), Vector2(1062,611)]
const LIGHTS := [Vector2(812,215), Vector2(1012,215), Vector2(1072,194),
	Vector2(1224,194), Vector2(244,453), Vector2(972,517), Vector2(729,435), Vector2(64,517)]
const DYE_RACKS := [Vector2(1110,383), Vector2(1222,394)]
const SLABS: Array[Color] = [Color("#57575b"), Color("#555963"), Color("#60615f"), Color("#615c60")]
const STONE: Array[Color] = [Color("#646361"), Color("#676667"), Color("#62656a"), Color("#706861")]

static func draw_ground(c: CanvasItem, size: Vector2) -> void:
	_grass(c, Rect2(800,0,size.x-800, CANAL_TOP))
	_grass(c, Rect2(0,384,800,CANAL_TOP-384))
	_grass(c, Rect2(0,CANAL_BOTTOM,size.x,size.y-CANAL_BOTTOM))
	# A ring of paved streets connects the old market, the playhouse and the quays.
	for lane in [Rect2(800,208,size.x-800,80), Rect2(799,0,50,423), Rect2(1001,42,44,378),
			Rect2(1192,120,35,308), Rect2(1015,135,235,62), Rect2(769,282,46,147),
			Rect2(850,309,169,32), Rect2(0,384,220,48), Rect2(220,384,540,27),
			Rect2(0,413,size.x,49), Rect2(0,510,size.x,48)]:
		Terrain.paving(c, lane, SLABS)
	# The old east entrance is now a junction on the way to the square.
	Terrain.paving(c, Rect2(772,261,50,16), SLABS)
	for x in range(775, 815, 8):
		Pixel.box(c,x,261,5,1,Color("#969087"))
	var court := Rect2(848,176,153,132)
	Terrain.paving(c, court, STONE)
	c.draw_rect(court.grow(-4), Color("#a4967a"), false, 1)
	c.draw_rect(court.grow(-7), Color("#514c50"), false, 2)
	_medallion(c, Vector2(921,245))
	_gravel(c, Rect2(1052,126,115,67), Color("#85755f"))
	_gravel(c, Rect2(1053,352,211,57), Color("#74675f"))
	for x in [1087,1110,1133]:
		Pixel.box(c,x,153,19,6,Color("#6a5e54"))
		Pixel.box(c,x+1,153,17,1,Color("#ae9574"))
	# Petals swept to the edges of the stone courtyard after watering.
	for tuft in [Vector2(1065,140),Vector2(1150,183)]:
		for i in range(12):
			var leaf: Vector2 = tuft + Vector2(i*7%17-8,i*i%7-3)
			Pixel.box(c,leaf.x,leaf.y,2,1,Color("#c5a16a") if i%3 else Color("#a19078"))
	for p in [Vector2(33,608), Vector2(365,587), Vector2(549,621), Vector2(697,602), Vector2(1022,606), Vector2(1223,627)]:
		_flower_patch(c,p)
	for flowerbed in [Vector2(994,567),Vector2(1042,571),Vector2(1110,565),
			Vector2(1233,570),Vector2(1107,620),Vector2(1146,628)]:
		_riverside_border(c,flowerbed)
	Terrain.paving(c,Rect2(0,577,size.x,19),SLABS)
	for x in BRIDGES:
		Terrain.paving(c, Rect2(x-14,548,28,82), SLABS)
	_draw_canal(c, int(size.x))

static func _grass(c: CanvasItem, patch: Rect2) -> void:
	c.draw_rect(patch, Color("#48564b"))
	for row in range(ceili(patch.size.y/8.0)):
		for col in range(ceili(patch.size.x/12.0)):
			var seed := posmod(row*71+col*41+col*row*17, 131)
			var p := patch.position + Vector2(col*12+seed%8, row*8+seed%4+2)
			if p.x+4 >= patch.end.x or p.y+2 >= patch.end.y:
				continue
			Pixel.box(c, p.x,p.y,3+seed%2,1,Color("#526353") if seed%3 else Color("#3e504a"))
			if seed < 30:
				Pixel.box(c,p.x+1,p.y-2,1,2,Color("#65745a"))
				Pixel.box(c,p.x+3,p.y-1,1,2,Color("#394e46"))

static func _gravel(c: CanvasItem, patch: Rect2, tint: Color) -> void:
	c.draw_rect(patch, tint.darkened(0.27))
	c.draw_rect(patch.grow(-2), tint)
	for row in range(2, int(patch.size.y)-3, 5):
		for col in range(3, int(patch.size.x)-5, 8):
			var p := patch.position + Vector2(col+(row+col)%4, row+col%3)
			Pixel.box(c,p.x,p.y,2,1,tint.lightened(0.13))
			Pixel.box(c,p.x+1,p.y+1,2,1,tint.darkened(0.14))

static func _medallion(c: CanvasItem, p: Vector2) -> void:
	var vertices := PackedVector2Array([Vector2(-18,-14),Vector2(18,-14),Vector2(28,-6),
		Vector2(28,6),Vector2(18,14),Vector2(-18,14),Vector2(-28,6),Vector2(-28,-6)])
	for j in range(vertices.size()):
		c.draw_line(p+vertices[j],p+vertices[(j+1)%vertices.size()],Color("#a0937c"),2)
	for offset in [Vector2(0,-6),Vector2(9,-2),Vector2(6,5),Vector2(-6,5),Vector2(-9,-2)]:
		var petal: Vector2 = p + offset
		Pixel.oval(c,petal,5,3,Color("#49484a"))
		Pixel.oval(c,petal-Vector2(0,1),4,2,Color("#b29689"))
		Pixel.box(c,petal.x-2,petal.y-2,3,1,Color("#c9b299"))
	Pixel.oval(c,p,4,3,Color("#67564b"))
	Pixel.oval(c,p,2,1,Color("#d0b57c"))

static func _riverside_border(c: CanvasItem, p: Vector2) -> void:
	var buds := [Color("#c7999d"),Color("#ad9ebb"),Color("#dcbf83")]
	for i in range(13):
		var foot := p + Vector2(i*3-18, posmod(i*7+int(p.y),8)-2)
		var h := 4 + posmod(i*7+int(p.x),5)
		Pixel.oval(c,foot,3,1,Color("#394d44"))
		Pixel.box(c,foot.x,foot.y-h,1,h,Color("#86906a"))
		Pixel.box(c,foot.x-2,foot.y-3,2,1,Color("#94a079"))
		Pixel.box(c,foot.x+1,foot.y-4,2,1,Color("#758e71"))
		if i%3 != 1:
			var tint: Color = buds[posmod(int(p.x/8)+i/4,buds.size())]
			Pixel.box(c,foot.x-1,foot.y-h-1,3,2,tint.darkened(0.16))
			Pixel.box(c,foot.x,foot.y-h-2,2,2,tint)

static func _flower_patch(c: CanvasItem, p: Vector2) -> void:
	for i in range(36):
		var offset := Vector2(posmod(i*13,51)-25, posmod(i*i*3,19)-9)
		var sprig := p+offset
		Pixel.box(c,sprig.x-1,sprig.y,4,2,Color("#354c43"))
		Pixel.box(c,sprig.x,sprig.y-3,1,4,Color("#75805a"))
		if i%3 == 0:
			Pixel.box(c,sprig.x-1,sprig.y-4,3,2,Color("#d2ab75") if i%2 else Color("#b89291"))

static func _draw_canal(c: CanvasItem, width: int) -> void:
	c.draw_rect(Rect2(0,CANAL_TOP,width,CANAL_BOTTOM-CANAL_TOP), Color("#344f60"))
	Pixel.box(c,0,CANAL_TOP,width,5,Color("#293e4c"))
	Pixel.box(c,0,CANAL_TOP+5,width,3,Color("#304a57"))
	Pixel.box(c,0,CANAL_BOTTOM-5,width,5,Color("#42656b"))
	for x in range(0,width,11):
		var depth := posmod(x*7+x/11,37)
		Pixel.box(c,x,CANAL_TOP+7+depth,4+x%6,1,Color("#577880") if x%3 else Color("#77908a"))
		if x%5 < 2:
			Pixel.box(c,x+4,CANAL_TOP+9+depth,5,1,Color("#496670"))
	for edge in [CANAL_TOP-5,CANAL_BOTTOM]:
		Street.bricks(c,Rect2(0,edge,width,5),Color("#7e7a6d"),17,5)
	for x in [199,538,805,1084,1237]:
		for i in range(6):
			Pixel.box(c,x+posmod(i*5,7)-3,CANAL_TOP+9+i*4,8-i,1,Color("#c29367",0.67-i*0.06))
	for x in BRIDGES:
		var bridge := Rect2(x-HALF_BRIDGE, CANAL_TOP-8, HALF_BRIDGE*2,CANAL_BOTTOM-CANAL_TOP+18)
		Pixel.box(c,bridge.end.x,CANAL_TOP+2,5,CANAL_BOTTOM-CANAL_TOP-2,Color("#293b48"))
		Terrain.paving(c,bridge,STONE)
		for y in [int(bridge.position.y)+2,int(bridge.end.y)-4]:
			Pixel.box(c,bridge.position.x+3,y,bridge.size.x-6,2,Color("#a89b83"))

static func add_props(map: Setup) -> void:
	for r: Rect2 in HOMES:
		map.add_sorted_prop("CourtyardHouse",Vector2(r.get_center().x,r.end.y),func(c: CanvasItem) -> void: _residence(c,r),Vector2i(int(r.size.x/2),7))
	map.add_sorted_prop("ShadowTheatre",STAGE-Vector2(0,29),func(c: CanvasItem) -> void: _theatre(c,STAGE))
	map.add_sorted_prop("StageApron",STAGE,func(c: CanvasItem) -> void: _stage_apron(c,STAGE))
	for p: Vector2 in TREES:
		map.add_sorted_prop("Osmanthus",p,func(c: CanvasItem) -> void: _tree(c,p),Vector2i(17,5))
	for p: Vector2 in BENCHES:
		map.add_sorted_prop("StreetBench",p,func(c: CanvasItem) -> void: _bench(c,p),Vector2i(16,3))
	for p: Vector2 in LIGHTS:
		map.add_sorted_prop("QuayLantern",p,func(c: CanvasItem) -> void: _quay_light(c,p),Vector2i(5,3))
	for p: Vector2 in DYE_RACKS:
		map.add_sorted_prop("DyeRack",p,func(c: CanvasItem) -> void: _dye_rack(c,p))
	for p in [Vector2(137,481),Vector2(742,495),Vector2(1146,484)]:
		map.add_sorted_prop("MooredBoat",p,func(c: CanvasItem) -> void: _boat(c,p))
	for x in BRIDGES:
		for side in [-1,1]:
			for y in range(CANAL_TOP-3, CANAL_BOTTOM+8, 13):
				var post := Vector2(x+side*(HALF_BRIDGE-2),y)
				map.add_sorted_prop("BridgeParapet",post,func(c: CanvasItem) -> void: _parapet(c,post))
	map.add_sorted_prop("WisteriaPavilion",PAVILION,func(c: CanvasItem) -> void: _pavilion(c,PAVILION))

static func footprints(map_width: float) -> Array[Rect2]:
	var result: Array[Rect2] = []
	var x := 0
	for center in BRIDGES:
		result.append(Rect2(x,CANAL_TOP,center-HALF_BRIDGE-x,CANAL_BOTTOM-CANAL_TOP))
		for side in [-1,1]:
			result.append(Rect2(center+side*(HALF_BRIDGE-2)-2,CANAL_TOP-4,4,CANAL_BOTTOM-CANAL_TOP+11))
		x = center+HALF_BRIDGE
	result.append(Rect2(x,CANAL_TOP,map_width-x,CANAL_BOTTOM-CANAL_TOP))
	result.append(Rect2(STAGE-Vector2(63,25),Vector2(126,26)))
	for house: Rect2 in HOMES:
		result.append(Rect2(house.position.x,house.end.y-18,house.size.x,19))
	for p: Vector2 in TREES:
		result.append(Rect2(p-Vector2(5,5),Vector2(10,6)))
	for p: Vector2 in BENCHES:
		result.append(Rect2(p-Vector2(15,5),Vector2(30,6)))
	for p: Vector2 in LIGHTS:
		result.append(Rect2(p-Vector2(4,4),Vector2(8,5)))
	for p: Vector2 in DYE_RACKS:
		result.append(Rect2(p-Vector2(25,6),Vector2(50,7)))
	result.append(Rect2(PAVILION-Vector2(34,8),Vector2(68,9)))
	return result

static func _residence(c: CanvasItem, r: Rect2) -> void:
	var p := r.position
	var eaves := int(p.y+8)
	var base := r.end.y
	var door := roundf(r.get_center().x)
	c.draw_rect(r, INK)
	c.draw_rect(r.grow(-2), Color("#998b72"))
	for i in range(int(r.size.x/5)):
		var dx := 2 + posmod(i*37,int(r.size.x)-6)
		var dy := 12 + posmod(i*43,29)
		Pixel.box(c,p.x+dx,p.y+dy,2+i%2,1,Color("#756e62"))
	Street.bricks(c,Rect2(p.x,base-13,r.size.x,13),Color("#675f5c"),13,5)
	for x in [p.x+2,r.end.x-6,door-15,door+12]:
		Pixel.box(c,x,eaves,4,base-eaves,Color("#4c3d36"))
		Pixel.box(c,x+1,eaves+4,1,base-eaves-5,Color("#90654d"))
	Pixel.box(c,door-12,eaves+5,24,base-eaves-5,Color("#493b35"))
	for i in range(5):
		Pixel.box(c,door-11+i*4,eaves+8,3,base-eaves-10,Color("#77604b"))
	Pixel.box(c,door+5,base-15,3,3,Color("#cdb37b"))
	for x in [p.x+8,r.end.x-26]:
		Street.lattice(c,Rect2(x,eaves+10,18,19),true)
	Pixel.box(c,p.x,eaves+3,r.size.x,5,Color("#463b37",0.56))
	Street.roof(c,int(p.x)-5,int(r.end.x)+5,eaves,6)
	Pixel.box(c,door-15,base-1,30,3,Color("#555653"))
	Pixel.box(c,door-17,base+2,34,3,Color("#928674"))
	for i in range(2):
		Pixel.box(c,door-17+i*32,eaves+10,3,22,Color("#a14435"))
		for j in range(4):
			Pixel.box(c,door-16+i*32,eaves+12+j*4,1,2,Color("#d6a363"))
	Street.crock(c, Vector2(p.x+8,base),Color("#777c73"),5)

static func _theatre(c: CanvasItem, p: Vector2) -> void:
	# Rear frame paints behind the storyteller. The front lip sorts separately.
	var back := Rect2(p-Vector2(60,79),Vector2(120,65))
	c.draw_rect(back,INK)
	c.draw_rect(back.grow(-3),Color("#673d38"))
	c.draw_rect(Rect2(p-Vector2(42,64),Vector2(84,43)), Color("#bb9f78"))
	c.draw_rect(Rect2(p-Vector2(39,62),Vector2(78,39)), Color("#e0c894"))
	# Backlit paper, distant hills, a planted willow and a ferryman on the river.
	Pixel.oval(c,p+Vector2(19,-49),6,6,Color("#d8af73"))
	Pixel.oval(c,p+Vector2(18,-50),5,5,Color("#f2dca4"))
	for col in range(0,76,2):
		var x := p.x - 38 + col
		var hill := 6 + roundi(3.0*sin(col*0.16) + 2.0*sin(col*0.39))
		Pixel.box(c,x,p.y-31-hill,2,hill,Color("#baac8c"))
		var bank := 3 + roundi(1.7*sin(col*0.22-0.7))
		Pixel.box(c,x,p.y-30-bank,2,bank,Color("#989579"))
	Pixel.box(c,p.x-38,p.y-30,76,6,Color("#aaac8b"))
	for i in range(9):
		Pixel.box(c,p.x-35+i*8,p.y-29+(i%3),3+i%3,1,Color("#d5c59a"))
	var shadow := Color("#65594d")
	var willow := p + Vector2(-29,-31)
	Pixel.box(c,willow.x-1,willow.y-12,3,14,shadow)
	c.draw_line(willow-Vector2(0,7),willow+Vector2(5,-15),shadow,2)
	Pixel.oval(c,willow+Vector2(1,-14),8,3,Color("#848466"))
	for i in range(5):
		Pixel.box(c,willow.x-6+i*3,willow.y-14,1,5+(i*3)%5,Color("#79765d"))
	var boat := p + Vector2(17,-28)
	Pixel.box(c,boat.x-9,boat.y,18,1,shadow)
	Pixel.box(c,boat.x-7,boat.y+1,14,2,shadow)
	Pixel.box(c,boat.x-10,boat.y-1,2,1,shadow)
	Pixel.box(c,boat.x+8,boat.y-1,3,1,shadow)
	Pixel.box(c,boat.x-3,boat.y-6,3,6,shadow)
	Pixel.box(c,boat.x-3,boat.y-9,3,3,shadow)
	Pixel.box(c,boat.x-5,boat.y-9,6,1,shadow)
	Pixel.box(c,boat.x-3,boat.y-11,3,2,shadow)
	c.draw_line(boat+Vector2(-2,-5),boat+Vector2(2,-3),shadow,1)
	c.draw_line(boat+Vector2(-1,-9),boat+Vector2(6,2),shadow,1)
	for side in [-1,1]:
		var x: float = p.x+side*51
		Pixel.box(c,x-7,p.y-69,14,52,Color("#843f39"))
		for fold in [0,4,9]:
			Pixel.box(c,x-6+fold,p.y-67,2,47-fold%3,Color("#ab5144"))
		Pixel.box(c,x-8,p.y-43,16,2,Color("#cfa86b"))
		Pixel.box(c,x-10,p.y-17,21,3,Color("#432f2d"))
		Street.lantern(c,Vector2(x+side*10,p.y-43),true,6)
	Street.roof(c,int(p.x)-68,int(p.x)+68,int(p.y)-71,5,Color("#526769"))
	Pixel.box(c,p.x-24,p.y-73,48,13,INK)
	Pixel.box(c,p.x-22,p.y-72,44,10,Color("#77412e"))
	c.draw_string(ThemeDB.fallback_font, p+Vector2(-22,-64), "灯影戏台", HORIZONTAL_ALIGNMENT_CENTER,44,8,Color("#efd39b"))
	Terrain.planks(c,Rect2(p-Vector2(62,18),Vector2(124,17)))

static func _stage_apron(c: CanvasItem, p: Vector2) -> void:
	Pixel.box(c,p.x-63,p.y-4,126,6,Color("#472d2e"))
	Pixel.box(c,p.x-62,p.y-4,124,1,Color("#dbb67f"))
	for i in range(8):
		Pixel.box(c,p.x-60+i*15,p.y-2,12,3,Color("#94594a"))
	Pixel.box(c,p.x-19,p.y+2,38,3,Color("#89755e"))

static func _tree(c: CanvasItem, p: Vector2) -> void:
	var variant := posmod(int(p.x),3)
	Pixel.box(c,p.x-4,p.y-27,8,27,Color("#493e36"))
	Pixel.box(c,p.x-3,p.y-25,3,24,Color("#8a7250"))
	c.draw_line(p+Vector2(0,-10),p+Vector2(-9,-24),Color("#6e5c44"),3)
	for i in range(6):
		var q: Vector2 = p + [Vector2(-13,-26),Vector2(4,-25),Vector2(17,-34),
			Vector2(-15,-38),Vector2(2,-43),Vector2(-4,-51)][i]
		Pixel.oval(c,q,15,10,Color("#303f39"))
		Pixel.oval(c,q-Vector2(1,2),14,9,Color("#526448"))
		Pixel.oval(c,q-Vector2(3,4),9,6,Color("#68764e"))
		for j in range(8):
			var s := q+Vector2(posmod(j*7+i*5+variant,19)-9,posmod(j*5+i*2,12)-6)
			Pixel.box(c,s.x,s.y,2+j%2,1,Color("#96a16a"))
			if j%3 == 0:
				Pixel.box(c,s.x+1,s.y+1,2,2,Color("#ceab66"))

static func _bench(c: CanvasItem, p: Vector2) -> void:
	for dx in [-13,10]:
		Pixel.box(c,p.x+dx,p.y-12,3,13,INK)
	Pixel.box(c,p.x-17,p.y-14,34,4,Color("#956c50"))
	Pixel.box(c,p.x-17,p.y-14,34,1,Color("#c29268"))
	Pixel.box(c,p.x-16,p.y-7,32,4,Color("#78553f"))
	Pixel.box(c,p.x-16,p.y-7,32,1,Color("#b08660"))

static func _quay_light(c: CanvasItem, p: Vector2) -> void:
	Pixel.box(c,p.x-4,p.y-4,8,5,Color("#707372"))
	Pixel.box(c,p.x-2,p.y-35,4,31,INK)
	Pixel.box(c,p.x-1,p.y-33,1,28,Color("#a18156"))
	Pixel.box(c,p.x-2,p.y-35,15,3,Color("#7f634b"))
	Street.lantern(c,p+Vector2(9,-23),false,6)

static func _dye_rack(c: CanvasItem, p: Vector2) -> void:
	for dx in [-25,23]:
		Pixel.box(c,p.x+dx,p.y-29,3,29,Color("#795f45"))
		Pixel.box(c,p.x+dx,p.y-27,1,22,Color("#b99c67"))
	Pixel.box(c,p.x-28,p.y-29,58,2,Color("#9f825a"))
	var colors := [Color("#627985"),Color("#b17862"),Color("#8e9986")]
	for i in range(3):
		var x := p.x-21+i*15
		var dye: Color = colors[i]
		Pixel.box(c,x,p.y-27,12,22-i%2*4,dye.darkened(0.22))
		Pixel.box(c,x+1,p.y-26,9,19-i%2*4,dye)
		Pixel.box(c,x+3,p.y-25,2,17-i%2*4,dye.lightened(0.16))
		Pixel.box(c,x+1,p.y-12,9,1,Color("#d7cba9"))

static func _boat(c: CanvasItem, p: Vector2) -> void:
	for row in range(8):
		var cut := absi(3-row)*2
		Pixel.box(c,p.x-24+cut,p.y-4+row,49-cut*2,1,Color("#594d44"))
	Pixel.oval(c,p,21,3,Color("#967454"))
	Pixel.box(c,p.x-13,p.y-2,23,4,Color("#5d4940"))
	for x in [-8,-1,7]:
		Pixel.box(c,p.x+x,p.y-3,2,6,Color("#b09165"))
	c.draw_line(p+Vector2(9,-1),p+Vector2(23,-7),Color("#cfaf79"),1)

static func _parapet(c: CanvasItem, p: Vector2) -> void:
	Pixel.box(c,p.x-1,p.y-11,3,15,Color("#676d6c"))
	Pixel.box(c,p.x-2,p.y-12,5,4,Color("#8d9080"))
	Pixel.box(c,p.x-2,p.y-12,4,1,Color("#b0ae93"))
	Pixel.box(c,p.x-1,p.y-4,3,10,Color("#717971"))

static func _pavilion(c: CanvasItem, p: Vector2) -> void:
	Pixel.box(c,p.x-36,p.y-8,72,9,INK)
	Pixel.box(c,p.x-35,p.y-7,70,4,Color("#8d7b61"))
	for dx in [-29,26]:
		Pixel.box(c,p.x+dx,p.y-40,4,35,Color("#653f34"))
		Pixel.box(c,p.x+dx+1,p.y-39,1,32,Color("#af7455"))
	Street.roof(c,int(p.x)-41,int(p.x)+41,int(p.y)-39,5,Color("#4f6565"))
	for i in range(17):
		var x := p.x-34+i*4
		var length := 3+posmod(i*11,10)
		Pixel.box(c,x,p.y-37,2,length,Color("#5b7156"))
		Pixel.box(c,x-1,p.y-37+length,4,4,Color("#a097aa"))
		Pixel.box(c,x,p.y-34+length,2,3,Color("#c4b0ba"))
	Pixel.box(c,p.x-24,p.y-11,49,3,Color("#88674f"))
