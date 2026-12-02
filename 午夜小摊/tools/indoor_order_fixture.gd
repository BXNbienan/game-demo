extends RefCounted
## Deterministic service fixtures for tests focused on the kitchen, ledger or saving.
## The walking routes and real input are exercised separately in indoor_orders_test.gd.

static func advance(game: Node2D, seconds: float) -> void:
	var steps := maxi(1, ceili(seconds / 0.05))
	for i in range(steps):
		game.orders.advance(seconds / steps)

static func seat_carrying(game: Node2D, index: int, guest: Dictionary = {}) -> Dictionary:
	game.enter_room("shop")
	game.panel_open = false
	game.service_started = true
	game.orders._arrival_in = 99.0
	var id := String(game.item_data(index).id)
	if guest.is_empty():
		guest = game.orders.spawn_customer(id)
	guest.recipe_id = id
	game.orders.add_indoor_customer(int(guest.id))
	var seat := int(guest.seat_id)
	guest.route.clear()
	guest.arrived = true
	game.seats.on_arrived(guest)
	game.hotbar_controller.refresh()
	game.hotbar_controller._selected = game.hotbar_controller._slots.find(id)
	game.player.position = game.seats.serve_position(seat)
	game.seats.refresh()
	return guest
