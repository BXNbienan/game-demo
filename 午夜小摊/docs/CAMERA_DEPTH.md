# 跟随镜头、纵深与贴边 HUD

《午夜小摊》使用 480×270 逻辑视口，1440×810 窗口将画布放大三倍。农场、夜市和店内的世界美术按 16 px 网格取景，一屏约 30×17 格。户外的边界与农田坐标见[地图分区与接入](OUTDOOR_MAPS.md)。

## 场景结构

```text
Main (Node2D)
├─ GroundLayer (Node2D, Y Sort 关, z = −3)
│  ├─ WorldView (地面、草皮、石板、耕地)
│  └─ NeighborInteriors (邻铺室内背景)
├─ WorldYSort (Node2D, Y Sort 开, z = 0)
│  ├─ Player (CharacterBody2D, 原点在鞋底)
│  │  ├─ CollisionShape2D (8×9, 中心 y = −4)
│  │  ├─ GroundShadow (Node2D, z = −1)
│  │  └─ Camera2D [StardewCamera2D.gd]
│  ├─ Neighborhood (Node2D, Y Sort 开)
│  │  └─ 各铺面 (Node2D, 原点在门槛基线)
│  ├─ FarmSprinklers (Node2D, Y Sort 开)
│  │  └─ Sprinkler / Foot / CollisionShape2D
│  └─ 树、竹篱、箱子、石灯、家具、小猫与顾客
├─ WorldCollisions (Node2D, 管理当前房间的实体脚底)
├─ ProximityPrompts (世界空间的交互提示)
└─ UILayer (CanvasLayer, layer = 10)
   ├─ GameUI (右上宣纸卡、右下水量槽)
   ├─ Hotbar (底部九格)
   └─ 业务面板和 Toast
```

## 接相机与地图

1. 把 [StardewCamera2D.gd](../scripts/world/StardewCamera2D.gd) 挂在玩家下的 `Camera2D`。脚底正上方 12 px 作为镜头目标，平滑速度设为 6。室内外切换、读档和跨日时，在摆好角色后重置角色的物理插值，再刷新边界并重新对齐镜头。
2. 对程序绘制的地图，传入世界像素矩形。对正交 TileMapLayer，调用 `set_map_layer` 或在检查器指定 `map_layer`。脚本用 `get_used_rect()` 和 `map_to_local()` 把格子外框转到世界坐标，还会读出瓦片尺寸。保证矩形边缘有底图，尤其是地图折角或局部挖空的位置。
3. 16 px 瓦片使用逻辑缩放 `1.0`，三倍窗口下等效 `3.0`。32 px 瓦片使用逻辑缩放 `0.5`，等效 `1.5`。小地图自动提高缩放以铺满视口。角色和镜头用同一时序在物理帧之间插值。渲染前将画布位移对齐到实际窗口像素并限制在地图内，出锅微震也使用同一边界。

```gdscript
# 当前项目在切场景或读档后调用
$WorldYSort/Player.reset_physics_interpolation()
$WorldYSort/Player/Camera2D.set_map_bounds(Rect2i(Vector2i.ZERO, Vector2i(map_size())))

# 使用瓦片编辑器的地图
$WorldYSort/Player/Camera2D.set_map_layer($GroundLayer/TileMapLayer)
```

## 改现有地图与碰撞

1. 把纯地面绘制移到 `GroundLayer`。新增地形瓦片时可以在这一层挂 `TileMapLayer`，顺序放在地面细节下方。
2. 把能遮住角色的物件放在 `WorldYSort`，让会互相遮挡的精灵使用同一个 Z 值。原点放在接地中心，贴图或绘制坐标从脚底向上偏移。高屋顶和树冠会随着该物件的脚底参与排序。竖向竹篱分段排序，避免整条围栏只用一个纵深值。
3. 让角色的碰撞维持在脚底。较高的物件用下方约 25%～35% 作实体占地，例如农舍深 36 px、街边铺面深 27～33 px、餐桌深 14 px。树的碰撞跟树干根部对齐。池塘、封墙和围栏保持连续阻挡。现有占地集中在 [world_layout.gd](../scripts/world/world_layout.gd) 和 [neighborhood.gd](../scripts/world/neighborhood.gd)。
4. 把 [GroundShadow.gd](../scripts/world/GroundShadow.gd) 挂到脚底子节点，调整 `radii`。大平底箱可用 `rectangular`，树和角色可用椭圆。默认半透明颜色为 `Color(0.1, 0.08, 0.14, 0.32)`，统一画在地面与精灵之间。

## Project Settings

| 路径 | 设定 |
|---|---|
| Display → Window → Size → Viewport Width / Height | 480 / 270 |
| Display → Window → Size → Window Width / Height Override | 1440 / 810 |
| Display → Window → Stretch → Mode | Canvas Items |
| Display → Window → Stretch → Scale Mode | Integer |
| Physics → Common → Physics Interpolation | 开，Main 下由玩家节点为自身和镜头启用 |
| Rendering → Textures → Canvas Textures → Default Texture Filter | Nearest |
| Rendering → 2D → Snap → Snap 2D Transforms to Pixel | 关 |
| Rendering → 2D → Snap → Snap 2D Vertices to Pixel | 关 |

Canvas Items 让场景在窗口分辨率上绘制。全局像素对齐会先把物体位移取整到逻辑像素，三倍窗口下每次对应三个屏幕像素。本项目在镜头脚本中用窗口缩放计算最终对齐。 [Godot 物理插值](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/using_physics_interpolation.html) · [Godot 像素对齐设置](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-rendering-2d-snap-snap-2d-transforms-to-pixel)

状态卡实宽 228 px，白天两行，夜晚加一行成交和排队。右下水槽读取已有水壶的 10 格水量。镜头移动时，HUD、工具栏和弹窗都在独立屏幕层固定。

```powershell
godot --path . --resolution 1440x810 --script res://tools/follow_camera_test.gd
godot --path . --fixed-fps 120 --resolution 1440x810 --script res://tools/walk_camera_test.gd -- 120
```
