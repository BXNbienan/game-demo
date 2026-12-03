extends Node2D
## Draws live crops, indoor furniture and animated street characters.
## 只读 Main 上的状态，不改任何游戏数据。

const Home := preload("res://scripts/world/FarmhouseInterior.gd")
const Furniture := preload("res://scripts/world/FarmhouseFurniture.gd")
const Pastoral = preload("res://scripts/world/pastoral_art.gd")
const RoomArt = preload("res://scripts/world/interior_art.gd")
const ShopArt = preload("res://scripts/world/shop_interior.gd")
const Street := preload("res://scripts/world/old_street_art.gd")
const Shadow := preload("res://scripts/world/GroundShadow.gd")
const CharacterArt := preload("res://scripts/actors/character_art.gd")

var prop_kind: String = ""
var prop_room: String = "farm"
var prop_point := Vector2.ZERO
var prop_bounds := Rect2()
var game: Node2D
var rain_clock: float = 0.0
var _painted_level := -1
var _painted_style := -1
var _painted_room := ""

func _ready() -> void:
	if game == null:
		game = owner
	if prop_kind.is_empty():
		_spawn_depth_props.call_deferred()
		var atmosphere := Node2D.new()
		atmosphere.set_script(preload("res://scripts/world/atmosphere.gd"))
		atmosphere.game = game
		game.add_child.call_deferred(atmosphere)

func _process(delta: float) -> void:
	if not prop_kind.is_empty():
		visible = game.room == prop_room
		if prop_kind in ["shop_ground", "shop_prep", "shop_bar", "shop_lounge", "shop_coffee_table"]:
			return
		if prop_room == "home":
			if not visible:
				return
			visible = Home.appears(prop_kind, game.house_level)
			if not visible:
				return
			position = Home.anchor(game.map_size(), prop_kind)
			if prop_kind != "hearth" and _painted_level == game.house_level and _painted_style == game.house_style:
				return
	if prop_kind.is_empty() and game.room == "home" and _painted_room == "home" and _painted_level == game.house_level and _painted_style == game.house_style:
		return
	_painted_room = game.room
	_painted_level = game.house_level
	_painted_style = game.house_style
	rain_clock += delta
	queue_redraw()

func _draw() -> void:
	if not prop_kind.is_empty():
		if prop_room == "home":
			Furniture.paint(self, prop_kind, String(game.house_style_data().id), rain_clock, game.cooking_item >= 0 and game.cooking_room == "home")
			return
		draw_set_transform(-position)
		match prop_kind:
			"shop_ground": _draw_shop_room(GameData.SHOP_MAP)
			"cat": _draw_cat()
			"neighbor":
				draw_set_transform(Vector2.ZERO)
				CharacterArt.paint(self, "down", false, 0, Color("#8b6250"), Color("#42343b"),
					Color("#d7a37f"), false, false, rain_clock, false)
			"shop_prep":
				ShopArt.prep(self,GameData.SHOP_PREP_BENCH)
			"shop_stove":
				ShopArt.stove(self,GameData.SHOP_STOVE)
				if game.game_state.has_double_stove():
					_draw_cooking_pot(Vector2(167, 122))
					_draw_cooking_pot(Vector2(197, 122), game.cooking_batch_size == 2)
				else:
					_draw_cooking_pot(Vector2(181, 122))
			"shop_bar":
				ShopArt.bar(self,GameData.SHOP_BAR)
			"shop_billiards":
				ShopArt.billiards(self,GameData.SHOP_BILLIARDS,game.billiards_time)
			"shop_lounge": ShopArt.lounge(self,GameData.SHOP_LOUNGE_BENCH)
			"shop_coffee_table": RoomArt.table(self,GameData.SHOP_COFFEE_TABLE,Color("#a88066"))
		return
	var size: Vector2 = game.map_size()
	if game.room not in ["farm", "shop", "market"]:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#1b2230"))
	match game.room:
		"farm":
			_draw_home_world()
		"home":
			Home.paint_ground(self, size, String(game.house_style_data().id))

func _draw_home_world() -> void:
	for cell: Vector2i in game.farm_tiles:
		_draw_farm_tile(cell, game.farm_tiles[cell])

func _draw_farm_tile(cell: Vector2i, tile: Dictionary) -> void:
	var rect: Rect2 = game.farm.tile_rect(cell)
	var watered := bool(tile.watered)
	_soil_patch(rect, cell, watered)
	var crop_index: int = int(tile.crop)
	if crop_index < 0:
		return
	var crop: Dictionary = GameData.FARM_CROPS[crop_index]
	var growth: int = int(tile.growth)
	var maturity: int = int(crop.growth_days)
	draw_set_transform(rect.get_center() + Vector2(0, 2), 0.0, Vector2(0.62, 0.62))
	if growth >= maturity:
		_draw_mature_crop(Vector2.ZERO, crop_index)
	else:
		_draw_growing_crop(Vector2.ZERO, crop_index, growth, watered)
	draw_set_transform(Vector2.ZERO)

func _soil_patch(rect: Rect2, cell: Vector2i, watered: bool) -> void:
	var tone := Color("#544438") if watered else Color("#755237")
	var p := rect.position + Vector2(1, 1)
	draw_rect(Rect2(p + Vector2(1, 0), Vector2(12, 14)), tone.darkened(0.26))
	draw_rect(Rect2(p + Vector2(0, 2), Vector2(14, 10)), tone.darkened(0.26))
	draw_rect(Rect2(p + Vector2(2, 1), Vector2(10, 12)), tone)
	draw_rect(Rect2(p + Vector2(1, 3), Vector2(12, 8)), tone)
	for i in range(3):
		var offset := posmod(cell.x + i + cell.y, 3)
		draw_rect(Rect2(p + Vector2(3 + offset, 3 + i * 3), Vector2(6, 1)), tone.darkened(0.22))

func _draw_growing_crop(center: Vector2, crop_index: int, growth: int, watered: bool) -> void:
	var size := 1.0 + float(growth) * 0.5
	var stem := 5.0 + float(growth) * 2.0
	draw_rect(Rect2(center.x - 1, center.y - stem, 2, stem), Color("#4f8a4a"))
	draw_rect(Rect2(center.x - 4 * size, center.y - stem + 1, 3 * size, 2), Color("#79ae5c"))
	draw_rect(Rect2(center.x + 1, center.y - stem - 2, 3 * size, 2), Color("#8dbc67"))
	if watered:
		draw_rect(Rect2(center.x + 7, center.y + 8, 3, 3), Color("#77c4d2"))
		draw_rect(Rect2(center.x + 6, center.y + 7, 2, 2), Color("#d1f4f4"))

func _draw_mature_crop(pos: Vector2, crop_index: int) -> void:
	var crop: Dictionary = GameData.FARM_CROPS[crop_index]
	Pastoral.crop(self, pos, String(crop.id), crop.color)

func _draw_shop_room(size: Vector2) -> void:
	ShopArt.background(self,size)
	ShopArt.bar_shelves(self)
	for partition in GameData.SHOP_KITCHEN_DIVIDERS:
		ShopArt.divider(self,partition)

func _draw_cooking_pot(center: Vector2, burner_active: bool = true) -> void:
	var cooking: bool = game.cooking_item >= 0 and game.cooking_room == "shop" and burner_active
	var clock := rain_clock
	Pastoral.box(self,center.x-14,center.y+6,28,11,Color("#3d2d28"))
	Pastoral.oval(self,center+Vector2(0,7),14,6,Color("#211e21"))
	Street.halo(self,center+Vector2(0,10),Vector2(25,20),Color("#df722c",0.54 if cooking else 0.29))
	for i in range(5):
		var x := center.x-8+i*4
		var flame := 3+posmod(floori(clock*10.0)+i*3,4)
		if cooking:
			flame += 3
		Pastoral.box(self,x,center.y+14-flame,3,flame,Color("#bb4f32"))
		Pastoral.box(self,x+1,center.y+15-flame,2,flame-1,Color("#ed9a46"))
		Pastoral.box(self,x+1,center.y+12,1,2,Color("#ffd482"))
	Pastoral.oval(self,center+Vector2(0,-3),15,10,Color("#28242a"))
	Pastoral.oval(self,center+Vector2(0,-6),14,8,Color("#66635d"))
	Pastoral.oval(self,center+Vector2(0,-7),12,7,Color("#3c3735"))
	Pastoral.box(self,center.x-18,center.y-8,7,4,Color("#2e2929"))
	Pastoral.box(self,center.x+12,center.y-8,7,4,Color("#2e2929"))
	Pastoral.box(self,center.x-17,center.y-8,4,1,Color("#918270"))
	Pastoral.box(self,center.x+13,center.y-8,5,1,Color("#918270"))
	Pastoral.box(self,center.x-7,center.y-11,10,1,Color("#82766c"))
	if not cooking:
		return
	var contents := Color("#d89b4c")
	if int(game.cooking_item) == 1:
		contents = Color("#d7c28c")
	elif int(game.cooking_item) == 2:
		contents = Color("#8ebc8b")
	var wobble := int(sin(clock * 17.0))
	Pastoral.oval(self,center+Vector2(wobble,-5),9,4,contents)
	for i in range(3):
		var phase := clock * 5.0 + float(i) * 2.1
		var drift := int(sin(phase) * 2.0)
		var rise := int(fposmod(clock * 7.0 + float(i) * 2.4, 11.0))
		draw_rect(Rect2(center.x - 7 + i * 6 + drift, center.y - 12 - rise, 2, 2), Color("#d7e8db", 0.85))
	if game.cooking_flash_timer > 0.0:
		var flash := Color("#ffe08c") if int(game.cooking_quality) >= 2 else (Color("#aee4bd") if int(game.cooking_quality) == 1 else Color("#e3a28b"))
		draw_rect(Rect2(center.x - 20, center.y - 10, 3, 3), flash)
		draw_rect(Rect2(center.x + 18, center.y - 12, 3, 3), flash)

func _draw_cat() -> void:
	var p: Vector2 = GameData.CAT_POS
	var bob := 0
	if fposmod(rain_clock * 1.6, 4.0) > 3.4:
		bob = 1
	Pastoral.oval(self,p+Vector2(2,1),11,4,Color("#231d24",0.61))
	Pastoral.oval(self,p+Vector2(1,-6+bob),7,8,Color("#ab613d"))
	Pastoral.oval(self,p+Vector2(-1,-7+bob),5,7,Color("#d79558"))
	for i in range(6):
		var t := Vector2(6+i*2,-4-posmod(i*2,3)-(i/3)*3)
		Pastoral.box(self,p.x+t.x,p.y+t.y,3,3,Color("#ca854b") if i%2 else Color("#9b593b"))
	Pastoral.oval(self,p+Vector2(0,-16+bob),7,6,Color("#d08950"))
	for x in [-5,3]:
		Pastoral.box(self,p.x+x,p.y-23+bob,3,5,Color("#bc7646"))
		Pastoral.box(self,p.x+x+1,p.y-21+bob,2,2,Color("#e6a177"))
	for x in [-3,2]:
		Pastoral.box(self,p.x+x,p.y-16+bob,2,1,Color("#302528"))
	Pastoral.box(self,p.x-2,p.y-13+bob,5,2,Color("#f5c88e"))
	Pastoral.box(self,p.x,p.y-14+bob,1,1,Color("#805042"))

## 没开垦的地上散一点杂草、小石子，让空地不至于一片死绿
func _spawn_depth_props() -> void:
	_add_depth_prop("shop_ground","shop",Vector2.ZERO,Vector2.ZERO)
	for id: String in Home.MAIN_FURNITURE + Home.EXTRA_FURNITURE:
		var footprint: Vector2 = Home.BASES[id]
		var shade := Vector2i(ceili(footprint.x * 0.5) + 2, maxi(2, roundi(footprint.y * 0.38)))
		_add_depth_prop(id, "home", Vector2.ZERO, Home.anchor(GameData.HOME_ROOM_MAPS[0], id), shade)
	_add_depth_prop("cat", "market", GameData.CAT_POS, GameData.CAT_POS)
	_add_depth_prop("neighbor", "market", Vector2.ZERO, GameData.NEIGHBOR_INTERACT,Vector2i(7,2))
	_add_depth_prop("shop_prep", "shop", Vector2.ZERO, _base_of(GameData.SHOP_PREP_BENCH))
	_add_depth_prop("shop_stove", "shop", Vector2.ZERO, _base_of(GameData.SHOP_STOVE))
	_add_depth_prop("shop_bar", "shop", Vector2.ZERO, _base_of(GameData.SHOP_BAR))
	_add_depth_prop("shop_billiards", "shop", Vector2.ZERO, _base_of(GameData.SHOP_BILLIARDS))
	_add_depth_prop("shop_lounge", "shop", Vector2.ZERO, _base_of(GameData.SHOP_LOUNGE_BENCH))
	_add_depth_prop("shop_coffee_table", "shop", Vector2.ZERO, _base_of(GameData.SHOP_COFFEE_TABLE))

func _base_of(bounds: Rect2) -> Vector2:
	return Vector2(bounds.get_center().x,bounds.end.y)

func _add_depth_prop(kind: String, room_name: String, point: Vector2, base: Vector2,
		shadow_radii: Vector2i = Vector2i.ZERO, bounds: Rect2 = Rect2()) -> void:
	var prop := Node2D.new()
	prop.set_script(get_script())
	prop.prop_kind = kind
	prop.prop_room = room_name
	prop.prop_point = point
	prop.prop_bounds = bounds
	prop.game = game
	prop.name = "%s_%s" % [room_name,kind]
	prop.position = base
	prop.visible = game.room == room_name
	var layer: Node2D = game.world_y_sort
	if kind == "shop_ground":
		layer = get_parent()
	elif room_name == "market":
		layer = game.night_street.sorting
	layer.add_child(prop,true)
	if shadow_radii != Vector2i.ZERO:
		var shadow := Shadow.new()
		shadow.name = "GroundShadow"
		shadow.radii = shadow_radii
		prop.add_child(shadow)
