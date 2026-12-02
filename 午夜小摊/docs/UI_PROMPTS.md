# 场景提示系统

界面使用 480×270 逻辑坐标。1440×810 下整数放大 3 倍。右上角只有一张状态卡，统一显示日期、天气、时间、现金、口碑和夜间成交。Toast 放在 y=32–48 的中央区域，料理台和库存面板从 y=51 起。按右上角提示的 H 打开快捷键卡片，按 H 或 Esc 收起。开张前按 R 回农场。

## 节点树

```
Main (Node2D)
├─ WorldYSort (Node2D)
│  └─ Player (CharacterBody2D，碰撞层 1 和 2)
├─ ProximityPrompts (Node2D) [ProximityPrompts.gd]
│  └─ InteractionPrompt (Area2D，各设施实例) [InteractionPrompt.gd]
│     ├─ CollisionShape2D
│     └─ Capsule (PanelContainer，默认隐藏)
│        └─ Content (HBoxContainer)
│           ├─ Key (PanelContainer)
│           │  └─ KeyLabel (Label)
│           └─ Label (操作文字)
└─ UILayer (CanvasLayer)
   ├─ GameUI (Node2D)
   ├─ ToastManager (Control) [ToastManager.gd]
   └─ HotkeyHelp (Control) [HotkeyHelp.gd]
```

场景实例的根节点是 InteractionPrompt，注册后以设施名作为实例节点名。显示控制脚本在 [InteractionPrompt.gd](../scripts/ui/InteractionPrompt.gd)，实际场景在 [InteractionPrompt.tscn](../scenes/ui/InteractionPrompt.tscn)。组件监听 body_entered 和 body_exited，使用 Tween 上浮淡入和退出淡出。最近目标切换时立即撤掉旧标签，以免同屏出现两个胶囊。

## 接到已有设施

1. 删除设施绘制脚本的静态交互文本，例如 WorldView 里原有的 ShopArt.label 调用。店铺招牌可继续作为场景美术。
2. 在 [ProximityPrompts.gd](../scripts/world/ProximityPrompts.gd) 对应的房间注册交互点。使用与实际交互一致的位置和半径。圆形范围用 _circle，矩形范围用 _rectangle。管理器给实例设置 Player、碰撞形状、文字和可选的显示条件。
3. [InteractionPrompt.tscn](../scenes/ui/InteractionPrompt.tscn) 的 Area2D 掩码是第 2 层。把玩家加入这一层，或者按项目已有的玩家层调整掩码。`caption` 用 `[键] 操作` 的格式，组件会分成朱红键帽与操作名。`bubble_offset` 决定木牌相对交互点的高度。
4. 同一地点有多个候选时，管理器按玩家到交互点的距离选一个。为 E 类设施传入原有回调，画面上提示哪个设施，按 E 就触发那个设施。C、B 等快捷键沿用 Main 内已有的交互入口。弹窗打开时暂时隐藏世界标签。

项目中灶台和小屋门分别这样注册。

```gdscript
_circle("Stove", GameData.SHOP_STOVE_INTERACT, 38.0, "[C] 做菜")
_circle("Cottage", GameData.FARM_DOOR, GameData.FARM_DOOR_RADIUS,
    "[E] 进小屋", game.enter_room.bind("home"))
```

## 触发 Toast

[ToastManager.gd](../scripts/ui/ToastManager.gd) 位于 CanvasLayer。Main 的 show_toast 将购买、收获、成交、存档和错误等实际事件交给它。保持 2 秒后，在 0.24 秒内上浮淡出。新消息替换旧消息，长文本自动缩短。警告以朱红边标识，控件的鼠标过滤设置为 Ignore。

```gdscript
game.show_toast("购入海苔 ×2")
game.show_toast("仓位已满 · 按 I 整理库存", true)
```

Toast 与料理结果动画各有展示区域。开灶面板内的出锅反馈由现有动画负责。收摊确认、睡觉和快捷键卡片期间清理 Toast，避免信息叠在弹层上。

运行专项检查。

```powershell
godot --headless --path . --script res://tools/ui_prompt_test.gd
```
