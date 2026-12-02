# 五张八仙桌与店内寻路

桌子以脚底中心为场景原点。游戏输出为 1440×810，地图坐标使用店内的 720×448 逻辑像素。修改位置请在 `scenes/main.tscn` 的 `WorldYSort/DiningZone` 下移动桌子实例。

| 桌位 | 布局 | 桌子实例坐标 | 座位坐标 | 上菜坐标 |
|---|---|---|---|---|
| 1 | 上左 | (282, 241) | (282, 202) | (282, 254) |
| 2 | 上中 | (430, 241) | (430, 202) | (430, 254) |
| 3 | 上右 | (578, 241) | (578, 202) | (578, 254) |
| 4 | 下左 | (350, 353) | (350, 314) | (350, 366) |
| 5 | 下右 | (498, 353) | (498, 314) | (498, 366) |

同排相邻桌椅的最外碰撞脚印之间有 64 逻辑像素，相当于两个 32px 地图瓦片。寻路以 8px 子格建网，额外留出角色脚底余量。屏幕上的具体位置随跟随镜头改变。

## 节点结构

```text
Main
├─ IndoorPathfinder
├─ SeatManager
└─ WorldYSort
   ├─ Player
   └─ DiningZone                     y_sort_enabled
      ├─ DiningTable1…5              DiningTable.tscn
      │  ├─ Tabletop                 StaticBody2D
      │  │  ├─ CollisionShape2D       桌脚占地
      │  │  └─ PixelTable            代码绘制
      │  ├─ LeftStool / RightStool   各自的 StaticBody2D、脚底碰撞和像素画
      │  ├─ SeatStool                可坐凳的外观
      │  └─ SeatPoint                Marker2D，slot = 0，facing = down
      │     ├─ DishAnchor            Marker2D，桌面放菜位置
      │     └─ ServePoint            Marker2D，桌边 E 交互位置
      ├─ DoorSpawnPoint              (360, 436)
      └─ Waiting
         ├─ BilliardsEast            (684, 405)
         ├─ LoungeWest               (74, 399)
         ├─ BilliardsWest            (532, 404)
         └─ LoungeEast               (181, 399)
```

每个默认实例有一个可坐位置。需要第二个时，复制 `SeatPoint` 和其下两个 Marker，设 `slot = 1`，移动到可通行的座位和独立上菜点，设置对应朝向并添加凳子外观。保留每张桌子的 `table_id` 元数据唯一且稳定，座位 ID 使用 `table_id + 1000 * slot`。可坐凳的座位格保持可通行，两侧未注册为座位的凳子有脚底碰撞。

## 完整代码

- [DiningTable.tscn](../scenes/world/DiningTable.tscn) 和 [SeatPoint.gd](../scripts/world/SeatPoint.gd)
- [IndoorPathfinder.gd](../scripts/world/IndoorPathfinder.gd)
- [SeatManager.gd](../scripts/systems/SeatManager.gd)
- [IndoorCustomerNPC.gd](../scripts/actors/IndoorCustomerNPC.gd) 和 [NightOrderManager.gd](../scripts/autoload/NightOrderManager.gd)

`IndoorPathfinder` 启动时根据当前店内碰撞体烘焙 `AStarGrid2D`。桌子、侧凳、厨房、吧台、沙发和台球桌使用与玩家一致的脚底碰撞。四向网格留出边缘余量，进门、补位和离店共用 `get_walk_path(from_pos, to_pos)`，最后一段对齐到实际 Marker。可在编辑器移动桌椅后重跑场景来重建障碍。参见 [Godot AStarGrid2D](https://docs.godotengine.org/en/stable/classes/class_astargrid2d.html)。

`SeatManager.reserve_empty_seat(customer_id)` 随机选择一个空座并同步写入 `RESERVED`，落座后设为 `OCCUPIED`。等待区分配后也会占用对应标记。吃完或超时触发 `release_seat(seat_id)`，最早等位的客人取得空座时会发出 `waiting_customer_called(customer_id, seat_id)`。渲染节点只在可见场景中生成，玩家离开店内期间同样会推进订单和路线。

存档会保留座位 ID、用餐剩余时间、待付金额和队伍顺序。读档用当前布局重算室内路线，已经落座的客人对齐到新座位点。改变老存档里原有三张桌子的坐标时，保留 ID 0–2 可延续原有座位分配。
