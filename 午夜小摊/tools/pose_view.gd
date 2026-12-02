extends Node2D
## 调动画用的参考图：把角色的几个关键姿态并排画出来。
## 用法：godot --path . -s res://tools/screenshot.gd -- out.png poses

const CharacterArt = preload("res://scripts/actors/character_art.gd")

const COAT := Color("#5c9290")
const HAIR := Color("#684432")
const SKIN := Color("#efbd92")

var caption_clock: float = 0.0

func _process(delta: float) -> void:
	caption_clock += delta
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	# 这个节点贴在「视野左上角」，所以直接用屏幕坐标画
	var walk_phases := [0.0, 0.25, 0.5, 0.75]
	for i in range(walk_phases.size()):
		var feet := Vector2(40 + i * 56, 120)
		draw_set_transform(feet, 0.0, Vector2(2, 2))
		CharacterArt.paint(self, "down", true, walk_phases[i], COAT, HAIR, SKIN, true, false, 0.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 1))
		draw_string(font, feet + Vector2(-14, 16), "走 %d" % i, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffe08c"))

	var side_phases := [0.0, 0.25, 0.5, 0.75]
	for i in range(side_phases.size()):
		var feet := Vector2(40 + i * 56, 214)
		draw_set_transform(feet, 0.0, Vector2(2, 2))
		CharacterArt.paint(self, "right", true, side_phases[i], COAT, HAIR, SKIN, true, false, 0.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 1))
		draw_string(font, feet + Vector2(-14, 16), "侧 %d" % i, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#ffe08c"))

	var idles := [["待机", 0.0], ["呼吸", 1.0], ["眨眼", 3.7]]
	for i in range(idles.size()):
		var feet := Vector2(280 + i * 62, 120)
		draw_set_transform(feet, 0.0, Vector2(2, 2))
		CharacterArt.paint(self, "down", false, 0.0, COAT, HAIR, SKIN, true, false, float(idles[i][1]))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 1))
		draw_string(font, feet + Vector2(-14, 16), String(idles[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#a9e5ef"))
