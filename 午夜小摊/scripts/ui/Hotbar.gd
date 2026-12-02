extends Control
## 复用同一套木框：白天是农具和种子，夜晚是备好的成品。

signal slot_requested(slot: int)
signal slot_step_requested(step: int)
signal seed_bag_requested

const SLOT_SIZE := 26
const STRIDE := 28
const TRAY_SIZE := Vector2(STRIDE * 8 + SLOT_SIZE + 8, 30)
const TOOL_COUNT := 3
const SEED_SLOTS := 6
const WATER_SLOT := 1
const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const DishIcons := preload("res://scripts/ui/DishIcons.gd")

@export var slot_icons: Array[Texture2D] = []
@export var seed_icons: Dictionary[String, Texture2D] = {}

var _names: Array[String] = ["锄头", "水壶", "收获篮"]
var _seed_counts: Array[int] = []
var _slot_seed_ids: Array[String] = []
var _icons: Array[TextureRect] = []
var _selected := 0
var _placing_sprinkler := false
var _water := 10
var _capacity := 10
var _farm_textures: Array[Texture2D] = []
var _night := false
var _dishes: Array[Dictionary] = []
var _page := 0
var _pages := 1

func _ready() -> void:
	$SeedBagButton.pressed.connect(func() -> void: seed_bag_requested.emit())
	_names.resize(TOOL_COUNT + SEED_SLOTS)
	_seed_counts.resize(SEED_SLOTS)
	_slot_seed_ids.resize(SEED_SLOTS)
	for index in range(_names.size()):
		var icon := TextureRect.new()
		icon.name = "Slot%dIcon" % (index + 1)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.size = Vector2(16, 16)
		if index < TOOL_COUNT:
			icon.texture = slot_icons[index] if index < slot_icons.size() and slot_icons[index] != null else _placeholder(index, Color.WHITE)
		add_child(icon)
		_icons.append(icon)
		_farm_textures.append(icon.texture)
	set_selection(0)

func slot_name(slot: int) -> String:
	return _names[slot] if not _names[slot].is_empty() else "空快捷位"

func set_seed_slots(slots: Array[Dictionary]) -> void:
	for offset in range(SEED_SLOTS):
		var row: Dictionary = slots[offset]
		var id := String(row.get("id", ""))
		var index := offset + TOOL_COUNT
		_seed_counts[offset] = int(row.get("count", 0))
		_names[index] = String(row.get("name", ""))
		if id != _slot_seed_ids[offset]:
			_slot_seed_ids[offset] = id
			var texture := seed_icons.get(id) as Texture2D
			if texture == null and not id.is_empty():
				texture = _placeholder(index, row.color)
			_farm_textures[index] = texture
			if not _night:
				_icons[index].texture = texture
	queue_redraw()

func set_night_mode(night: bool) -> bool:
	if _night == night:
		return false
	_night = night
	$SeedBagButton.visible = not night
	if not _night:
		for i in range(_icons.size()):
			_icons[i].texture = _farm_textures[i]
			_icons[i].modulate.a = 1.0
	else:
		set_dishes(_dishes, _page, _pages)
	queue_redraw()
	return true

func set_dishes(dishes: Array[Dictionary], page: int, pages: int) -> void:
	_dishes = dishes
	_page = page
	_pages = pages
	for i in range(_icons.size()):
		_icons[i].texture = DishIcons.icon(String(dishes[i].id)) if i < dishes.size() else null
		_icons[i].modulate.a = 0.36 if _night and i < dishes.size() and int(dishes[i].count) <= 0 else 1.0
	queue_redraw()

func set_water(current: int, capacity: int) -> void:
	_water = current
	_capacity = capacity
	queue_redraw()

func set_selection(slot: int) -> void:
	_selected = slot
	for index in range(_icons.size()):
		_icons[index].position = _slot_rect(index).position + Vector2(5, 5)
	queue_redraw()

func _slot_rect(index: int) -> Rect2:
	var lift := 4 if index == _selected and (_night or not _placing_sprinkler) else 0
	return Rect2(index * STRIDE, 8 - lift, SLOT_SIZE, SLOT_SIZE)

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed:
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP: slot_step_requested.emit(-1)
		MOUSE_BUTTON_WHEEL_DOWN: slot_step_requested.emit(1)
		MOUSE_BUTTON_LEFT:
			for index in range(_icons.size()):
				if _slot_rect(index).has_point(event.position):
					slot_requested.emit(index)
					break
		_: return
	accept_event()

func set_sprinkler_mode(value: bool) -> void:
	_placing_sprinkler = value
	set_selection(_selected)

func _draw() -> void:
	if _icons.is_empty():
		return
	var font := Retro.font_for(self)
	var label := slot_name(_selected)
	if _night:
		label = String(_dishes[_selected].name) if _selected < _dishes.size() else "空手"
		if _selected < _dishes.size() and int(_dishes[_selected].count) <= 0:
			label += " · 已用完"
		if _pages > 1:
			label += "   Tab %d/%d" % [_page + 1, _pages]
	elif _placing_sprinkler:
		label = "洒水器 · E 放置 · Esc 取消"
	elif _selected == WATER_SLOT:
		label = "水壶 %d/%d" % [_water, _capacity]
	var width := ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x) + 14.0
	var label_pos := Vector2(roundf((size.x - width) * 0.5), -13)
	draw_style_box(Retro.box("wood"), Rect2(Vector2(-4, 7), TRAY_SIZE))
	draw_style_box(Retro.box("plaque"), Rect2(label_pos, Vector2(width, 14)))
	draw_string(font, label_pos + Vector2(0, 10), label, HORIZONTAL_ALIGNMENT_CENTER, width, 10, Retro.GOLD_TEXT)
	for index in range(_icons.size()):
		var rect := _slot_rect(index)
		var active := index == _selected and (_night or not _placing_sprinkler)
		draw_rect(Rect2(rect.position + Vector2(0, 2), rect.size), Retro.OUTLINE)
		draw_style_box(Retro.box("selected" if active else "recess"), rect)
		draw_string(font, rect.position + (Vector2(18, 8) if _night else Vector2(3, 8)), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT,
			-1, 7, Retro.RED_INK if active else Retro.MUTED)
		if _night and index < _dishes.size():
			var dish := _dishes[index]
			_draw_seed_count(font, rect, int(dish.count))
			if int(dish.count) > 0:
				var quality := int(dish.quality)
				var star := Retro.GOLD_TEXT if quality >= 2 else (Color("#e9937d") if quality < 0 else Color("#bcd6a9"))
				draw_style_box(Retro.box("plaque"), Rect2(rect.position + Vector2(2, 2), Vector2(9, 9)))
				draw_string(font, rect.position + Vector2(3, 9), "★",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 7, star)
		elif not _night and index >= TOOL_COUNT and not _slot_seed_ids[index - TOOL_COUNT].is_empty():
			_draw_seed_count(font, rect, _seed_counts[index - TOOL_COUNT])

func _draw_seed_count(font: Font, rect: Rect2, count: int) -> void:
	var label := str(count)
	var width := ceilf(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x) + 2.0
	var point := rect.end - Vector2(width + 2.0, 10)
	draw_rect(Rect2(point, Vector2(width, 8)), Retro.RECESS)
	draw_string(font, point + Vector2(1, 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
		Retro.INK if count > 0 else Retro.MUTED)

func _placeholder(slot: int, crop_color: Color) -> Texture2D:
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	match slot:
		0:
			for i in range(9):
				_pixel_block(img, Rect2i(11 - i, 5 + i, 2, 2), Color("#b77548"))
				img.set_pixel(12 - i, 5 + i, Color("#e0ac6f"))
			_pixel_block(img, Rect2i(7, 2, 8, 3), Color("#445361"))
			_pixel_block(img, Rect2i(8, 2, 6, 2), Color("#a7c2c7"))
			_pixel_block(img, Rect2i(12, 3, 3, 4), Color("#819ea5"))
		1:
			_pixel_block(img, Rect2i(6, 3, 7, 5), Color("#537eaa"))
			_pixel_block(img, Rect2i(7, 4, 4, 3), Color.TRANSPARENT)
			_pixel_block(img, Rect2i(5, 7, 9, 6), Color("#42698e"))
			_pixel_block(img, Rect2i(5, 7, 7, 4), Color("#7bc1db"))
			_pixel_block(img, Rect2i(2, 6, 2, 3), Color("#9bcddd"))
			_pixel_block(img, Rect2i(3, 8, 3, 2), Color("#5e91b2"))
			img.set_pixel(1, 10, Color("#70cef9"))
		2:
			_pixel_block(img, Rect2i(5, 3, 6, 6), Color("#b87444"))
			_pixel_block(img, Rect2i(6, 4, 4, 4), Color.TRANSPARENT)
			_pixel_block(img, Rect2i(2, 7, 12, 6), Color("#8c5237"))
			_pixel_block(img, Rect2i(2, 7, 12, 2), Color("#f1be74"))
			_pixel_block(img, Rect2i(4, 9, 8, 3), Color("#cc9153"))
			for x in [5, 8, 11]:
				img.set_pixel(x, 10, Color("#f0bc73"))
		_:
			_pixel_block(img, Rect2i(3, 2, 10, 12), Color("#6d4c40"))
			_pixel_block(img, Rect2i(4, 3, 8, 10), Color("#dabc88"))
			_pixel_block(img, Rect2i(4, 4, 8, 2), crop_color.darkened(0.28))
			_pixel_block(img, Rect2i(6, 7, 4, 4), crop_color)
			img.set_pixel(7, 7, crop_color.lightened(0.45))
			img.set_pixel(10, 8, crop_color.darkened(0.28))
	return ImageTexture.create_from_image(img)

func _pixel_block(img: Image, area: Rect2i, color: Color) -> void:
	img.fill_rect(area, color)
