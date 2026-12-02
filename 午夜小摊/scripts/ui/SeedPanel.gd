extends Control
## 种子箱和种子包共用分页列表。选择、采购和绑定由 Main 与 FarmSystem 处理。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const ROW_START := 43
const ROW_HEIGHT := 11

var game: Node2D
var _previous: Button
var _next: Button
var _buy: Button
var _slot_buttons: Array[Button] = []

func bind_game(owner: Node2D) -> void:
	game = owner
	_previous = _button("‹", Rect2(354, 8, 20, 17), game.step_seed_page.bind(-1))
	_next = _button("›", Rect2(406, 8, 20, 17), game.step_seed_page.bind(1))
	_buy = _button("购买 [Enter]", Rect2(346, 121, 88, 17), game.buy_selected_seed)
	for number in range(4, 10):
		_slot_buttons.append(_button(str(number), Rect2(240+(number-4)*33, 120, 27, 18),
			game.bind_selected_seed.bind(number-1)))

func _button(caption: String, bounds: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 8)
	button.pressed.connect(action)
	add_child(button)
	button.position = bounds.position
	button.size = bounds.size
	return button

func _process(_delta: float) -> void:
	if not is_instance_valid(game):
		return
	visible = game.seed_panel_visible()
	if not visible:
		return
	var bag: bool = game.panel_mode == "seed_bag"
	var has_pages: bool = game.seed_page_count() > 1
	_previous.visible = has_pages
	_next.visible = has_pages
	_buy.visible = not bag
	for button in _slot_buttons:
		button.visible = bag
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not is_instance_valid(game) or not game.seed_panel_visible():
		return
	if not event is InputEventMouseButton or not event.pressed:
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP:
		game.step_seed_page(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		accept_event()
	elif event.button_index == MOUSE_BUTTON_LEFT and Rect2(12, ROW_START, size.x-24, ROW_HEIGHT*game.SEED_PAGE_SIZE).has_point(event.position):
		game.select_seed_page_row(floori((event.position.y-ROW_START)/ROW_HEIGHT))
		accept_event()

func _draw() -> void:
	if not is_instance_valid(game):
		return
	var bag: bool = game.panel_mode == "seed_bag"
	Retro.sheet(self, Rect2(Vector2.ZERO, size), 20)
	_text("种子包" if bag else "小屋种子箱", Vector2(16, 22), 13, Retro.GOLD_TEXT)
	if game.seed_page_count() > 1:
		_text("%d/%d" % [game.seed_page()+1, game.seed_page_count()], Vector2(374, 20), 8, Retro.GOLD_TEXT, 32)
	_text("种子", Vector2(18, 38), 8, Retro.MUTED)
	_text("持有", Vector2(166, 38), 8, Retro.MUTED)
	_text("快捷位" if bag else "单价", Vector2(235, 38), 8, Retro.MUTED)
	for row in range(game.SEED_PAGE_SIZE):
		var index: int = game.seed_page()*game.SEED_PAGE_SIZE+row
		if index >= GameData.FARM_CROPS.size():
			break
		var crop: Dictionary = GameData.FARM_CROPS[index]
		var y := ROW_START + row * ROW_HEIGHT
		var unlocked := GameConfig.is_unlocked(crop, game.reputation)
		if index == game.seed_selection():
			draw_rect(Rect2(12, y, size.x-24, ROW_HEIGHT), Retro.RECESS)
			draw_rect(Rect2(12, y, 2, ROW_HEIGHT), Retro.SEAL)
		draw_rect(Rect2(20, y+3, 6, 5), crop.color.darkened(0.28))
		draw_rect(Rect2(21, y+3, 4, 3), crop.color)
		var number := "" if bag else "%d  " % (row+1)
		_text(number+String(crop.seed_name), Vector2(31, y+8), 9, Retro.INK if unlocked else Retro.MUTED)
		_text("×%d" % game.seed_stock[index], Vector2(167, y+8), 8, Retro.INK)
		var shortcut: int = game.farm.shortcut_number(String(crop.id))
		var detail := ("%d 号格" % shortcut if shortcut > 0 else "未装备") if bag else "¥%d" % crop.seed_cost
		_text(detail, Vector2(235, y+8), 8, Retro.RED_INK if bag and shortcut > 0 else Retro.MUTED)
		if not unlocked:
			_text("口碑 %d 解锁" % crop.unlock_reputation, Vector2(324, y+8), 8, Retro.MUTED)
	Retro.dashed(self, 13, int(size.x)-13, 114)
	var pages := " · Tab 翻页" if game.seed_page_count() > 1 else ""
	if bag:
		_text("↑↓ 选种%s · Q / Esc 关闭" % pages, Vector2(16, 132), 8, Retro.MUTED)
		_text("装到", Vector2(210, 132), 9, Retro.RED_INK)
	else:
		var crop: Dictionary = GameData.FARM_CROPS[game.seed_selection()]
		var quantity: int = game.requested_seed_qty
		_text("数量 %d（← →）  合计 ¥%d  ·  现金 ¥%d" % [quantity, quantity*int(crop.seed_cost),game.cash],
			Vector2(16, 127), 9, Retro.INK)
		_text("1–6 / ↑↓ 选种%s · B / Esc 关闭" % pages, Vector2(16, 137), 8, Retro.MUTED)

func _text(value: String, p: Vector2, font_size: int, color: Color, center_width: float = -1) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if center_width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(Retro.font_for(self), p, value, align, center_width, font_size, color)
