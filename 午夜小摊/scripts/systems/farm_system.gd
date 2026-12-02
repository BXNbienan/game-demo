extends Node
## 农田系统：一块 10×6 的格子田，逐格开垦 / 播种 / 浇水 / 收获。
##
## 状态模型（存在 Main.farm_tiles 上）：
##   Dictionary[Vector2i] -> {"crop": int, "growth": int, "watered": bool, "plant_cost": float}
##   字典里没有这个格子 = 还没开垦。crop = -1 表示已开垦但空着。

const INVALID := Vector2i(-1, -1)
const Tools = preload("res://scripts/systems/FarmToolController.gd")
const SprinklerScene = preload("res://scenes/world/Sprinkler.tscn")
const Outdoor := preload("res://scripts/world/OutdoorMapLayout.gd")
var pending_transplants: Array[Dictionary] = []

@onready var markers: Node2D = $"../WorldYSort/FarmSprinklers"

signal seed_counts_changed(counts: Array[int])
signal seed_slots_changed(slots: Array[Dictionary])
signal tool_applied(slot: int)

var game: Node2D
var _seed_slots: Array[String] = []

func _ready() -> void:
	game = get_parent()
	get_node("/root/GameState").sprinklers_changed.connect(sync_sprinkler_nodes)

func set_sprinklers_active(active: bool) -> void:
	markers.visible = active
	for marker in markers.get_children():
		marker.set_foot_active(active)

func sync_sprinkler_nodes() -> void:
	for marker in markers.get_children():
		markers.remove_child(marker)
		marker.queue_free()
	for cell: Vector2i in game.game_state.sprinkler_tiles:
		_add_sprinkler(tile_center(cell) + Vector2(0, 8))
	if game.game_state.legacy_sprinkler:
		_add_sprinkler(GameData.FARM_SPRINKLER_POS + Vector2(0, 3))
	set_sprinklers_active(game.room == "farm")

func _add_sprinkler(point: Vector2) -> void:
	var marker := SprinklerScene.instantiate() as Node2D
	marker.position = point
	markers.add_child(marker)

func sprinkler_blocks(feet: Rect2) -> bool:
	for marker in markers.get_children():
		if feet.intersects(marker.foot_rect()):
			return true
	return false

func sprinkler_issue(cell: Vector2i) -> String:
	if game.game_state.sprinklers_available() <= 0:
		return "没有可放置的洒水器"
	if not is_farmable_tile(cell) or not game.farm_tiles.has(cell):
		return "面向已开垦的空地"
	if cell in game.game_state.sprinkler_tiles:
		return "这里已有洒水器"
	if int(game.farm_tiles[cell].crop) >= 0:
		return "请选择没有作物的地块"
	return ""

func place_sprinkler(cell: Vector2i) -> void:
	if game.room == "farm" and sprinkler_issue(cell).is_empty() and game.game_state.place_sprinkler(cell):
		game.show_toast("已放置洒水器 · 清晨浇灌周围 3×3 格")
		game.play_sfx("sprinkler")
		game.juice.spawn_sprinkler(tile_center(cell))

# ---------------------------------------------------------------------------
# 坐标换算
# ---------------------------------------------------------------------------

func tile_at(world_pos: Vector2) -> Vector2i:
	var cell: Vector2i = game.farm_map.world_to_cell(world_pos)
	return cell if is_farmable_tile(cell) else INVALID

func is_farmable_tile(cell: Vector2i) -> bool:
	return game.farm_map.is_farmable_tile(cell)

func tile_rect(cell: Vector2i) -> Rect2:
	return game.farm_map.tile_rect(cell)

func tile_center(cell: Vector2i) -> Vector2:
	return tile_rect(cell).get_center()

# ---------------------------------------------------------------------------
# 统计（给 HUD 用）
# ---------------------------------------------------------------------------

func tilled_count() -> int:
	return game.farm_tiles.size()

func planted_count() -> int:
	var count := 0
	for cell: Vector2i in game.farm_tiles:
		if int(game.farm_tiles[cell].crop) >= 0:
			count += 1
	return count

func mature_count() -> int:
	var count := 0
	for cell: Vector2i in game.farm_tiles:
		var tile: Dictionary = game.farm_tiles[cell]
		var crop_index: int = int(tile.crop)
		if crop_index < 0:
			continue
		if int(tile.growth) >= int(GameData.FARM_CROPS[crop_index].growth_days):
			count += 1
	return count

# ---------------------------------------------------------------------------
# 开局
# ---------------------------------------------------------------------------

func setup_farm() -> void:
	game.farm_tiles.clear()
	pending_transplants.clear()
	var start_cells := Outdoor.farmable_cells()
	# 第一行给 3 格成熟作物（保证第一晚有原料）和 3 格已开垦的空地
	for i in range(3):
		var crop_index := GameData.legacy_crop_index(i)
		if crop_index < 0:
			continue
		game.farm_tiles[start_cells[i]] = {
			"crop": crop_index,
			"growth": int(GameData.FARM_CROPS[crop_index].growth_days),
			"watered": false,
			"plant_cost": 0.0,
		}
	for i in range(3, 6):
		game.farm_tiles[start_cells[i]] = {
			"crop": -1,
			"growth": 0,
			"watered": false,
			"plant_cost": 0.0,
		}

# ---------------------------------------------------------------------------
# 交互
# ---------------------------------------------------------------------------

## 对接点：从原有的 Main.farm_tiles 与 Main.seed_stock 读取状态，给预览用。
func tool_issue(slot: int, cell: Vector2i) -> String:
	if slot < 0 or slot >= Tools.SLOT_COUNT:
		return "这个槽位没有工具"
	if not is_farmable_tile(cell):
		return "请面向农田"
	var tile: Dictionary = game.farm_tiles.get(cell, {})
	if cell in game.game_state.sprinkler_tiles:
		return "洒水器占用此格"
	if slot == Tools.HOE_SLOT:
		return "" if tile.is_empty() else "这块地已开垦"
	if tile.is_empty():
		return "先用锄头开垦"
	var crop_index := int(tile.crop)
	if slot >= Tools.FIRST_SEED_SLOT:
		var seed_index := GameData.crop_index(seed_id_for_slot(slot))
		if seed_index < 0:
			return "空快捷位 · Q 打开种子包"
		if crop_index >= 0:
			return "地里已有作物"
		if game.seed_stock[seed_index] > 0:
			return ""
		var seed: Dictionary = GameData.FARM_CROPS[seed_index]
		if not GameConfig.is_unlocked(seed, game.reputation):
			return "口碑 %d 解锁种子" % seed.unlock_reputation
		return "种子用完了 · B 购买"
	if crop_index < 0:
		return "地里还没种作物"
	var crop: Dictionary = GameData.FARM_CROPS[crop_index]
	var mature := int(tile.growth) >= int(crop.growth_days)
	if slot == Tools.WATER_SLOT:
		if mature:
			return "作物已成熟"
		return "今天已浇水" if bool(tile.watered) else ""
	if not mature:
		return "作物还没成熟"
	return "" if game.stock_space_left() >= int(crop.harvest_yield) else "仓位不足 · I 整理"

## 对接点：监听 FarmToolController.tool_requested，在原有农田和背包中结算。
func apply_tool(slot: int, cell: Vector2i) -> void:
	if not tool_issue(slot, cell).is_empty():
		return
	var center := tile_center(cell)
	match slot:
		Tools.HOE_SLOT:
			game.farm_tiles[cell] = {"crop": -1, "growth": 0, "watered": false, "plant_cost": 0.0}
			game.play_sfx("hoe")
			game.juice.spawn_hoe(center)
		Tools.WATER_SLOT:
			var tile: Dictionary = game.farm_tiles[cell]
			tile.watered = true
			game.play_sfx("water")
			game.juice.spawn_water(center)
		Tools.HARVEST_SLOT:
			_harvest(cell, game.farm_tiles[cell])
		_:
			var seed_index := GameData.crop_index(seed_id_for_slot(slot))
			_plant(cell, game.farm_tiles[cell], seed_index)
			game.play_sfx("plant")
			game.juice.spawn_plant(center, GameData.FARM_CROPS[seed_index].color)
	tool_applied.emit(slot)

func publish_seed_counts() -> void:
	seed_counts_changed.emit(game.seed_stock)
	var slots: Array[Dictionary] = []
	for id in _seed_slots:
		var index := GameData.crop_index(id)
		if index < 0:
			slots.append({})
		else:
			var crop: Dictionary = GameData.FARM_CROPS[index]
			slots.append({"id": id, "name": crop.seed_name, "color": crop.color, "count": game.seed_stock[index]})
	seed_slots_changed.emit(slots)

func seed_id_for_slot(slot: int) -> String:
	var offset := slot - Tools.FIRST_SEED_SLOT
	return _seed_slots[offset] if offset >= 0 and offset < _seed_slots.size() else ""

func shortcut_number(id: String) -> int:
	var offset := _seed_slots.find(id)
	return offset + Tools.FIRST_SEED_SLOT + 1 if offset >= 0 and not id.is_empty() else 0

func bind_seed_slot(slot: int, id: String) -> bool:
	var offset := slot - Tools.FIRST_SEED_SLOT
	if offset < 0 or offset >= _seed_slots.size() or GameData.crop_index(id) < 0:
		return false
	var previous := _seed_slots.find(id)
	if previous >= 0:
		_seed_slots[previous] = _seed_slots[offset]
	_seed_slots[offset] = id
	publish_seed_counts()
	return true

func save_seed_slots() -> Array[String]:
	return _seed_slots.duplicate()

func restore_seed_slots(value: Variant) -> void:
	var source: Array = value if value is Array else GameData.LEGACY_CROP_IDS
	_seed_slots.clear()
	_seed_slots.resize(Tools.SLOT_COUNT - Tools.FIRST_SEED_SLOT)
	for i in range(mini(source.size(), _seed_slots.size())):
		var id := String(source[i])
		if GameData.crop_index(id) >= 0 and not id in _seed_slots:
			_seed_slots[i] = id

func _plant(cell: Vector2i, data: Dictionary, seed_index: int) -> void:
	game.seed_stock[seed_index] -= 1
	var seed_cost := 0.0
	if game.seed_cost_queue[seed_index].size() > 0:
		seed_cost = float(game.seed_cost_queue[seed_index].pop_front())
	data.crop = seed_index
	data.growth = 0
	data.plant_cost = seed_cost
	game.planted_today += 1
	game.farm_tiles[cell] = data
	publish_seed_counts()

func _harvest(cell: Vector2i, data: Dictionary) -> void:
	var crop_index: int = int(data.crop)
	var crop: Dictionary = GameData.FARM_CROPS[crop_index]
	var amount: int = int(crop.harvest_yield)
	var unit_cost := float(data.get("plant_cost", 0.0)) / float(amount)
	game.produce_stock[crop_index] += amount
	game.harvested_today[crop_index] += amount
	for unit in range(amount):
		game.produce_cost_stock[crop_index].append(unit_cost)

	if int(crop.get("regrow_days", 0)) > 0:
		data.growth = maxi(0, int(crop.growth_days) - int(crop.regrow_days))
		data.watered = false
		data.plant_cost = 0.0
	else:
		data.crop = -1
		data.growth = 0
		data.watered = false
		data.plant_cost = 0.0
	game.farm_tiles[cell] = data
	var message := "收获 %s ×%d" % [crop.name, amount]
	if not pending_transplants.is_empty():
		if int(data.crop) >= 0:
			pending_transplants.append(data)
		game.farm_tiles[cell] = pending_transplants.pop_front()
		message += " · 已移栽一株旧作物"
	game.play_sfx("harvest")
	game.juice.spawn_harvest(tile_center(cell), crop.color, "+%d %s" % [amount, crop.name])
	game.juice.punch_camera(game.camera, 0.9, 0.10)
	_feedback(message)

func save_pending_transplants() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in pending_transplants:
		var saved := row.duplicate()
		saved["crop_id"] = GameData.crop_id(int(saved.crop))
		saved.erase("crop")
		result.append(saved)
	return result

func restore_plots(state: Dictionary, equipment: Dictionary, old_layout: bool) -> Dictionary:
	pending_transplants.clear()
	if not state.has("farm_tiles"):
		setup_farm()
		return equipment
	var decoded := {}
	game.farm_tiles.clear()
	for row: Variant in state.farm_tiles:
		if row is Dictionary:
			decoded[Vector2i(int(row.get("col", 0)), int(row.get("row", 0)))] = _decode_plot(row)
	for row: Variant in state.get("pending_transplants", []):
		if row is Dictionary:
			var plot := _decode_plot(row)
			if int(plot.crop) >= 0:
				pending_transplants.append(plot)
	if old_layout:
		return _migrate_plots(decoded, equipment)
	for cell: Vector2i in decoded:
		if is_farmable_tile(cell):
			game.farm_tiles[cell] = decoded[cell]
	return equipment

func _decode_plot(row: Dictionary) -> Dictionary:
	var crop := GameData.crop_index(String(row.crop_id)) if row.has("crop_id") else GameData.legacy_crop_index(int(row.get("crop", -1)))
	return {"crop": crop, "growth": int(row.get("growth", 0)), "watered": bool(row.get("watered", false)),
		"plant_cost": float(row.get("plant_cost", 0.0))}

func _migrate_plots(decoded: Dictionary, equipment: Dictionary) -> Dictionary:
	var destinations := Outdoor.farmable_cells()
	var centers := Outdoor.FARM_BEDS.duplicate()
	var devices: Array = []
	for coordinates: Variant in equipment.get("sprinkler_tiles", []):
		if not coordinates is Array or coordinates.size() != 2 or centers.is_empty():
			continue
		var source := Vector2i(int(coordinates[0]), int(coordinates[1]))
		if not decoded.has(source):
			continue
		var bed: Rect2i = centers.pop_front()
		var center := bed.position + Vector2i.ONE
		devices.append([center.x, center.y])
		game.farm_tiles[center] = decoded[source]
		decoded.erase(source)
		destinations.erase(center)
	var sources := decoded.keys()
	sources.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var a_planted := int(decoded[a].crop) >= 0
		var b_planted := int(decoded[b].crop) >= 0
		if a_planted != b_planted:
			return a_planted
		return a.y * 10 + a.x < b.y * 10 + b.x
	)
	for source: Vector2i in sources:
		if not destinations.is_empty():
			var destination: Vector2i = destinations.pop_front()
			game.farm_tiles[destination] = decoded[source]
		elif int(decoded[source].crop) >= 0:
			pending_transplants.append(decoded[source])
	var migrated := equipment.duplicate(true)
	if not migrated.is_empty():
		migrated["sprinkler_tiles"] = devices
	return migrated

func _feedback(message: String, warning: bool = false) -> void:
	game.farm_feedback = message
	game.last_result = message
	game.show_toast(message, warning)

# ---------------------------------------------------------------------------
# 跨天
# ---------------------------------------------------------------------------

func advance_day(weather: Dictionary) -> void:
	var rain_growth := false
	for cell: Vector2i in game.farm_tiles:
		var data: Dictionary = game.farm_tiles[cell]
		var crop_index: int = int(data.crop)
		if crop_index >= 0:
			var crop: Dictionary = GameData.FARM_CROPS[crop_index]
			if int(data.growth) < int(crop.growth_days):
				var growth := GameConfig.crop_growth_step(crop, bool(data.watered), weather)
				rain_growth = rain_growth or growth > int(bool(data.watered))
				data.growth = mini(int(crop.growth_days), int(data.growth) + growth)
		data.watered = false
		game.farm_tiles[cell] = data
	game.farm_feedback = "第 %d 天 · 用 3 号格收获成熟作物。" % game.farm_day
	if rain_growth:
		game.farm_feedback = "第 %d 天 · 雨夜让香菇额外生长一天。" % game.farm_day

func water_from_sprinkler() -> void:
	for cell: Vector2i in game.farm_tiles:
		var tile: Dictionary = game.farm_tiles[cell]
		var crop := int(tile.crop)
		if game.game_state.legacy_sprinkler and GameData.FARM_SPRINKLER_COVERAGE.has_point(cell) and crop >= 0 and int(tile.growth) < int(GameData.FARM_CROPS[crop].growth_days):
			tile.watered = true
		for center: Vector2i in game.game_state.sprinkler_tiles:
			if Rect2i(center - Vector2i.ONE, Vector2i(3, 3)).has_point(cell):
				tile.watered = true
				break

# ---------------------------------------------------------------------------
# 种子
# ---------------------------------------------------------------------------

func buy_seeds() -> void:
	var crop: Dictionary = GameData.FARM_CROPS[game.selected_crop]
	if not GameConfig.is_unlocked(crop, game.reputation):
		_feedback("%s需要口碑 %d 才能购买。" % [crop.seed_name, crop.unlock_reputation], true)
		game.play_sfx("error")
		return
	var unit_cost: int = int(crop.seed_cost)
	var affordable: int = int(floor(float(game.cash) / float(unit_cost)))
	var capacity: int = maxi(0, 30 - game.seed_stock[game.selected_crop])
	var amount: int = mini(game.requested_seed_qty, mini(affordable, capacity))
	if amount <= 0:
		_feedback("买不了：现金不够，或者这种种子已经到 30 包上限。", true)
		game.play_sfx("error")
	else:
		var total_cost: int = amount * unit_cost
		game.cash -= total_cost
		game.daily_stats.record_purchase(total_cost, true)
		for unit in range(amount):
			game.seed_cost_queue[game.selected_crop].append(float(unit_cost))
		game.seed_stock[game.selected_crop] += amount
		publish_seed_counts()
		game.play_sfx("buy")
		_feedback("购入 %s ×%d · −¥%d" % [crop.seed_name, amount, total_cost])

func update_day_clock(delta: float) -> void:
	# 白天 08:00 → 18:00，什么时候去夜市由玩家决定。
	game.day_minute_fraction += delta * 5.0
	var minutes_to_add: int = int(game.day_minute_fraction)
	if minutes_to_add > 0:
		game.day_minute_fraction -= float(minutes_to_add)
		game.day_time_minutes = mini(18 * 60, game.day_time_minutes + minutes_to_add)
