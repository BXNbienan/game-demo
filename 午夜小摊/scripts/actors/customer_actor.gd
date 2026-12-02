extends Node2D

const CharacterArt := preload("res://scripts/actors/character_art.gd")
const COATS := [Color("#6f91a3"), Color("#8c7ba3"), Color("#bc8059"), Color("#547f70"), Color("#b85a58")]
const HAIR := [Color("#302a3d"), Color("#4a3234"), Color("#322b28"), Color("#262b39"), Color("#5d3a2c")]
const SKIN := [Color("#e4b38f"), Color("#d7a17e"), Color("#edc09a"), Color("#c98f70"), Color("#e8b18b")]

var _guest: Dictionary = {}
var _target := false
var _walk_clock := 0.0
var _body_lift := 0.0

func display(guest: Dictionary, target: bool) -> void:
	_guest = guest
	_target = target
	position = guest.position
	modulate.a = 1.0 if float(guest.door_time) < 0.0 or guest.location != NightOrderManager.Location.STREET_WALKING \
		else float(guest.door_time) / 0.24
	queue_redraw()

func _process(delta: float) -> void:
	_walk_clock += delta

func _draw() -> void:
	if _guest.is_empty():
		return
	var walking: bool = not _guest.route.is_empty()
	var seated: bool = _guest.arrived and _guest.seat_id >= 0 and not _guest.get("leaving", false)
	var look := String(_guest.facing)
	var seed_index := posmod(int(_guest.appearance_seed), COATS.size())
	draw_set_transform(Vector2(0, roundf(_body_lift)))
	CharacterArt.paint(self, look, walking, _walk_clock * 2.7,
		COATS[seed_index], HAIR[seed_index], SKIN[seed_index], false, seated, _walk_clock, false)
	draw_set_transform(Vector2.ZERO)
