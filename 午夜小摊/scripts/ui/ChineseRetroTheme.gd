class_name ChineseRetroTheme
extends RefCounted
## 所有尺寸以游戏的 480×270 逻辑像素为单位。

const PAPER := Color("#F3E6CE")
const RECESS := Color("#E2CFAF")
const OUTLINE := Color("#2A180D")
const WOOD := Color("#6A4226")
const BEVEL := Color("#94633E")
const BRASS := Color("#D6A656")
const PLAQUE := Color("#3A2315")
const GOLD_TEXT := Color("#F6D78E")
const INK := Color("#2B1D14")
const MUTED := Color("#6E5541")
const SEAL := Color("#BC3A2C")
const SEAL_TEXT := Color("#FFF4E0")
const GOLD := Color("#E5A93B")
const CELADON := Color("#4F8FA3")
const JADE_INK := Color("#365B44")
const RED_INK := Color("#9B3326")
const RULE := Color("#AC8A64")
const PROMPT := Color("#2E1D13")
const PROMPT_EDGE := Color("#C98A2B")
const _FONT_META := &"chinese_retro_font"

static var _boxes: Dictionary = {}

## 直接挂 Control，也可挂没有 theme 属性的 CanvasLayer。
static func apply_to_root(node: Node, font: Font = null) -> Theme:
	if font == null:
		font = font_for(node)
	var result := build_theme(font)
	node.set_meta(_FONT_META, font)
	_apply(node, result, false)
	return result

static func _apply(node: Node, result: Theme, inherits_theme: bool) -> void:
	var inherits := inherits_theme
	if node is CanvasItem:
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if node is Control:
		if not inherits or node.theme != null:
			node.theme = result
		inherits = true
	else:
		inherits = false
	for child in node.get_children():
		_apply(child, result, inherits)

## CanvasItem 手绘文本和运行时创建的控件共用同一字体。
static func font_for(node: Node) -> Font:
	while node != null:
		if node.has_meta(_FONT_META):
			return node.get_meta(_FONT_META) as Font
		if node is Control and node.theme != null and node.theme.default_font != null:
			return node.theme.default_font
		node = node.get_parent()
	return ThemeDB.fallback_font

static func build_theme(font: Font = null) -> Theme:
	var result := Theme.new()
	result.default_font = font if font != null else ThemeDB.fallback_font
	result.default_font_size = 10
	result.set_color("font_color", "Label", INK)
	result.set_stylebox("panel", "PanelContainer", box("paper"))
	result.set_stylebox("panel", "Panel", box("paper"))
	result.set_type_variation("RetroPlaque", "PanelContainer")
	result.set_stylebox("panel", "RetroPlaque", box("plaque"))
	result.set_type_variation("RetroPlaqueLabel", "Label")
	result.set_color("font_color", "RetroPlaqueLabel", GOLD_TEXT)

	for state in ["normal", "hover", "pressed", "disabled"]:
		result.set_stylebox(state, "Button", box("button_" + state))
	result.set_stylebox("focus", "Button", box("focus"))
	result.set_color("font_color", "Button", GOLD_TEXT)
	result.set_color("font_focus_color", "Button", GOLD_TEXT)
	result.set_color("font_hover_color", "Button", SEAL_TEXT)
	result.set_color("font_pressed_color", "Button", SEAL_TEXT)
	result.set_color("font_hover_pressed_color", "Button", SEAL_TEXT)
	result.set_color("font_disabled_color", "Button", Color("#BCA98C"))

	result.set_stylebox("background", "ProgressBar", box("well"))
	result.set_stylebox("fill", "ProgressBar", box("water"))
	result.set_color("font_color", "ProgressBar", SEAL_TEXT)
	result.set_color("font_outline_color", "ProgressBar", OUTLINE)
	result.set_constant("outline_size", "ProgressBar", 2)
	result.set_type_variation("RetroHeat", "ProgressBar")
	result.set_stylebox("fill", "RetroHeat", box("heat"))
	return result

static func box(kind: String) -> StyleBoxTexture:
	if _boxes.has(kind):
		return _boxes[kind]
	var style: StyleBoxTexture
	match kind:
		"paper": style = _frame(PAPER, true, false)
		"wood": style = _frame(WOOD, false, true)
		"hud": style = _compact(PAPER, WOOD, OUTLINE, 4, true)
		"plaque": style = _compact(PLAQUE, BEVEL, OUTLINE, 4, true)
		"recess": style = _compact(RECESS, BEVEL, OUTLINE, 3)
		"selected": style = _compact(PAPER, GOLD, SEAL, 3)
		"prompt": style = _compact(PROMPT, PROMPT_EDGE, Color.TRANSPARENT, 3)
		"seal_key": style = _compact(SEAL, SEAL, SEAL, 2)
		"button_normal": style = _button(PLAQUE, BEVEL)
		"button_hover": style = _button(WOOD, BRASS)
		"button_pressed": style = _button(RED_INK, BRASS, 2)
		"button_disabled": style = _button(Color("#514337"), Color("#796552"))
		"focus": style = _compact(Color.TRANSPARENT, GOLD, Color.TRANSPARENT, 2)
		"well": style = _compact(PLAQUE, BEVEL, OUTLINE, 1)
		"water": style = _compact(CELADON, Color("#78ADBA"), CELADON, 1)
		"heat": style = _compact(GOLD, GOLD_TEXT, SEAL, 1)
		_: return box("paper")
	_boxes[kind] = style
	return style

static func sheet(item: CanvasItem, rect: Rect2, title_height: int = 22) -> void:
	item.draw_rect(Rect2(rect.position + Vector2(2, 3), rect.size), Color(OUTLINE, 0.55))
	item.draw_style_box(box("paper"), rect)
	if title_height > 0:
		item.draw_style_box(box("plaque"), Rect2(rect.position + Vector2(7, 7), Vector2(rect.size.x - 14, title_height)))

static func dashed(item: CanvasItem, x: int, right: int, y: int) -> void:
	for point in range(x, right, 6):
		item.draw_rect(Rect2(point, y, mini(3, right - point), 1), RULE)

static func _frame(fill: Color, grain: bool, wood_center: bool) -> StyleBoxTexture:
	var image := Image.create_empty(42, 42, false, Image.FORMAT_RGBA8)
	image.fill(OUTLINE)
	image.fill_rect(Rect2i(2, 2, 38, 38), WOOD)
	image.fill_rect(Rect2i(6, 6, 30, 30), BEVEL)
	image.fill_rect(Rect2i(7, 7, 28, 28), fill)
	# 随机种子固定，只在生成纹理时取样，绘制与重开场景时不会变化。
	var rng := RandomNumberGenerator.new()
	rng.seed = 31295
	for y in range(7, 35):
		for x in range(7, 35):
			if grain and rng.randf() < 0.17:
				image.set_pixel(x, y, fill.lerp(RULE if rng.randf() < 0.75 else Color.WHITE, 0.055))
			elif wood_center and y % 5 == 1:
				image.set_pixel(x, y, WOOD.lerp(OUTLINE, 0.18))
	for point in [Vector2i(4, 4), Vector2i(37, 4), Vector2i(4, 37), Vector2i(37, 37)]:
		image.fill_rect(Rect2i(point - Vector2i.ONE, Vector2i(3, 3)), OUTLINE)
		image.fill_rect(Rect2i(point - Vector2i.ONE, Vector2i(2, 2)), BRASS)
		image.set_pixelv(point - Vector2i.ONE, GOLD_TEXT)
	return _nine_patch(image, Vector4i(8, 8, 8, 8), 8, grain or wood_center)

static func _compact(fill: Color, edge: Color, outer: Color, margin: int, studs: bool = false) -> StyleBoxTexture:
	var image := Image.create_empty(13, 13, false, Image.FORMAT_RGBA8)
	image.fill(outer)
	image.fill_rect(Rect2i(1, 1, 11, 11), edge)
	image.fill_rect(Rect2i(2, 2, 9, 9), fill)
	if fill == PROMPT:
		for point in [Vector2i(1, 1), Vector2i(11, 1), Vector2i(1, 11), Vector2i(11, 11)]:
			image.set_pixelv(point, Color.TRANSPARENT)
	if studs:
		for point in [Vector2i(2, 2), Vector2i(10, 2), Vector2i(2, 10), Vector2i(10, 10)]:
			image.set_pixelv(point, BRASS)
	return _nine_patch(image, Vector4i(3, 3, 3, 3), margin)

static func _button(fill: Color, edge: Color, drop: int = 0) -> StyleBoxTexture:
	var image := Image.create_empty(15, 15, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	image.fill_rect(Rect2i(0, 2, 15, 13), OUTLINE)
	image.fill_rect(Rect2i(0, drop, 15, 13), OUTLINE)
	image.fill_rect(Rect2i(1, 1 + drop, 13, 11), edge)
	image.fill_rect(Rect2i(2, 2 + drop, 11, 9), fill)
	var style := _nine_patch(image, Vector4i(4, 5, 4, 5), 4)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 3.0 + drop
	style.content_margin_bottom = 4.0 - drop
	return style

static func _nine_patch(image: Image, slices: Vector4i, margin: int, tile: bool = false) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(image)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_texture_margin(side, slices[side])
		style.set_content_margin(side, margin)
	if tile:
		style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return style
