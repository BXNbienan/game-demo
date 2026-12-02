extends Node2D
## 只实例化当前房间的提示。重叠时用玩家到交互点的距离选出唯一赢家。

const PromptScene := preload("res://scenes/ui/InteractionPrompt.tscn")
const Prompt := preload("res://scripts/ui/InteractionPrompt.gd")
const Neighborhood := preload("res://scripts/world/neighborhood.gd")
const L := preload("res://scripts/world/OutdoorMapLayout.gd")
const SHOP_CAPTIONS := {
	"tea_house": "[E] 进茶馆", "general_store": "[E] 逛杂货",
	"bath_house": "[E] 进汤屋", "grill_house": "[E] 进烤铺",
	"sweet_shop": "[E] 逛甜铺", "flower_shop": "[E] 逛花铺", "produce_shop": "[E] 逛鲜蔬",
}

@onready var game: Node2D = get_parent()

var _room := ""
var _house_level := -1
var _prompts: Array[Prompt] = []
var _focused: Prompt

func _process(_delta: float) -> void:
	if _room != game.room or (_room == "home" and _house_level != game.house_level):
		_rebuild()
	if not game.world_prompts_allowed():
		if is_instance_valid(_focused):
			_focused.hide_prompt(true)
			_focused = null
		return
	var nearest := _closest_prompt()
	if nearest == null:
		if is_instance_valid(_focused):
			_focused.hide_prompt()
		return
	if nearest != _focused:
		if is_instance_valid(_focused):
			_focused.hide_prompt(true)
		_focused = nearest
	nearest.refresh_caption()
	nearest.show_prompt()

func try_interact() -> bool:
	if _room != game.room or not game.world_prompts_allowed():
		return false
	var prompt := _closest_prompt()
	if prompt == null or not prompt.interact.is_valid():
		return false
	prompt.interact.call()
	return true

func _closest_prompt() -> Prompt:
	var nearest: Prompt
	var distance := INF
	for prompt in _prompts:
		if not prompt.candidate():
			continue
		var candidate_distance := prompt.global_position.distance_squared_to(game.player.global_position)
		if candidate_distance < distance:
			nearest = prompt
			distance = candidate_distance
	return nearest

func _rebuild() -> void:
	for prompt in _prompts:
		prompt.hide_prompt(true)
		remove_child(prompt)
		prompt.queue_free()
	_prompts.clear()
	_focused = null
	_room = game.room
	_house_level = game.house_level
	match _room:
		"farm": _add_farm()
		"home": _add_home()
		"market": _add_market()
		"shop": _add_restaurant()
		_:
			if Neighborhood.has_room(_room):
				var shops: Node2D = game.neighborhood_view
				_circle("Exit", Neighborhood.INTERIOR_DOOR, 36.0, "[E] 出门", game.enter_room.bind("market"))
				_circle("Shopkeeper", Neighborhood.COUNTER_INTERACT, 44.0, "[E] 交谈", shops.talk_to_shopkeeper.bind(_room, true))

func _add_farm() -> void:
	_circle("FarmExitTrigger", game.farm_map.get_node("Triggers/EastGate").global_position,
		21.0, "[→] 直走去夜市", game._begin_night_market)
	_circle("ForecastBoard", game.farm_map.get_node("Triggers/ForecastBoard").global_position,
		21.0, "[E] 看风向", game.inspect_forecast)
	_circle("Cottage", GameData.FARM_DOOR, GameData.FARM_DOOR_RADIUS, "[E] 进小屋", game.enter_room.bind("home"))
	_circle("Seeds", GameData.HOME_SEED_BOX + Vector2(0, 10), 20.0, "[B] 买种子")
	_circle("Storage", L.STORE_CHEST + Vector2(0, 12), 20.0, "[E] 看储物", game.open_shared_inventory)
	_circle("DockChest", L.POND_CHEST - Vector2(0, 10), 21.0, "[E] 看储物", game.open_shared_inventory)
	var can_refill: Callable = game.farm_tools.can_refill
	var refill: Callable = game.farm_tools.use_selected
	_rectangle("Well", L.WELL_FOOT.grow(19), "[E] 补水", refill, can_refill)
	_rectangle("Pond", L.pixels(L.POND_CELLS).grow(16), "[E] 补水", refill, can_refill, Vector2(0, -30))

func _add_home() -> void:
	_circle("Exit", game.home_door_pos(), 34.0, "[E] 出门", game.enter_room.bind("farm"))
	_circle("Upgrade", game.home_upgrade_pos(), GameData.HOUSE_UPGRADE_RADIUS, "[E] 装修", game._open_home_upgrade)
	if game.has_bed():
		_circle("Bed", game.house_bed_point(), GameData.HOUSE_BED_RADIUS, "[E] 睡觉", game.sleep_to_next_day)

func _add_market() -> void:
	for landmark in game.night_street.get_node("WorldYSort/TownLandmarks").get_children():
		var at_point: Vector2 = landmark.to_global(landmark.prompt_offset)
		_circle(String(landmark.name), at_point, 22.0, landmark.prompt_caption,
			game.show_toast.bind(landmark.message))
	_circle("FarmReturnTrigger", game.night_street.get_node("Triggers/WestGate").global_position,
		21.0, "[E] 返回农场", game.return_through_market_gate)
	_circle("ForecastNotice", game.night_street.get_node("Triggers/ForecastBoard").global_position,
		22.0, "[E] 看风向", game.inspect_forecast)
	_door("ShopDoorTrigger", game.night_street.shop_door_position(), GameData.MARKET_SHOP_FRONT,
		GameData.MARKET_DOOR_RADIUS, "[E] 进店", "shop")
	var window := _circle("Window", GameData.STALL_INTERACT, GameData.INTERACT_RADIUS, "[B] 采购")
	window.caption_provider = _bar_caption
	var shops: Node2D = game.neighborhood_view
	for data: Dictionary in Neighborhood.HOUSES:
		var id := String(data.id)
		_door(id, data.door, data.front, 20.0, SHOP_CAPTIONS[id], id)
		if data.has("talk"):
			_circle(id + "_Talk", data.talk, 30.0, "[E] 交谈", shops.talk_to_shopkeeper.bind(id, false))
	_circle("Neighbor", GameData.NEIGHBOR_INTERACT, GameData.ACTOR_INTERACT_RADIUS, "[E] 找老王", game.street.talk_neighbor)
	var cat := _circle("Cat", GameData.CAT_POS, GameData.ACTOR_INTERACT_RADIUS, "[E] 摸猫",
		game.street.interact_cat, Callable(), Vector2(0, -23))
	cat.caption_provider = game.street.cat_caption

func _add_restaurant() -> void:
	_circle("Exit", GameData.SHOP_DOOR, GameData.SHOP_DOOR_RADIUS, "[E] 回夜市", game.enter_room.bind("market"))
	_circle("Prep", GameData.SHOP_PREP_INTERACT, 38.0, "[C] 做菜")
	_circle("Stove", GameData.SHOP_STOVE_INTERACT, 38.0, "[C] 做菜")
	var bar := _rectangle("Bar", game.bar_approach(), "[B] 采购")
	bar.caption_provider = _bar_caption
	_circle("Billiards", GameData.SHOP_BILLIARDS_INTERACT, 32.0, "[E] 打台球", game._play_billiards)
	for i: int in game.seats.seat_ids():
		var point: Vector2 = game.seats.serve_position(i)
		var has_guest := func() -> bool: return not game.game_finished and not NightOrderManager.seated_at(i).is_empty()
		_circle("Table%d" % i, point, GameData.SHOP_INTERACT_RADIUS, "[E] 上菜",
			game.serve.serve_table.bind(i), has_guest, Vector2(34, 0))

func _bar_caption() -> String:
	return "[F] 开张" if not game.service_started and game.total_ready_stock() > 0 else "[B] 采购"

func _door(id: String, point: Vector2, front: Rect2, radius: float, label: String, destination: String) -> void:
	var at_door := func() -> bool: return Neighborhood.at_door(game.player.global_position, point, front, radius)
	var action: Callable = game.open_upgrade_shop if destination == "general_store" else game.enter_room.bind(destination)
	_circle(id, point, radius, label, action, at_door)

func _circle(id: String, point: Vector2, radius: float, label: String,
		action: Callable = Callable(), when: Callable = Callable(), offset: Vector2 = Vector2(0, -29)) -> Prompt:
	var shape := CircleShape2D.new()
	shape.radius = radius
	return _add(id, point, shape, label, action, when, offset)

func _rectangle(id: String, bounds: Rect2, label: String,
		action: Callable = Callable(), when: Callable = Callable(), offset: Vector2 = Vector2(0, -29)) -> Prompt:
	var shape := RectangleShape2D.new()
	shape.size = bounds.size
	return _add(id, bounds.get_center(), shape, label, action, when, offset)

func _add(id: String, point: Vector2, shape: Shape2D, label: String,
		action: Callable, when: Callable, offset: Vector2) -> Prompt:
	var prompt := PromptScene.instantiate() as Prompt
	prompt.name = id
	prompt.position = point
	prompt.player = game.player
	prompt.caption = label
	prompt.bubble_offset = offset
	prompt.interact = action
	prompt.condition = when
	prompt.get_node("CollisionShape2D").shape = shape
	add_child(prompt, true)
	_prompts.append(prompt)
	return prompt
