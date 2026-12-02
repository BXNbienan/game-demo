extends Node2D

const Icons := preload("res://scripts/ui/DishIcons.gd")
var _game: Node2D
var _recipe := ""
var _steam_clock := 0.0

func bind_game(game: Node2D) -> void:
	_game = game

func _process(delta: float) -> void:
	if not is_instance_valid(_game):
		return
	_recipe = _game.hotbar_controller.carried_recipe()
	_steam_clock = fposmod(_steam_clock + delta, 6.0)
	queue_redraw()

func _draw() -> void:
	if _recipe.is_empty():
		return
	draw_texture_rect(Icons.icon(_recipe), Rect2(-6, -7, 12, 12), false)
	for i in range(2):
		var rise := fposmod(_steam_clock * 5.0 + i * 3.0, 6.0)
		var offset := Vector2(-3 + i * 5 + roundf(sin(rise + i)), -3 - floorf(rise))
		draw_rect(Rect2(offset, Vector2(1, 2)), Color(1.0, 0.94, 0.81, 0.67 * (1.0 - rise / 6.0)))
