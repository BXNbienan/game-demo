extends Node2D
## Decorative foreground only. World coordinates keep effects anchored while walking.
## UI remains on CanvasLayer 10; no gameplay state or save data is modified.
const Street := preload("res://scripts/world/old_street_art.gd")
const Home := preload("res://scripts/world/FarmhouseInterior.gd")
const Neighborhood := preload("res://scripts/world/neighborhood.gd")
var game: Node2D
var clock: float = 0.0
var _room := ""

func _ready() -> void:
	z_index = 8

func _process(delta: float) -> void:
	clock += delta
	if game.room == "shop" and _room == "shop":
		return
	_room = game.room
	queue_redraw()

func _draw() -> void:
	if game == null: return
	match game.room:
		"farm": _farm_air()
		"market": _market_air()
		"home": _home_air()
		"shop": _restaurant_lights()
		"tea_house", "general_store", "bath_house": _interior_air()

func _farm_air() -> void:
	for i in range(12):
		var p := Vector2(fposmod(i * 73.0 + clock * 5.0, game.map_size().x), 70 + fposmod(i * 43.0 + sin(clock + i) * 5, 440))
		draw_rect(Rect2(p.round(), Vector2(2,1)), Color("#fff1c3", 0.42))
	# Little butterflies stay beside the flower borders.
	for origin in [Vector2(620,361), Vector2(284,244)]:
		var p: Vector2 = (origin + Vector2(sin(clock * 0.8 + origin.x) * 12, cos(clock * 1.2) * 5)).round()
		var wing := 2 if sin(clock * 8) > 0 else 1
		draw_rect(Rect2(p + Vector2(-wing,0), Vector2(wing,2)), Color("#f4ddb3"))
		draw_rect(Rect2(p + Vector2(1,-1), Vector2(wing,2)), Color("#e6b3aa"))

func _restaurant_lights() -> void:
	draw_rect(Rect2(Vector2.ZERO,game.map_size()),Color("#2b1414",0.13))
	for p in [Vector2(33,45),Vector2(254,45),Vector2(348,44),Vector2(658,43),
			Vector2(266,160),Vector2(348,160),Vector2(692,297),Vector2(27,285)]:
		Street.halo(self,p+Vector2(0,11),Vector2(80,66),Color("#f48548",0.29))
		Street.lantern(self,p,true,8)

func _market_air() -> void:
	var weather: Dictionary = game.weather()
	var size: Vector2 = game.map_size()
	# Gentle cool air unifies the night palette without obscuring characters.
	draw_rect(Rect2(Vector2.ZERO, size), Color("#16283c", 0.075))
	var tint: Color = weather.get("tint", Color.TRANSPARENT)
	if tint.a > 0: draw_rect(Rect2(Vector2.ZERO, size), Color(tint, tint.a * 0.55))
	for p in [Vector2(240,132), Vector2(416,132), Vector2(592,132)]:
		_glow(p, Color("#ffcc7c"))
	for shop: Dictionary in Neighborhood.HOUSES:
		if shop.has("talk"):
			_glow(shop.front.position + Vector2(7,14), Color("#ffb372"))
	for p in [Vector2(178,119), Vector2(381,191), Vector2(416,190), Vector2(128,354)]:
		_steam(p)
	if not bool(weather.get("rain", false)): return
	# Rain belongs above the actors and roofs, never under them.
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var cell_size := 52.0
	var start := Vector2i((view.position/cell_size).floor()) - Vector2i.ONE
	var end := Vector2i((view.end/cell_size).ceil()) + Vector2i.ONE
	for row in range(start.y, end.y):
		for col in range(start.x, end.x):
			var seed := posmod(col*127 + row*83 + col*row*11, 997)
			var fall := fposmod(clock*218.0+seed, cell_size)
			var x := fposmod(seed*17.0-fall*0.16, cell_size)
			var p := (Vector2(col, row)*cell_size + Vector2(x, fall)).round()
			draw_line(p, p+Vector2(-2, 5+seed%4), Color("#bcd6e6", 0.23), 1)
	for i in range(34):
		var phase := fposmod(clock * 1.3 + i * 0.37, 1)
		if phase > 0.65: continue
		var y := 217 + posmod(i*37, 66) if i%3 else 430 + posmod(i*13, 15)
		var p := Vector2(24 + posmod(i*83, int(size.x)-48), y)
		if not view.has_point(p):
			continue
		var width := 2 + int(phase * 7)
		draw_rect(Rect2(p.x-width,p.y,width*2,1), Color("#b8d2d3",(0.65-phase)*0.35))

func _steam(origin: Vector2) -> void:
	for i in range(4):
		var rise := fposmod(clock * 11 + i * 6, 24)
		var drift := roundf(sin(clock * 1.4 + i * 0.75) * 4.0)
		var p := (origin + Vector2(drift, -rise)).round()
		var alpha := (1.0 - rise / 24.0) * 0.43
		draw_rect(Rect2(p, Vector2(2,4)), Color("#e2d5bd", alpha))
		draw_rect(Rect2(p + Vector2(-2, -1), Vector2(3,2)), Color("#e2d5bd", alpha * 0.65))

func _glow(p: Vector2, color: Color) -> void:
	var breath := 0.85 + sin(clock * 1.4 + p.x) * 0.08
	for i in range(3,0,-1):
		var w := i * 11
		draw_rect(Rect2(p.x-w,p.y-w*0.65,w*2,w*1.3), Color(color,0.022*breath))

func _home_air() -> void:
	var size: Vector2 = game.map_size()
	for i in range(12):
		var x := 44 + fposmod(i * 67.0, size.x - 80.0)
		var p := Vector2(x + sin(clock * 0.5 + i) * 3, Home.WALL_HEIGHT + fposmod(i * 7 + clock * 2, 30))
		draw_rect(Rect2(p.round(),Vector2.ONE),Color("#fff4ce",0.38))
	var fire := Home.anchor(size, "hearth") - Vector2(8, 10)
	Street.halo(self, fire, Vector2(28, 21), Color("#e89848", 0.24 + 0.04*sin(clock*6.0)))

func _interior_air() -> void:
	for p in [Vector2(78,49), Vector2(402,49)]: _glow(p,Color("#ffd697"))
	if game.room == "tea_house":
		for x in [82,122,358,398]:
			var rise := fposmod(clock * 5 + x, 12)
			draw_rect(Rect2(x+sin(clock+x)*2,182-rise,1,3),Color("#fff3cd",(1-rise/12)*0.4))
