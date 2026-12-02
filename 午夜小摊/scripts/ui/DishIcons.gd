extends RefCounted
## The same 20px icon is used for the order, inventory slot, hand and table.

static var _textures: Dictionary[String, Texture2D] = {}

static func icon(recipe_id: String) -> Texture2D:
	if _textures.has(recipe_id):
		return _textures[recipe_id]
	var index := GameData.dish_index(recipe_id)
	if index < 0:
		return null
	var recipe: Dictionary = GameData.ITEMS[index]
	var image := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
	var edge := Color("#35211b")
	var glaze := Color("#b3c6ad")
	var porcelain := Color("#fff0c7")
	var garnish := Color("#7c9d44")
	var filling := Color.from_hsv(fposmod(float(index) * 0.073 + 0.055, 0.29), 0.52, 0.81)
	var shape := "rice_ball" if recipe_id == "grilled_rice_ball" else String(recipe.cook_type)
	match shape:
		"drink":
			image.fill_rect(Rect2i(4, 3, 11, 14), edge)
			image.fill_rect(Rect2i(14, 6, 4, 7), edge)
			image.fill_rect(Rect2i(14, 8, 2, 3), porcelain)
			image.fill_rect(Rect2i(5, 4, 9, 11), porcelain)
			image.fill_rect(Rect2i(5, 5, 9, 3), Color("#bf733d") if index != 2 else Color("#e7b447"))
			image.fill_rect(Rect2i(9, 4, 3, 2), Color("#ffdc70"))
			image.fill_rect(Rect2i(7, 15, 5, 1), glaze)
		"rice_ball":
			image.fill_rect(Rect2i(1, 12, 18, 4), edge)
			image.fill_rect(Rect2i(2, 13, 16, 2), glaze)
			for center in [6, 13]:
				image.fill_rect(Rect2i(center - 1, 4, 3, 2), edge)
				image.fill_rect(Rect2i(center - 2, 6, 5, 3), edge)
				image.fill_rect(Rect2i(center - 3, 9, 7, 5), edge)
				image.fill_rect(Rect2i(center, 5, 1, 2), porcelain)
				image.fill_rect(Rect2i(center - 1, 7, 3, 2), porcelain)
				image.fill_rect(Rect2i(center - 2, 9, 5, 4), Color("#f2d397"))
				image.fill_rect(Rect2i(center - 1, 10, 3, 3), Color("#435748"))
		"boil":
			image.fill_rect(Rect2i(3, 6, 14, 10), edge)
			image.fill_rect(Rect2i(1, 7, 18, 6), edge)
			image.fill_rect(Rect2i(5, 15, 10, 2), edge)
			image.fill_rect(Rect2i(2, 8, 16, 3), porcelain)
			image.fill_rect(Rect2i(4, 7, 12, 3), filling)
			image.fill_rect(Rect2i(3, 11, 14, 2), glaze)
			image.fill_rect(Rect2i(5, 13, 10, 2), porcelain)
			for i in range(3):
				image.set_pixel(5 + i * 4, 8, garnish if i == 1 else porcelain)
		_:
			image.fill_rect(Rect2i(1, 9, 18, 6), edge)
			image.fill_rect(Rect2i(3, 7, 14, 10), edge)
			image.fill_rect(Rect2i(2, 10, 16, 3), porcelain)
			image.fill_rect(Rect2i(4, 8, 12, 8), glaze)
			image.fill_rect(Rect2i(4, 8, 12, 5), filling)
			for i in range(3):
				var x := 4 + i * 4
				var y := 7 - (index + i) % 3
				image.fill_rect(Rect2i(x, y, 4, 4), edge)
				image.fill_rect(Rect2i(x + 1, y, 3, 3), filling.lightened(0.26 + i * 0.08))
				image.set_pixel(x + 2, y + 2, garnish)
			image.fill_rect(Rect2i(5, 14, 10, 1), porcelain)
	var texture := ImageTexture.create_from_image(image)
	_textures[recipe_id] = texture
	return texture
