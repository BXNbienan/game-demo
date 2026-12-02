extends Control
## 暂停菜单：Esc 打开，继续 / 保存进度 / 返回标题，以及音效与环境音量调节。
## 打开时把 SceneTree.paused 设为 true，本节点设成 PROCESS_MODE_ALWAYS 才能继续响应。

const SCREEN := Vector2(480, 270)
const PANEL_RECT := Rect2(124, 24, 232, 220)

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")

var resume_button: Button
var status_label: Label
var sfx_slider: HSlider
var sfx_value_label: Label
var ambient_slider: HSlider
var ambient_value_label: Label
var mute_button: Button
var _syncing_audio := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_sync_audio_controls()
	hide()

func _draw() -> void:
	draw_rect(Rect2(0, 0, SCREEN.x, SCREEN.y), Color(Retro.OUTLINE, 0.78))
	Retro.sheet(self, PANEL_RECT)
	draw_string(Retro.font_for(self), Vector2(134, 47), "暂 停", HORIZONTAL_ALIGNMENT_CENTER, 212, 14, Retro.GOLD_TEXT)
	Retro.dashed(self, 138, 342, 135)

func _build() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(160, 58)
	column.add_theme_constant_override("separation", 5)
	add_child(column)

	resume_button = _make_button("继续游戏")
	resume_button.pressed.connect(close)
	column.add_child(resume_button)

	var save_button := _make_button("保存进度")
	save_button.pressed.connect(_on_save)
	column.add_child(save_button)

	var title_button := _make_button("返回标题")
	title_button.pressed.connect(_on_title)
	column.add_child(title_button)

	var audio_box := VBoxContainer.new()
	audio_box.position = Vector2(142, 141)
	audio_box.custom_minimum_size = Vector2(196, 66)
	audio_box.add_theme_constant_override("separation", 4)
	add_child(audio_box)

	var sfx_row := _make_slider_row("音效", _on_sfx_changed, "heat")
	sfx_slider = sfx_row.slider
	sfx_value_label = sfx_row.value
	audio_box.add_child(sfx_row.container)

	var amb_row := _make_slider_row("环境", _on_ambient_changed, "water")
	ambient_slider = amb_row.slider
	ambient_value_label = amb_row.value
	audio_box.add_child(amb_row.container)

	mute_button = Button.new()
	mute_button.custom_minimum_size = Vector2(196, 18)
	mute_button.add_theme_font_size_override("font_size", 10)
	mute_button.pressed.connect(_on_toggle_mute)
	audio_box.add_child(mute_button)

	status_label = Label.new()
	status_label.position = Vector2(134, 218)
	status_label.size = Vector2(212, 16)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 9)
	status_label.add_theme_color_override("font_color", Retro.MUTED)
	add_child(status_label)

func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(160, 20)
	button.add_theme_font_size_override("font_size", 11)
	return button

func _make_slider_row(caption: String, on_change: Callable, fill_kind: String) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)

	var name_label := Label.new()
	name_label.text = caption
	name_label.custom_minimum_size = Vector2(26, 14)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 9)
	name_label.add_theme_color_override("font_color", Retro.INK)
	row.add_child(name_label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.custom_minimum_size = Vector2(128, 14)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.add_theme_stylebox_override("slider", Retro.box("well"))
	slider.add_theme_stylebox_override("grabber_area", Retro.box(fill_kind))
	slider.add_theme_stylebox_override("grabber_area_highlight", Retro.box(fill_kind))
	slider.value_changed.connect(on_change)
	row.add_child(slider)

	var val_label := Label.new()
	val_label.custom_minimum_size = Vector2(32, 14)
	val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_label.add_theme_font_size_override("font_size", 9)
	val_label.add_theme_color_override("font_color", Retro.MUTED)
	row.add_child(val_label)

	return {"container": row, "slider": slider, "value": val_label}

func _audio() -> Node:
	return get_node_or_null("/root/AudioManager")

func _sync_audio_controls() -> void:
	var audio := _audio()
	if audio == null:
		return
	_syncing_audio = true
	var sfx_pct := roundi(float(audio.sfx_volume) * 100.0)
	var amb_pct := roundi(float(audio.ambient_volume) * 100.0)
	sfx_slider.value = sfx_pct
	ambient_slider.value = amb_pct
	sfx_value_label.text = "%d%%" % sfx_pct
	ambient_value_label.text = "%d%%" % amb_pct
	mute_button.text = "声音：已静音 [M]" if bool(audio.muted) else "声音：开启 [M]"
	_syncing_audio = false

func _on_sfx_changed(value: float) -> void:
	if _syncing_audio:
		return
	var audio := _audio()
	if audio != null:
		audio.set_sfx_volume(value / 100.0, true)
	_sync_audio_controls()

func _on_ambient_changed(value: float) -> void:
	if _syncing_audio:
		return
	var audio := _audio()
	if audio != null:
		audio.set_ambient_volume(value / 100.0)
	_sync_audio_controls()

func _on_toggle_mute() -> void:
	var audio := _audio()
	if audio != null:
		audio.toggle_mute()
	_sync_audio_controls()

func open() -> void:
	status_label.text = ""
	_sync_audio_controls()
	show()
	get_tree().paused = true
	resume_button.grab_focus()

func close() -> void:
	var audio := _audio()
	if audio != null:
		audio.play("ui_close")
	hide()
	get_tree().paused = false

func _on_save() -> void:
	var manager := get_node_or_null("/root/SaveManager")
	var audio := _audio()
	if manager == null:
		status_label.text = "存档服务不可用"
		if audio != null:
			audio.play("error")
		return
	if manager.save_to_slot(manager.current_slot):
		status_label.text = "已保存到槽位 %d" % manager.current_slot
		if audio != null:
			audio.play("buy")
	else:
		status_label.text = "保存失败，看看输出面板"
		if audio != null:
			audio.play("error")

func _on_title() -> void:
	var audio := _audio()
	if audio != null:
		audio.play("ui_click")
	hide()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_M:
		_on_toggle_mute()
		get_viewport().set_input_as_handled()
