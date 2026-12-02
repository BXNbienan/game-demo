extends Node
## 零外部依赖的程序化复古像素音效与环境音管理器。
## 启动时合成温暖的中式五声音阶 / 木器 / 灶火 / 农田音效，并按需缓存环境音循环。

signal settings_changed

const SETTINGS_PATH := "user://audio_settings.cfg"
const MIX_RATE := 22050
const AMBIENT_RATE := 12000
const VOICE_COUNT := 10
const AMBIENT_BASE_DB := -15.0

var sfx_volume: float = 0.8
var ambient_volume: float = 0.45
var muted: bool = false

var _voices: Array[AudioStreamPlayer] = []
var _voice_cursor := 0
var _sfx: Dictionary = {}
var _ambients: Dictionary = {}
var _amb_active: AudioStreamPlayer
var _amb_idle: AudioStreamPlayer
var _amb_kind := ""
var _amb_tween: Tween
var _last_play_ms: Dictionary = {}
var _headless := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_headless = DisplayServer.get_name() == "headless"
	_load_settings()
	for i in range(VOICE_COUNT):
		var voice := AudioStreamPlayer.new()
		voice.name = "SfxVoice%d" % i
		add_child(voice)
		_voices.append(voice)
	_amb_active = AudioStreamPlayer.new()
	_amb_active.name = "AmbientA"
	add_child(_amb_active)
	_amb_idle = AudioStreamPlayer.new()
	_amb_idle.name = "AmbientB"
	add_child(_amb_idle)
	if not _headless:
		_build_sfx_bank()
	_apply_ambient_volume()

# ---------------------------------------------------------------------------
# 公共接口
# ---------------------------------------------------------------------------

func play(sound: String, pitch_override: float = -1.0, volume_offset_db: float = 0.0, min_gap_ms: int = 24) -> void:
	if _headless or muted or sfx_volume <= 0.001:
		return
	var stream: AudioStreamWAV = _sfx.get(sound)
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	if min_gap_ms > 0 and now - int(_last_play_ms.get(sound, -1000)) < min_gap_ms:
		return
	_last_play_ms[sound] = now

	var voice := _next_voice()
	voice.stream = stream
	voice.pitch_scale = pitch_override if pitch_override > 0.0 else randf_range(0.96, 1.04)
	voice.volume_db = linear_to_db(sfx_volume) + volume_offset_db
	voice.play()

func play_combo_coin(combo: int) -> void:
	var step := clampi(combo - 1, 0, 4)
	# 五声音阶顺次升调：宫 → 商 → 角 → 徵 → 羽
	var ratios := [1.0, 1.122, 1.26, 1.498, 1.682]
	play("coin", ratios[step], 0.5 if combo >= 2 else 0.0, 20)

func set_ambience(kind: String) -> void:
	if kind == _amb_kind:
		return
	_amb_kind = kind
	if _headless:
		return
	if kind.is_empty():
		_fade_out_ambient()
		return
	var stream := _get_ambient(kind)
	if stream == null:
		return
	if _amb_tween != null and _amb_tween.is_running():
		_amb_tween.kill()
	var old_player := _amb_active
	_amb_active = _amb_idle
	_amb_idle = old_player
	_amb_active.stream = stream
	var target_db := _ambient_target_db()
	if muted or ambient_volume <= 0.001:
		_amb_active.volume_db = -80.0
		_amb_active.play()
		old_player.stop()
		return
	_amb_active.volume_db = -42.0
	_amb_active.play()
	_amb_tween = create_tween().set_parallel(true)
	_amb_tween.tween_property(_amb_active, "volume_db", target_db, 0.55)
	if old_player.playing:
		_amb_tween.tween_property(old_player, "volume_db", -48.0, 0.55)
		_amb_tween.chain().tween_callback(old_player.stop)

func ambience_for_room(room: String, weather_id: String = "clear") -> String:
	match room:
		"farm": return "day"
		"home": return "indoor"
		"market": return "rain" if weather_id == "rain" else "night"
		"shop": return "indoor"
		_: return "indoor"

func set_sfx_volume(value: float, preview: bool = false) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	if sfx_volume > 0.01 and muted:
		muted = false
		_apply_ambient_volume()
	_save_settings()
	settings_changed.emit()
	if preview:
		play("ui_click", 1.0, -2.0, 80)

func set_ambient_volume(value: float) -> void:
	ambient_volume = clampf(value, 0.0, 1.0)
	if ambient_volume > 0.01 and muted:
		muted = false
	_apply_ambient_volume()
	_save_settings()
	settings_changed.emit()

func set_muted(value: bool) -> void:
	muted = value
	_apply_ambient_volume()
	_save_settings()
	settings_changed.emit()
	if not muted:
		play("ui_click", 1.0, -2.0, 40)

func toggle_mute() -> void:
	set_muted(not muted)

func _next_voice() -> AudioStreamPlayer:
	for i in range(VOICE_COUNT):
		var idx := (_voice_cursor + i) % VOICE_COUNT
		if not _voices[idx].playing:
			_voice_cursor = (idx + 1) % VOICE_COUNT
			return _voices[idx]
	var voice := _voices[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % VOICE_COUNT
	return voice

func _ambient_target_db() -> float:
	if muted or ambient_volume <= 0.001:
		return -80.0
	return AMBIENT_BASE_DB + linear_to_db(ambient_volume)

func _apply_ambient_volume() -> void:
	if _amb_active == null:
		return
	if muted or ambient_volume <= 0.001:
		_amb_active.volume_db = -80.0
		_amb_idle.volume_db = -80.0
	else:
		_amb_active.volume_db = _ambient_target_db()
		if not _amb_active.playing and not _amb_kind.is_empty() and not _headless:
			var stream := _get_ambient(_amb_kind)
			if stream != null:
				_amb_active.stream = stream
				_amb_active.play()

func _fade_out_ambient() -> void:
	if _amb_tween != null and _amb_tween.is_running():
		_amb_tween.kill()
	if _amb_active.playing:
		_amb_tween = create_tween()
		_amb_tween.tween_property(_amb_active, "volume_db", -50.0, 0.35)
		_amb_tween.tween_callback(_amb_active.stop)

# ---------------------------------------------------------------------------
# 设置持久化
# ---------------------------------------------------------------------------

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.8)), 0.0, 1.0)
	ambient_volume = clampf(float(cfg.get_value("audio", "ambient_volume", 0.45)), 0.0, 1.0)
	muted = bool(cfg.get_value("audio", "muted", false))

func _save_settings() -> void:
	if _headless:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "ambient_volume", ambient_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.save(SETTINGS_PATH)

# ---------------------------------------------------------------------------
# 音效合成库（温暖的五声音阶 + 低通噪声，避免刺耳方波）
# ---------------------------------------------------------------------------

func _build_sfx_bank() -> void:
	# 农田
	_sfx["hoe"] = _make_hoe()
	_sfx["water"] = _make_water()
	_sfx["refill"] = _make_refill()
	_sfx["plant"] = _make_plant()
	_sfx["harvest"] = _make_harvest()
	_sfx["sprinkler"] = _make_sprinkler()

	# 料理台
	_sfx["cook_start"] = _make_cook_start()
	_sfx["cook_flip"] = _make_cook_flip()
	_sfx["cook_standard"] = _make_cook_standard()
	_sfx["cook_perfect"] = _make_cook_perfect()
	_sfx["cook_burnt"] = _make_cook_burnt()
	_sfx["hot_streak"] = _make_hot_streak()

	# 营业与交易
	_sfx["shop_open"] = _make_shop_open()
	_sfx["serve"] = _make_serve()
	_sfx["coin"] = _make_coin()
	_sfx["buy"] = _make_buy()
	_sfx["angry"] = _make_angry()
	_sfx["wrong_dish"] = _make_wrong_dish()
	_sfx["billiards"] = _make_billiards()

	# 街面与生活
	_sfx["cat_purr"] = _make_cat_purr()
	_sfx["door"] = _make_door()
	_sfx["footstep"] = _make_footstep()
	_sfx["sleep"] = _make_sleep()
	_sfx["stamp"] = _make_stamp()

	# 界面
	_sfx["ui_click"] = _make_ui_click()
	_sfx["ui_switch"] = _make_ui_switch()
	_sfx["ui_open"] = _make_ui_open()
	_sfx["ui_close"] = _make_ui_close()
	_sfx["tick"] = _make_tick()
	_sfx["error"] = _make_error()

func _make_hoe() -> AudioStreamWAV:
	var buf := _buf(0.13)
	_tone(buf, 0.0, 0.09, 175.0, 62.0, 0.42, "tri")
	_noise(buf, 0.0, 0.11, 0.28, 0.18, 101)
	return _wav(buf)

func _make_water() -> AudioStreamWAV:
	var buf := _buf(0.22)
	_noise(buf, 0.0, 0.18, 0.15, 0.25, 202)
	_tone(buf, 0.01, 0.06, 420.0, 740.0, 0.20, "sine")
	_tone(buf, 0.06, 0.07, 560.0, 920.0, 0.18, "sine")
	_tone(buf, 0.11, 0.08, 680.0, 1080.0, 0.15, "sine")
	return _wav(buf)

func _make_refill() -> AudioStreamWAV:
	var buf := _buf(0.32)
	_noise(buf, 0.0, 0.24, 0.18, 0.20, 209)
	_tone(buf, 0.0, 0.10, 260.0, 480.0, 0.24, "sine")
	_tone(buf, 0.09, 0.11, 440.0, 720.0, 0.22, "sine")
	_tone(buf, 0.18, 0.13, 660.0, 990.0, 0.22, "pluck")
	return _wav(buf)

func _make_plant() -> AudioStreamWAV:
	var buf := _buf(0.11)
	_tone(buf, 0.0, 0.07, 290.0, 190.0, 0.28, "sine")
	_noise(buf, 0.0, 0.07, 0.14, 0.16, 303)
	_tone(buf, 0.04, 0.06, 520.0, 620.0, 0.12, "sine")
	return _wav(buf)

func _make_harvest() -> AudioStreamWAV:
	var buf := _buf(0.24)
	_tone(buf, 0.0, 0.10, 523.25, 587.33, 0.26, "pluck")
	_tone(buf, 0.07, 0.15, 783.99, 783.99, 0.30, "pluck")
	_tone(buf, 0.07, 0.13, 1046.5, 1046.5, 0.12, "sine")
	return _wav(buf)

func _make_sprinkler() -> AudioStreamWAV:
	var buf := _buf(0.24)
	_tone(buf, 0.0, 0.08, 420.0, 320.0, 0.25, "tri")
	_tone(buf, 0.03, 0.10, 880.0, 1180.0, 0.18, "pluck")
	_noise(buf, 0.08, 0.14, 0.14, 0.34, 405)
	return _wav(buf)

func _make_cook_start() -> AudioStreamWAV:
	var buf := _buf(0.26)
	_tone(buf, 0.0, 0.09, 210.0, 120.0, 0.24, "tri")
	_noise(buf, 0.02, 0.22, 0.22, 0.42, 501)
	_tone(buf, 0.04, 0.10, 587.33, 659.25, 0.16, "pluck")
	return _wav(buf)

func _make_cook_flip() -> AudioStreamWAV:
	var buf := _buf(0.18)
	_noise(buf, 0.0, 0.12, 0.18, 0.38, 512)
	_tone(buf, 0.02, 0.12, 460.0, 840.0, 0.22, "tri")
	_tone(buf, 0.06, 0.10, 1174.66, 1174.66, 0.14, "pluck")
	return _wav(buf)

func _make_cook_standard() -> AudioStreamWAV:
	var buf := _buf(0.26)
	_tone(buf, 0.0, 0.12, 587.33, 587.33, 0.24, "pluck")
	_tone(buf, 0.08, 0.16, 880.0, 880.0, 0.26, "pluck")
	return _wav(buf)

func _make_cook_perfect() -> AudioStreamWAV:
	var buf := _buf(0.46)
	# D 大调五声琶音 D5 → E5 → A5 → D6
	_tone(buf, 0.00, 0.15, 587.33, 587.33, 0.24, "pluck")
	_tone(buf, 0.06, 0.16, 659.25, 659.25, 0.24, "pluck")
	_tone(buf, 0.12, 0.20, 880.00, 880.00, 0.26, "pluck")
	_tone(buf, 0.18, 0.26, 1174.66, 1174.66, 0.28, "pluck")
	_tone(buf, 0.18, 0.26, 1760.00, 1760.00, 0.10, "sine")
	return _wav(buf)

func _make_cook_burnt() -> AudioStreamWAV:
	var buf := _buf(0.26)
	_tone(buf, 0.0, 0.13, 195.0, 145.0, 0.26, "soft_sq")
	_tone(buf, 0.10, 0.14, 150.0, 110.0, 0.24, "tri")
	_noise(buf, 0.0, 0.14, 0.14, 0.18, 599)
	return _wav(buf)

func _make_hot_streak() -> AudioStreamWAV:
	var buf := _buf(0.30)
	_tone(buf, 0.0, 0.14, 1046.5, 1318.5, 0.20, "sine")
	_tone(buf, 0.09, 0.19, 1567.98, 1567.98, 0.22, "pluck")
	return _wav(buf)

func _make_shop_open() -> AudioStreamWAV:
	var buf := _buf(0.44)
	# 挂帘开张竹板 + 暖灯铃音
	_tone(buf, 0.00, 0.05, 920.0, 620.0, 0.22, "tri")
	_tone(buf, 0.07, 0.16, 523.25, 523.25, 0.24, "pluck")
	_tone(buf, 0.14, 0.18, 659.25, 659.25, 0.24, "pluck")
	_tone(buf, 0.21, 0.22, 783.99, 783.99, 0.28, "pluck")
	return _wav(buf)

func _make_serve() -> AudioStreamWAV:
	var buf := _buf(0.15)
	_tone(buf, 0.0, 0.05, 1180.0, 760.0, 0.20, "sine")
	_tone(buf, 0.03, 0.10, 660.0, 880.0, 0.22, "pluck")
	return _wav(buf)

func _make_coin() -> AudioStreamWAV:
	var buf := _buf(0.28)
	_tone(buf, 0.00, 0.10, 987.77, 987.77, 0.24, "pluck")
	_tone(buf, 0.06, 0.20, 1318.51, 1318.51, 0.28, "pluck")
	_tone(buf, 0.06, 0.18, 2637.02, 2637.02, 0.09, "sine")
	return _wav(buf)

func _make_buy() -> AudioStreamWAV:
	var buf := _buf(0.20)
	_tone(buf, 0.00, 0.06, 620.0, 520.0, 0.22, "tri")
	_tone(buf, 0.05, 0.14, 932.33, 932.33, 0.24, "pluck")
	return _wav(buf)

func _make_angry() -> AudioStreamWAV:
	var buf := _buf(0.30)
	_tone(buf, 0.00, 0.14, 340.0, 270.0, 0.24, "soft_sq")
	_tone(buf, 0.13, 0.16, 260.0, 185.0, 0.24, "tri")
	return _wav(buf)

func _make_wrong_dish() -> AudioStreamWAV:
	var buf := _buf(0.18)
	_tone(buf, 0.00, 0.07, 320.0, 290.0, 0.24, "tri")
	_tone(buf, 0.08, 0.09, 250.0, 210.0, 0.24, "tri")
	return _wav(buf)

func _make_billiards() -> AudioStreamWAV:
	var buf := _buf(0.14)
	_tone(buf, 0.00, 0.03, 1950.0, 980.0, 0.34, "sine")
	_noise(buf, 0.00, 0.025, 0.25, 0.55, 707)
	_tone(buf, 0.055, 0.03, 1520.0, 820.0, 0.18, "sine")
	return _wav(buf)

func _make_cat_purr() -> AudioStreamWAV:
	var buf := _buf(0.28)
	_tone(buf, 0.00, 0.12, 540.0, 820.0, 0.22, "sine")
	_tone(buf, 0.11, 0.15, 820.0, 620.0, 0.20, "sine")
	_tone(buf, 0.02, 0.20, 1080.0, 1240.0, 0.07, "sine")
	return _wav(buf)

func _make_door() -> AudioStreamWAV:
	var buf := _buf(0.16)
	_noise(buf, 0.0, 0.13, 0.16, 0.14, 808)
	_tone(buf, 0.01, 0.08, 220.0, 150.0, 0.20, "tri")
	_tone(buf, 0.08, 0.06, 180.0, 130.0, 0.14, "tri")
	return _wav(buf)

func _make_footstep() -> AudioStreamWAV:
	var buf := _buf(0.06)
	_tone(buf, 0.0, 0.045, 130.0, 72.0, 0.16, "tri")
	_noise(buf, 0.0, 0.04, 0.10, 0.14, 819)
	return _wav(buf)

func _make_sleep() -> AudioStreamWAV:
	var buf := _buf(0.62)
	_tone(buf, 0.00, 0.24, 659.25, 659.25, 0.18, "sine")
	_tone(buf, 0.14, 0.26, 587.33, 587.33, 0.18, "sine")
	_tone(buf, 0.28, 0.32, 493.88, 493.88, 0.20, "sine")
	_tone(buf, 0.28, 0.32, 329.63, 329.63, 0.14, "sine")
	return _wav(buf)

func _make_stamp() -> AudioStreamWAV:
	var buf := _buf(0.16)
	_tone(buf, 0.0, 0.11, 165.0, 48.0, 0.46, "tri")
	_noise(buf, 0.0, 0.07, 0.28, 0.22, 911)
	_tone(buf, 0.02, 0.08, 440.0, 220.0, 0.14, "sine")
	return _wav(buf)

func _make_ui_click() -> AudioStreamWAV:
	var buf := _buf(0.065)
	_tone(buf, 0.0, 0.045, 760.0, 560.0, 0.20, "tri")
	return _wav(buf)

func _make_ui_switch() -> AudioStreamWAV:
	var buf := _buf(0.055)
	_tone(buf, 0.0, 0.04, 540.0, 690.0, 0.16, "sine")
	return _wav(buf)

func _make_ui_open() -> AudioStreamWAV:
	var buf := _buf(0.12)
	_tone(buf, 0.0, 0.06, 440.0, 523.25, 0.16, "sine")
	_tone(buf, 0.04, 0.07, 587.33, 659.25, 0.16, "sine")
	return _wav(buf)

func _make_ui_close() -> AudioStreamWAV:
	var buf := _buf(0.10)
	_tone(buf, 0.0, 0.08, 523.25, 392.0, 0.16, "sine")
	return _wav(buf)

func _make_tick() -> AudioStreamWAV:
	var buf := _buf(0.04)
	_tone(buf, 0.0, 0.03, 920.0, 740.0, 0.14, "tri")
	return _wav(buf)

func _make_error() -> AudioStreamWAV:
	var buf := _buf(0.16)
	_tone(buf, 0.00, 0.06, 260.0, 220.0, 0.22, "soft_sq")
	_tone(buf, 0.07, 0.08, 210.0, 175.0, 0.22, "soft_sq")
	return _wav(buf)

# ---------------------------------------------------------------------------
# 按需合成的无缝循环环境音
# ---------------------------------------------------------------------------

func _get_ambient(kind: String) -> AudioStreamWAV:
	if _ambients.has(kind):
		return _ambients[kind]
	var stream := _build_ambient(kind)
	_ambients[kind] = stream
	return stream

func _build_ambient(kind: String) -> AudioStreamWAV:
	var dur := 4.0
	var count := int(dur * AMBIENT_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()

	match kind:
		"day":
			# 柔和微风 + 稀疏的温暖田园五声风铃
			var lp := 0.0
			for i in range(count):
				var t := float(i) / AMBIENT_RATE
				var breeze := 0.55 + 0.45 * sin(TAU * t / dur)
				var raw := rng.randf_range(-1.0, 1.0)
				lp += (raw - lp) * 0.035
				buf[i] = lp * 0.28 * breeze
			_loop_chime(buf, dur, 0.6, 587.33, 0.06, AMBIENT_RATE)
			_loop_chime(buf, dur, 2.3, 783.99, 0.05, AMBIENT_RATE)
			_loop_chime(buf, dur, 3.2, 659.25, 0.04, AMBIENT_RATE)
		"rain":
			# 绵密雨丝 + 暖夜低频基底
			var lp := 0.0
			var lp2 := 0.0
			for i in range(count):
				var t := float(i) / AMBIENT_RATE
				var raw := rng.randf_range(-1.0, 1.0)
				lp += (raw - lp) * 0.14
				lp2 += (raw - lp2) * 0.025
				var swell := 0.85 + 0.15 * sin(TAU * t / dur)
				buf[i] = (lp * 0.26 + lp2 * 0.22) * swell
			_loop_drone(buf, dur, 146.83, 0.045, AMBIENT_RATE)
			_loop_drone(buf, dur, 220.00, 0.030, AMBIENT_RATE)
		"night", "menu":
			# 深夜街巷暖灯微嗡 + 极轻虫鸣脉冲
			var lp := 0.0
			for i in range(count):
				var t := float(i) / AMBIENT_RATE
				var raw := rng.randf_range(-1.0, 1.0)
				lp += (raw - lp) * 0.022
				var pulse := pow(maxf(0.0, sin(TAU * 2.0 * t / dur)), 6.0)
				var cricket := sin(TAU * 2640.0 * t) * pulse * (0.014 if kind == "night" else 0.008)
				buf[i] = lp * 0.22 + cricket
			_loop_drone(buf, dur, 130.81, 0.055, AMBIENT_RATE)
			_loop_drone(buf, dur, 196.00, 0.035, AMBIENT_RATE)
			_loop_chime(buf, dur, 1.5, 523.25, 0.045, AMBIENT_RATE)
		_:
			# 室内：温暖炉火低频 + 极柔木屋空气感
			var lp := 0.0
			for i in range(count):
				var t := float(i) / AMBIENT_RATE
				var raw := rng.randf_range(-1.0, 1.0)
				lp += (raw - lp) * 0.03
				var warmth := 0.8 + 0.2 * sin(TAU * 2.0 * t / dur)
				buf[i] = lp * 0.24 * warmth
			_loop_drone(buf, dur, 146.83, 0.05, AMBIENT_RATE)
			_loop_drone(buf, dur, 220.00, 0.03, AMBIENT_RATE)

	# 首尾 120ms 交叉淡化，确保循环零接缝咔哒声
	var fade := mini(int(0.12 * AMBIENT_RATE), count / 4)
	for i in range(fade):
		var alpha := float(i) / float(fade)
		var tail_idx := count - fade + i
		buf[i] = buf[i] * alpha + buf[tail_idx] * (1.0 - alpha)
	return _wav(buf, AMBIENT_RATE, true)

# ---------------------------------------------------------------------------
# 波形基础原语
# ---------------------------------------------------------------------------

func _buf(seconds: float, rate: int = MIX_RATE) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(1, int(seconds * rate)))
	return out

func _tone(buf: PackedFloat32Array, start_sec: float, dur_sec: float,
		freq_a: float, freq_b: float, amp: float, wave: String = "sine", rate: int = MIX_RATE) -> void:
	var start := maxi(0, int(start_sec * rate))
	var length := maxi(1, int(dur_sec * rate))
	var stop := mini(buf.size(), start + length)
	var phase := 0.0
	var attack := maxf(1.0, minf(float(length) * 0.12, 0.006 * rate))
	for i in range(start, stop):
		var local := float(i - start)
		var progress := local / float(length)
		var freq := lerpf(freq_a, freq_b, progress)
		phase += TAU * freq / float(rate)
		var sample := 0.0
		match wave:
			"tri":
				var p := fposmod(phase / TAU, 1.0)
				sample = 1.0 - 4.0 * absf(p - 0.5)
			"soft_sq":
				sample = (sin(phase) + 0.30 * sin(phase * 3.0) + 0.12 * sin(phase * 5.0)) * 0.78
			"pluck":
				var overtone := exp(-progress * 6.5)
				sample = (sin(phase) + 0.35 * overtone * sin(phase * 2.0) + 0.15 * overtone * sin(phase * 3.0)) * 0.78
			_:
				sample = sin(phase)
		var env := minf(1.0, local / attack) * pow(1.0 - progress, 1.8)
		buf[i] += sample * amp * env

func _noise(buf: PackedFloat32Array, start_sec: float, dur_sec: float,
		amp: float, cutoff: float, seed_val: int, rate: int = MIX_RATE) -> void:
	var start := maxi(0, int(start_sec * rate))
	var length := maxi(1, int(dur_sec * rate))
	var stop := mini(buf.size(), start + length)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp := 0.0
	var attack := maxf(1.0, 0.004 * rate)
	for i in range(start, stop):
		var local := float(i - start)
		var progress := local / float(length)
		lp += (rng.randf_range(-1.0, 1.0) - lp) * cutoff
		var env := minf(1.0, local / attack) * pow(1.0 - progress, 1.6)
		buf[i] += lp * amp * env

func _loop_drone(buf: PackedFloat32Array, dur: float, target_freq: float, amp: float, rate: int) -> void:
	# 把频率对齐到循环周期的整数倍，保证无缝相位连续
	var cycles := maxf(1.0, roundf(target_freq * dur))
	var count := buf.size()
	for i in range(count):
		var u := float(i) / float(count)
		var swell := 0.75 + 0.25 * sin(TAU * u)
		buf[i] += sin(TAU * cycles * u) * amp * swell

func _loop_chime(buf: PackedFloat32Array, dur: float, start_sec: float, freq: float, amp: float, rate: int) -> void:
	var start := int(start_sec * rate)
	var length := int(0.85 * rate)
	var count := buf.size()
	for k in range(length):
		var progress := float(k) / float(length)
		var t := float(k) / float(rate)
		var env := minf(1.0, float(k) / (0.015 * rate)) * exp(-progress * 4.2)
		var sample := (sin(TAU * freq * t) + 0.22 * sin(TAU * freq * 2.0 * t) * exp(-progress * 6.0)) * amp * env
		buf[(start + k) % count] += sample

func _wav(samples: PackedFloat32Array, rate: int = MIX_RATE, loop: bool = false) -> AudioStreamWAV:
	var count := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var clipped := clampf(samples[i], -0.98, 0.98)
		bytes.encode_s16(i * 2, clampi(roundi(clipped * 32767.0), -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = count
	return stream
