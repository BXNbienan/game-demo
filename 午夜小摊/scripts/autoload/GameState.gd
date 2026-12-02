extends Node
## 永久升级与设备位置。Main 负责现金、购买与存档槽的生命周期。

signal sprinklers_changed

const Catalog := preload("res://scripts/data/GameConfig.gd")
const STORAGE_LIMITS := [Catalog.SHARED_STORAGE_LIMIT, 70, 120]
const STORAGE_PRICES := [180, 550]
const SPRINKLER_PRICE := 160
const MAX_SPRINKLERS := 4
const BAR_PRICE := 240
const STOVE_PRICE := 320
const STOVE_TIME_SCALE := 0.65
const GOODS := ["storage", "sprinkler", "bar", "stove"]
const DEFAULT_UPGRADES := {"storage_level": 0, "sprinklers_purchased": 0, "seasoning_expanded": false, "double_stove": false}

var upgrades := DEFAULT_UPGRADES.duplicate()
var sprinkler_tiles: Array[Vector2i] = []
var legacy_sprinkler := false

func reset() -> void:
	upgrades = DEFAULT_UPGRADES.duplicate()
	sprinkler_tiles.clear()
	legacy_sprinkler = false

func get_storage_limit() -> int:
	return STORAGE_LIMITS[int(upgrades.storage_level)]

func get_seasoning_buy_limit() -> int:
	return 25 if bool(upgrades.seasoning_expanded) else Catalog.RAW_ITEM_LIMIT

func has_double_stove() -> bool:
	return bool(upgrades.double_stove)

func sprinklers_available() -> int:
	return int(upgrades.sprinklers_purchased) - sprinkler_tiles.size()

func offer(id: String) -> Dictionary:
	match id:
		"storage":
			var level := int(upgrades.storage_level)
			if level >= STORAGE_PRICES.size():
				return {"name": "储物柜扩容", "progress": "Lv.%d" % level, "detail": "共享仓储 %d 格" % get_storage_limit(), "price": 0}
			return {"name": "储物柜扩容 Lv.%d" % (level + 1), "progress": "当前 Lv.%d" % level,
				"detail": "共享仓储 %d → %d 格" % [get_storage_limit(), STORAGE_LIMITS[level + 1]], "price": STORAGE_PRICES[level]}
		"sprinkler":
			var count := int(upgrades.sprinklers_purchased)
			return {"name": "自动洒水器", "progress": "已购 %d/%d" % [count, MAX_SPRINKLERS],
				"detail": "清晨浇灌周围 3×3 格 · 待放置 %d" % sprinklers_available(),
				"price": SPRINKLER_PRICE if count < MAX_SPRINKLERS else 0}
		"bar":
			var installed := bool(upgrades.seasoning_expanded)
			return {"name": "吧台进货扩容", "progress": "Lv.%d" % int(installed),
				"detail": "每种辅料上限 25 份" if installed else "每种辅料上限 %d → 25 份" % Catalog.RAW_ITEM_LIMIT,
				"price": 0 if installed else BAR_PRICE}
		"stove":
			return {"name": "双灶台升级", "progress": "Lv.%d" % int(has_double_stove()),
				"detail": "制作时间 −35% · 可批量出锅 2 份", "price": 0 if has_double_stove() else STOVE_PRICE}
	return {}

## 现金由调用方检查并扣除，此方法只提交一笔已获准的升级。
func grant_upgrade(id: String) -> bool:
	var row := offer(id)
	if row.is_empty() or int(row.price) <= 0:
		return false
	match id:
		"storage": upgrades.storage_level += 1
		"sprinkler": upgrades.sprinklers_purchased += 1
		"bar": upgrades.seasoning_expanded = true
		"stove": upgrades.double_stove = true
	return true

func place_sprinkler(cell: Vector2i) -> bool:
	if sprinklers_available() <= 0 or cell in sprinkler_tiles:
		return false
	sprinkler_tiles.append(cell)
	sprinklers_changed.emit()
	return true

func save_data() -> Dictionary:
	var cells: Array = []
	for cell in sprinkler_tiles:
		cells.append([cell.x, cell.y])
	return {"upgrades": upgrades.duplicate(), "sprinkler_tiles": cells, "legacy_sprinkler": legacy_sprinkler}

func restore_data(data: Dictionary, farm_tiles: Dictionary, legacy_slot: bool) -> void:
	reset()
	if data.is_empty():
		legacy_sprinkler = legacy_slot
		return
	legacy_sprinkler = bool(data.get("legacy_sprinkler", false))
	var saved: Dictionary = data.get("upgrades", {})
	upgrades.storage_level = clampi(int(saved.get("storage_level", 0)), 0, STORAGE_PRICES.size())
	upgrades.sprinklers_purchased = clampi(int(saved.get("sprinklers_purchased", 0)), 0, MAX_SPRINKLERS)
	upgrades.seasoning_expanded = bool(saved.get("seasoning_expanded", false))
	upgrades.double_stove = bool(saved.get("double_stove", false))
	for entry: Variant in data.get("sprinkler_tiles", []):
		if sprinkler_tiles.size() >= int(upgrades.sprinklers_purchased):
			break
		if entry is Array and entry.size() == 2:
			var cell := Vector2i(int(entry[0]), int(entry[1]))
			if farm_tiles.has(cell) and not cell in sprinkler_tiles:
				sprinkler_tiles.append(cell)
