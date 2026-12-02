extends SceneTree
## 验证实际相机、地图边界与逐像素的遮挡。末尾可传一个 1440×810 截图目录。

var game: Node2D
var camera: Camera2D
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ", message)
	failures += 0 if ok else 1

func frames(count: int = 2) -> void:
	for i in range(count):
		await physics_frame
	await process_frame

func rendered_bounds() -> Rect2:
	var mapping := root.canvas_transform
	var size: Vector2 = camera.get_viewport_rect().size
	return Rect2(mapping.affine_inverse() * Vector2.ZERO, size / camera.zoom)

func within_map(bounds: Rect2) -> bool:
	var view := rendered_bounds()
	return bounds.grow(0.002).encloses(view)

func move_and_snap(point: Vector2) -> void:
	game.player.global_position = point
	game.player.reset_physics_interpolation()
	camera.snap_to_target()
	await frames()

func snapshot(name: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name + ".png"))

func player_pixels() -> int:
	# 同一个世界位置有无角色的截图相减。比较身体区，排除在地面上的独立阴影。
	var hud: CanvasLayer = game.get_node("UILayer")
	var hud_was_visible := hud.visible
	hud.hide()
	await process_frame
	var at: Vector2 = game.player.global_position
	var origin: Vector2 = root.canvas_transform * (at - Vector2(9, 34))
	var view: Vector2 = camera.get_viewport_rect().size
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var factor := Vector2(shot.get_size()) / view
	var bounds := Rect2i(Vector2i((origin * factor).round()), Vector2i((Vector2(18, 32) * camera.zoom * factor).round()))
	var with_player := shot.get_region(bounds)
	game.player.get_node("AnimatedSprite2D").hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var without_player := root.get_texture().get_image().get_region(bounds)
	game.player.get_node("AnimatedSprite2D").show()
	hud.visible = hud_was_visible
	var changed := 0
	for y in range(bounds.size.y):
		for x in range(bounds.size.x):
			if with_player.get_pixel(x, y) != without_player.get_pixel(x, y):
				changed += 1
	return changed

func make_map_layer() -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.position = Vector2(80, 32)
	layer.tile_set = TileSet.new()
	layer.tile_set.tile_size = Vector2i(32, 32)
	var source := TileSetAtlasSource.new()
	var atlas := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.WHITE)
	source.texture = ImageTexture.create_from_image(atlas)
	source.texture_region_size = Vector2i(32, 32)
	source.create_tile(Vector2i.ZERO)
	layer.tile_set.add_source(source, 0)
	layer.set_cell(Vector2i(-2, 4), 0, Vector2i.ZERO)
	layer.set_cell(Vector2i(39, 23), 0, Vector2i.ZERO)
	return layer

func run() -> void:
	await process_frame
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	camera = game.camera
	game.player.set_physics_process(false)
	await frames()
	check(camera.get_parent() == game.player and camera.position_smoothing_enabled and camera.position_smoothing_speed == 6.0,
		"Camera is attached to the player and follows with smoothing speed 6")
	var scene_size := Vector2(480, 270)
	check(camera.zoom == Vector2.ONE and camera.get_viewport_rect().size == scene_size and rendered_bounds().size == scene_size,
		"Current 16px scenery shows 30 by 16.875 ground tiles")
	var sorting: Node2D = game.world_y_sort
	var ground: Node2D = game.get_node("GroundLayer")
	check(sorting.y_sort_enabled and not ground.y_sort_enabled and ground.z_index < -1
		and game.player.get_node("GroundShadow").z_index == -1
		and game.farm_map.sorting.has_node("Farmhouse") and game.farm_map.sorting.has_node("Tree")
		and game.night_street.sorting.has_node("market_cat") and game.farm_map.sorting.has_node("SeedChest"),
		"Ground, feet anchors and shadows are on separate render layers")
	var ui := game.get_node("UILayer/GameUI")
	var tray: Vector2 = game.farm_hotbar.TRAY_SIZE
	var occupied: float = tray.x*tray.y + ui.HUD_DAY.get_area() + ui.WATER_METER.get_area() + 58*18 + 42*14 + 15*12 + 44*14
	check(occupied < scene_size.x * scene_size.y * 0.10, "Core farm overlays use less than ten percent of the viewport")
	await snapshot("01-farm-follow")

	await move_and_snap(Vector2(291, 210))
	var before := rendered_bounds().get_center()
	game.player.position += Vector2(108, 64)
	# The camera follows on physics ticks, then the renderer interpolates the canvas.
	await frames(5)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var early := rendered_bounds().get_center()
	check(early.x > before.x and early.x < before.x + 100 and early.y > before.y and early.y < before.y + 58,
		"Both axes smoothly catch up between the original and final positions (%s → %s)" % [before, early])
	await frames(66)
	var settled := rendered_bounds().get_center()
	var screen_origin := root.canvas_transform.origin * root.get_stretch_transform().get_scale()
	check(settled.distance_to(camera.global_position) <= 3.0 and screen_origin.is_equal_approx(screen_origin.round()),
		"Camera settles on the player and the rendered canvas stays on pixel coordinates (%s → %s)" % [settled,camera.global_position])

	for point in [Vector2(9, 38), Vector2(710, 38), Vector2(9, 470), Vector2(710, 470)]:
		await move_and_snap(point)
		check(within_map(Rect2(Vector2.ZERO, Vector2(720, 480))), "Farm viewport stays inside the active map at %s" % point)
	camera.offset = Vector2(28, 22)
	camera.force_update_scroll()
	await frames()
	check(within_map(Rect2(Vector2.ZERO, Vector2(720, 480))), "Shake offset cannot expose outside the map at a corner (%s)" % rendered_bounds())
	camera.offset = Vector2.ZERO

	await move_and_snap(Vector2(358, 104))
	check(game._position_is_clear(game.player.position), "Farmhouse roof projection is walkable behind the feet footprint")
	await snapshot("02-behind-roof")
	if DisplayServer.get_name() != "headless":
		check(await player_pixels() <= 8, "Roof and wall cover the actor when his feet are behind them")
	await move_and_snap(Vector2(358, 169))
	await snapshot("03-in-front-of-roof")
	if DisplayServer.get_name() != "headless":
		check(await player_pixels() > 100, "The same actor is visible across the facade when in front")
	await move_and_snap(Vector2(563, 68))
	await snapshot("04-behind-tree")
	if DisplayServer.get_name() != "headless":
		check(await player_pixels() < 100, "Tree canopy occludes the actor behind its trunk")

	game._begin_night_market()
	await frames()
	await snapshot("05-market-follow")
	var town_bounds := Rect2(0, 0, 1280, 640)
	check(camera.limit_right == int(town_bounds.end.x) and camera.limit_bottom == int(town_bounds.end.y) and within_map(town_bounds),
		"Room change updates market limits and snaps without crossing another map")
	await move_and_snap(town_bounds.end-Vector2(12, 12))
	check(within_map(town_bounds) and rendered_bounds().end.distance_to(town_bounds.end) < 1.0,
		"The camera can reach the new southeast corner without showing beyond the town")
	await move_and_snap(Vector2(200, 339))
	check(game._position_is_clear(game.player.position), "South lane remains walkable behind the foreground roof")
	await snapshot("07-behind-south-roof")
	if DisplayServer.get_name() != "headless":
		var hidden_pixels := await player_pixels()
		check(hidden_pixels <= 90, "South foreground roof covers the actor's body, with at most the hat tip visible (%d pixels)" % hidden_pixels)
	await move_and_snap(Vector2(207, 380))
	await snapshot("08-in-front-of-south-roof")
	if DisplayServer.get_name() != "headless":
		check(await player_pixels() > 100, "Actor is visible in front of the same south storefront")
	var guest: Dictionary = game.orders.spawn_customer()
	game.seats.refresh()
	check(game.seats.actor_for(int(guest.id)).get_parent() == sorting, "Street NPCs share the player and facade Y-sort")
	game.enter_room("shop")
	await frames()
	var shop_entry := rendered_bounds().get_center()
	await move_and_snap(Vector2(175, 166))
	check(rendered_bounds().get_center().distance_to(shop_entry) > 65 and within_map(Rect2(0,0,720,448)),
		"Restaurant follows toward the kitchen while keeping its indoor boundaries")
	await snapshot("06-indoor-follow")

	var sample := make_map_layer()
	game.add_child(sample)
	sample.hide()
	camera.set_map_layer(sample)
	check(camera.limit_left == 16 and camera.limit_top == 160 and camera.limit_right == 1360 and camera.limit_bottom == 800
		and camera.zoom == Vector2(0.5, 0.5), "Translated 32px TileMapLayer used rect converts to exact physical limits and 1.5x at 1440px")
	await move_and_snap(Vector2(1352, 792))
	check(within_map(Rect2(16,160,1344,640)), "Fractional zoom also keeps the viewport within the TileMap bounds")
	camera.set_map_bounds(Rect2i(5, 8, 100, 80))
	await frames()
	check(camera.zoom.x >= 4.8 and within_map(Rect2(5,8,100,80)), "Small maps automatically fill the screen without borders")
	quit(1 if failures else 0)
