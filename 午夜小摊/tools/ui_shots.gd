extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")

## 开发用：把各个界面的面板各截一张图，方便检查排版。
## 用法: godot --path . -s res://tools/ui_shots.gd

func _initialize() -> void:
	_run.call_deferred()

func _shot(name: String) -> void:
	for i in range(2):
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var path := "user://shots/ui_%s.png" % name
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://shots"))
	img.save_png(path)
	print("SHOT ", path)

func _run() -> void:
	await process_frame
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	for i in range(3):
		await process_frame

	# 1) 种子箱
	game.panel_open = true
	game.panel_mode = "seeds"
	game.farm_feedback = "购买种子后，选择空地按 E 开垦，再按 E 播种。"
	await _shot("01_seeds")

	# 2) 采购
	game._begin_night_market()
	game.panel_open = true
	game.panel_mode = "stock"
	game.panel_feedback = "辅料进货成功：烤饭团 辅料包 ×1，支出 ¥5；现金剩余 ¥35。"
	await _shot("02_stock")

	# 3) 备菜（制作中）
	game.enter_room("shop")
	game.player.position = GameData.SHOP_STOVE_INTERACT
	game.camera.global_position = game.player.global_position
	game._open_kitchen_panel()
	game.selected_item = 0
	game.raw_stock[0] = 2
	game.produce_stock[0] = 3
	game._start_cooking()
	game._update_cooking(0.86)
	await _shot("03_prep")

	# 4) 店内上菜
	game._update_cooking(9.0)
	OrdersFixture.seat_carrying(game, 0)
	game.camera.reset_smoothing()
	await _shot("04_sale")

	# 5) 结算
	game.panel_open = false
	game.served = 4
	game.lost_customers = 1
	game.revenue_total = 58
	game.cost_of_goods_sold = 24
	game.purchase_spend = 17
	game.cooked_today = 5
	game.perfect_cooks_today = 2
	game.good_cooks_today = 2
	game.night_start_cash = 40
	game.cash = 81
	game.settlement_open = true
	game._show_night_summary()
	await create_timer(1.25).timeout
	await _shot("05_settlement")

	quit()
