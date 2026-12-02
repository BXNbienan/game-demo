extends Node2D
## Walkable shops and neighboring market vendors, all drawn as original pixel art.
const MarketArt = preload("res://scripts/world/market_art.gd")
const RoomArt = preload("res://scripts/world/interior_art.gd")
const Art = preload("res://scripts/actors/character_art.gd")
const Layout := preload("res://scripts/world/world_layout.gd")
const Shadow := preload("res://scripts/world/GroundShadow.gd")
const INTERIOR_SIZE := Vector2(480, 320)
const INTERIOR_DOOR := Vector2(240, 302)
const INTERIOR_SPAWN := Vector2(240, 272)
const COUNTER_INTERACT := Vector2(240, 146)
const HOUSES := [
	{
		"id": "tea_house", "name": "青叶茶馆", "owner": "阿青", "kind": "tea",
		"front": Rect2(162,78,156,60), "door": Vector2(240,146), "color": Color("#538278"),
		"line": "夜里慢一点，茶要等水温刚刚好。",
	},
	{
		"id": "general_store", "name": "灯下杂货", "owner": "陈伯", "kind": "general",
		"front": Rect2(338,78,156,60), "door": Vector2(416,146), "color": Color("#b18055"),
		"line": "米油盐酱，都是小日子。摆摊的辅料按 B 采购。",
	},
	{
		"id": "bath_house", "name": "月见汤屋", "owner": "阿月", "kind": "bath",
		"front": Rect2(514,78,156,60), "door": Vector2(592,146), "color": Color("#8b7da0"),
		"line": "忙完夜市再来坐坐，暖和了再走。",
	},
	{
		"id": "grill_house", "name": "老王烤串", "owner": "老王", "kind": "grill",
		"front": Rect2(163,160,149,48), "door": Vector2(277,216), "color": Color("#a9644d"),
		"line": "烤炉热着呢。做多了的菜，可以到外头窗口找我换着尝。",
	},
	{
		"id": "sweet_shop", "name": "桂花甜铺", "owner": "小桂", "kind": "sweets",
		"front": Rect2(105,337,142,33), "door": Vector2(207,378), "color": Color("#af7188"),
		"talk": Vector2(176,380), "line": "桂花糕刚出炉！今晚也要甜甜的。",
	},
	{
		"id": "flower_shop", "name": "晚风花铺", "owner": "小满", "kind": "flowers",
		"front": Rect2(300,337,145,33), "door": Vector2(405,378), "color": Color("#719575"),
		"talk": Vector2(374,380), "line": "送你一阵花香，祝你今晚生意好。",
	},
	{
		"id": "produce_shop", "name": "田野鲜蔬", "owner": "田叔", "kind": "produce",
		"front": Rect2(515,337,167,33), "door": Vector2(635,378), "color": Color("#c29457"),
		"talk": Vector2(604,380), "line": "自家种的时令果蔬，新鲜得很。",
	},
]
var game: Node2D
var facade: Dictionary = {}
var visual_clock: float = 0.0
@export var interiors_only := false

static func has_room(id: String) -> bool:
	for data: Dictionary in HOUSES:
		if data.id == id: return true
	return false

static func shop_data(id: String) -> Dictionary:
	for data: Dictionary in HOUSES:
		if data.id == id: return data
	return {}

static func furniture_rects(id: String) -> Array[Rect2]:
	var rects: Array[Rect2] = [Rect2(0,0,480,82), Rect2(52,102,376,25)]
	match id:
		"tea_house":
			rects.append_array([Rect2(62,174,80,38),Rect2(338,174,80,38),Rect2(55,260,18,10),Rect2(371,260,18,10)])
		"general_store":
			rects.append_array([Rect2(38,166,92,36),Rect2(350,166,92,36)])
		"bath_house":
			rects.append_array([Rect2(32,158,140,78),Rect2(308,158,140,78),Rect2(48,258,100,10),Rect2(332,258,100,10)])
		"grill_house", "sweet_shop", "flower_shop", "produce_shop":
			rects.append_array([Rect2(38,169,104,31), Rect2(338,169,104,31)])
	return rects

static func at_door(point: Vector2, door: Vector2, front: Rect2, radius: float) -> bool:
	return point.y > front.end.y and absf(point.x-door.x) <= 16.0 and point.distance_to(door) <= radius

static func market_footprints() -> Array[Rect2]:
	var walls: Array[Rect2] = [Layout.footprint(GameData.MARKET_SHOP_FRONT, 27)]
	for x in MarketArt.counter_stools(GameData.MARKET_SHOP_FRONT):
		walls.append(Rect2(x-6,GameData.MARKET_SHOP_FRONT.end.y+5,12,6))
	for data: Dictionary in HOUSES:
		walls.append(Layout.footprint(data.front, 30))
	return walls

func _ready() -> void:
	if interiors_only and game == null:
		game = owner
	if interiors_only or not facade.is_empty():
		return
	y_sort_enabled = true
	for data: Dictionary in HOUSES:
		_add_facade(data)
	_add_facade({
		"name": "午夜小摊", "kind": "midnight", "color": Color("#9a514c"),
		"front": GameData.MARKET_SHOP_FRONT, "door": GameData.MARKET_DOOR,
	})

func _add_facade(data: Dictionary) -> void:
	var building := Node2D.new()
	building.set_script(get_script())
	building.facade = data
	building.position = Vector2(data.door.x, data.front.end.y)
	building.name = String(data.get("id", data.kind)).validate_node_name()
	add_child(building)
	var shadow := Shadow.new()
	shadow.name = "GroundShadow"
	shadow.radii = Vector2i(roundi(data.front.size.x * 0.51), 5)
	building.add_child(shadow)

func _process(delta: float) -> void:
	if interiors_only:
		visible = has_room(game.room)
		if visible:
			visual_clock += delta
			queue_redraw()

func interact() -> bool:
	if has_room(game.room):
		if game.player.position.distance_to(INTERIOR_DOOR) <= 36.0:
			game.enter_room("market")
			return true
		if game.player.position.distance_to(COUNTER_INTERACT) <= 44.0:
			talk_to_shopkeeper(game.room, true)
			return true
		return false
	if game.room != "market": return false
	for data: Dictionary in HOUSES:
		if at_door(game.player.position, data.door, data.front, 20.0):
			if data.id == "general_store":
				return game.open_upgrade_shop()
			game.enter_room(data.id)
			return true
	for data: Dictionary in HOUSES:
		if data.has("talk") and game.player.position.distance_to(data.talk) <= 30.0:
			talk_to_shopkeeper(data.id, false)
			return true
	return false

func talk_to_shopkeeper(id: String, indoors: bool) -> void:
	var data := shop_data(id)
	game.last_result = "%s：%s" % [data.owner if indoors else data.name, data.line]
	game.show_toast(game.last_result)

func box(x: float, y: float, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2(x,y,w,h), col)

func text(value: String, p: Vector2, size: int, col: Color, width: float = -1.0) -> void:
	draw_string(ThemeDB.fallback_font,p,value,HORIZONTAL_ALIGNMENT_CENTER,width,size,col)

func _draw() -> void:
	if not facade.is_empty():
		draw_set_transform(-position)
		MarketArt.storefront(self,facade.front,facade.door,facade.name,facade.color,facade.kind)
		return
	if interiors_only and has_room(game.room):
		_draw_interior(shop_data(game.room))

func _planter(p: Vector2) -> void:
	box(p.x-9,p.y-12,18,14,Color("#906648"))
	box(p.x-11,p.y-14,22,4,Color("#be8e63"))
	box(p.x-7,p.y-22,14,8,Color("#507755"))
	box(p.x-3,p.y-27,6,9,Color("#89a35e"))
	box(p.x-6,p.y-24,4,4,Color("#edc683"))

func _draw_interior(data: Dictionary) -> void:
	var accent: Color = data.color
	box(0,0,480,320,Color("#443a36"))
	RoomArt.room(self, INTERIOR_SIZE, 84, Color("#e6d1ac").lerp(accent,0.2), accent.darkened(0.18))
	for row in range(15):
		var y := 84 + row * 16
		for col in range(16):
			var x := 8 + col * 32 - (row % 2) * 16
			var h := posmod(col * 7 + row * 11, 5)
			var wood := Color("#b38c65").lightened(h * 0.014)
			if data.id == "bath_house": wood = Color("#83938d").lightened(h * 0.018)
			box(x,y,31,15,wood)
			box(x+2,y+1,28,1,Color("#f2d8a8",0.18))
			if data.id != "bath_house":
				box(x+4,y+5+h,14,1,Color("#775e47",0.19))
	# Quiet perimeter shadows frame the room and ground the counter.
	box(8,84,464,6,Color("#332d31",0.18))
	box(8,84,6,236,Color("#332d31",0.12))
	box(466,84,6,236,Color("#332d31",0.12))
	box(55,127,376,7,Color("#493b32",0.2))
	RoomArt.rug(self, Rect2(170,165,140,112), accent)
	for x in [40,362]:
		box(x,22,78,43,Color("#75553e"))
		box(x+4,26,70,35,Color("#e7be78"))
		box(x+36,25,3,38,Color("#75553e"))
		box(x+3,43,72,3,Color("#75553e"))
	box(188,24,104,32,accent.darkened(0.2))
	text(data.name,Vector2(192,46),14,Color("#fff0c4"),96)
	# Owner behind the service counter.
	draw_set_transform(Vector2(240,106))
	Art.paint(self,"down",false,0.0,accent,Color("#51413c"),Color("#e7b78b"))
	draw_set_transform(Vector2.ZERO)
	_counter(Rect2(52,102,376,25))
	match String(data.id):
		"tea_house":
			for x in [62,338]:
				RoomArt.table(self,Rect2(x,174,80,38),accent.lightened(0.12))
				for dx in [14,54]:
					RoomArt.tea(self,Vector2(x+dx+4,185))
				box(x+24,217,32,13,accent)
				box(x+24,217,32,2,accent.lightened(0.3))
			for x in [64,380]: _planter(Vector2(x,268))
		"general_store":
			for x in [38,350]:
				_counter(Rect2(x,166,92,36))
				for dx in range(8,82,17):
					box(x+dx,166,12,16,Color("#e0c390"))
					box(x+dx+2,164,8,5,Color("#99774c"))
					box(x+dx+3,172,6,4,accent)
			for i in range(6):
				box(65+i*57,90,20,12,Color("#93a37b") if i%2==0 else Color("#d2b181"))
		"bath_house":
			for x in [32,308]:
				box(x,158,140,78,Color("#756d6b"))
				box(x+5,163,130,68,Color("#b0a38a"))
				box(x+10,168,120,58,Color("#6b9b9d"))
				for i in range(6):
					box(x+19+i*16,184+i%2*9,11,1,Color("#a5ccbf"))
				for i in range(3):
					var rise := int(fposmod(visual_clock * 5.5+i*7,18.0))
					box(x+36+i*27,169-rise,2,7,Color(0.9,0.94,0.85,0.35))
			box(48,258,100,10,Color("#89664c"))
			box(332,258,100,10,Color("#89664c"))
		"grill_house", "sweet_shop", "flower_shop", "produce_shop":
			for x in [38,338]:
				_counter(Rect2(x,169,104,31))
				for i in range(6):
					MarketArt.goods(self,Vector2(x+8+i*15,174),data.kind,i)
	box(214,287,52,33,Color("#4a352d"))
	box(219,290,42,30,Color("#dbc69e"))
	box(222,294,36,2,Color("#ad865e"))

func _counter(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position+Vector2(3,rect.size.y-2),Vector2(rect.size.x,7)),Color("#493b32",0.21))
	draw_rect(rect,Color("#876043"))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x,9)),Color("#d3ae76"))
	draw_rect(Rect2(rect.position,Vector2(rect.size.x,2)),Color("#ffe0a2"))
	for x in range(int(rect.position.x)+8,int(rect.end.x)-8,24):
		box(x,rect.position.y+14,17,1,Color("#a17b54"))
