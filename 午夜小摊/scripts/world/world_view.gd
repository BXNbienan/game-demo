extends Node2D
## Draws live crops, indoor furniture and animated street characters.
## 只读 Main 上的状态，不改任何游戏数据。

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
		if prop_kind == "bed":
			visible = visible and game.has_bed()
		if prop_kind == "kitchen":
			visible = visible and game.house_level >= 3
			position.x = game.map_size().x - 58
		if prop_kind == "desk":
			position.x = game.home_upgrade_pos().x
		if prop_kind == "bed":
			position.x = game.house_bed_pos().x
	rain_clock += delta
	queue_redraw()

func _draw() -> void:
	if not prop_kind.is_empty():
		draw_set_transform(-position)
		match prop_kind:
			"shop_ground": _draw_shop_room(GameData.SHOP_MAP)
			"cat": _draw_cat()
			"neighbor":
				draw_set_transform(Vector2.ZERO)
				CharacterArt.paint(self, "down", false, 0, Color("#8b6250"), Color("#42343b"),
					Color("#d7a37f"), false, false, rain_clock, false)
			"hearth": _draw_irori(prop_point)
			"home_table": _draw_low_table(prop_point, String(game.house_style_data().id))
			"shelf": _draw_shelf(prop_point)
			"bed": _draw_bed(game.house_bed_pos())
			"kitchen": _draw_kitchen(Vector2(game.map_size().x - 58, 172))
			"desk": _draw_upgrade_desk(game.home_upgrade_pos())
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
			_draw_home_room(size)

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

func _draw_home_room(size: Vector2) -> void:
	var style: Dictionary = game.house_style_data()
	var sid := String(style.id)

	var paper := Color("#e7cfa6")
	if sid == "chaya":
		paper = Color("#c4c398")
	elif sid == "yo":
		paper = Color("#dbbdae")
	RoomArt.room(self, size, 150, paper, Color("#97704d"))
	match sid:
		"yo": _draw_wood_floor(size, Color("#bf9370"), Color("#845e4b"))
		"chaya": _draw_wood_floor(size, Color("#9c7650"), Color("#604733"))
		_: _draw_wood_floor(size, Color("#b17b4e"), Color("#845636"))
	_draw_room_floor_light(size)
	for x in range(90,int(size.x)-75,146):
		_shoji(Rect2(x,66,80,54))
		draw_rect(Rect2(x-3,121,86,4),Color("#a16f49"))
		for pot in range(2):
			var px := x+9+pot*57
			draw_rect(Rect2(px,113,9,7),Color("#b57755"))
			draw_rect(Rect2(px-1,112,11,2),Color("#d49b69"))
			draw_rect(Rect2(px+4,103,2,10),Color("#577347"))
			draw_rect(Rect2(px+1,106,4,3),Color("#749461"))
			draw_rect(Rect2(px+6,104,4,3),Color("#85a065"))
	RoomArt.rug(self, Rect2(82,174,155,66), Color("#ab6664") if sid == "wa" else Color("#6d8871"))
	RoomArt.rug(self, Rect2(size.x*0.5-22,235,44,17), Color("#67837c"))


	# 底部墙 + 门口
	draw_rect(Rect2(0, 254, size.x, 16), Color("#6b4f39"))
	draw_rect(Rect2(0, 254, size.x, 3), Color("#8a6a4a"))
	var door: Vector2 = game.home_door_pos()
	draw_rect(Rect2(door.x - 26, 244, 52, 26), Color("#1c1a20"))
	draw_rect(Rect2(door.x - 26, 244, 52, 26), Color("#8a6a4a"), false, 1.0)
	draw_rect(Rect2(door.x - 30, 230, 60, 15), Color("#2a3d5c"))
	draw_rect(Rect2(door.x - 30, 230, 60, 2), Color("#3f5784"))
	draw_rect(Rect2(door.x - 1, 230, 2, 15), Color("#22314b"))

func _draw_wood_floor(size: Vector2, base: Color, dark: Color, floor_y: int = 150) -> void:
	draw_rect(Rect2(0,floor_y,size.x,size.y-floor_y), dark)
	for row in range(int((size.y-floor_y)/12)+1):
		for col in range(int(size.x/46)+2):
			var x := col*46-(row%2)*23
			var y := floor_y+row*12
			var h := posmod(row*13+col*7,5)
			draw_rect(Rect2(x+1,y+1,45,11),base.lightened(h*0.015))
			draw_rect(Rect2(x+2,y+1,43,1),Color("#f4c587",0.25))
			draw_rect(Rect2(x+7,y+4+h,20,1),Color("#795130",0.20))
			if h == 2: draw_rect(Rect2(x+12,y+6,4,2),dark)

func _shoji(rect: Rect2) -> void:
	Pastoral.window(self, rect)

func _draw_irori(pos: Vector2) -> void:
	RoomArt.hearth(self, pos, rain_clock)

func _draw_low_table(pos: Vector2, sid: String) -> void:
	RoomArt.table(self, Rect2(pos-Vector2(34,14),Vector2(68,34)), Color("#7d9680") if sid == "chaya" else Color("#bd866b"))

func _draw_shelf(pos: Vector2) -> void:
	RoomArt.cupboard(self, Rect2(pos-Vector2(26,30),Vector2(52,60)))

func _draw_bed(pos: Vector2) -> void:
	RoomArt.bed(self,pos)

func _draw_kitchen(pos: Vector2) -> void:
	draw_rect(Rect2(pos.x - 44, pos.y - 20, 88, 40), Color("#7a5a3f"))
	draw_rect(Rect2(pos.x - 44, pos.y - 20, 88, 6), Color("#b9a88a"))
	draw_rect(Rect2(pos.x - 30, pos.y - 8, 16, 10), Color("#2a2f38"))
	draw_rect(Rect2(pos.x - 6, pos.y - 12, 14, 14), Color("#3a3a42"))
	draw_rect(Rect2(pos.x + 14, pos.y - 8, 10, 6), Color("#d8d2c0"))

func _draw_upgrade_desk(pos: Vector2) -> void:
	draw_rect(Rect2(pos.x - 30, pos.y - 18, 60, 34), Color("#7a5238"))
	draw_rect(Rect2(pos.x - 30, pos.y - 18, 60, 4), Color("#b0805c"))
	draw_rect(Rect2(pos.x - 24, pos.y - 12, 48, 12), Color("#d8c9a8"))
	for i in range(3):
		draw_rect(Rect2(pos.x - 20 + i * 16, pos.y - 9, 12, 6), Color("#8a6a4a"))
	# 牌子
	draw_rect(Rect2(pos.x - 26, pos.y - 36, 52, 15), Color("#c9a86a"))
	draw_rect(Rect2(pos.x - 26, pos.y - 36, 52, 15), Color("#6b453a"), false, 1.0)

# ===========================================================================
# 小摊内部
# ===========================================================================

func _draw_shop_room(size: Vector2) -> void:
	ShopArt.background(self,size)
	ShopArt.bar_shelves(self)
	for partition in GameData.SHOP_KITCHEN_DIVIDERS:
		ShopArt.divider(self,partition)

func _draw_cooking_pot(center: Vector2, burner_active: bool = true) -> void:
	var cooking: bool = game.cooking_item >= 0 and burner_active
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
	_add_depth_prop("hearth","home",Vector2(112,214),Vector2(112,230))
	_add_depth_prop("home_table","home",Vector2(182,198),Vector2(182,218))
	_add_depth_prop("shelf","home",Vector2(58,178),Vector2(58,208))
	_add_depth_prop("bed","home",Vector2.ZERO,Vector2(0,218))
	_add_depth_prop("kitchen","home",Vector2.ZERO,Vector2(0,192))
	_add_depth_prop("desk","home",Vector2.ZERO,Vector2(0,224))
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

func _draw_room_floor_light(size: Vector2) -> void:
	for sx in [46.0, 196.0, 346.0]:
		if sx + 108 > size.x: continue
		for row in range(3):
			for col in range(5):
				var x: float = sx + col * 21 + row * 7
				var y := 152 + row * 14
				draw_rect(Rect2(x, y, 18, 11), Color("#fff0b5", 0.18 - row * 0.035))
	for p in [Vector2(112,226), Vector2(182,214), Vector2(58,190), game.home_upgrade_pos() + Vector2(0,30)]:
		draw_rect(Rect2(p + Vector2(-25,-3), Vector2(58,7)), Color("#483b30", 0.14))
	draw_rect(Rect2(0,150,size.x,5), Color("#514532",0.17))
