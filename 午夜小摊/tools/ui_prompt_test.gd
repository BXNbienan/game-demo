extends SceneTree
## 验证 Area2D 信号、实际按键、Toast 生命周期和 HUD 边界。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")
const Neighborhood := preload("res://scripts/world/neighborhood.gd")

var game: Node2D
var director: Node2D
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		failures += 1

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)

func frames() -> void:
	for i in range(4):
		await physics_frame
	await process_frame

func move_to(point: Vector2) -> void:
	game.player.position = point
	game.camera.snap_to_target()
	await frames()

func visible_labels() -> Array[String]:
	var labels: Array[String] = []
	for prompt in director._prompts:
		if prompt.capsule.visible:
			labels.append("[%s] %s" % [prompt.key_label.text, prompt.label.text])
	return labels

func capture(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name + ".png"))

func run() -> void:
	await process_frame
	var sample_layer := CanvasLayer.new()
	var sample_panel := PanelContainer.new()
	var custom_font := FontVariation.new()
	custom_font.base_font = ThemeDB.fallback_font
	sample_layer.add_child(sample_panel)
	var sample_theme := Retro.apply_to_root(sample_layer, custom_font)
	check(sample_panel.theme == sample_theme and sample_theme.default_font == custom_font
		and Retro.font_for(sample_panel) == custom_font and sample_panel.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,
		"CanvasLayer propagates the chosen font and nearest filter to the themed subtree")
	var normal := sample_theme.get_stylebox("normal", "Button")
	var pressed := sample_theme.get_stylebox("pressed", "Button")
	check(normal is StyleBoxTexture and pressed.content_margin_top - normal.content_margin_top == 2.0
		and sample_theme.get_stylebox("panel", "PanelContainer") != sample_theme.get_stylebox("panel", "RetroPlaque")
		and sample_theme.get_stylebox("fill", "ProgressBar") != sample_theme.get_stylebox("fill", "RetroHeat"),
		"Theme exposes nine-slice frames, a two-pixel button press, and distinct water and heat styles")
	sample_layer.free()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.player.set_physics_process(false)
	director = game.proximity_prompts
	var toast: Control = game.toast_manager
	var help: Control = game.hotkey_help
	var ui := game.get_node("UILayer/GameUI")
	await move_to(Vector2(300, 280))
	check(visible_labels().is_empty() and not toast.visible and not help.expanded, "Idle farm shows neither messages nor interaction labels")
	check(game.farm_hotbar.visible and ui.HUD_DAY.size.x == 76 and ui.WATER_METER.position.x > game.farm_hotbar.get_global_rect().end.x,
		"The compact right card, hotbar and vertical gauge occupy distinct edges")
	await capture("01-quiet-farm")

	await move_to(GameData.HOME_SEED_BOX + Vector2(0, 14))
	var seeds := director.get_node("Seeds")
	check(visible_labels() == ["[B] 买种子"] and seeds._player_inside, "Area2D body_entered makes the seed label eligible")
	await create_timer(0.20).timeout
	check(is_equal_approx(seeds.capsule.modulate.a, 1.0) and seeds.capsule.position == seeds._rest, "Prompt fades and settles at its raised position")
	await capture("02-near-seeds")
	key(KEY_B)
	await frames()
	check(game.panel_mode == "seeds" and visible_labels().is_empty(), "Opening seeds hides world labels")
	game.reputation = 50
	key(KEY_4)
	key(KEY_ENTER)
	check(toast.visible and toast.message.contains("58"), "Failed seed purchase creates a short warning above the panel")
	await capture("03-toast")
	toast.set_process(false)
	toast.show_message(toast.message, true)
	toast._process(2.0)
	check(toast.visible and is_equal_approx(toast._age, 2.0), "Toast stays for two seconds before fading")
	toast._process(0.12)
	check(toast.visible and toast._age > 2.0, "Toast stays visible during the fade")
	toast._process(0.13)
	check(not toast.visible and toast.message.is_empty(), "Toast disappears after its fade")
	toast.set_process(true)
	key(KEY_ESCAPE)
	await frames()
	await move_to(Vector2(292, 280))
	check(not seeds._player_inside, "Area2D body_exited clears the candidate")
	await create_timer(0.18).timeout
	check(visible_labels().is_empty(), "Leaving a facility fades its label out")

	game._begin_night_market()
	var flower_door: Vector2 = Neighborhood.shop_data("flower_shop").door
	await move_to(flower_door + Vector2(-10, 2))
	var nearer_door := director.get_node("flower_shop")
	var neighbor := director.get_node("flower_shop_Talk")
	check(nearer_door.candidate() and neighbor.candidate() and visible_labels() == ["[E] 逛花铺"], "Two overlapping world areas show only the nearer door")
	await move_to(flower_door + Vector2(-16, 2))
	check(nearer_door.candidate() and neighbor.candidate() and visible_labels() == ["[E] 交谈"], "Nearest handoff hides the old label without overlap")
	key(KEY_E)
	check(game.room == "market" and toast.message.contains("晚风花铺"), "E acts on the displayed nearest target")
	await move_to(Vector2(416, 146))
	check(visible_labels() == ["[E] 逛杂货"], "General store has a short contextual caption")
	key(KEY_E)
	check(game.room == "market" and game.panel_mode == "upgrade_shop", "General store prompt opens the upgrade shop")
	key(KEY_F)
	await frames()
	check(game.room == "general_store" and visible_labels() == ["[E] 出门"], "Changing rooms clears outdoor prompts and registers the current exit")
	await move_to(Vector2(240, 153))
	key(KEY_E)
	check(toast.message.contains("陈伯"), "Shopkeeper dialogue appears only after E")

	game.enter_room("market")
	game.enter_room("shop")
	await move_to(GameData.SHOP_STOVE_INTERACT)
	check(visible_labels() == ["[C] 做菜"], "Approaching the stove shows the cooking prompt")
	await capture("04-kitchen-near")
	key(KEY_C)
	await frames()
	check(game.cooking_action_panel.visible and visible_labels().is_empty(), "Cooking panel hides the stove prompt")
	key(KEY_ENTER)
	await frames()
	check(toast.message.contains("不足"), "Missing cooking materials remain visible as a toast")
	check((480.0 + toast.MAX_WIDTH) * 0.5 < ui.HUD_NIGHT.position.x and 48 < game.cooking_action_panel.get_global_rect().position.y,
		"Toast lane separates the compact HUD from the cooking panel")
	await capture("05-kitchen-toast")
	key(KEY_H)
	await frames()
	check(help.expanded and game.room == "shop" and game.panel_mode == "prep" and not toast.visible,
		"H opens help instead of leaving the restaurant")
	key(KEY_B)
	check(game.panel_mode == "prep", "Help modal blocks shortcuts beneath it")
	await capture("06-key-card")
	key(KEY_H)
	check(not help.expanded and game.cooking_action_panel.visible, "H closes help back to the same cooking panel")

	game.produce_stock[0] = 1
	game.raw_stock[0] = 1
	key(KEY_ENTER)
	var remaining: float = game.cooking_time_remaining
	key(KEY_H)
	game._process(0.5)
	check(game.cooking_time_remaining == remaining, "Help pauses the live cooking timer")
	key(KEY_ESCAPE)
	game._update_cooking(game.cooking_time_remaining)
	key(KEY_R)
	await frames()
	check(game.room == "farm" and not help.expanded, "R preserves the pre-opening return-to-farm action")
	game._begin_night_market()
	game.enter_room("shop")
	await move_to(GameData.SHOP_BAR_INTERACT)
	key(KEY_B)
	await frames()
	check(game.panel_mode == "stock" and game.panel_open and ui.BUSINESS_FRAME.end.y <= 197.0,
		"Bar procurement opens with the shared business-panel safe area")
	await capture("07-bar-procurement")
	quit(failures)
