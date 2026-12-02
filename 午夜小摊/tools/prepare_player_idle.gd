extends SceneTree
## Rebuild the standing atlas from the original hat, face and jacket.
## godot --headless --path . --script res://tools/prepare_player_idle.gd

const WALK := "res://assets/sprites/player_sheet.png"
const OUTPUT := "res://assets/sprites/player_idle.png"
const CELL := 64
const BREATH := [0, 1, 2, 1]
const COLORS := {
	"#": Color("#101016"), "s": Color("#292b43"), "b": Color("#3b4060"),
	"l": Color("#525a7f"), "d": Color("#282323"), "t": Color("#44392f"),
	"h": Color("#564b40"),
}

# Drawn below the belt: parallel legs and planted shoes for a frontal stance.
const FRONT := [
	"#sbllbbs#sbbllbs#",
	"#sbllbbs#sbbllbs#",
	"#sbbbbbs#sbbllbs#",
	" #sbbbb# #sbbbb# ",
	" #ssbbs# #sbbbs# ",
	"  #####   #####  ",
	" #dtttd# #dtttd# ",
	" #dtttd# #dtttd# ",
	" #thttd# #dthtt# ",
	" #tttdd# #dtttd# ",
	" ####### ####### ",
]

# In profile the far boot sits a little behind the near boot; both toes face right.
const PROFILE := [
	"#ssbbbsbbblllbs# ",
	"#ssbbbsbbblllbs# ",
	" #ssbbsbbbllbs#  ",
	" #ssbbsbbblbbs#  ",
	" #sssb#sbblbbs#  ",
	" ##sss#sbbbbbs#  ",
	"  #ddd########   ",
	"  #dttd#dtttd#   ",
	"  #dttt#dtttt#   ",
	"  ######dthtttt# ",
	"        ######## ",
]

func _initialize() -> void:
	var source := Image.load_from_file(ProjectSettings.globalize_path(WALK))
	if source == null or source.get_size() != Vector2i(4, 4) * CELL:
		push_error("Expected four 64-pixel walking frames in each of four rows")
		quit(1)
		return
	var sheet := Image.create_empty(4 * CELL, 4 * CELL, false, Image.FORMAT_RGBA8)
	for row in range(3):
		var column := 0 if row == 2 else 1
		var neutral := source.get_region(Rect2i(column * CELL, row * CELL, CELL, CELL))
		neutral.fill_rect(Rect2i(0, 50, CELL, CELL - 50), Color.TRANSPARENT)
		var shape := PROFILE if row == 2 else FRONT
		var origin_x := 25 if row == 2 else 23
		for y in range(shape.size()):
			var line: String = shape[y]
			for x in range(line.length()):
				var key := line.substr(x, 1)
				if key != " ":
					neutral.set_pixel(origin_x + x, y + 50, COLORS[key])
		for col in range(BREATH.size()):
			var frame := neutral.duplicate() as Image
			# Move the hat and shoulders together, tapering movement to zero at the belt.
			for y in range(48):
				var sample_y := y + roundi(BREATH[col] * clampf((48.0 - y) / 12.0, 0.0, 1.0))
				frame.blit_rect(neutral, Rect2i(0, sample_y, CELL, 1), Vector2i(0, y))
			sheet.blit_rect(frame, Rect2i(0, 0, CELL, CELL), Vector2i(col, row) * CELL)
			if row == 2:
				frame.flip_x()
				sheet.blit_rect(frame, Rect2i(0, 0, CELL, CELL), Vector2i(col, 3) * CELL)
	var err := sheet.save_png(ProjectSettings.globalize_path(OUTPUT))
	if err != OK:
		push_error(error_string(err))
	quit(0 if err == OK else 1)
