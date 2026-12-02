extends Node
## 存档管理（全局单例 SaveManager）
##
## 三个存档槽位：user://save_slot_1.json ~ save_slot_3.json
## Windows 实际路径：%APPDATA%\Godot\app_userdata\午夜小摊\save_slot_N.json
##
## 职责边界：
##   - Main 负责把自己的状态序列化成 Dictionary（to_save_dict / apply_save_dict）
##   - 这个单例只负责槽位文件、版本号、错误处理和「切场景前告诉谁读哪一档」

const SLOT_COUNT := 3
const SAVE_VERSION := 6
const SLOT_PATH := "user://save_slot_%d.json"

signal game_saved(slot: int, ok: bool)
signal game_loaded(slot: int, ok: bool)

## 当前正在使用的槽位（F5 快速存档写这里）
var current_slot: int = 1
## 切场景前设为 >= 0，Main 在 _ready 末尾会读这一档
var pending_load_slot: int = -1

func slot_path(slot: int) -> String:
	return SLOT_PATH % slot

func slot_exists(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))

func first_empty_slot() -> int:
	for i in range(1, SLOT_COUNT + 1):
		if not slot_exists(i):
			return i
	return 1

## 给标题界面用的摘要信息，不需要真的加载游戏
func slot_info(slot: int) -> Dictionary:
	var empty := {"exists": false, "farm_day": 0, "night": 0, "cash": 0, "saved_at": "", "home_mode": true}
	if not slot_exists(slot):
		return empty
	var text := FileAccess.get_file_as_string(slot_path(slot))
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return empty
	var data: Dictionary = parsed
	var state: Variant = data.get("state", {})
	if typeof(state) != TYPE_DICTIONARY:
		return empty
	var s: Dictionary = state
	return {
		"exists": true,
		"farm_day": int(s.get("farm_day", 1)),
		"night": int(s.get("night", 1)),
		"cash": int(s.get("cash", 0)),
		"saved_at": String(data.get("saved_at", "")),
		"home_mode": bool(s.get("home_mode", true)),
	}

func latest_slot() -> int:
	var best := -1
	var best_time := ""
	for i in range(1, SLOT_COUNT + 1):
		var info := slot_info(i)
		if not bool(info.exists):
			continue
		var stamp := String(info.saved_at)
		if stamp > best_time:
			best_time = stamp
			best = i
	return best

func _current_game() -> Node:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("to_save_dict"):
		return scene
	# 兜底：场景还没被设为 current_scene 时（例如测试脚本手动加载），
	# 直接在根节点下找一个支持存档的节点。
	for child: Node in get_tree().root.get_children():
		if child.has_method("to_save_dict"):
			return child
	return null

func save_to_slot(slot: int) -> bool:
	slot = clampi(slot, 1, SLOT_COUNT)
	var game := _current_game()
	if game == null:
		push_warning("SaveManager: 当前场景不支持存档（缺少 to_save_dict）")
		game_saved.emit(slot, false)
		return false

	var payload := {
		"version": SAVE_VERSION,
		"slot": slot,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"state": game.to_save_dict(),
	}
	var path := slot_path(slot)
	var temporary_path := path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: 无法写入 %s（%d）" % [temporary_path, FileAccess.get_open_error()])
		game_saved.emit(slot, false)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(
			ProjectSettings.globalize_path(temporary_path), ProjectSettings.globalize_path(path))
	if error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		push_error("SaveManager: 保存槽位 %d 失败（%d）" % [slot, error])
		game_saved.emit(slot, false)
		return false
	current_slot = slot
	game_saved.emit(slot, true)
	return true

func load_from_slot(slot: int) -> bool:
	slot = clampi(slot, 1, SLOT_COUNT)
	if not slot_exists(slot):
		game_loaded.emit(slot, false)
		return false
	var game := _current_game()
	if game == null:
		push_warning("SaveManager: 当前场景不支持读档（缺少 apply_save_dict）")
		game_loaded.emit(slot, false)
		return false

	var text := FileAccess.get_file_as_string(slot_path(slot))
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveManager: 存档解析失败（槽位 %d）" % slot)
		game_loaded.emit(slot, false)
		return false

	var data: Dictionary = parsed
	if int(data.get("version", 0)) > SAVE_VERSION:
		push_warning("SaveManager: 存档版本比当前游戏更新，可能读不完整")
	var state: Variant = data.get("state", {})
	if typeof(state) != TYPE_DICTIONARY:
		game_loaded.emit(slot, false)
		return false

	game.apply_save_dict(state)
	current_slot = slot
	game_loaded.emit(slot, true)
	return true

func delete_slot(slot: int) -> void:
	if slot_exists(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(slot)))
