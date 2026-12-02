extends SceneTree
## 启动独立试玩环境。复用实际厨房、材料消耗和动作判定。

func _initialize() -> void:
	_open_demo.call_deferred()

func _open_demo() -> void:
	await process_frame
	root.get_node("SaveManager").name = "InactiveDemoSaveManager"
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game._begin_night_market()
	game.enter_room("shop")
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.camera.global_position = game.player.global_position
	game.reputation = 80
	for index in range(GameData.RAW_ITEMS.size()):
		game.raw_stock[index] = 3
	for index in range(GameData.FARM_CROPS.size()):
		game.produce_stock[index] = 3
	game._open_kitchen_panel()
