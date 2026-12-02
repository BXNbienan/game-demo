extends Control
## 标题界面：开始游戏 / 继续游戏 / 读取存档 / 退出。
## 界面用 Control 节点搭（按钮要能点、能用键盘 Tab 走），
## 背景用 _draw() 画一条夜街剪影，跟游戏里的美术保持同一套配色。

const SCREEN := Vector2(480, 270)
const SLOT_COUNT := 3

const C_BG := Color("#0d131f")
const C_PANEL := Color("#172230")
const C_PANEL_HOVER := Color("#223247")
const C_BORDER := Color("#ddb875")
const C_TEXT := Color("#fff4dc")
const C_MUTED := Color("#9fb0bd")
const C_GOLD := Color("#ffe08c")

var menu_box: VBoxContainer
var slot_box: VBoxContainer
var slot_frame: PanelContainer
var continue_button: Button
var start_button: Button
var mute_button: Button
var note_label: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_refresh()
	_sync_mute_button()
	var audio := _audio()
	if audio != null:
		audio.set_ambience("menu")
	start_button.grab_focus()
	queue_redraw()

func _draw() -> void:
	var w := SCREEN.x
	var h := SCREEN.y
	draw_rect(Rect2(0, 0, w, h), C_BG)
	draw_rect(Rect2(0, 0, w, 92), Color("#111a29"))
	# 月亮
	_draw_disc(Vector2(w - 74, 34), 22, Color("#f6e7bc", 0.06))
	_draw_disc(Vector2(w - 74, 34), 15, Color("#f6e7bc", 0.12))
	_draw_disc(Vector2(w - 74, 34), 10, Color("#f6e7bc"))
	_draw_disc(Vector2(w - 71, 32), 6, Color("#fff6d8"))
	# 菜单底板
	draw_rect(Rect2(124, 94, 232, 140), Color("#080d15", 0.72))
	draw_rect(Rect2(124, 94, 232, 140), Color("#2a3648"), false, 1.0)
	# 远处楼影
	var skyline := [40, 78, 56, 96, 64, 110, 72, 88, 50, 104, 68, 92]
	for i in range(skyline.size()):
		var bx := 6 + i * 39
		var bh: int = skyline[i]
		draw_rect(Rect2(bx, 118 - bh, 34, bh), Color("#151d2c"))
		for wy in range(0, bh - 18, 12):
			var lit := (wy / 12 + i) % 3
			var col := Color("#3a465c") if lit != 0 else Color("#6a5a3c")
			draw_rect(Rect2(bx + 6, 118 - bh + 6 + wy, 6, 5), col)
			draw_rect(Rect2(bx + 20, 118 - bh + 6 + wy, 6, 5), col)
	# 标题区压暗，让字从楼影里跳出来
	draw_rect(Rect2(0, 0, w, 96), Color("#0d131f", 0.55))
	# 街面
	draw_rect(Rect2(0, 118, w, h - 118), Color("#0a1019"))
	draw_rect(Rect2(0, 118, w, 2), Color("#1d2736"))
	# 地面倒影的暖光
	for i in range(6):
		draw_rect(Rect2(24.0 + float(i) * 78.0, 238.0 + float(i % 3) * 7.0, 36, 2), Color(C_GOLD, 0.05))

func _build() -> void:
	var title := Label.new()
	title.text = "午夜小摊"
	title.position = Vector2(0, 18)
	title.size = Vector2(SCREEN.x, 50)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", C_GOLD)
	add_child(title)

	var subtitle := Label.new()
	subtitle.text = "白天种菜 · 夜晚摆摊"
	subtitle.position = Vector2(0, 64)
	subtitle.size = Vector2(SCREEN.x, 18)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", C_MUTED)
	add_child(subtitle)

	menu_box = VBoxContainer.new()
	menu_box.position = Vector2(SCREEN.x * 0.5 - 96, 104)
	menu_box.add_theme_constant_override("separation", 7)
	add_child(menu_box)

	start_button = _make_button("开始游戏")
	start_button.pressed.connect(_on_start_pressed)
	menu_box.add_child(start_button)

	continue_button = _make_button("继续游戏")
	continue_button.pressed.connect(_on_continue_pressed)
	menu_box.add_child(continue_button)

	var load_button := _make_button("读取存档")
	load_button.pressed.connect(_open_slots)
	menu_box.add_child(load_button)

	var quit_button := _make_button("退出游戏")
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	menu_box.add_child(quit_button)

	# 槽位列表（默认隐藏）
	slot_frame = PanelContainer.new()
	slot_frame.position = Vector2(18, 96)
	slot_frame.size = Vector2(SCREEN.x - 36, 142)
	slot_frame.add_theme_stylebox_override("panel", _box(C_BG, C_BORDER))
	slot_frame.visible = false
	add_child(slot_frame)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	slot_frame.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	margin.add_child(column)

	var header := Label.new()
	header.text = "选择存档槽位"
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", C_GOLD)
	column.add_child(header)

	slot_box = VBoxContainer.new()
	slot_box.add_theme_constant_override("separation", 3)
	column.add_child(slot_box)

	var back := _make_button("返回")
	back.custom_minimum_size = Vector2(80, 18)
	back.add_theme_font_size_override("font_size", 11)
	back.pressed.connect(_close_slots)
	column.add_child(back)

	note_label = Label.new()
	note_label.position = Vector2(0, SCREEN.y - 18)
	note_label.size = Vector2(SCREEN.x, 16)
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_label.add_theme_font_size_override("font_size", 11)
	note_label.add_theme_color_override("font_color", C_MUTED)
	add_child(note_label)

	mute_button = _make_button("声音：开")
	mute_button.position = Vector2(10, 10)
	mute_button.custom_minimum_size = Vector2(68, 18)
	mute_button.size = Vector2(68, 18)
	mute_button.focus_mode = Control.FOCUS_NONE
	mute_button.add_theme_font_size_override("font_size", 10)
	mute_button.pressed.connect(_on_mute_pressed)
	add_child(mute_button)

func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(192, 24)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", C_TEXT)
	button.add_theme_color_override("font_hover_color", C_GOLD)
	button.add_theme_color_override("font_focus_color", C_GOLD)
	button.add_theme_color_override("font_disabled_color", Color("#5b6a78"))
	button.add_theme_stylebox_override("normal", _box(C_PANEL, Color("#3c4b5c")))
	button.add_theme_stylebox_override("hover", _box(C_PANEL_HOVER, C_BORDER))
	button.add_theme_stylebox_override("pressed", _box(Color("#2d3f52"), C_GOLD))
	button.add_theme_stylebox_override("focus", _box(C_PANEL_HOVER, C_BORDER))
	button.add_theme_stylebox_override("disabled", _box(Color("#121a26"), Color("#2c3947")))
	return button

func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	return box

func _save_manager() -> Node:
	return get_node_or_null("/root/SaveManager")

func _audio() -> Node:
	return get_node_or_null("/root/AudioManager")

func _play_sfx(sound: String) -> void:
	var audio := _audio()
	if audio != null:
		audio.play(sound)

func _sync_mute_button() -> void:
	if mute_button == null:
		return
	var audio := _audio()
	var is_muted: bool = audio != null and bool(audio.muted)
	mute_button.text = "声音：关" if is_muted else "声音：开"

func _on_mute_pressed() -> void:
	var audio := _audio()
	if audio != null:
		audio.toggle_mute()
	_sync_mute_button()

func _refresh() -> void:
	var manager := _save_manager()
	var latest := -1
	if manager != null:
		latest = manager.latest_slot()
	continue_button.disabled = latest < 0
	if latest >= 0:
		note_label.text = "继续游戏会读取最近一次的存档"
	else:
		note_label.text = "还没有存档，先开一局吧"
	_rebuild_slots()

func _rebuild_slots() -> void:
	for child in slot_box.get_children():
		slot_box.remove_child(child)
		child.queue_free()
	var manager := _save_manager()
	if manager == null:
		return
	for i in range(1, SLOT_COUNT + 1):
		slot_box.add_child(_make_slot_row(i, manager.slot_info(i)))

func _make_slot_row(slot: int, info: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(250, 18)
	label.add_theme_font_size_override("font_size", 11)
	if bool(info.exists):
		var where := "白天" if bool(info.home_mode) else "夜市"
		label.text = "槽位 %d   第 %d 天 · 第 %d 晚   ¥%d   %s   %s" % [
			slot, int(info.farm_day), int(info.night), int(info.cash), where, _short_time(String(info.saved_at))]
		label.add_theme_color_override("font_color", C_TEXT)
	else:
		label.text = "槽位 %d  空" % slot
		label.add_theme_color_override("font_color", Color("#6b7b88"))
	row.add_child(label)

	var load_button := _make_button("读取")
	load_button.custom_minimum_size = Vector2(48, 18)
	load_button.add_theme_font_size_override("font_size", 11)
	load_button.disabled = not bool(info.exists)
	load_button.pressed.connect(_start_from_slot.bind(slot))
	row.add_child(load_button)

	var del_button := _make_button("删除")
	del_button.custom_minimum_size = Vector2(48, 18)
	del_button.add_theme_font_size_override("font_size", 11)
	del_button.disabled = not bool(info.exists)
	del_button.pressed.connect(_delete_slot.bind(slot))
	row.add_child(del_button)
	return row

func _short_time(stamp: String) -> String:
	if stamp.length() < 16:
		return stamp
	return stamp.substr(5, 5) + " " + stamp.substr(11, 5)

func _open_slots() -> void:
	_play_sfx("ui_open")
	menu_box.visible = false
	slot_frame.visible = true
	note_label.visible = false
	_rebuild_slots()

func _close_slots() -> void:
	_play_sfx("ui_close")
	slot_frame.visible = false
	menu_box.visible = true
	note_label.visible = true
	start_button.grab_focus()

func _on_start_pressed() -> void:
	var manager := _save_manager()
	if manager == null:
		return
	_play_sfx("ui_click")
	manager.current_slot = manager.first_empty_slot()
	manager.pending_load_slot = -1
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_continue_pressed() -> void:
	var manager := _save_manager()
	if manager == null:
		return
	var slot: int = manager.latest_slot()
	if slot < 0:
		return
	_start_from_slot(slot)

func _start_from_slot(slot: int) -> void:
	var manager := _save_manager()
	if manager == null:
		return
	_play_sfx("ui_click")
	manager.current_slot = slot
	manager.pending_load_slot = slot
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _delete_slot(slot: int) -> void:
	var manager := _save_manager()
	if manager == null:
		return
	_play_sfx("ui_close")
	manager.delete_slot(slot)
	note_label.text = "已删除槽位 %d" % slot
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE and slot_frame.visible:
		_close_slots()
		get_viewport().set_input_as_handled()

func _draw_disc(center: Vector2, radius: float, color: Color) -> void:
	# 用若干条横条拼一个像素圆：每条的宽度按圆的方程算
	var steps := 7
	var slice := radius * 2.0 / float(steps)
	for i in range(steps):
		var yy := -radius + (float(i) + 0.5) * slice
		var half := sqrt(maxf(radius * radius - yy * yy, 0.0))
		draw_rect(Rect2(center.x - half, center.y + yy - slice * 0.5, half * 2.0, slice), color)
