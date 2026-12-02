# 夜市进店、落座和上菜

在厨房做一份菜，再到吧台或街边窗口按 **F** 开张。顾客从右侧正门进店。头顶图标是点的菜，下方颜色条是剩余耐心。按 **1–9** 或滚轮选成品，靠近桌边亮起 **E 上菜** 时按 E。成品超过九种可按 **Tab** 翻页。带菜到橘猫旁按 E 可喂猫。

## 节点结构

```text
/root
├─ NightOrderManager                 Autoload，保管订单、计时和结算快照
└─ Main
   ├─ GroundLayer
   ├─ WorldYSort                     y_sort_enabled = true
   │  ├─ Player
   │  │  └─ PlayerCarryVisual
   │  ├─ CustomerActor               街面临时实例
   │  ├─ IndoorCustomerNPC           店内临时实例
   │  │  └─ GroundShadow
   │  └─ Sprite2D                    用餐时的桌面餐盘
   ├─ ProximityPrompts
   ├─ ServiceSystem
   ├─ SeatManager
   ├─ ServeSystem
   ├─ HotbarController
   └─ UILayer
      ├─ GameUI
      └─ Hotbar
```

## 完整脚本

| 文件 | 分工 |
|---|---|
| [NightOrderManager.gd](../scripts/autoload/NightOrderManager.gd) | 客流、订单、耐心、连击、存档和进店、成交、离店信号 |
| [service_system.gd](../scripts/systems/service_system.gd) | 街面路线、门口淡出、营业时钟。到门前后调用 `NightOrderManager.add_indoor_customer(id)` |
| [customer_actor.gd](../scripts/actors/customer_actor.gd) | 根据外观种子绘制街面 NPC 和共用角色步态 |
| [SeatManager.gd](../scripts/systems/SeatManager.gd) | 进门分流、桌位分配、等位补位和顾客显示 |
| [IndoorCustomerNPC.tscn](../scenes/actors/IndoorCustomerNPC.tscn) / [IndoorCustomerNPC.gd](../scripts/actors/IndoorCustomerNPC.gd) | 点单气泡、耐心条、上菜高亮和结账飘字 |
| [HotbarController.gd](../scripts/ui/HotbarController.gd) / [Hotbar.gd](../scripts/ui/Hotbar.gd) | 九格导航、成品数量和下一份出餐的品质 |
| [PlayerCarryVisual.gd](../scripts/actors/PlayerCarryVisual.gd) / [DishIcons.gd](../scripts/ui/DishIcons.gd) | 端盘、蒸气和程序生成的像素图标 |
| [ServeSystem.gd](../scripts/systems/ServeSystem.gd) | 校验正确菜品和交互范围，取出队首成品并在吃完后写入账本 |

## 旧街道点单的替换位置

1. `main.gd` 的 `_unhandled_input` 已移除街边窗口 E 接单分支和旧 `sale` 面板处理。窗口负责 B 采购和 F 开张。店内 E 由 `ProximityPrompts._add_restaurant` 接到 `ServeSystem.serve_table(i)`。
2. `service_system.gd` 以 `start_street_walk` 和 `advance_street_walk` 替换旧的 `_spawn_customer`、店外排队路线和 `customer_at_table` 逻辑。街面坐标见 `WALK_IN`、`DOOR_LANE`、`GameData.MARKET_DOOR`。
3. `market_system.gd` 的 `_finish_stocking_and_start_service` 统一调用 `NightOrderManager.start()`。家具、座位和等位区的坐标由场景节点决定，寻路启动时从物理碰撞箱生成。见[店内布置和寻路](DINING_LAYOUT.md)。
4. `main.gd` 的 `_save_session` 与 `_restore_session` 读写全局订单快照和夜间快捷栏。旧档里的 `queue` 和 `service_room` 只用于迁移。已上桌餐点保存待付金额、成本和剩余用餐秒数。

## 数值规则

- 五张八仙方桌各接待一位。满座后轮流在台球角和休息区等位，先到者先补位。落座后按正常速度扣耐心，等位阶段掉速减半，超时扣 2 口碑。
- 取出最早做好的那份。餐费按基准价 × 火候倍率 × 当晚风向倍率 × 连击倍率计算，最后四舍五入。正确上餐间隔不超过 8 秒时，第 2、3、4 次起分别加 10%、20%、30%。M 可预览品质和风向对应的价格。
- 完美品加 2 口碑，标准品加 1，焦糊品加 0，常客额外加 1。提前或凌晨打烊后停止接客，已经上桌的客人先吃完付款。

## 验证

```powershell
godot --headless --path . --script res://tools/indoor_orders_test.gd
godot --headless --path . --script res://tools/movement_collision_test.gd
```
