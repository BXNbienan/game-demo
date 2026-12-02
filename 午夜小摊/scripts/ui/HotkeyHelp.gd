extends Control
## 折叠时只显示角标。打开时拦截指针，键盘由 Main 统一处理。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const BADGE := Rect2(375, 5, 15, 12)
const CARD := Rect2(72, 51, 336, 146)

var expanded := false

func set_expanded(value: bool) -> void:
	expanded = value
	mouse_filter = MOUSE_FILTER_STOP if expanded else MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	if expanded:
		draw_rect(Rect2(0, 49, size.x, size.y - 49), Color(Retro.OUTLINE, 0.49))
	draw_style_box(Retro.box("plaque"), BADGE)
	_text("H", Vector2(380, 14), 8, Retro.GOLD_TEXT)
	if not expanded:
		return
	Retro.sheet(self, CARD)
	_text("游戏键位", Vector2(87, 73), 11, Retro.GOLD_TEXT)
	_text("H / Esc  关闭", Vector2(323, 73), 8, Retro.GOLD_TEXT)
	_text("农场", Vector2(86, 94), 10, Retro.RED_INK)
	_text("夜市", Vector2(250, 94), 10, Retro.RED_INK)
	draw_rect(Rect2(239, 85, 1, 76), Retro.RULE)
	var farm := [
		"1–9 / 滚轮    选工具",
		"E / 左键 使用工具 · E 补水",
		"B 买种子 · Q 种子包",
		"F 前往夜市 · T 睡觉",
		"P 选洒水器 · E 放置",
	]
	var market := [
		"E 进出 / 上菜 · B 采购",
		"1–9 / 滚轮 选菜 · Tab 翻页",
		"C 厨房 · Enter 开灶 · Space 火候",
		"M 看菜单 · F 开张 · G 收摊",
		"E 端菜喂猫 · R 开张前回农场",
	]
	for index in range(farm.size()):
		_text(farm[index], Vector2(86, 110 + index * 12), 9, Retro.INK)
	for index in range(market.size()):
		_text(market[index], Vector2(250, 110 + index * 12), 9, Retro.INK)
	Retro.dashed(self, 84, 396, 163)
	_text("WASD / 方向键 移动  ·  I 库存  ·  Esc 暂停", Vector2(86, 175), 9, Retro.INK)
	_text("F5 快速存档  ·  F9 读取存档", Vector2(86, 187), 9, Retro.MUTED)

func _text(value: String, point: Vector2, size: int, color: Color) -> void:
	draw_string(Retro.font_for(self), point, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
