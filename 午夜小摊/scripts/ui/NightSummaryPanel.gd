extends Control
## 收据绘制与逐行滚动。结算数据传入后固定，动画不参与记账。

signal advance_requested

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const RECEIPT := Rect2(108, 32, 264, 225)
const GREAT_PROFIT := 100.0
const GOOD_PROFIT := 40.0

@onready var next_day: Button = $NextDay
@onready var evaluation_seal: Control = $EvaluationSeal
var report: Dictionary = {}
var forecast: Dictionary = {}
var displayed: Dictionary = {}
var _roll: Tween

func _ready() -> void:
	next_day.pressed.connect(func() -> void: advance_requested.emit())

func show_statement(data: Dictionary, next_forecast: Dictionary, tomorrow_day: int) -> void:
	if _roll != null:
		_roll.kill()
	evaluation_seal.reset_stamp()
	evaluation_seal.hide()
	report = data.duplicate(true)
	forecast = next_forecast.duplicate()
	displayed.clear()
	next_day.text = "[Enter] 睡一觉，进入第 %d 天" % tomorrow_day
	next_day.disabled = false
	show()
	_roll = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var fields: Array[String] = ["revenue", "food_cost", "auxiliary_spend", "seed_spend"]
	if int(report.upgrade_spend) > 0:
		fields.append("upgrade_spend")
	fields.append_array(["cash_net", "reputation_now"])
	for field: String in fields:
		var initial := float(maxi(0, int(report.reputation_start))) if field == "reputation_now" else 0.0
		displayed[field] = initial
		_roll.tween_method(_set_digit.bind(field), initial, float(report[field]), 0.19)
	_roll.tween_callback(_stamp_evaluation)
	queue_redraw()

func _stamp_evaluation() -> void:
	var net := float(report.cash_net)
	evaluation_seal.seal_text = "大吉" if net >= GREAT_PROFIT else ("兴旺" if net >= GOOD_PROFIT else "平顺")
	evaluation_seal.play_stamp_anim()

func _set_digit(value: float, field: String) -> void:
	displayed[field] = value
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("tick", randf_range(0.95, 1.08), -9.0, 65)
	queue_redraw()

func close_statement() -> void:
	if _roll != null:
		_roll.kill()
	evaluation_seal.reset_stamp()
	evaluation_seal.hide()
	hide()

func _draw() -> void:
	if report.is_empty():
		return
	draw_rect(Rect2(0, 41, size.x, size.y - 41), Color(Retro.OUTLINE, 0.71))
	Retro.sheet(self, RECEIPT, 23)
	_text("打烊账簿", Vector2(124, 55), 14, Retro.GOLD_TEXT)
	_text("第 %d 晚  ·  %s" % [report.night, report.time], Vector2(223, 54), 9, Retro.SEAL_TEXT, 132, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_ledger()
	_draw_highlights()
	_draw_forecast()

func _draw_ledger() -> void:
	_row("今晚营收", "¥" + _money(displayed.revenue), 73)
	_dashed(77)
	_row("售出食材成本", "¥" + _money(displayed.food_cost), 87)
	var auxiliaries := roundi(displayed.auxiliary_spend)
	var seeds := roundi(displayed.seed_spend)
	var split := "¥%d（辅 ¥%d / 种 ¥%d）" % [auxiliaries + seeds, auxiliaries, seeds]
	var unclassified := int(report.purchase_spend) - int(report.auxiliary_spend) - int(report.seed_spend)
	if unclassified > 0:
		split = "¥%d（部分旧账未分项）" % report.purchase_spend
	_row("采购支出", split, 98)
	var net_color := Retro.JADE_INK if float(report.cash_net) >= 0.0 else Retro.RED_INK
	var line := 115
	if int(report.upgrade_spend) > 0:
		_row("设备升级", "¥" + _money(displayed.upgrade_spend), 109)
		line = 123
	_dashed(line - 10)
	draw_rect(Rect2(120, line - 8, 240, 10), Retro.RECESS)
	_row("现金净收益", _signed_money(displayed.cash_net), line, net_color)
	var start := int(report.reputation_start)
	var current := roundi(displayed.reputation_now)
	var reputation := str(current) if start < 0 else "%d → %d  (%s)" % [start, current, _signed(current - start)]
	_row("口碑", reputation, line + 12)
	_dashed(138)

func _draw_highlights() -> void:
	_text("今日亮点", Vector2(122, 149), 10, Retro.INK)
	var best_seller: Dictionary = report.best_seller
	var best_profit: Dictionary = report.best_profit
	var badge := "火候大师" if int(report.perfect) >= 3 else ("手感正好" if int(report.perfect) > 0 else "起灶练手")
	_text("%s · 完美 %d 次" % [badge, report.perfect], Vector2(245, 149), 9, Retro.RED_INK, 111, HORIZONTAL_ALIGNMENT_RIGHT)
	if best_seller.is_empty():
		_text("成交 %d 份" % report.served, Vector2(122, 162), 9, Retro.MUTED)
	else:
		_text("热销  %s ×%d" % [best_seller.name, best_seller.sold], Vector2(122, 162), 9, Retro.INK, 157)
		_text("成交 %d 份" % report.served, Vector2(276, 162), 9, Retro.MUTED, 80, HORIZONTAL_ALIGNMENT_RIGHT)
		_text("最赚  %s · 毛利 %s" % [best_profit.name, _signed_money(best_profit.revenue - best_profit.cost)],
			Vector2(122, 174), 9, Retro.MUTED, 234)
	_dashed(178)

func _draw_forecast() -> void:
	_text("明日夜市风向", Vector2(122, 190), 10, Retro.INK)
	_text(String(forecast.weather), Vector2(290, 190), 9, Retro.JADE_INK, 66, HORIZONTAL_ALIGNMENT_RIGHT)
	_text("%s · %s" % [forecast.title, forecast.change], Vector2(122, 204), 9, Retro.INK, 234)
	_text(String(forecast.dishes), Vector2(122, 215), 8, Retro.MUTED, 234)
	var crops := String(forecast.crops)
	_text("建议多种  " + (crops if not crops.is_empty() else "已解锁的日常作物"), Vector2(122, 226), 9, Retro.JADE_INK, 190)

func _row(label: String, amount: String, y: float, color: Color = Retro.INK) -> void:
	_text(label, Vector2(122, y), 9, Retro.MUTED)
	_text(amount, Vector2(205, y), 9, color, 151, HORIZONTAL_ALIGNMENT_RIGHT)

func _dashed(y: int) -> void:
	Retro.dashed(self, 122, 358, y)

func _money(value: float) -> String:
	var cent := roundi(value * 100.0)
	return "%.0f" % (cent / 100.0) if cent % 100 == 0 else "%.2f" % (cent / 100.0)

func _signed(value: int) -> String:
	return ("+" if value >= 0 else "−") + str(absi(value))

func _signed_money(value: float) -> String:
	return ("+" if value >= 0.0 else "−") + "¥" + _money(absf(value))

func _text(text: String, point: Vector2, font_size: int, color: Color,
		width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(Retro.font_for(self), point, text, align, width, font_size, color)
