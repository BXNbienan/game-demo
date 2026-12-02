extends Node2D
## 像素风格的世界空间手感反馈层（农田尘土水花、收获飘字、收钱金币、猫咪爱心、轻微镜头震动）。
## 空闲时不触发重绘；切房时自动清空，不修改任何游戏数据。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _had_visuals := false
var _shake_tween: Tween

func _ready() -> void:
	z_index = 12
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func clear() -> void:
	_particles.clear()
	_rings.clear()
	_popups.clear()
	if _had_visuals:
		_had_visuals = false
		queue_redraw()

func _process(delta: float) -> void:
	if _particles.is_empty() and _rings.is_empty() and _popups.is_empty():
		if _had_visuals:
			_had_visuals = false
			queue_redraw()
		return

	_had_visuals = true
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p.age = float(p.age) + delta
		if float(p.age) >= float(p.life):
			_particles.remove_at(i)
			continue
		var vel: Vector2 = p.vel
		vel.y += float(p.gravity) * delta
		p.vel = vel
		p.pos = Vector2(p.pos) + vel * delta

	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r.age = float(r.age) + delta
		if float(r.age) >= float(r.life):
			_rings.remove_at(i)

	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop.age = float(pop.age) + delta
		if float(pop.age) >= float(pop.life):
			_popups.remove_at(i)
			continue
		pop.pos = Vector2(pop.pos) + Vector2(0, -14.0 * delta)

	queue_redraw()

# ---------------------------------------------------------------------------
# 农田反馈
# ---------------------------------------------------------------------------

func spawn_hoe(world_pos: Vector2) -> void:
	var colors := [Color("#8b6142"), Color("#6e4b32"), Color("#a87d56"), Color("#563b28")]
	for i in range(7):
		var angle := randf_range(-PI * 0.88, -PI * 0.12)
		var speed := randf_range(20.0, 44.0)
		_add_particle(world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-2.0, 2.0)),
			Vector2(cos(angle), sin(angle)) * speed, 125.0,
			2 if i % 2 == 0 else 1, colors[i % colors.size()], randf_range(0.24, 0.38))
	_add_ring(world_pos, Vector2(6, 4), Vector2(14, 10), Color("#c99e71"), 0.22)

func spawn_water(world_pos: Vector2) -> void:
	var colors := [Color("#7bc5d4"), Color("#a8e5f0"), Color("#5196ab")]
	for i in range(8):
		var angle := randf_range(-PI * 0.9, -PI * 0.1)
		var speed := randf_range(18.0, 42.0)
		_add_particle(world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-2.0, 2.0)),
			Vector2(cos(angle), sin(angle)) * speed, 115.0,
			2 if i < 4 else 1, colors[i % colors.size()], randf_range(0.26, 0.44))
	_add_ring(world_pos, Vector2(6, 5), Vector2(15, 13), Color("#90d7e3"), 0.28)

func spawn_refill(world_pos: Vector2) -> void:
	var colors := [Color("#87d7e6"), Color("#d2f7ff"), Color("#4f8fa3")]
	for i in range(10):
		var angle := -PI * 0.5 + randf_range(-1.1, 1.1)
		var speed := randf_range(24.0, 50.0)
		_add_particle(world_pos + Vector2(randf_range(-5.0, 5.0), -6.0),
			Vector2(cos(angle), sin(angle)) * speed, 110.0,
			2, colors[i % colors.size()], randf_range(0.32, 0.52))
	_add_ring(world_pos + Vector2(0, -4), Vector2(8, 5), Vector2(24, 12), Color("#9ee3f0"), 0.34)

func spawn_plant(world_pos: Vector2, crop_color: Color) -> void:
	var colors := [crop_color.lightened(0.25), Color("#95c76d"), Color("#d9b67e")]
	for i in range(6):
		var angle := randf_range(-PI * 0.85, -PI * 0.15)
		var speed := randf_range(12.0, 28.0)
		_add_particle(world_pos + Vector2(randf_range(-3.0, 3.0), -1.0),
			Vector2(cos(angle), sin(angle)) * speed, 85.0,
			2 if i < 2 else 1, colors[i % colors.size()], randf_range(0.22, 0.36))

func spawn_harvest(world_pos: Vector2, crop_color: Color, label: String) -> void:
	var colors := [crop_color, crop_color.lightened(0.35), Retro.GOLD_TEXT, Color("#b8e69a")]
	for i in range(10):
		var angle := randf_range(-PI * 0.92, -PI * 0.08)
		var speed := randf_range(24.0, 54.0)
		_add_particle(world_pos + Vector2(randf_range(-3.0, 3.0), -3.0),
			Vector2(cos(angle), sin(angle)) * speed, 105.0,
			2, colors[i % colors.size()], randf_range(0.34, 0.54))
	if not label.is_empty():
		_add_popup(world_pos + Vector2(0, -10), label, Retro.GOLD_TEXT, 0.85, 8)

func spawn_sprinkler(world_pos: Vector2) -> void:
	# 短暂闪现 3×3 灌溉范围，直观提示覆盖区域
	_add_ring(world_pos, Vector2(18, 18), Vector2(48, 48), Color("#8fd8e6"), 0.52)
	spawn_water(world_pos)

# ---------------------------------------------------------------------------
# 店内与街面反馈
# ---------------------------------------------------------------------------

func spawn_serve(world_pos: Vector2) -> void:
	for i in range(5):
		_add_particle(world_pos + Vector2(randf_range(-5.0, 5.0), -4.0),
			Vector2(randf_range(-8.0, 8.0), randf_range(-24.0, -14.0)), -4.0,
			2, Color("#f4ead6"), randf_range(0.38, 0.58), "steam")
	spawn_sparkles(world_pos + Vector2(0, -4), Retro.GOLD_TEXT, 5)

func spawn_coin_burst(world_pos: Vector2, reward: int, combo: int = 1) -> void:
	var count := mini(12, 5 + combo * 2)
	for i in range(count):
		var angle := randf_range(-PI * 0.85, -PI * 0.15)
		var speed := randf_range(26.0, 58.0)
		_add_particle(world_pos + Vector2(randf_range(-4.0, 4.0), -10.0),
			Vector2(cos(angle), sin(angle)) * speed, 130.0,
			2, Retro.GOLD if i % 2 == 0 else Retro.GOLD_TEXT, randf_range(0.38, 0.62), "coin")
	_add_popup(world_pos + Vector2(0, -18), "+¥%d" % reward, Retro.GOLD_TEXT, 0.95, 9)
	if combo >= 2:
		_add_popup(world_pos + Vector2(0, -29), "连击 ×%d!" % combo, Color("#ffb26b"), 1.05, 8)

func spawn_angry(world_pos: Vector2) -> void:
	var colors := [Color("#d9534f"), Color("#f08c7a"), Color("#ffcfc2")]
	for i in range(7):
		var angle := randf_range(-PI * 0.85, -PI * 0.15)
		var speed := randf_range(16.0, 36.0)
		_add_particle(world_pos + Vector2(randf_range(-4.0, 4.0), -16.0),
			Vector2(cos(angle), sin(angle)) * speed, 30.0,
			2, colors[i % colors.size()], randf_range(0.36, 0.56))

func spawn_hearts(world_pos: Vector2, count: int = 3) -> void:
	for i in range(count):
		var spread := (float(i) - float(count - 1) * 0.5) * 6.0
		_add_particle(world_pos + Vector2(spread, -18.0 - randf_range(0.0, 4.0)),
			Vector2(spread * 1.1, randf_range(-24.0, -16.0)), -3.0,
			3, Color("#eb6a7a") if i % 2 == 0 else Color("#ff9aa6"), randf_range(0.62, 0.85), "heart")

func spawn_sparkles(world_pos: Vector2, color: Color = Retro.GOLD_TEXT, count: int = 7) -> void:
	for i in range(count):
		var angle := (TAU * float(i) / float(maxi(1, count))) + randf_range(-0.3, 0.3)
		var speed := randf_range(16.0, 38.0)
		_add_particle(world_pos + Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0)),
			Vector2(cos(angle), sin(angle)) * speed, 24.0,
			2 if i % 2 == 0 else 1, color if i % 2 == 0 else Color.WHITE, randf_range(0.30, 0.48))

func spawn_billiards(world_pos: Vector2) -> void:
	for i in range(6):
		var angle := randf_range(0.0, TAU)
		var speed := randf_range(18.0, 42.0)
		_add_particle(world_pos, Vector2(cos(angle), sin(angle)) * speed, 15.0,
			1, Color("#fff7e2") if i % 2 == 0 else Color("#b6e0d4"), randf_range(0.18, 0.30))

func spawn_footstep(world_pos: Vector2, tint: Color = Color("#cbb998")) -> void:
	for i in range(2):
		_add_particle(world_pos + Vector2(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0)),
			Vector2(randf_range(-8.0, 8.0), randf_range(-10.0, -4.0)), 18.0,
			1, tint, randf_range(0.16, 0.26))

func punch_camera(camera: Camera2D, strength: float = 1.4, duration: float = 0.14) -> void:
	if not is_instance_valid(camera):
		return
	if _shake_tween != null and _shake_tween.is_running():
		_shake_tween.kill()
		camera.offset = Vector2.ZERO
	_shake_tween = create_tween()
	var step := duration / 4.0
	var s := strength
	for offset in [Vector2(s, -s * 0.6), Vector2(-s * 0.8, s * 0.5), Vector2(s * 0.4, 0.0), Vector2.ZERO]:
		_shake_tween.tween_property(camera, "offset", offset, step)

# ---------------------------------------------------------------------------
# 绘制
# ---------------------------------------------------------------------------

func _add_particle(pos: Vector2, vel: Vector2, gravity: float, pixel_size: int,
		color: Color, life: float, kind: String = "rect") -> void:
	if _particles.size() >= 120:
		_particles.pop_front()
	_particles.append({
		"pos": pos, "vel": vel, "gravity": gravity,
		"size": pixel_size, "color": color, "age": 0.0, "life": life, "kind": kind,
	})

func _add_ring(pos: Vector2, start_size: Vector2, end_size: Vector2, color: Color, life: float) -> void:
	_rings.append({
		"pos": pos, "start": start_size, "end": end_size, "color": color, "age": 0.0, "life": life,
	})

func _add_popup(pos: Vector2, text: String, color: Color, life: float, font_size: int = 8) -> void:
	_popups.append({
		"pos": pos, "text": text, "color": color, "age": 0.0, "life": life, "size": font_size,
	})

func _draw() -> void:
	for r: Dictionary in _rings:
		var t := clampf(float(r.age) / float(r.life), 0.0, 1.0)
		var cur_size: Vector2 = Vector2(r.start).lerp(Vector2(r.end), 1.0 - pow(1.0 - t, 2.0))
		var alpha := (1.0 - t) * 0.85
		var rect := Rect2((Vector2(r.pos) - cur_size * 0.5).round(), cur_size.round())
		draw_rect(rect, Color(r.color, alpha), false, 1.0)

	for p: Dictionary in _particles:
		var t := clampf(float(p.age) / float(p.life), 0.0, 1.0)
		var alpha := 1.0 - t * t
		var pt := Vector2(p.pos).round()
		var col := Color(p.color, alpha)
		var kind := String(p.kind)
		if kind == "heart":
			_draw_heart(pt, col)
		elif kind == "coin":
			draw_rect(Rect2(pt - Vector2(1, 1), Vector2(3, 3)), Color(Retro.OUTLINE, alpha * 0.85))
			draw_rect(Rect2(pt, Vector2(2, 2)), col)
			draw_rect(Rect2(pt, Vector2(1, 1)), Color(Color.WHITE, alpha * 0.75))
		elif kind == "steam":
			var s := float(p.size)
			draw_rect(Rect2(pt, Vector2(s, s + 1.0)), Color(p.color, alpha * 0.65))
		else:
			var s := float(p.size)
			draw_rect(Rect2(pt, Vector2(s, s)), col)

	if not _popups.is_empty():
		var font := Retro.font_for(self)
		for pop: Dictionary in _popups:
			var t := clampf(float(pop.age) / float(pop.life), 0.0, 1.0)
			var alpha := 1.0 if t < 0.65 else clampf(1.0 - (t - 0.65) / 0.35, 0.0, 1.0)
			var label := String(pop.text)
			var fsize := int(pop.size)
			var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize).x
			var pt := (Vector2(pop.pos) - Vector2(w * 0.5, 0.0)).round()
			draw_string(font, pt + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, Color(Retro.OUTLINE, alpha * 0.9))
			draw_string(font, pt, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, Color(pop.color, alpha))

func _draw_heart(p: Vector2, color: Color) -> void:
	# 5×4 像素爱心
	draw_rect(Rect2(p + Vector2(-2, -1), Vector2(2, 2)), color)
	draw_rect(Rect2(p + Vector2(1, -1), Vector2(2, 2)), color)
	draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 2)), color)
	draw_rect(Rect2(p + Vector2(0, 2), Vector2(1, 1)), color)
