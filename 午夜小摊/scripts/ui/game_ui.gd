extends Node2D
## 界面层：紧凑 HUD、种子箱、采购页、订单页和每日结算。
## 放在 CanvasLayer 下，坐标是 480×270 的屏幕坐标，不随镜头滚动。
## 布局原则：UI 只占顶部与角落，底部留给世界（玩家常在屏幕下半部分活动）。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const C_PANEL := Retro.RECESS
const C_TEXT := Retro.INK
const C_MUTED := Retro.MUTED
const C_GOLD := Color("#81461D")
const C_GREEN := Retro.JADE_INK
const C_RED := Retro.RED_INK
const C_CYAN := Color("#315765")

const TITLE_SIZE := 13
const BODY_SIZE := 10
const SMALL_SIZE := 9
const HUD_DAY := Rect2(396, 5, 76, 25)
const HUD_NIGHT := Rect2(396, 5, 76, 35)
const WATER_METER := Rect2(463, 206, 9, 56)
const BUSINESS_FRAME := Rect2(16, 51, 448, 146)

var game: Node2D
var close_shop_button: Button
var close_shop_confirm: Button
var close_shop_cancel: Button

func _ready() -> void:
	game = _find_game()
	if game != null:
		close_shop_button = _make_close_button("收摊 [G]", Rect2(316, 5, 52, 15), game.request_shop_closing)
		close_shop_cancel = _make_close_button("继续营业", Rect2(141, 143, 92, 25), game.cancel_shop_closing)
		close_shop_confirm = _make_close_button("确认收摊", Rect2(247, 143, 92, 25), game.confirm_shop_closing)

func _find_game() -> Node2D:
	# UI 在 CanvasLayer 下，父节点不是 Main，所以向上找到带 item_data 的节点。
	var node: Node = get_parent()
	while node != null:
		if node.has_method("item_data"):
			return node as Node2D
		node = node.get_parent()
	return null

func _process(_delta: float) -> void:
	if game != null:
		var confirming: bool = game.close_confirmation_open
		close_shop_button.visible = game.can_close_shop() and not confirming
		close_shop_cancel.visible = confirming
		close_shop_confirm.visible = confirming
	queue_redraw()

func _make_close_button(caption: String, area: Rect2, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.position = area.position
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 9)
	button.pressed.connect(on_press)
	button.hide()
	add_child(button)
	button.set_deferred("size", area.size)
	return button

func _draw() -> void:
	if game == null:
		return
	_draw_body()
	if game.close_confirmation_open:
		_draw_close_confirmation()
	_draw_sleep_overlay()

func _draw_close_confirmation() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(Retro.OUTLINE, 0.72))
	Retro.sheet(self, Rect2(106, 82, 268, 115))
	_text("结束今晚营业？", Vector2(113, 105), TITLE_SIZE, Retro.GOLD_TEXT, 254, HORIZONTAL_ALIGNMENT_CENTER)
	var remaining: int = maxi(0, game.total_customers() - game.completed_customers() - game.orders.eating_count())
	var note := "还有 %d 位客人未接待，今晚的收入和库存会保留。" % remaining
	if game.cooking_item >= 0:
		note = "还有 %d 位客人未接待，正在做的菜会入库。" % remaining
	_text(note, Vector2(111, 133), SMALL_SIZE, C_TEXT, 258, HORIZONTAL_ALIGNMENT_CENTER)
	if game.orders.eating_count() > 0:
		_text("用餐中的客人会吃完并付账。", Vector2(111, 151), SMALL_SIZE, C_MUTED, 258, HORIZONTAL_ALIGNMENT_CENTER)
	_text("Esc 继续营业  ·  Enter 确认收摊", Vector2(111, 188), SMALL_SIZE, C_MUTED, 258, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_sleep_overlay() -> void:
	if game.sleep_fade <= 0.0:
		return
	var alpha: float = clampf(game.sleep_fade, 0.0, 1.0)
	draw_rect(Rect2(0, 0, 480, 270), Color(0.02, 0.02, 0.04, alpha))
	if game.sleep_phase == 2:
		_draw_day_summary()
	elif alpha > 0.55 and game.sleep_phase != game.NIGHT_CHECKOUT_FADE:
		_text("第 %d 天" % game.farm_day, Vector2(0, 128), 20, Color("#ffe08c", alpha), 480, HORIZONTAL_ALIGNMENT_CENTER)
		_text("睡到早上了", Vector2(0, 150), 11, Color("#ddb875", alpha), 480, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_day_summary() -> void:
	var summary: Dictionary = game.sleep_summary
	if summary.is_empty():
		return
	var panel := Rect2(84, 40, 312, 190)
	Retro.sheet(self, panel)
	_text("第 %d 天 · 今日小结" % int(summary.get("day", 1)), Vector2(100, 62), TITLE_SIZE, Retro.GOLD_TEXT)
	Retro.dashed(self, 94, 386, 73)

	var harvest: Array = summary.get("harvest", [])
	var y := 88.0
	var lines: Array = []
	var harvest_parts: Array[String] = []
	for i in range(mini(harvest.size(), GameData.FARM_CROPS.size())):
		if int(harvest[i]) > 0:
			harvest_parts.append("%s ×%d" % [String(GameData.FARM_CROPS[i].name), int(harvest[i])])
	lines.append(["今日收获", "没有收获" if harvest_parts.is_empty() else "  ".join(harvest_parts.slice(0, 3))])
	if harvest_parts.size() > 3:
		lines.append(["", "  ".join(harvest_parts.slice(3))])
	lines.append(["今日播种", "%d 格" % int(summary.get("planted", 0))])
	lines.append(["夜市成交", "%d 单" % int(summary.get("served", 0))])
	lines.append(["今日收入", "¥%d" % int(summary.get("revenue", 0))])
	lines.append(["食材成本", "¥%s" % game.format_money(float(summary.get("cost", 0)))])
	for line in lines:
		_text(String(line[0]), Vector2(96, y), SMALL_SIZE, C_MUTED)
		_text(String(line[1]), Vector2(180, y), SMALL_SIZE, C_TEXT)
		y += 14.0

	var profit := float(summary.get("profit", 0))
	_text("销售毛利", Vector2(96, y + 2), BODY_SIZE, C_MUTED)
	_text("¥%s" % game.format_money(profit), Vector2(180, y + 2), BODY_SIZE, C_GREEN if profit >= 0 else C_RED)
	Retro.dashed(self, 94, 386, int(y) + 10)
	_text("现金 ¥%d    口碑 %d" % [int(summary.get("cash", 0)), int(summary.get("reputation", 0))], Vector2(96, y + 27), SMALL_SIZE, C_GOLD)

	draw_style_box(Retro.box("plaque"), Rect2(84, 236, 312, 20))
	_text("Enter / 空格 翻到新的一天", Vector2(96, 250), SMALL_SIZE, Retro.GOLD_TEXT, 290)

func _draw_body() -> void:
	_draw_hud()
	if game.settlement_open:
		return
	if game.inventory_open:
		_draw_inventory_panel()
		return
	if not game.panel_open:
		return
	match game.panel_mode:
		"upgrade": _draw_upgrade_panel()
		"menu": _draw_menu_panel()
		"stock": _draw_stock_panel()

# ---------------------------------------------------------------------------
# 基础绘制
# ---------------------------------------------------------------------------

func _text(value: String, pos: Vector2, size: int = BODY_SIZE, color: Color = C_TEXT, width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(Retro.font_for(self), pos, value, align, width, size, color)

func _panel_frame(title: String) -> float:
	Retro.sheet(self, BUSINESS_FRAME, 20)
	_text(title, Vector2(32, 73), TITLE_SIZE, Retro.GOLD_TEXT)
	return 92.0

func _panel_footer(text: String) -> void:
	Retro.dashed(self, 26, 454, 180)
	_text(text, Vector2(28, 188), 8, C_MUTED, 424)

# ---------------------------------------------------------------------------
# HUD
# ---------------------------------------------------------------------------

func _draw_hud() -> void:
	var daytime: bool = game.home_mode and not game.service_started
	var bounds := HUD_DAY if daytime else HUD_NIGHT
	draw_style_box(Retro.box("hud"), bounds)
	_text("第%d天" % game.farm_day, Vector2(401, 15), 8, C_TEXT, 29)
	var weather: Dictionary = game.forecast_weather() if daytime else game.weather()
	_draw_weather_icon(Vector2(435, 12), String(weather.id))
	_text(game.game_time_text(), Vector2(441, 15), 8, C_TEXT, 25, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("¥ %d" % game.cash, Vector2(401, 25), 8, C_GOLD, 33)
	_text("口碑 %d" % game.reputation, Vector2(435, 25), 8, C_MUTED, 32, HORIZONTAL_ALIGNMENT_RIGHT)
	if not daytime:
		_text("成交 %d  ·  排队 %d" % [game.served, game.queue_count()], Vector2(401, 35), 8, C_MUTED, 66)
	if game.room == "market" and game.world_prompts_allowed() and game.orders.waiting_for_food() > 0:
		draw_style_box(Retro.box("plaque"), Rect2(398, 42, 73, 13))
		_text("店内待餐 %d" % game.orders.waiting_for_food(), Vector2(398, 51), 8, Retro.GOLD_TEXT, 73, HORIZONTAL_ALIGNMENT_CENTER)
	if game.room == "farm" and game.farm_hotbar.visible:
		_draw_water_meter()

func _draw_weather_icon(p: Vector2, id: String) -> void:
	if id == "clear":
		for ray in [Vector2(-4,0),Vector2(3,0),Vector2(0,-4),Vector2(0,3)]:
			draw_rect(Rect2(p+ray,Vector2.ONE), Retro.RED_INK)
		draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)), Retro.GOLD)
		draw_rect(Rect2(p-Vector2(1,1),Vector2(3,3)), Retro.GOLD_TEXT)
		return
	draw_rect(Rect2(p-Vector2(4,1),Vector2(8,3)), C_CYAN)
	draw_rect(Rect2(p-Vector2(2,3),Vector2(4,2)), Retro.CELADON)
	if id == "rain":
		for x in [-3,1]:
			draw_rect(Rect2(p+Vector2(x,3),Vector2(1,2)), Retro.CELADON)
	else:
		draw_rect(Rect2(p+Vector2(-3,3),Vector2(6,1)), Retro.CELADON)

func _draw_water_meter() -> void:
	_text("水", Vector2(WATER_METER.position.x-1, 203), 8, Retro.GOLD_TEXT, 11, HORIZONTAL_ALIGNMENT_CENTER)
	draw_style_box(Retro.box("plaque"), WATER_METER)
	var well := Rect2(465, 208, 5, 52)
	draw_rect(well, Retro.PROMPT)
	var ratio: float = float(game.farm_tools.water) / game.farm_tools.WATER_CAPACITY
	var height := roundf(well.size.y * ratio)
	if height >= 1:
		var fill := Rect2(well.position.x, well.end.y-height, well.size.x, height)
		draw_rect(fill, Retro.CELADON)
		draw_rect(Rect2(fill.position,Vector2(fill.size.x,1)), Color("#85B3BE"))

func _draw_inventory_panel() -> void:
	_panel_frame("整理库存")
	var occupancy := "已用 %d/%d · 空余 %d 格" % [game.total_stock(), game.max_total_stock(), game.stock_space_left()]
	if game.cooking_item >= 0:
		occupancy += " · 灶台预留 %d 格" % game.cooking_batch_size
	_text(occupancy, Vector2(28, 91), BODY_SIZE, C_TEXT)
	Retro.dashed(self, 28, 452, 96)

	var crops: int = GameData.FARM_CROPS.size()
	var raw: int = GameData.RAW_ITEMS.size()
	var crop_pages := ceili(float(crops) / game.SEED_PAGE_SIZE)
	var crop_page := floori(float(mini(game.inventory_selected, crops - 1)) / game.SEED_PAGE_SIZE)
	var first_crop := crop_page * int(game.SEED_PAGE_SIZE)
	var dishes_per_page: int = game.DISH_PAGE_SIZE * 2
	var dish_page := floori(maxf(0.0, game.inventory_selected - crops - raw) / dishes_per_page)
	var first_dish := dish_page * dishes_per_page
	var crop_header := "作物 %d/%d" % [crop_page + 1, crop_pages] if crop_pages > 1 else "作物"
	_text(crop_header, Vector2(28, 107), SMALL_SIZE, C_GOLD)
	_text("辅料", Vector2(137, 107), SMALL_SIZE, C_GOLD)
	var pages := ceili(float(GameData.ITEMS.size()) / dishes_per_page)
	var dishes_label := "成品 %d/%d" % [dish_page + 1, pages] if pages > 1 else "成品"
	_text(dishes_label, Vector2(246, 107), SMALL_SIZE, C_GOLD)
	for i in range(game.inventory_size()):
		var point: Vector2
		if i < crops:
			if i < first_crop or i >= first_crop + game.SEED_PAGE_SIZE:
				continue
			point = Vector2(28, 118 + (i - first_crop) * 10)
		elif i >= crops + raw:
			var dish := i - crops - raw - first_dish
			if dish < 0 or dish >= dishes_per_page:
				continue
			var column := floori(float(dish) / game.DISH_PAGE_SIZE)
			point = Vector2(246 + column * 109, 118 + posmod(dish, game.DISH_PAGE_SIZE) * 10)
		else:
			point = Vector2(137, 118 + (i - crops) * 10)
		var entry: Dictionary = game.inventory_entry(i)
		var count: int = entry.stock[entry.index]
		var selected: bool = i == game.inventory_selected
		if selected:
			draw_rect(Rect2(point.x - 3, point.y - 8, 100, 10), C_PANEL)
		_text("%s%s" % ["▶ " if selected else "", entry.name], point, SMALL_SIZE, C_TEXT if count > 0 else C_MUTED)
		_text("%d" % count, point + Vector2(69, 0), SMALL_SIZE, C_GOLD if selected else C_MUTED, 24, HORIZONTAL_ALIGNMENT_RIGHT)

	var chosen: Dictionary = game.inventory_entry(game.inventory_selected)
	var message: String = game.inventory_feedback
	if chosen.stock[chosen.index] > 0:
		var selection := "丢弃 %s ×%d？" if game.inventory_confirming else "丢弃数量 · %s ×%d"
		message = selection % [chosen.name, game.inventory_quantity]
		if not game.inventory_confirming and not game.inventory_feedback.is_empty():
			message = game.inventory_feedback + "   " + message
	elif message.is_empty():
		message = "%s 库存为 0。" % chosen.name
	_text(message, Vector2(28, 176), SMALL_SIZE, C_RED if game.inventory_confirming else C_GREEN, 424)
	_panel_footer("Enter 确认丢弃 · Esc 取消" if game.inventory_confirming else "↑ ↓ 选物品 · ← → 调数量 · Enter 丢弃 · Esc / I 返回")

func _draw_upgrade_panel() -> void:
	var y := _panel_frame("装修台")
	_text("当前：%s · 小屋 Lv%d" % [String(game.house_style_data().name), game.house_level], Vector2(28, y + 4), BODY_SIZE, C_GOLD)
	for i in range(GameData.HOUSE_STYLES.size()):
		var style: Dictionary = GameData.HOUSE_STYLES[i]
		var row_y := y + 17 + i * 17
		var selected: bool = i == game.house_style
		var affordable: bool = game.cash >= int(style.cost)
		var color := C_GREEN if affordable and not selected else C_MUTED
		if selected:
			color = C_GOLD
		var price := "已拥有" if selected else ("¥%d" % int(style.cost) if int(style.cost) > 0 else "免费")
		_text("%d  %s   %s" % [i + 1, String(style.name), price], Vector2(32, row_y + 12), BODY_SIZE, color)
		_text(String(style.desc), Vector2(150, row_y + 12), SMALL_SIZE, C_MUTED)
	var expand_y := y + 17 + 3 * 17 + 3
	if game.house_level >= GameData.HOME_ROOM_MAPS.size():
		_text("4  扩建   已是最大规模", Vector2(32, expand_y + 12), BODY_SIZE, C_MUTED)
	else:
		var cost := int(GameData.HOUSE_EXPAND_COSTS[game.house_level - 1])
		var ok: bool = game.cash >= cost
		_text("4  扩建到 Lv%d   ¥%d" % [game.house_level + 1, cost], Vector2(32, expand_y + 12), BODY_SIZE, C_GREEN if ok else C_MUTED)
	_panel_footer("1/2/3 换装修风格 · 4 扩建 · Esc 离开")

# ---------------------------------------------------------------------------
# 夜市 · 采购
# ---------------------------------------------------------------------------

func _draw_stock_panel() -> void:
	var y := _panel_frame("辅料采购")
	_text("现金 ¥%d     仓储 %d/%d     空余 %d 格" % [game.cash, game.total_stock(), game.max_total_stock(), game.stock_space_left()], Vector2(28, y), SMALL_SIZE, C_GOLD)
	y += 15
	for i in range(GameData.RAW_ITEMS.size()):
		var raw: Dictionary = GameData.RAW_ITEMS[i]
		var unlocked := GameConfig.is_unlocked(raw, game.reputation)
		var color := C_TEXT if game.selected_raw == i and unlocked else C_MUTED
		var marker := "▶" if game.selected_raw == i else "  "
		if game.selected_raw == i:
			_selection_row(y)
		_text("%s %d %s ¥%d   库存 %d" % [marker, i + 1, String(raw.name), int(raw.cost), game.raw_stock[i]], Vector2(28, y), BODY_SIZE, color)
		if not unlocked:
			_text("口碑 %d 解锁" % raw.unlock_reputation, Vector2(206, y), SMALL_SIZE, C_MUTED)
		y += 12
	var selected: Dictionary = GameData.RAW_ITEMS[clampi(game.selected_raw, 0, GameData.RAW_ITEMS.size() - 1)]
	var total_cost: int = int(selected.cost) * game.requested_stock_qty
	_text("采购 %s ×%d = ¥%d    （← → 调数量，单品上限 %d）" % [String(selected.name), game.requested_stock_qty, total_cost, game.max_item_stock()], Vector2(28, y), BODY_SIZE, C_GOLD)
	var footer := "1–5 选辅料 · Enter 采购 · I 库存 · Esc / B 关闭"
	if game.stock_return_mode == "prep":
		footer = "1–5 选辅料 · Enter 采购 · I 库存 · Esc / B 返回厨房"
	elif not game.service_started:
		footer = "1–5 选辅料 · Enter 采购 · I 库存 · F 开张 · R 回农场 · Esc 关闭"
	_panel_footer(footer)

func _selection_row(y: float) -> void:
	draw_rect(Rect2(26, y - 9, 428, 11), C_PANEL)
	draw_rect(Rect2(26, y - 9, 2, 11), Retro.SEAL)

# ---------------------------------------------------------------------------
# 夜市 · 订单
# ---------------------------------------------------------------------------

func _draw_menu_panel() -> void:
	var y := _panel_frame("今晚菜价")
	_text("Tab 翻页 %d/%d · 金额随火候和夜市风向变化" % [game.dish_page + 1, game.dish_page_count()], Vector2(28, y + 2), SMALL_SIZE, C_MUTED)
	_text("菜名                         标准         完美         焦糊         每份成本", Vector2(32, y + 17), SMALL_SIZE, C_GOLD)
	var start: int = game.dish_page_start()
	for i in range(start, game.dish_page_end()):
		var item: Dictionary = GameData.ITEMS[i]
		var row_y := y + 28.0 + float(i - start) * 9.7
		_text(String(item.name), Vector2(32, row_y), BODY_SIZE, C_TEXT)
		if not GameConfig.is_unlocked(item, game.reputation) and game.stock[i] == 0:
			_text("口碑 %d 解锁" % item.unlock_reputation, Vector2(144, row_y), SMALL_SIZE, C_MUTED)
			continue
		for grade in [0, 2, -1]:
			var column := 144 if grade == 0 else (204 if grade == 2 else 264)
			var price := roundi(game.serve.price_for(String(item.id), grade))
			_text("¥%d" % price, Vector2(column, row_y), SMALL_SIZE, C_GOLD if grade == 2 else C_TEXT)
		_text("¥%s" % game.format_money(game.next_serving_cost(i)), Vector2(324, row_y), SMALL_SIZE, C_MUTED)
	_panel_footer("Tab 翻页 · M / Esc 关闭")
