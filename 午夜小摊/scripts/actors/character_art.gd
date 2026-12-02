extends RefCounted
## 共用像素小人绘制。原点在鞋底，步态保持腿与髋部连接。

const OUTLINE := Color("#34343e")

static func box(c: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)

static func paint(
	c: CanvasItem,
	facing: String,
	walking: bool,
	walk_phase: float,
	coat: Color,
	hair: Color,
	skin: Color,
	farmer: bool = false,
	seated: bool = false,
	idle_clock: float = 0.0,
	draw_shadow: bool = true
) -> void:
	var side := facing == "left" or facing == "right"
	var phase := floori(fposmod(walk_phase, 1.0) * 6.0)
	var stride: int = [0, 2, 3, 0, -2, -3][phase] if walking else 0
	var bob := -1 if walking and (phase == 1 or phase == 4) else 0
	var arm := clampi(stride, -1, 1)

	var blink := false
	if not walking and not seated:
		var blink_cycle := fposmod(idle_clock, 3.8)
		blink = blink_cycle > 3.62 and blink_cycle < 3.78

	# 影子
	if draw_shadow:
		box(c, -7, -1, 14, 2, Color(0.12, 0.18, 0.17, 0.28))
		box(c, -5, -2, 10, 3, Color(0.12, 0.18, 0.17, 0.20))

	if not seated:
		# One foot stays planted. The other clears the ground by one pixel.
		var left_lift := 1 if walking and phase >= 1 and phase <= 2 else 0
		var right_lift := 1 if walking and phase >= 4 else 0
		if side:
			var sign_x := -1 if facing == "left" else 1
			_draw_leg(c, 0, -stride * sign_x, left_lift, bob, Color("#3d4e63"), sign_x)
			_draw_leg(c, 0, stride * sign_x, right_lift, bob, Color("#586b7d"), sign_x)
		else:
			_draw_leg(c, -3, -3, left_lift, bob, Color("#3d4e63"), 0)
			_draw_leg(c, 2, 2, right_lift, bob, Color("#586b7d"), 0)

	# 身体（短一点的外衣，让腿露出来）
	box(c, -6, -18 + bob, 12, 10, OUTLINE)
	box(c, -5, -18 + bob, 10, 9, coat)
	box(c, -4, -17 + bob, 3, 8, coat.lightened(0.18))
	box(c, 3, -16 + bob, 2, 8, coat.darkened(0.20))
	# 手臂与腿反相摆动
	box(c, -7, -16 + bob + arm, 2, 7, coat.darkened(0.1))
	box(c, 5, -16 + bob - arm, 2, 7, coat.darkened(0.1))
	box(c, -7, -10 + bob + arm, 2, 2, skin)
	box(c, 5, -10 + bob - arm, 2, 2, skin)

	if farmer and facing != "up":
		box(c, -3, -17 + bob, 6, 9, Color("#f4dcac"))
		box(c, -4, -11 + bob, 8, 3, Color("#dcb77d"))
		box(c, -2, -13 + bob, 4, 3, Color("#a77956"))
	elif facing != "up":
		box(c, 0, -16 + bob, 1, 7, coat.darkened(0.3))
		box(c, 1, -14 + bob, 1, 1, Color("#ffe0a0"))

	# 头
	box(c, -5, -29 + bob, 10, 12, OUTLINE)
	box(c, -6, -26 + bob, 12, 7, hair)
	box(c, -4, -26 + bob, 9, 8, skin)
	box(c, -3, -24 + bob, 7, 4, skin.lightened(0.12))
	box(c, 3, -23 + bob, 2, 4, skin.darkened(0.16))
	box(c, -5, -29 + bob, 10, 5, hair)
	box(c, -4, -28 + bob, 5, 2, hair.lightened(0.18))
	box(c, -5, -25 + bob, 2, 5, hair)

	if facing == "up":
		box(c, -5, -27 + bob, 10, 9, hair)
		box(c, -3, -25 + bob, 6, 4, hair.lightened(0.12))
	elif facing == "down":
		if blink:
			box(c, -2, -23 + bob, 2, 1, OUTLINE)
			box(c, 2, -23 + bob, 2, 1, OUTLINE)
		else:
			box(c, -2, -23 + bob, 1, 2, OUTLINE)
			box(c, 2, -23 + bob, 1, 2, OUTLINE)
		box(c, -3, -20 + bob, 2, 1, Color("#d88f7c"))
		box(c, 3, -20 + bob, 1, 1, Color("#d88f7c"))
	elif facing == "left":
		if blink:
			box(c, -5, -23 + bob, 2, 1, OUTLINE)
		else:
			box(c, -5, -23 + bob, 1, 2, OUTLINE)
		box(c, -6, -21 + bob, 2, 2, skin)
		box(c, 2, -26 + bob, 3, 7, hair)
	else:
		if blink:
			box(c, 4, -23 + bob, 2, 1, OUTLINE)
		else:
			box(c, 4, -23 + bob, 1, 2, OUTLINE)
		box(c, 5, -21 + bob, 2, 2, skin)
		box(c, -5, -26 + bob, 3, 7, hair)

	if farmer:
		box(c, -5, -33 + bob, 10, 4, Color("#b68b4f"))
		box(c, -4, -34 + bob, 8, 3, Color("#e8c77d"))
		box(c, -5, -30 + bob, 10, 2, Color("#8d6847"))
		box(c, -8, -29 + bob, 16, 2, Color("#deb76d"))
		box(c, -7, -29 + bob, 12, 1, Color("#ffe1a0"))
static func _draw_leg(c: CanvasItem, hip_x: int, foot_x: int, lift: int, bob: int, cloth: Color, direction: int) -> void:
	var knee_x := roundi((hip_x + foot_x) * 0.5)
	box(c, hip_x - 1, -12 + bob, 3, 5, cloth)
	box(c, mini(hip_x, knee_x) - 1, -9, absi(hip_x - knee_x) + 3, 3, cloth)
	box(c, mini(knee_x, foot_x) - 1, -7, absi(knee_x - foot_x) + 3, 3, cloth)
	box(c, foot_x - 1, -5 - lift, 3, 3, cloth)
	var shoe_x := foot_x - 2 + direction
	box(c, shoe_x, -3 - lift, 5, 3, Color("#443027"))
	box(c, shoe_x + 1, -3 - lift, 3, 1, Color("#8b6545"))
