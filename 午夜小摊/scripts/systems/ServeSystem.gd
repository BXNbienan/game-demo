extends Node

@onready var game: Node2D = get_parent()

func price_for(recipe_id: String, quality: int) -> float:
	var index := GameData.dish_index(recipe_id)
	if index < 0:
		return 0.0
	var multiplier := 1.0
	if quality >= 2:
		multiplier = GameConfig.QUALITY_PERFECT_MULTIPLIER
	elif quality < 0:
		multiplier = GameConfig.QUALITY_BURNT_MULTIPLIER
	return float(GameData.ITEMS[index].base_price) * multiplier * game.daily_forecast.get_price_multiplier(recipe_id)

func serve_table(seat: int) -> bool:
	if game.room != "shop" or not game.service_started or game.game_finished or not game.world_prompts_allowed():
		return false
	if not game.seats.has_seat(seat) or game.player.global_position.distance_to(game.seats.serve_position(seat)) > GameData.SHOP_INTERACT_RADIUS:
		return false
	var guest := NightOrderManager.seated_at(seat)
	if guest.is_empty():
		return false
	var recipe_id: String = game.hotbar_controller.carried_recipe()
	game.transaction_attempts += 1
	if recipe_id != String(guest.recipe_id):
		game.seats.flash_question(int(guest.id))
		game.show_toast("客人点的是：%s" % GameData.dish_name(GameData.dish_index(String(guest.recipe_id))), true)
		game.play_sfx("wrong_dish")
		return true
	var item := take_serving(GameData.dish_index(recipe_id))
	if not item.is_empty():
		NightOrderManager.start_eating(guest, item)
		game.play_sfx("serve")
		game.juice.spawn_serve(game.seats.serve_position(seat))
	return true

func take_serving(index: int) -> Dictionary:
	if index < 0 or index >= game.stock.size() or game.stock[index] <= 0:
		return {}
	var item := {"quality": game.next_serving_quality(index), "cost": game.next_serving_cost(index)}
	game.stock[index] -= 1
	if not game.quality_stock[index].is_empty():
		game.quality_stock[index].pop_front()
	if not game.cooked_produce_cost_stock[index].is_empty():
		game.cooked_produce_cost_stock[index].pop_front()
	return item

func settle(guest: Dictionary) -> int:
	var index := GameData.dish_index(String(guest.recipe_id))
	var before: int = game.reputation
	var quality := int(guest.bill.quality)
	var reward := int(guest.bill.reward)
	var guest_name := String(guest.name)
	var change := 2 if quality >= 2 else (0 if quality < 0 else 1)
	if game.is_regular(guest_name):
		change += 1
	game.reputation = mini(100, before + change)
	game.cash += reward
	game.preferred_item_sales += 1
	game.daily_stats.record_sale(GameData.ITEMS[index], reward, float(guest.bill.cost))
	game.register_visit(guest_name)
	game.remember_favorite(guest_name, index)
	var combo := int(guest.bill.get("combo", 1))
	game.play_combo_coin(combo)
	if game.room == "shop":
		game.juice.spawn_coin_burst(Vector2(guest.position), reward, combo)
		if combo >= 2:
			game.juice.punch_camera(game.camera, 1.3, 0.12)
	return game.reputation - before
