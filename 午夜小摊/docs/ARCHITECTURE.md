# 架构说明（v0.21）

## 一句话

**状态全部放在 `Main` 上，规则拆进四个系统，绘制拆进两个视图，数据单独一张表。**

这样做的目的：改玩法只碰 `systems/`，改画面只碰 `world/`、`ui/`，调数值只碰 `data/`，互不牵连。

## 节点树

```
Main (Node2D, scripts/main.gd)      ← 全局状态 + 流程 + 键盘输入 + 相机
├─ GroundLayer (Node2D)             ← 草皮、石板、耕地与室内背景
│  └─ WorldView (Node2D)
├─ WorldYSort (Node2D)              ← 按脚底排序，含店铺、顾客和场景物件
│  ├─ Neighborhood (Node2D)
│  └─ Player (CharacterBody2D)      ← 玩家移动（InputMap 动作）
│     └─ Camera2D                   ← 跟随玩家，限制在地图内
├─ WorldCollisions (Node2D)         ← 当前场景的静态实体
├─ ProximityPrompts (Node2D)         ← 当前房间的 Area2D 提示与最近选择
├─ UILayer (CanvasLayer)            ← 屏幕空间，固定不动
│  ├─ GameUI (Node2D)               ← HUD / 订单 / 结算面板
│  ├─ CookingActionPanel (Control)  ← 像素料理台、游标和出锅反馈
│  ├─ NightSummaryPanel (Control)   ← 打烊账单、数字滚动、次日预告
│  ├─ FarmForecastBadge (Control)   ← 农场上的风向卡片
│  ├─ ToastManager (Control)         ← 有事件才显示的短提示
│  ├─ HotkeyHelp (Control)           ← H 键快捷键卡片
│  ├─ Hotbar (Control)               ← 农场底部工具栏
│  └─ PauseMenu (Control, z=200)    ← Esc 暂停菜单
├─ FarmSystem (Node)                ← 农田规则
├─ FarmToolController (Node2D)       ← 选槽、朝向目标、预览、水量
├─ CookingSystem (Node)             ← 备菜规则
├─ MarketSystem (Node)              ← 采购、定价、成交、结算判定
├─ ServiceSystem (Node)             ← 顾客入场、排队、离场
└─ StreetSystem (Node)              ← 街面互动（流浪猫、邻居摊主）
```

世界坐标与屏幕坐标是两套：

- `WorldView`、`Player`、顾客在**世界坐标**里，会被相机平移。农场为 800×540，夜市为 640×520，标准视野为 480×270。见[跟随镜头与纵深](CAMERA_DEPTH.md)。
- `GameUI` 在 `CanvasLayer` 下，是 **480×270 的屏幕坐标**，画 HUD 和面板时直接按屏幕位置写。

HUD 位于右上角，短提示在 y=32–48 的中上方区域。设施交互标签使用世界坐标，规则见[提示系统](UI_PROMPTS.md)。

自动加载（Project Settings → Autoload）：

| 名字 | 文件 | 作用 |
|---|---|---|
| `GameData` | `scripts/data/game_data.gd` | 菜品 / 顾客 / 作物 / 价格档位等常量表 |
| `GameInput` | `scripts/autoload/input_config.gd` | 启动时注册 `move_*` 动作，逻辑里只认动作名 |
| `SaveManager` | `scripts/autoload/save_manager.gd` | 三槽位存档 `user://save_slot_N.json`，并携带「切场景后读哪一档」 |

## 数据流

```
键盘输入 → Main._unhandled_input
              │  转发
              ▼
        FarmSystem / CookingSystem / MarketSystem / ServiceSystem
              │  读写
              ▼
           Main 上的状态变量（cash、stock、farm_plots…）
              │  只读
              ├──► WorldView._draw()  每帧重画世界
              └──► GameUI._draw()     每帧重画 HUD 与面板
```

要点：

0. **布局数据集中在 `GameData` 的「场景布局」段**：`MAP_SIZE`、`HOME_COTTAGE`、`FARM_PLOT_POSITIONS`、`STALL_COUNTER`、`QUEUE_SLOTS`、`STALL_INTERACT` 等。想挪东西改常量，不要到处改魔法数字。
1. **系统不存状态**。每个系统 `extends Node`，`_ready()` 里 `game = get_parent()`，所有数据都写在 `game.xxx` 上。好处是存档只需要序列化 `Main` 一个对象。
2. **视图不写状态**。`WorldView` 和 `GameUI` 只读 `game.xxx`，不改任何游戏数据。
3. **`Main` 保留同名转发函数**。例如 `Main._offer_hint()` 直接转给 `MarketSystem._offer_hint()`，这样 `GameUI` 的调用点不用改，重构前后行为一致。
4. **每帧重画**。`WorldView._process()` 和 `GameUI._process()` 都 `queue_redraw()`，所以各系统里不需要再手动 `queue_redraw()`。

## 各文件职责

| 文件 | 行数级别 | 职责 |
|---|---|---|
| `scripts/main.gd` | ~780 | 状态字段、`_ready` / `_process`、模式切换、键盘输入、每日结算流程、存档序列化、给各系统做转发 |
| `scripts/systems/farm_system.gd` | ~240 | 开垦、播种、浇水、收获、跨天生长、买种子、白天时钟 |
| `scripts/systems/cooking_system.gd` | ~175 | 制作、原料消耗、成品入库、连击奖励 |
| `scripts/systems/CookingHeat.gd` | ~100 | 双动作、游标、长按稳火和可存档状态 |
| `scripts/systems/market_system.gd` | ~190 | 采购辅料、报价提示、成交 / 拒绝、营业结束判定 |
| `scripts/systems/service_system.gd` | ~90 | 顾客生成、入场路线、排队槽位、离场、夜市时钟 |
| `scripts/systems/street_system.gd` | ~60 | 流浪猫、邻居老王的互动与每日次数限制 |
| `scripts/world/world_view.gd` | ~440 | 小屋与夜市的全部 `_draw` 绘制 |
| `scripts/ui/game_ui.gd` | ~430 | HUD、种子箱、采购页、订单页、结算页 |
| `scripts/ui/CookingActionPanel.gd` | ~185 | 菜谱点选、火候条、锅具舞台接线 |
| `scripts/data/GameConfig.gd` | ~160 | 作物、辅料、菜谱、仓储上限与报价函数 |
| `scripts/data/game_data.gd` | ~160 | 顾客、天气、场景布局与兼容库存视图 |

## 天气

`GameData.WEATHERS` 是一张表，每晚按 `night % 3` 轮换（在 `Main._begin_night_market()` 里赋值）：

| 字段 | 作用 |
|---|---|
| `name` / `desc` | HUD 显示与提示文案 |
| `customer_delta` | 影响到场顾客总数（`Main.total_customers()` 会加上它） |
| `budget_delta` | 每位顾客的预算加成（在 `ServiceSystem._spawn_customer()` 里叠加） |
| `rain` / `tint` | 交给 `WorldView` 决定是否画雨丝、整体色调 |

加一种天气 = 往表里追加一条，不需要改逻辑。

## 街面互动

`StreetSystem` 只有四个方法：`near_cat()` / `near_neighbor()` 判断距离，`pet_cat()` / `talk_neighbor()` 执行效果。
次数限制放在 `Main` 的两个布尔上（`cat_petted_today` / `gift_given_today`），进夜市和进下一天时重置。
送礼会从 FIFO 里同时摘掉成品、品质、成本三条记录，保证后面卖出时的成本核算仍然对齐。

## 常见改动

### 加一位顾客

只改 `game_data.gd` 的 `CUSTOMERS`，追加一条：

```gdscript
{"name": "凌晨跑腿小哥", "need": "饮品", "budget": 18, "likes": 2,
 "patience": 2, "style": "赶时间", "quote": "随便来杯快的。",
 "reject_patience_loss": 2, "premium_averse": false},
```

`likes` 是菜品下标（0 烤饭团 / 1 热汤 / 2 柠檬茶），`need` 是需求品类（`热食` / `饮品`）。

### 加一道菜

在 `GameConfig.gd` 的 `RECIPES` 表尾追加一项。用原料 ID 定义配方，再填入基础价、口碑门槛和 `cook_type`。库存扩容和料理台分页从配置生成。字段和兼容规则见[经营配置](GAME_CONFIG.md)。

### 农田怎么存的

`Main.farm_tiles` 是 `Dictionary[Vector2i] -> Dictionary`：

```gdscript
farm_tiles[Vector2i(3, 1)] = {"crop": 0, "growth": 2, "watered": true, "plant_cost": 2.0}
```

- **键是格子坐标**（col, row），原点在 `GameData.FARM_ORIGIN`，每格 `FARM_TILE` 像素。
- **键不存在 = 这块地还没开垦**；存在且 `crop = -1` = 开垦了但空着。
- 所有规则（开垦 / 播种 / 浇水 / 收获 / 跨天生长）都在 `scripts/systems/farm_system.gd`，
  坐标换算也在那里（`tile_at(pos)`、`tile_rect(cell)`、`tile_center(cell)`）。`FarmToolController.target_cell()` 根据角色朝向计算前方目标。
- 存档把字典摊平成 `[{col, row, crop, growth, watered, plant_cost}, ...]`。

加田块大小只改 `GameData` 里那三个常量（`FARM_COLS` / `FARM_ROWS` / `FARM_TILE`），
绘制、碰撞、存档都不用动。

### 加一种作物

作物表在 `GameConfig.gd` 的 `CROPS`，成熟外观在 `pastoral_art.gd` 的 `crop()`。当前工具栏有六个种子槽，接线和存档说明见[农场工具栏](FARM_HOTBAR.md)。

### 加存档字段

在 `main.gd` 里：

1. `to_save_dict()` 的返回字典加 `"字段名": 变量`；
2. `apply_save_dict()` 里加 `变量 = 类型转换(state.get("字段名", 默认值))`。

库存数量用 `_as_int_list()` 转换，每份库存对应的成本和火候用 `_restore_stock_queues()` 恢复。`Vector2` 要拆成 `x`、`y` 两个浮点数。

## 存档格式

三个槽位：`user://save_slot_1.json` ~ `save_slot_3.json`，Windows 下实际路径：

```
%APPDATA%\Godot\app_userdata\午夜小摊\save_slot_1.json
```

结构：

```json
{
  "version": 1,
  "slot": 1,
  "saved_at": "2026-11-03T00:18:00",
  "state": {
    "farm_day": 1, "night": 1, "cash": 40, "reputation": 50,
    "stock": [0,0,0], "raw_stock": [0,0,0], "produce_stock": [0,0,0],
    "farm_plots": [{"x":110,"y":158,"tilled":true,"crop":0,"growth":3,"watered":false,"plant_cost":0.0}],
    "home_mode": true,
    "weather_index": 0, "cat_petted_today": false, "gift_given_today": false
  }
}
```

- 标题界面只用 `slot_info()` 读摘要（天数、现金、模式、时间），不加载整局游戏。
- 点「开始 / 读取」时设置 `SaveManager.pending_load_slot`，再 `change_scene_to_file()`；
  `Main._ready()` 末尾检查这个值并调用 `load_from_slot()`，所以读档总是发生在场景搭好之后。
- `SaveManager.current_slot` 跨场景保留，F5 与暂停菜单都写到它指向的槽位。

## 测试与工具

| 工具 | 用途 |
|---|---|
| `tools/smoke_test.gd` | 不点键盘跑完一整天：收获→买种→播种→浇水→跨天→夜市→采购→制作→开张→顾客入场→上菜→存读档→第二天。49 项断言，失败退出码 1 |
| `tools/screenshot.gd` | 加载主场景跑几帧后截图，默认存到 `user://shots/` |
| `tools/flow_test.gd` | 标题 → 开始 → 存档 → 暂停保存 → 继续 → 删档，17 项断言 |
| `tools/ui_shots.gd` | 把五个面板各截一张图，检查排版 |
| `tools/launch.ps1` | 找 Godot 并启动（game / editor / smoke / screenshot） |
| `run.bat` `editor.bat` `test.bat` | 上面的双击入口 |

冒烟测试截图位置：

```
%APPDATA%\Godot\app_userdata\午夜小摊 v0.17\shots\
```

## 代码约定

- 缩进用 **Tab**（Godot 默认），一个文件内不要混用。
- 系统里访问状态一律写 `game.xxx`，不要缓存成局部变量（避免改了不生效）。
- 需要跨模块调用时，走 `Main` 上的转发函数，不要在系统里互相 `get_node`。
- 新逻辑优先写进对应系统，`main.gd` 只放流程编排。
