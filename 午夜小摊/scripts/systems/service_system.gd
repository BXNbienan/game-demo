extends Node
## Street entrance and shift clock. The old window queue no longer owns orders.

const DOOR_FADE := 0.24
const L := preload("res://scripts/world/OutdoorMapLayout.gd")

@onready var game: Node2D = get_parent()

func start_street_walk(guest: Dictionary) -> void:
	var door: Vector2 = game.night_street.shop_door_position()
	guest.position = L.CUSTOMER_ENTRY
	guest.facing = "left"
	guest.door_time = -1.0
	guest.route = [Vector2(door.x, L.CUSTOMER_LANE_Y), door]

func advance_street_walk(guest: Dictionary, delta: float) -> void:
	if float(guest.door_time) < 0.0:
		if NightOrderManager.walk_route(guest, NightOrderManager.WALK_SPEED * delta):
			guest.door_time = DOOR_FADE
		return
	guest.door_time = maxf(0.0, float(guest.door_time) - delta)
	if float(guest.door_time) == 0.0:
		NightOrderManager.add_indoor_customer(int(guest.id))

func tick_night_clock(delta: float) -> void:
	game.game_minute_fraction += delta * 5.0
	var minutes := int(game.game_minute_fraction)
	if minutes == 0:
		return
	game.game_minute_fraction -= minutes
	var elapsed := posmod(game.game_time_minutes - GameData.NIGHT_OPEN_MINUTE, 24 * 60)
	var next := mini(elapsed + minutes, GameData.NIGHT_SHIFT_MINUTES)
	game.game_time_minutes = posmod(GameData.NIGHT_OPEN_MINUTE + next, 24 * 60)
	if next == GameData.NIGHT_SHIFT_MINUTES:
		game._finish_night(false, true)
