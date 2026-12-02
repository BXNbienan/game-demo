extends Node
## A depleted shortcut stays in place so the next dish is never equipped accidentally.
const PAGE_SIZE := 9

@onready var game: Node2D = get_parent()
var _slots: Array[String] = []
var _selected := 0
var _signature: Array = []

func bind_bar(bar: Control) -> void:
	bar.slot_requested.connect(select_slot)
	bar.slot_step_requested.connect(step_slot)

func _process(_delta: float) -> void:
	refresh()

func is_night_mode() -> bool:
	return game.room in ["market", "shop"]

func is_available() -> bool:
	return is_night_mode() and not game.is_player_input_blocked() and not game.game_finished and not game.pause_menu.visible

func refresh() -> void:
	var night := is_night_mode()
	game.farm_hotbar.visible = is_available() if night else game.farm_tools.enabled()
	if not night:
		if game.farm_hotbar.set_night_mode(false):
			game.farm_hotbar.set_selection(game.farm_tools.selected_slot)
		return
	game.farm_hotbar.set_night_mode(true)
	_discover_dishes()
	var page := floori(float(_selected) / PAGE_SIZE)
	var page_count := maxi(1, ceili(float(_slots.size()) / PAGE_SIZE))
	var start := page * PAGE_SIZE
	var rows: Array[Dictionary] = []
	for i in range(start, mini(start + PAGE_SIZE, _slots.size())):
		var id := _slots[i]
		var index := GameData.dish_index(id)
		rows.append({"id": id, "name": GameData.dish_name(index), "count": game.stock[index], "quality": game.next_serving_quality(index)})
	var signature := [page, page_count, rows]
	if signature != _signature:
		_signature = signature
		game.farm_hotbar.set_dishes(rows, page, page_count)
	game.farm_hotbar.set_selection(_selected % PAGE_SIZE)

func _discover_dishes() -> void:
	for index in range(game.stock.size()):
		var id := String(GameData.ITEMS[index].id)
		if game.stock[index] > 0 and id not in _slots:
			_slots.append(id)

func carried_recipe() -> String:
	if not is_night_mode():
		return ""
	_discover_dishes()
	if _selected >= _slots.size():
		return ""
	var id := _slots[_selected]
	return id if game.stock[GameData.dish_index(id)] > 0 else ""

func select_slot(slot: int) -> void:
	if not is_night_mode():
		game.farm_tools.select_slot(slot)
	elif is_available():
		var next := _selected - _selected % PAGE_SIZE + clampi(slot, 0, PAGE_SIZE - 1)
		if next != _selected:
			game.play_sfx("ui_switch")
		_selected = next

func step_slot(step: int) -> void:
	if not is_night_mode():
		game.farm_tools.step_selection(step)
	elif is_available():
		var next := posmod(_selected + step, maxi(PAGE_SIZE, ceili(float(_slots.size()) / PAGE_SIZE) * PAGE_SIZE))
		if next != _selected:
			game.play_sfx("ui_switch")
		_selected = next

func handle_key(keycode: int) -> bool:
	if not is_available():
		return false
	if keycode >= KEY_1 and keycode <= KEY_9:
		select_slot(keycode - KEY_1)
		return true
	if keycode == KEY_TAB and _slots.size() > PAGE_SIZE:
		var pages := ceili(float(_slots.size()) / PAGE_SIZE)
		_selected = posmod(floori(float(_selected) / PAGE_SIZE) + 1, pages) * PAGE_SIZE
		game.play_sfx("ui_switch")
		return true
	return false

func handle_mouse(event: InputEventMouseButton) -> bool:
	if not is_available() or not event.pressed:
		return false
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP: step_slot(-1)
		MOUSE_BUTTON_WHEEL_DOWN: step_slot(1)
		_: return false
	return true

func save_state() -> Dictionary:
	return {"dishes": _slots.duplicate(), "slot": _selected}

func restore_state(state: Dictionary) -> void:
	_slots.clear()
	for id: String in state.get("dishes", []):
		if GameData.dish_index(id) >= 0 and id not in _slots:
			_slots.append(id)
	_selected = clampi(int(state.get("slot", 0)), 0, maxi(1, ceili(float(_slots.size()) / PAGE_SIZE)) * PAGE_SIZE - 1)
	_signature.clear()
