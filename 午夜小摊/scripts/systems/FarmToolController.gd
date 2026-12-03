extends Node2D
## 管理农具选择、朝向目标、水量和预览。规则和库存由场景里的农场系统提供。

signal selection_changed(slot: int)
signal water_changed(current: int, capacity: int)
signal enabled_changed(enabled: bool)
signal tool_requested(slot: int, cell: Vector2i)
signal sprinkler_requested(cell: Vector2i)
signal sprinkler_mode_changed(active: bool)

const SLOT_COUNT := 9
const HOE_SLOT := 0
const WATER_SLOT := 1
const HARVEST_SLOT := 2
const FIRST_SEED_SLOT := 3
const WATER_CAPACITY := 10
const INVALID_CELL := Vector2i(-1, -1)
const FACING := {
	"up": Vector2.UP, "down": Vector2.DOWN,
	"left": Vector2.LEFT, "right": Vector2.RIGHT,
}

@export var reach: float = 16.0

var selected_slot := 0
var water := WATER_CAPACITY
var placing_sprinkler := false

var _player: Node2D
var _is_enabled: Callable
var _world_to_cell: Callable
var _cell_rect: Callable
var _tool_issue: Callable
var _near_water: Callable
var _sprinkler_issue: Callable
var _sprinkler_count: Callable
var _shown := false
var _notice := ""
var _notice_pos := Vector2.ZERO
var _notice_time := 0.0
var _notice_color := Color.WHITE

## 接入原项目时，把土地网格的坐标换算、只读判定和水源检测传进来。
## tool_issue 接收槽号和格坐标，返回空字符串表示可用；否则返回提示文字。
func configure(player: Node2D, is_enabled: Callable, world_to_cell: Callable,
		cell_rect: Callable, tool_issue: Callable, near_water: Callable) -> void:
	_player = player
	_is_enabled = is_enabled
	_world_to_cell = world_to_cell
	_cell_rect = cell_rect
	_tool_issue = tool_issue
	_near_water = near_water
	refresh_enabled()

func configure_sprinklers(issue: Callable, remaining: Callable) -> void:
	_sprinkler_issue = issue
	_sprinkler_count = remaining

func cancel_sprinkler_placement() -> void:
	if placing_sprinkler:
		placing_sprinkler = false
		sprinkler_mode_changed.emit(false)

func enabled() -> bool:
	return _is_enabled.is_valid() and bool(_is_enabled.call())

func refresh_enabled() -> void:
	var show_tools := enabled()
	if show_tools == _shown:
		return
	_shown = show_tools
	if not _shown:
		_notice_time = 0.0
	enabled_changed.emit(_shown)
	queue_redraw()

func _process(delta: float) -> void:
	refresh_enabled()
	if _shown:
		_notice_time = maxf(0.0, _notice_time - delta)
		queue_redraw()

func target_cell() -> Vector2i:
	var facing: Vector2 = FACING.get(String(_player.get("facing_name")), Vector2.DOWN)
	return _world_to_cell.call(_player.global_position + facing * reach)

func select_slot(slot: int) -> void:
	if not enabled():
		return
	cancel_sprinkler_placement()
	var next := posmod(slot, SLOT_COUNT)
	var changed := next != selected_slot
	selected_slot = next
	_notice_time = 0.0
	if changed:
		_play_sfx("ui_switch")
	selection_changed.emit(selected_slot)

func step_selection(step: int) -> void:
	select_slot(selected_slot + step)

func handle_key(code: int) -> bool:
	if not enabled():
		return false
	if code >= KEY_1 and code <= KEY_9:
		select_slot(code - KEY_1)
	elif code >= KEY_KP_1 and code <= KEY_KP_9:
		select_slot(code - KEY_KP_1)
	elif code == KEY_P:
		if placing_sprinkler:
			cancel_sprinkler_placement()
		elif _sprinkler_count.is_valid() and int(_sprinkler_count.call()) > 0:
			placing_sprinkler = true
			sprinkler_mode_changed.emit(true)
		else:
			_show_notice("没有可放置的洒水器", _player.global_position, true)
	elif code == KEY_E:
		use_selected()
	else:
		return false
	return true

func handle_mouse(event: InputEventMouseButton) -> bool:
	if not event.pressed or not enabled():
		return false
	match event.button_index:
		MOUSE_BUTTON_LEFT: use_selected()
		MOUSE_BUTTON_WHEEL_UP: step_selection(-1)
		MOUSE_BUTTON_WHEEL_DOWN: step_selection(1)
		_: return false
	return true

func can_refill() -> bool:
	return not placing_sprinkler and selected_slot == WATER_SLOT and bool(_near_water.call(_player.global_position))

func issue_for(cell: Vector2i) -> String:
	if placing_sprinkler:
		return String(_sprinkler_issue.call(cell))
	if selected_slot == WATER_SLOT and water == 0:
		return "水壶空了"
	if cell == INVALID_CELL:
		return "请面向农田"
	return String(_tool_issue.call(selected_slot, cell))

func refill() -> void:
	water = WATER_CAPACITY
	water_changed.emit(water, WATER_CAPACITY)
	_play_sfx("refill")
	var host := get_parent()
	if host != null and host.get("juice") != null:
		host.juice.spawn_refill(_player.global_position)

func use_selected() -> void:
	if not enabled():
		return
	if can_refill():
		refill()
		_show_notice("水壶已补满", _player.global_position, false)
		return
	var cell := target_cell()
	var reason := issue_for(cell)
	if not reason.is_empty():
		var point := _player.global_position
		if cell != INVALID_CELL:
			var rect: Rect2 = _cell_rect.call(cell)
			point = Vector2(rect.get_center().x, rect.position.y)
		_show_notice(reason, point, true)
		return
	_notice_time = 0.0
	if placing_sprinkler:
		sprinkler_requested.emit(cell)
		if int(_sprinkler_count.call()) <= 0:
			cancel_sprinkler_placement()
		return
	# 监听者修改地块/背包。成功后发回 tool_applied，只有成功浇水才扣水。
	tool_requested.emit(selected_slot, cell)

func on_tool_applied(slot: int) -> void:
	if slot == WATER_SLOT:
		water = maxi(0, water - 1)
		water_changed.emit(water, WATER_CAPACITY)

func to_save_dict() -> Dictionary:
	return {"slot": selected_slot, "water": water}

func restore_save(data: Dictionary) -> void:
	cancel_sprinkler_placement()
	selected_slot = clampi(int(data.get("slot", 0)), 0, SLOT_COUNT - 1)
	water = clampi(int(data.get("water", WATER_CAPACITY)), 0, WATER_CAPACITY)
	_notice_time = 0.0
	selection_changed.emit(selected_slot)
	water_changed.emit(water, WATER_CAPACITY)

func _show_notice(message: String, world_point: Vector2, is_error: bool) -> void:
	_notice = message
	_notice_pos = to_local(world_point)
	_notice_color = Color("#ffd0ba") if is_error else Color("#b9edff")
	_notice_time = 1.1
	if is_error:
		_play_sfx("error")

func _play_sfx(sound: String) -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play(sound)

func _draw() -> void:
	if not _shown:
		return
	var cell := target_cell()
	if cell != INVALID_CELL:
		var rect: Rect2 = _cell_rect.call(cell)
		rect.position = to_local(rect.position)
		rect = rect.grow(-2.0)
		var accent := Color("#a9eb89") if issue_for(cell).is_empty() else Color("#f78675")
		draw_rect(rect.grow(1.0), Color("#2a201c"), false, 2.0)
		draw_rect(rect, accent, false, 1.0)
		for corner in [rect.position, Vector2(rect.end.x - 3, rect.position.y),
				Vector2(rect.position.x, rect.end.y - 3), rect.end - Vector2(3, 3)]:
			draw_rect(Rect2(corner, Vector2(3, 3)), accent)
	if _notice_time > 0.0:
		var font := ThemeDB.fallback_font
		var width := ceilf(font.get_string_size(_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 12.0
		var alpha := clampf(_notice_time * 3.0, 0.0, 1.0)
		var point := (_notice_pos - Vector2(width * 0.5, 17.0 + (1.1 - _notice_time) * 12.0)).round()
		draw_rect(Rect2(point, Vector2(width, 15.0)), Color("#241d23", alpha * 0.92))
		draw_string(font, point + Vector2(6, 11), _notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 10,
			Color(_notice_color, alpha))
