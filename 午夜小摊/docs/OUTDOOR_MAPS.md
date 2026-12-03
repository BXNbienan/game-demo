# 农场与午夜老街地图

沿农场青石主路向东走，经过竹林牌坊，走到路尽头会自动抵达夜市西口。牌坊旁仍可按 **E** 出发，在农场也可按 **F** 直达。回程在夜市西口牌坊按 **E**。正在营业时也可以往返，顾客、计时和待付账单继续推进。

## 尺寸与镜头

| 地图 | 格数 | 地图范围 | 默认出生点 |
|---|---:|---:|---|
| 农场 | 45 × 30 | 720 × 480 世界像素 | (126, 205) |
| 夜市小镇 | 80 × 40 | 1280 × 640 世界像素 | (125, 251)，老街西口内侧 |

两张地图用相同的 16px 分区网格。窗口为 1440×810，Godot 逻辑视口为 480×270，`Canvas Items` 整数放大 3 倍。因此相机节点对 16px 瓦片用 `zoom = Vector2(1, 1)`，对 32px 瓦片用 `Vector2(0.5, 0.5)`。实际画面倍率分别为 3 倍和 1.5 倍，视野约 30 × 16.875 格。若接入原生 1440×810 逻辑视口，公式 `viewport_width / (30 * tile_size)` 会直接算出 3 或 1.5。边缘按 `map_size_tiles * tile_size` 锁定，各场景自动创建四条无贴图边界碰撞。

[MapCameraSetup.gd 完整代码](../scripts/world/MapCameraSetup.gd) · [已有相机与插值配置](CAMERA_DEPTH.md)

## 两张场景的节点树

```text
Main
├─ GroundLayer
│  └─ WorldView                    农田作物与既有室内绘制
├─ WorldYSort                      主角与两张地图共用排序
│  ├─ Player
│  │  └─ Camera2D
│  ├─ FarmMap                     FarmMap.tscn / FarmMapBuilder.gd
│  │  ├─ GroundLayer             草皮、青石、四块菜地、荷花池、木栈台
│  │  ├─ WorldYSort              瓦房、篱笆、竹林、井、储物箱和牌坊
│  │  ├─ BoundaryWalls           运行时生成 North/South/West/East
│  │  └─ Triggers
│  │     ├─ EastGate             Marker2D (682, 193)
│  │     └─ ForecastBoard
│  └─ NightStreet                 NightStreet.tscn / NightStreetBuilder.gd
│     ├─ GroundLayer             五格石板街、反光积水和灯光
│     ├─ WorldYSort              灯笼石灯、橘猫、邻居、门面和南街屋檐
│     │  ├─ Neighborhood        七家邻铺及午夜小摊外观
│     │  └─ TownLandmarks       街巷图、说书人、桂婶与桥头指路牌
│     ├─ BoundaryWalls           四条无贴图边界
│     └─ Triggers
│        ├─ WestGate             Marker2D (86, 236)
│        ├─ ForecastBoard
│        └─ ShopDoorMarker       Marker2D (597, 218)
├─ WorldCollisions                当前房间启用的家具脚底碰撞
└─ ProximityPrompts               实际 Area2D 与键位提示
   ├─ FarmExitTrigger             农场东口
   ├─ FarmReturnTrigger           夜市西口
   └─ ShopDoorTrigger             午夜小摊右门
```

触发器会按当前房间建立。两张地图的分区和交互坐标见 [OutdoorMapLayout.gd](../scripts/world/OutdoorMapLayout.gd)。场景脚本有 `show_zone_labels` 调试开关，可以标出区域边界。

## 农场分区

| 区域 | 格坐标（包含两端） |
|---|---|
| 青石板主干道 | x 2–44，y 11–12 |
| 西北农具晾晒院 | x 3–13，y 2–10 |
| 中北农家瓦房小院 | x 15–31，y 2–10 |
| 东口竹林牌坊 | x 36–44，y 9–13 |
| 菜地 A / B | x 4–6 / 9–11，y 15–17 |
| 菜地 C / D | x 4–6 / 9–11，y 20–22 |
| 东南荷花池与竹林 | x 29–42，y 15–27 |

洒水器中心推荐放在 `(5,16)`、`(10,16)`、`(5,21)`、`(10,21)`。井旁和池边栈台均可按 E 补水。储物箱按 E 打开已有共享仓储。

**农场工具对接**在 [FarmSystem](../scripts/systems/farm_system.gd) 的 `tile_at`、`tile_rect` 和 `is_farmable_tile`。原来的 `FarmToolController` 通过 `Main._connect_farm_toolbar()` 使用这三个接口和 `FarmMapBuilder.near_farm_water`。新版存档用绝对地图格坐标。旧档优先迁移洒水器和已种作物，放不下的作物在收获时逐株补种；等待移栽期间保留原有生长进度。旧档在两张户外地图保存的角色会回到对应的默认出生点。

[FarmMap.tscn](../scenes/world/FarmMap.tscn) · [FarmMapBuilder.gd 完整代码](../scripts/world/FarmMapBuilder.gd)

## 午夜老街分区

| 区域 | 格坐标（包含两端） |
|---|---|
| 西口牌坊、风向板 | x 2–8，y 11–16 |
| 青叶茶馆、灯下杂货、月见汤屋 | x 10–19 / 21–30 / 32–41，y 2–9 |
| 老王烤串、午夜小摊 | x 10–19 / 22–38，y 10–16 |
| 五格主街 | y 13–17 |
| 东角烟火、橘猫 | x 42–47，y 12–16 |
| 南街小集与临河花铺 | x 6–44，y 19–25 |

沿主街向东，经过橘猫和木箱，可从广场前方到灯影戏台听梁伯说书，再往东北到桂花里找桂婶。沿南街的巷子到北岸，西桥和东桥连通南岸步道。可沿河去花园，也可从另一座桥绕回主街。西口和东桥北岸的路牌可以按 E 查看。

在西口向北穿过月洞门，可以走进茶馆旁的小茶园。南街的晚风花铺退到河埠一侧，鲜蔬铺向主街错开，两间店之间的小巷挂着灯笼。两岸的石阶跟随河道折线，沿岸向南过桥可以接到花园小径。

**顾客入口对接**由 [ServiceSystem](../scripts/systems/service_system.gd) 的 `start_street_walk` 读取 `NightStreetBuilder.shop_door_position()`。玩家的 `ShopDoorTrigger` 从同一 Marker 建立。顾客走到门口淡出后调用 `NightOrderManager.add_indoor_customer(id)`，店内座位系统继续接手。

[NightStreet.tscn](../scenes/world/NightStreet.tscn) · [NightStreetBuilder.gd 完整代码](../scripts/world/NightStreetBuilder.gd) · [程序化石板、木板和道具](../scripts/world/OutdoorMapArt.gd)

替换图块时，地面放在 `GroundLayer`；立体物体放在 `WorldYSort` 且保留脚底中心原点。若移动地形上的实体，同时更新该 Builder 的 `collision_footprints()`。若移动小摊正门，一起更新门 Marker 和店面绘图的门坐标。

```powershell
godot --path . --resolution 1440x810 --script res://tools/outdoor_maps_test.gd
```
