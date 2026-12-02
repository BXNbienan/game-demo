# 农场九格工具栏

白天在室外农场使用。键盘数字键、滚轮和点击工具栏可选槽，按 E 或左击场景会使用当前道具。目标取角色当前朝向前方一格。绿色方框代表可用，红框代表不可用，尝试后会在格子上方显示原因。按 E 进屋仍然优先于使用工具。

| 槽位 | 默认道具 | 行为 |
| --- | --- | --- |
| 1 | 锄头 | 开垦未翻过的土地 |
| 2 | 水壶 | 给未成熟、当天未浇过的作物浇水。装满可用 10 次，选中时在井边或池边按 E 补满 |
| 3 | 收获篮 | 将成熟作物收入原料库存 |
| 4 | 稻种 | 播种稻米 |
| 5 | 菜种 | 播种蔬菜 |
| 6 | 柠檬苗 | 播种柠檬 |
| 7 | 白萝卜种 | 播种白萝卜。浇水 2 天后成熟，每次收 1 个 |
| 8 | 香菇菌包 | 播种香菇。累计 2 天生长后成熟，每次收 2 个，雨夜额外生长 1 天 |
| 9 | 辣椒苗 | 播种辣椒。浇水 3 天后成熟，每次收 2 个，之后可再浇水 2 天复收 |

在农场按 **Q** 或点工具栏旁的「种子包」。用 **↑ / ↓** 或点击选择种子，再按 **4–9** 或点击面板底部的号码绑定。种子已在另一格时，两格交换。换下的种子和它的数量仍可在种子包里查看。**B** 打开购买用的种子箱，两张种子列表都支持 **Tab**、滚轮和页码旁的按钮翻页。

## 场景节点

由 [main.tscn](../scenes/main.tscn) 定义。Hotbar 锚定屏幕下沿中央，总宽 250 个逻辑像素。图标节点由 Hotbar 在初始化时生成，水量在右下角的独立竖槽显示。

```
Main (Node2D) [main.gd]
├─ GroundLayer (Node2D)
│  └─ WorldView (Node2D)
├─ WorldYSort (Node2D)
│  ├─ Neighborhood (Node2D)
│  └─ Player (CharacterBody2D)
│     ├─ CollisionShape2D
│     └─ Camera2D
├─ UILayer (CanvasLayer, layer = 10)
│  ├─ GameUI (Node2D)
│  ├─ SeedPanel (Control) [SeedPanel.gd]
│  ├─ Hotbar (Control) [Hotbar.gd]
│  │  ├─ SeedBagButton (Button)
│  │  ├─ Slot1Icon (TextureRect)
│  │  ├─ Slot2Icon (TextureRect)
│  │  ├─ Slot3Icon (TextureRect)
│  │  ├─ Slot4Icon (TextureRect)
│  │  ├─ Slot5Icon (TextureRect)
│  │  ├─ Slot6Icon (TextureRect)
│  │  ├─ Slot7Icon (TextureRect)
│  │  ├─ Slot8Icon (TextureRect)
│  │  └─ Slot9Icon (TextureRect)
│  └─ PauseMenu (Control)
├─ FarmSystem (Node) [farm_system.gd]
├─ FarmToolController (Node2D) [FarmToolController.gd]
├─ CookingSystem (Node)
├─ MarketSystem (Node)
├─ ServiceSystem (Node)
└─ StreetSystem (Node)
```

格子、数字、水量、边框和浮字使用脚本的绘制方法。完整脚本见 [Hotbar.gd](../scripts/ui/Hotbar.gd) 和 [FarmToolController.gd](../scripts/systems/FarmToolController.gd)。

## 替换图标

在 Godot 中打开主场景，选中 UILayer → Hotbar。在检查器的 **Slot Icons** 里填写三个农具图标，索引 0–2 对应槽位 1–3。在 **Seed Icons** 用作物 ID（例如 `rice`）填写种子图标，换槽时图标会跟着种子走。未填贴图时，种子用作物配置颜色生成像素占位图。建议使用带透明背景的 16×16 像素贴图。

## 信号和现有系统接线

槽号在脚本内从 0 开始。FarmSystem 通过 `seed_id_for_slot(slot)` 解析快捷位，再用 `GameData.crop_index(id)` 取当前版本中的数组下标。

| 信号来源 | 接收方 | 职责 |
| --- | --- | --- |
| Hotbar.slot_requested / slot_step_requested | FarmToolController | 处理工具栏点击和滚轮选槽 |
| FarmToolController.selection_changed / water_changed / enabled_changed | Hotbar | 刷新选中格、水量条和显示状态 |
| FarmToolController.tool_requested(slot, cell) | FarmSystem.apply_tool | 通过原来的 Main.farm_tiles、Main.seed_stock、Main.produce_stock 结算 |
| FarmSystem.tool_applied(slot) | FarmToolController | 仅在浇水成功时扣一格水 |
| Hotbar.seed_bag_requested | Main | 点击快捷键按钮打开种子包 |
| FarmSystem.seed_slots_changed(slots) | Hotbar.set_seed_slots | 购买、播种、重新绑定和读档后刷新快捷位 |

Main 的 _connect_farm_toolbar() 把信号和查询函数接在一起。把系统接到其他项目时，用自己的玩家位置和 facing_name，以及土地坐标转换函数替换 configure() 的参数。tool_issue(slot, cell) 是只读查询，返回空字符串表示工具可用。农场的坐标换算、可耕种区域和补水接口见 [farm_system.gd](../scripts/systems/farm_system.gd)、[FarmMapBuilder.gd](../scripts/world/FarmMapBuilder.gd) 和 [地图分区](OUTDOOR_MAPS.md)。

水量、选中格、种子绑定、库存和在田作物随存档保存。v1/v2 存档按原六种作物的 ID 还原，并使用上表的默认快捷位。加入新品种时，在 `GameConfig.CROPS` 里加入唯一的 ID 和作物配置，新种子会出现在分页列表里。见[经营配置](GAME_CONFIG.md)。
