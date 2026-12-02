extends Node
## 输入映射：启动时注册按键动作，游戏逻辑只认动作名，不直接写 keycode。
## 想换按键改这里的 ACTIONS 即可（WASD / 方向键目前都绑定到同一组动作）。
##
## 说明：动作在运行时注册，而不是写进 project.godot 的 [input]，
## 这样仓库里不会出现难以手改的 InputEvent 序列化文本。

const ACTIONS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
}

func _ready() -> void:
	for action: String in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode: int in ACTIONS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)