extends Control
## 买卖通过 Main 校验。此处读取同一份货单，同时提供键盘与鼠标选择。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const ROW_TOP := 30
const ROW_HEIGHT := 23

@onready var buy: Button = $Purchase
var game: Node2D
var selected := 0

func bind_game(owner: Node2D) -> void:
	game = owner
	buy.pressed.connect(purchase)

func open_sheet() -> void:
	selected = 0
	show()
	_refresh()

func select_row(index: int) -> void:
	selected = posmod(index, game.game_state.GOODS.size())
	_refresh()

func purchase() -> void:
	game.buy_upgrade(game.game_state.GOODS[selected])
	_refresh()

func _process(_delta: float) -> void:
	if is_instance_valid(game):
		visible = game.upgrade_shop_visible()
		if visible:
			_refresh()

func _refresh() -> void:
	var row: Dictionary = game.game_state.offer(game.game_state.GOODS[selected])
	buy.disabled = int(row.price) <= 0 or game.cash < int(row.price)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position
		if Rect2(9, ROW_TOP, 404, ROW_HEIGHT * game.game_state.GOODS.size()).has_point(point):
			var next := floori((point.y - ROW_TOP) / ROW_HEIGHT)
			if next != selected:
				game.play_sfx("ui_switch")
			select_row(next)
			accept_event()

func _draw() -> void:
	if not is_instance_valid(game):
		return
	Retro.sheet(self, Rect2(Vector2.ZERO, size), 20)
	_text("灯下杂货", Vector2(16, 22), 13, Retro.GOLD_TEXT)
	_text("现金 ¥%d" % game.cash, Vector2(297, 21), 9, Retro.SEAL_TEXT, 108, HORIZONTAL_ALIGNMENT_RIGHT)

	for i in range(game.game_state.GOODS.size()):
		var row: Dictionary = game.game_state.offer(game.game_state.GOODS[i])
		var y := ROW_TOP + i * ROW_HEIGHT
		var price := int(row.price)
		var fill := Retro.RECESS if i == selected else Color("#EBDBC0")
		draw_rect(Rect2(10, y, 402, ROW_HEIGHT - 1), fill)
		if i == selected:
			draw_rect(Rect2(10, y, 2, ROW_HEIGHT - 1), Retro.SEAL)
		_draw_icon(i, Vector2(17, y + 1))
		_text("%d  %s" % [i + 1, row.name], Vector2(45, y + 10), 10, Retro.INK)
		_text(String(row.progress), Vector2(185, y + 10), 8, Retro.RED_INK)
		_text(String(row.detail), Vector2(45, y + 19), 8, Retro.MUTED)
		if price > 0:
			_text("¥%d" % price, Vector2(318, y + 10), 10, Retro.INK, 82, HORIZONTAL_ALIGNMENT_RIGHT)
		var status := ("已购满" if i == 1 else "已满级") if price == 0 else ("现金不足" if game.cash < price else "可购买")
		var color := Retro.RED_INK if price > game.cash else Retro.JADE_INK if price > 0 else Retro.MUTED
		_text(status, Vector2(318, y + 19), 8, color, 82, HORIZONTAL_ALIGNMENT_RIGHT)
	Retro.dashed(self, 13, 309, 124)
	_text("1–4 / ↑↓ 选商品  ·  F 进店  ·  Esc 返回", Vector2(15, 135), 8, Retro.MUTED)

func _draw_icon(index: int, point: Vector2) -> void:
	draw_style_box(Retro.box("recess"), Rect2(point, Vector2(20, 20)))
	match index:
		0:
			_box(point, Rect2(3, 3, 14, 14), "#b07751")
			_box(point, Rect2(4, 4, 12, 5), "#d1a473")
			_box(point, Rect2(4, 11, 12, 4), "#966946")
			_box(point, Rect2(9, 6, 2, 2), "#624839")
		1:
			_box(point, Rect2(6, 14, 8, 3), "#859e8d")
			_box(point, Rect2(9, 5, 2, 10), "#7bacc3")
			_box(point, Rect2(5, 5, 10, 3), "#a8c6c9")
			_box(point, Rect2(3, 9, 2, 3), "#6d9fbd")
			_box(point, Rect2(15, 10, 2, 3), "#6d9fbd")
		2:
			_box(point, Rect2(4, 7, 12, 10), "#a76a43")
			_box(point, Rect2(6, 4, 8, 4), "#e2b36a")
			_box(point, Rect2(7, 9, 6, 5), "#dec387")
		_:
			_box(point, Rect2(3, 7, 14, 10), "#81958c")
			_box(point, Rect2(4, 8, 12, 5), "#34404c")
			_box(point, Rect2(5, 9, 4, 3), "#e9a957")
			_box(point, Rect2(11, 9, 4, 3), "#e9a957")

func _box(point: Vector2, rect: Rect2, color: String) -> void:
	draw_rect(Rect2(point + rect.position, rect.size), Color(color))

func _text(value: String, point: Vector2, font_size: int, color: Color,
		width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(Retro.font_for(self), point, value, align, width, font_size, color)
