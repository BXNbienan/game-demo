extends Area2D
## 有效范围由 Area2D 维护。显示决定交给同一房间的 ProximityPrompts。

const Retro := preload("res://scripts/ui/ChineseRetroTheme.gd")

@export var caption := "[E] 互动"
@export var bubble_offset := Vector2(0, -29)
@export var player: CharacterBody2D

@onready var capsule: PanelContainer = $Capsule
@onready var label: Label = $Capsule/Content/Label
@onready var key_label: Label = $Capsule/Content/Key/KeyLabel
@onready var area_shape: CollisionShape2D = $CollisionShape2D

var condition: Callable
var caption_provider: Callable
var interact: Callable
var _player_inside := false
var _shown := false
var _motion: Tween
var _rest := Vector2.ZERO
var _shown_caption := ""

func _ready() -> void:
	Retro.apply_to_root(capsule)
	capsule.add_theme_stylebox_override("panel", Retro.box("prompt"))
	$Capsule/Content/Key.add_theme_stylebox_override("panel", Retro.box("seal_key"))
	refresh_caption()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	capsule.hide()

func _on_body_entered(body: Node2D) -> void:
	if body == player:
		_player_inside = true

func _on_body_exited(body: Node2D) -> void:
	if body == player:
		_player_inside = false

func candidate() -> bool:
	if not _player_inside or not is_instance_valid(player):
		return false
	# Area2D 的进入事件包含角色碰撞体的边缘；枢轴检查让提示和实际交互半径一致。
	var point := area_shape.to_local(player.global_position)
	var reach := area_shape.shape
	if reach is CircleShape2D and point.length_squared() > reach.radius * reach.radius:
		return false
	if reach is RectangleShape2D and not Rect2(-reach.size * 0.5, reach.size).has_point(point):
		return false
	return not condition.is_valid() or bool(condition.call())

func refresh_caption() -> void:
	var next := String(caption_provider.call()) if caption_provider.is_valid() else caption
	if next == _shown_caption and capsule.size != Vector2.ZERO:
		return
	_shown_caption = next
	var key_end := next.find("]")
	if next.begins_with("[") and key_end > 1:
		key_label.text = next.substr(1, key_end - 1)
		label.text = next.substr(key_end + 1).strip_edges()
	else:
		key_label.text = "E"
		label.text = next
	_reset_layout()
	if _shown:
		capsule.position.x = _rest.x

func _reset_layout() -> void:
	capsule.reset_size()
	var body_size := capsule.get_combined_minimum_size()
	_rest = (bubble_offset - Vector2(body_size.x * 0.5, body_size.y)).round()

func show_prompt() -> void:
	if _shown:
		return
	_shown = true
	_stop_motion()
	refresh_caption()
	_reset_layout()
	capsule.position = _rest + Vector2(0, 3)
	capsule.modulate.a = 0.0
	capsule.show()
	_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion.tween_property(capsule, "position", _rest, 0.16)
	_motion.tween_property(capsule, "modulate:a", 1.0, 0.16)

func hide_prompt(immediate: bool = false) -> void:
	if not _shown and not immediate:
		return
	_shown = false
	_stop_motion()
	if immediate:
		capsule.hide()
		return
	_motion = create_tween().set_parallel(true)
	_motion.tween_property(capsule, "position", _rest + Vector2(0, 2), 0.14)
	_motion.tween_property(capsule, "modulate:a", 0.0, 0.14)
	_motion.chain().tween_callback(capsule.hide)

func _stop_motion() -> void:
	if _motion != null:
		_motion.kill()
