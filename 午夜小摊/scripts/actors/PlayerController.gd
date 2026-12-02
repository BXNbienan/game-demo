extends CharacterBody2D

## Emitted after collision resolution, including an outward step against a map edge.
signal movement_step(direction: Vector2)

const ROWS := ["down", "up", "right", "left"]
const FRAME_SIZE := Vector2i(64, 64)
const FRAMES_PER_ROW := 4
const WALK_FPS := 8.0
const IDLE_FPS := 2.0
const IDLE_DURATIONS := [1.6, 1.0, 1.4, 1.0]
const IDLE_LIFT_PIXELS := [0, 1, 2, 1]
const DEFAULT_IDLE_SHEET := preload("res://assets/sprites/player_idle.png")
const FACE_AXIS_RATIO := 1.15
const CARRY_OFFSETS := {
	"down": Vector2(0, -9),
	"up": Vector2(0, -31),
	"right": Vector2(9, -13),
	"left": Vector2(-9, -13),
}

@export var speed: float = 78.0
@export var player_sheet: Texture2D = preload("res://assets/sprites/player_sheet.png")
@export var idle_sheet: Texture2D = DEFAULT_IDLE_SHEET
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var carry_anchor: Node2D = $CarryAnchor
@onready var _game: Node2D = owner

var facing_name := "down"
var is_walking := false
var _last_step_frame := -1

func _ready() -> void:
	sprite.sprite_frames = build_sprite_frames(player_sheet, idle_sheet)
	_update_animation()
	_update_carry_pose()

func bind_game(game: Node2D) -> void:
	_game = game
	carry_anchor.bind_game(game)

static func build_sprite_frames(sheet: Texture2D, standing_sheet: Texture2D = DEFAULT_IDLE_SHEET) -> SpriteFrames:
	var frames := SpriteFrames.new()
	for row in range(ROWS.size()):
		var idle := StringName("idle_" + ROWS[row])
		var walk := StringName("walk_" + ROWS[row])
		frames.add_animation(idle)
		frames.set_animation_loop(idle, true)
		frames.set_animation_speed(idle, IDLE_FPS)
		frames.add_animation(walk)
		frames.set_animation_loop(walk, true)
		frames.set_animation_speed(walk, WALK_FPS)
		for col in range(FRAMES_PER_ROW):
			frames.add_frame(walk, _cell_texture(sheet, col, row))
			frames.add_frame(idle, _cell_texture(standing_sheet, col, row), IDLE_DURATIONS[col])
	frames.remove_animation(&"default")
	return frames

static func _cell_texture(sheet: Texture2D, col: int, row: int) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = sheet
	tile.region = Rect2(Vector2(Vector2i(col, row) * FRAME_SIZE), Vector2(FRAME_SIZE))
	tile.filter_clip = true
	return tile

func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO
	if _game == null or not _game.has_method("is_player_input_blocked") or not _game.is_player_input_blocked():
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

	var displacement := get_position_delta()
	is_walking = direction != Vector2.ZERO and displacement.length_squared() > 0.01
	if direction != Vector2.ZERO:
		_face_motion(displacement if is_walking else direction)
	_update_animation()
	_update_carry_pose()
	_update_footstep()
	if direction != Vector2.ZERO:
		movement_step.emit(direction)

func _update_footstep() -> void:
	if not is_walking:
		_last_step_frame = -1
		return
	var frame := sprite.frame
	if frame == _last_step_frame:
		return
	_last_step_frame = frame
	if frame != 1 and frame != 3:
		return
	var audio := get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("footstep", randf_range(0.9, 1.1), -10.5, 140)
	if _game != null and _game.get("juice") != null:
		var room := String(_game.get("room"))
		if room == "farm":
			_game.juice.spawn_footstep(global_position + Vector2(0, 2), Color("#c2be8a"))
		elif room == "market":
			_game.juice.spawn_footstep(global_position + Vector2(0, 2), Color("#8c95a6"))

func _face_motion(motion: Vector2) -> void:
	var horizontal := absf(motion.x)
	var vertical := absf(motion.y)
	# Keep the current axis near a diagonal to prevent rapid changes.
	var prefers_horizontal := facing_name in ["left", "right"]
	if horizontal > vertical * FACE_AXIS_RATIO or (prefers_horizontal and horizontal >= vertical / FACE_AXIS_RATIO):
		facing_name = "right" if motion.x > 0.0 else "left"
	else:
		facing_name = "down" if motion.y > 0.0 else "up"

func _update_animation() -> void:
	var mode := "walk_" if is_walking else "idle_"
	var next := StringName(mode + facing_name)
	if sprite.animation == next:
		return
	var keep_step := is_walking and String(sprite.animation).begins_with("walk_")
	var frame := sprite.frame
	var progress := sprite.frame_progress
	sprite.play(next)
	if keep_step:
		sprite.set_frame_and_progress(frame, progress)

func _update_carry_pose() -> void:
	var point: Vector2 = CARRY_OFFSETS[facing_name]
	if is_walking:
		point.y += sin((float(sprite.frame) + sprite.frame_progress) * PI) * 1.1
	else:
		point.y -= IDLE_LIFT_PIXELS[sprite.frame] * sprite.scale.y
	carry_anchor.position = point
	# Front stays at the player's WorldYSort level, behind the nearest foreground props.
	carry_anchor.z_index = -1 if facing_name == "up" else 0
