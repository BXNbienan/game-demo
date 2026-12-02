extends SceneTree

const OrdersFixture := preload("res://tools/indoor_order_fixture.gd")

# 开发用截图工具：加载主场景，跑几帧，把画面保存为 PNG。
# 用法:
#   godot --path . -s res://tools/screenshot.gd -- [输出路径] [market]
# 第二个参数传 market 时会先切到夜市再截图，方便检查两张地图。

const DEFAULT_OUT := "user://shots/shot.png"

func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	await process_frame
	var args_early := OS.get_cmdline_user_args()
	var scene_path := "res://scenes/main.tscn"
	if args_early.size() > 1 and args_early[1] == "menu":
		scene_path = "res://scenes/ui/main_menu.tscn"
	elif args_early.size() > 1 and args_early[1] == "menu_slots":
		scene_path = "res://scenes/ui/main_menu.tscn"
	var scene: Node = load(scene_path).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in range(3):
		await process_frame

	var args := OS.get_cmdline_user_args()
	if args.size() > 1 and args[1] == "farm":
		# 演示用：把中间一片地开垦、播种、浇水，看看成片的田
		for row in range(1, 4):
			for col in range(2, 8):
				var cell := Vector2i(col, row)
				var crop: int = (col + row) % GameData.FARM_CROPS.size()
				scene.seed_stock[crop] = 5
				scene.farm.apply_tool(0, cell)
				scene.farm.apply_tool(3 + crop, cell)
				scene.farm_tiles[cell].watered = true
		scene.player.position = scene.farm.tile_center(Vector2i(5, 2))
		for i in range(2):
			await process_frame
	if args.size() > 1 and args[1] == "home_room":
		scene.enter_room("home")
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "shop_room":
		scene.enter_room("shop")
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "walking":
		# 按住方向键走一段，抓一张走路中的画面
		Input.action_press("move_right")
		for i in range(22):
			await process_frame
	if args.size() > 1 and args[1] == "idle":
		for i in range(40):
			await process_frame
	if args.size() > 1 and args[1] == "poses":
		# 把参考姿态图贴在镜头前，方便对比动画帧
		var poses: Node2D = load("res://tools/pose_view.gd").new()
		scene.add_child(poses)
		poses.z_index = 50
		poses.global_position = scene.camera.get_screen_center_position() - Vector2(240, 135)
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "fav_dish":
		scene.stock[3] = 1
		OrdersFixture.seat_carrying(scene, 3)
		scene.camera.reset_smoothing()
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "prep_all":
		scene.enter_room("market")
		for i in range(scene.raw_stock.size()):
			scene.raw_stock[i] = 2
		for i in range(scene.produce_stock.size()):
			scene.produce_stock[i] = 3
		for i in range(scene.stock.size()):
			scene.stock[i] = 1 if i % 2 == 0 else 0
		scene.selected_item = 3
		scene.panel_open = true
		scene.panel_mode = "prep"
		scene.panel_feedback = "六道菜都在这里了。"
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "menu_panel":
		scene.enter_room("market")
		scene.regular_visits["夜钓爱好者"] = 3
		scene.regular_visits["夜班护士"] = 2
		scene.regular_visits["失眠的作家"] = 1
		scene.set_menu_tier(0, 1)
		scene.set_menu_tier(1, 2)
		scene.set_menu_tier(2, 0)
		scene.panel_open = true
		scene.panel_mode = "menu"
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "regular":
		scene.regular_visits["夜钓爱好者"] = 3
		scene.stock[0] = 2
		var guest := OrdersFixture.seat_carrying(scene, 0)
		guest.name = "夜钓爱好者"
		scene.camera.reset_smoothing()
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "summary":
		scene.enter_room("home")
		scene.house_level = 2
		scene._apply_wall_mode()
		scene.harvested_today = [3, 2, 1]
		scene.planted_today = 4
		scene.served = 5
		scene.revenue_total = 68
		scene.cost_of_goods_sold = 21
		scene.sleep_from_bed = true
		scene.sleep_fade = 1.0
		scene._apply_sleep()
		scene.sleep_phase = 2
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "bed":
		scene.enter_room("home")
		scene.house_level = 2
		scene._apply_wall_mode()
		scene.player.position = scene.house_bed_point() + Vector2(-6, 4)
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "sleeping":
		scene.enter_room("home")
		scene.house_level = 2
		scene._apply_wall_mode()
		scene.player.position = scene.house_bed_point()
		scene.farm_day = 3
		scene.sleep_fade = 0.97
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "shop_customer":
		scene.stock[0] = 1
		var first_guest := OrdersFixture.seat_carrying(scene, 0)
		OrdersFixture.seat_carrying(scene, 0)
		scene.player.position = scene.seats.serve_position(int(first_guest.seat_id))
		scene.camera.reset_smoothing()
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "upgrade":
		scene.enter_room("home")
		scene.player.position = scene.home_upgrade_pos() + Vector2(0, 26)
		scene._handle_room_interact()
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "cottage":
		scene.player.position = Vector2(540, 214)
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "pause":
		scene._open_pause()
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "menu_slots":
		scene._open_slots()
		for i in range(3):
			await process_frame
	if args.size() > 1 and args[1] == "market":
		if args.size() > 2:
			scene.night = int(args[2])
		scene._begin_night_market()
		if args.size() > 3 and args[3] == "counter":
			scene.player.position = GameData.STALL_INTERACT + Vector2(0, 18)
		elif args.size() > 3 and args[3] == "cat":
			scene.player.position = GameData.CAT_POS + Vector2(0, 8)
		for i in range(4):
			await process_frame

	var img: Image = root.get_texture().get_image()
	var out := DEFAULT_OUT
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	var err := img.save_png(out)
	print("SHOT=", ProjectSettings.globalize_path(out), " ERR=", err, " SIZE=", img.get_size())
	quit()
