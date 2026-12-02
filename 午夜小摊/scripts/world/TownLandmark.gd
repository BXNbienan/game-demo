extends Node2D

const Person := preload("res://scripts/actors/character_art.gd")
const Board := preload("res://scripts/world/OutdoorMapArt.gd")
const Pixel := preload("res://scripts/world/pastoral_art.gd")

enum Kind { GUIDE, STORYTELLER, GARDENER }
@export var kind := Kind.GUIDE
@export var solid_width := 28
@export var prompt_offset := Vector2(0, 7)
@export var prompt_caption := "[E] 认路"
@export var inscription := ""
@export var message := ""

var clock := 0.0
var blinking := false
var fan_raised := false

func _ready() -> void:
	set_process(kind != Kind.GUIDE)

func footprint() -> Rect2:
	return Rect2(position - Vector2(solid_width*0.5, 3), Vector2(solid_width, 5))

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	clock += delta
	var blink := fmod(clock + (0.8 if kind == Kind.GARDENER else 0.0), 3.8) > 3.62
	var raised := kind == Kind.STORYTELLER and fmod(clock, 4.6) > 2.2
	if blink != blinking or raised != fan_raised:
		blinking = blink
		fan_raised = raised
		queue_redraw()

func _draw() -> void:
	if kind == Kind.GUIDE:
		Board.board(self, Vector2.ZERO, inscription)
		return
	var storyteller := kind == Kind.STORYTELLER
	var coat := Color("#6c697f") if storyteller else Color("#718868")
	Person.paint(self, "down", false, 0, coat, Color("#655349"), Color("#d5ac89"), false, false, 3.70 if blinking else 0.0)
	if storyteller:
		Pixel.box(self, -3, -19, 6, 2, Color("#c4b9a1"))
		Pixel.box(self, -1, -17, 3, 2, Color("#d7c9af"))
		var y := -13 if fan_raised else -9
		for i in range(5):
			Pixel.box(self, 4+i, y-i, 2, 2+i, Color("#e2bb80") if i%2 == 0 else Color("#ae8254"))
		Pixel.box(self, 6, y+1, 2, 3, Color("#765539"))
	else:
		Pixel.box(self, -5, -29, 10, 2, Color("#905553"))
		Pixel.box(self, -6, -27, 3, 3, Color("#bd8071"))
		Pixel.box(self, -4, -13, 8, 5, Color("#b2aa7c"))
		Pixel.box(self, 5, -8, 6, 5, Color("#536d70"))
		Pixel.box(self, 6, -10, 4, 2, Color("#c1b393"))
		Pixel.box(self, 10, -7, 4, 1, Color("#bcaca0"))
