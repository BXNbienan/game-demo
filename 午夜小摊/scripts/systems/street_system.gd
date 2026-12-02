extends Node
## 街面互动：流浪猫、隔壁摊主老王。
## 规则：猫每天只能摸一次（口碑 +2）；老王每天只能收一次礼（送一份成品，口碑 +3）。

var game: Node2D

func _ready() -> void:
	game = get_parent()

func near_cat() -> bool:
	if game.room != "market":
		return false
	return game.player.global_position.distance_to(GameData.CAT_POS) <= GameData.ACTOR_INTERACT_RADIUS

func near_neighbor() -> bool:
	if game.room != "market":
		return false
	return game.player.global_position.distance_to(GameData.NEIGHBOR_INTERACT) <= GameData.ACTOR_INTERACT_RADIUS

func cat_caption() -> String:
	return "[E] 喂猫" if not game.hotbar_controller.carried_recipe().is_empty() and not game.cat_fed_today else "[E] 摸猫"

func interact_cat() -> void:
	if game.game_finished:
		return
	var dish: String = game.hotbar_controller.carried_recipe()
	if dish.is_empty() or game.cat_fed_today:
		pet_cat()
		return
	var index := GameData.dish_index(dish)
	if game.serve.take_serving(index).is_empty():
		return
	game.cat_fed_today = true
	var before: int = game.reputation
	game.reputation = mini(100, before + 2)
	game.play_sfx("cat_purr")
	game.juice.spawn_hearts(GameData.CAT_POS, 4)
	game.show_toast("橘猫吃了一份%s · 口碑+%d" % [GameData.dish_name(index), game.reputation - before])

func pet_cat() -> void:
	if game.cat_petted_today:
		game.last_result = "猫今天已经让你摸够了，正眯着眼打盹。"
		game.play_sfx("cat_purr", 0.92, -3.0)
		game.juice.spawn_hearts(GameData.CAT_POS, 1)
		game.show_toast("猫咪正在打盹。")
		return
	game.cat_petted_today = true
	game.reputation = mini(100, game.reputation + 2)
	game.last_result = "你蹲下来摸了摸猫，它舒服地蹭了蹭你的手。口碑 +2。"
	game.play_sfx("cat_purr")
	game.juice.spawn_hearts(GameData.CAT_POS, 3)
	game.show_toast("摸了摸猫 · 口碑 +2")

func talk_neighbor() -> void:
	if game.gift_given_today:
		game.last_result = "老王：「今晚%s，你自己看着招呼，我这边炭火还旺。」" % game.weather_desc()
		game.play_sfx("ui_click")
		game.show_toast(game.last_result)
		return

	var gift_index := _first_ready_item()
	if gift_index < 0:
		game.last_result = "老王：「还没出锅呢？先去备菜台按 C 备两盘，再过来串门。」"
		game.play_sfx("ui_click")
		game.show_toast(game.last_result)
		return

	game.serve.take_serving(gift_index)

	game.gift_given_today = true
	game.reputation = mini(100, game.reputation + 3)
	var dish_name := String(game.item_data(gift_index).name)
	game.last_result = "你把一份%s递给老王，他乐呵呵地收了，还替你招呼了两句。口碑 +3。" % dish_name
	game.play_sfx("harvest")
	game.juice.spawn_sparkles(GameData.NEIGHBOR_INTERACT + Vector2(0, -14), Color("#ffe08c"), 8)
	game.show_toast("送给老王一份%s · 口碑 +3" % dish_name)

func _first_ready_item() -> int:
	for i in range(game.stock.size()):
		if int(game.stock[i]) > 0:
			return i
	return -1
