extends SceneTree
## 音效与手感反馈测试：验证 AudioManager 合成与音量控制、JuiceEffects 粒子生成/衰减/清场及暂停菜单联动。
## 用法：godot --path . -s res://tools/audio_juice_test.gd

var failures: Array[String] = []
var checks: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("  ok   ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)

func _run() -> void:
	await process_frame
	var audio: Node = root.get_node_or_null("AudioManager")
	check(audio != null, "AudioManager 自动加载存在")

	var prev_sfx: float = audio.sfx_volume
	var prev_amb: float = audio.ambient_volume
	var prev_muted: bool = audio.muted

	print("[1] AudioManager 合成与参数控制")
	if DisplayServer.get_name() != "headless":
		check(audio._sfx.size() >= 25, "程序化音效库完整生成（%d 个）" % audio._sfx.size())
		var sample_wav: AudioStreamWAV = audio._sfx.get("cook_perfect")
		check(sample_wav != null and sample_wav.data.size() > 1000, "完美出锅音效 WAV 数据有效")
		audio.set_ambience("day")
		check(audio._ambients.has("day"), "白天环境音按需缓存")
		audio.set_ambience("rain")
		check(audio._ambients.has("rain"), "雨夜环境音按需缓存")
	check(audio.ambience_for_room("farm", "clear") == "day", "农场对应白天环境音")
	check(audio.ambience_for_room("market", "rain") == "rain", "雨夜对应雨声环境音")
	check(audio.ambience_for_room("shop", "clear") == "indoor", "店内对应室内环境音")

	audio.set_sfx_volume(0.6)
	audio.set_ambient_volume(0.35)
	check(is_equal_approx(audio.sfx_volume, 0.6), "设置音效音量生效")
	check(is_equal_approx(audio.ambient_volume, 0.35), "设置环境音量生效")
	audio.set_muted(true)
	check(audio.muted, "静音开关生效")
	audio.set_sfx_volume(0.75)
	check(not audio.muted, "调大音量自动解除静音")

	print("[2] 主场景 JuiceEffects 与农田/营业联动")
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame

	check(game.juice != null, "Main 持有 JuiceEffects 节点")
	var cell := Vector2i(4, 15)
	game.player.position = game.farm.tile_center(cell) + Vector2(0, 16)
	game.player.facing_name = "up"
	game.farm.apply_tool(2, cell)
	check(game.juice._particles.size() > 0 and game.juice._popups.size() > 0, "收获生成像素粒子与飘字")

	game.juice.spawn_sprinkler(game.farm.tile_center(cell))
	check(game.juice._rings.size() > 0, "放置洒水器生成 3x3 波纹")

	game.juice.spawn_coin_burst(Vector2(200, 200), 28, 3)
	check(game.juice._popups.size() >= 2, "连击结账生成金额与连击飘字")

	game.enter_room("home")
	check(game.juice._particles.is_empty() and game.juice._popups.is_empty() and game.juice._rings.is_empty(), "切换房间自动清空残留特效")

	print("[3] 暂停菜单音量滑块与静音按钮")
	game._open_pause()
	check(game.pause_menu.sfx_slider != null and game.pause_menu.ambient_slider != null, "暂停菜单包含音效与环境滑块")
	check(game.pause_menu.mute_button != null, "暂停菜单包含静音按钮")
	game.pause_menu._on_sfx_changed(50.0)
	check(is_equal_approx(audio.sfx_volume, 0.5), "暂停菜单滑块同步更新 AudioManager 音效音量")
	game.pause_menu._on_toggle_mute()
	check(audio.muted, "暂停菜单按钮可切换静音")
	game.pause_menu.close()

	# 还原用户原本的音量设置
	audio.set_sfx_volume(prev_sfx)
	audio.set_ambient_volume(prev_amb)
	audio.set_muted(prev_muted)

	print("\n总计 %d 项，失败 %d 项" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
