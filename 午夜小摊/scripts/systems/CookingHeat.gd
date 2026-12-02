extends RefCounted
## 可存档的游标、双动作和稳火逻辑，独立于 UI 和动画。

const BURNT := -1
const STANDARD := 0
const PERFECT := 2
const GOLD_HOLD_SECONDS := 1.5
const STANDARD_HALF_WIDTH := 0.22
const FLIP_LOCK := 0.30
const TAP_SECONDS := 0.24
const STEER_SPEED := 0.50

enum Action { NONE, FLIPPED, FINISHED }

var style := "grill"
var cursor := 0.07
var direction := 1.0
var stage := 0
var grade := STANDARD
var lock := 0.38
var base_gold_width := 0.11
var preparation_scale := 1.0
var hot := false
var legacy := false

var held := false
var held_seconds := 0.0
var gold_seconds := 0.0

func begin(cook_style: String, has_bonus: bool, width: float, scale: float = 1.0) -> void:
	style = cook_style
	hot = has_bonus
	base_gold_width = width
	preparation_scale = scale
	legacy = false
	cursor = 0.07
	direction = 1.0
	stage = 0
	grade = STANDARD
	lock = 0.38 * preparation_scale
	cancel_hold()

func gold_half_width() -> float:
	var bonus := 0.08 if hot else 0.0
	return clampf((base_gold_width + bonus) * 0.5, 0.005, STANDARD_HALF_WIDTH - 0.01)

func sweep_speed() -> float:
	return (0.57 if hot else 0.79) / preparation_scale

func gold_hold_target() -> float:
	return GOLD_HOLD_SECONDS * preparation_scale

func grade_at(value: float) -> int:
	var distance := absf(value - 0.5)
	if distance <= gold_half_width():
		return PERFECT
	if distance <= STANDARD_HALF_WIDTH:
		return STANDARD
	return BURNT

func press() -> Action:
	if legacy or lock > 0.0:
		return Action.NONE
	if style == "pot":
		if not held:
			held = true
			held_seconds = 0.0
			gold_seconds = 0.0
		return Action.NONE
	var hit := grade_at(cursor)
	if stage == 0:
		stage = 1
		grade = hit
		cursor = 0.07
		direction = 1.0
		lock = FLIP_LOCK * preparation_scale
		return Action.FLIPPED
	grade = mini(grade, hit)
	return Action.FINISHED

func release() -> bool:
	if not held:
		return false
	var tapped := held_seconds < TAP_SECONDS * preparation_scale
	if tapped:
		grade = grade_at(cursor)
	cancel_hold()
	return tapped

func cancel_hold() -> void:
	held = false
	held_seconds = 0.0
	gold_seconds = 0.0

func advance(delta: float) -> bool:
	if legacy:
		return false
	var active_time := maxf(0.0, delta - lock)
	lock = maxf(0.0, lock - delta)
	if held:
		held_seconds += active_time
		var steer := STEER_SPEED / preparation_scale
		var until_gold := maxf(0.0, absf(cursor - 0.5) - gold_half_width()) / steer
		cursor = move_toward(cursor, 0.5, active_time * steer)
		gold_seconds += maxf(0.0, active_time - until_gold)
		if gold_seconds >= gold_hold_target():
			grade = PERFECT
			cancel_hold()
			return true
	else:
		var phase := cursor if direction > 0.0 else 2.0 - cursor
		phase = fposmod(phase + active_time * sweep_speed(), 2.0)
		direction = 1.0 if phase < 1.0 else -1.0
		cursor = 1.0 - absf(phase - 1.0)
	return false

func to_save_dict() -> Dictionary:
	return {
		"cursor": cursor, "direction": direction, "stage": stage,
		"grade": grade, "lock": lock, "hot": hot, "legacy": legacy,
	}

func restore(data: Dictionary, cook_style: String, width: float, scale: float = 1.0) -> void:
	begin(cook_style, bool(data.get("hot", false)), width, scale)
	legacy = bool(data.get("legacy", data.is_empty()))
	cursor = clampf(float(data.get("cursor", 0.07)), 0.0, 1.0)
	direction = 1.0 if float(data.get("direction", 1.0)) >= 0.0 else -1.0
	stage = clampi(int(data.get("stage", 0)), 0, 1)
	grade = clampi(int(data.get("grade", STANDARD)), BURNT, PERFECT)
	lock = maxf(0.0, float(data.get("lock", 0.0)))
