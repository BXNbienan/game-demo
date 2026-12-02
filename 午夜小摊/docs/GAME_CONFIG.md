# 经营配置

[GameConfig.gd](../scripts/data/GameConfig.gd) 已注册为 Autoload。作物、辅料、菜谱、40 格共享仓储、档位和天气售价系数都从这里读取。改数值后重启运行中的游戏即可生效。

| 表 | 主要字段 |
| --- | --- |
| CROPS | id、种子名、种价、首次成熟天数、单次产量、复收天数、雨夜额外生长、解锁口碑、配色 |
| AUXILIARIES | id、名字、单价、解锁口碑 |
| RECIPES | id、name、ingredients、base_price、cook_type、perfect_zone_width、weather_bonus_tag、unlock_reputation、prep_seconds |

ingredients 的键是作物或辅料 ID，值是每份用量。当前允许一至三种作物和一份辅料。cook_type 支持 grill、boil、stir_fry 和 drink，对应烤网、汤锅、平底锅和汤锅。perfect_zone_width 是金区占整条火候条的比例，例如 0.12 代表 12%。「手气火热」额外增加 8 个百分点。

## 新菜的初始数值

| 菜 | 配方 | 基础价 | 解锁口碑 | 天气标签 |
| --- | --- | ---: | ---: | --- |
| 关东煮拼盘 | 白萝卜 + 蔬菜 + 汤底 | ¥22 | 58 | 雨夜 ×1.15 |
| 秘制烤香菇 | 香菇 + 秘制酱 | ¥22 | 60 | 寒潮 ×1.20 |
| 辣炒时蔬 | 蔬菜 + 辣椒 + 秘制酱 | ¥24 | 70 | 寒潮 ×1.20 |
| 酸辣柠檬汤 | 柠檬 + 辣椒 + 汤底 | ¥23 | 70 | 雨夜 ×1.15 |
| 黄油菌菇饭 | 稻米 + 香菇 + 黄油块 | ¥26 | 75 | 雨夜 ×1.15 |
| 深夜黄油焖锅 | 白萝卜 + 香菇 + 辣椒 + 黄油块 | ¥28 | 80 | 寒潮 ×1.20 |

菜谱、种子和辅料按当前口碑解锁。已经买到的种子可以继续种，已有成品可以继续出售。顾客的偏好从已解锁的同类菜中抽取。点到进阶菜的顾客，其预算至少能覆盖该菜的完美亲民价。

浇水提供 1 天生长进度。雨夜结算给香菇额外增加 1 天，因此香菇在雨天浇水可一次增加 2 天，未浇水也有雨夜的 1 天。柠檬和辣椒复收仍需再累积 2 天生长进度。

## 辅助函数

库存快照用平铺字典。作物、辅料和成品分别用其稳定 ID，种子不占共享仓位。

```gdscript
var inventory := {"radish": 1, "vegetable": 1, "stock": 1, "grilled_rice_ball": 37}

var unlocked := GameConfig.get_unlocked_recipes(58)
var has_materials_and_space := GameConfig.can_cook("oden_platter", inventory)
var estimated_price := GameConfig.calc_sell_price("oden_platter", 2, "rain")
var slots_left := GameConfig.storage_space_left(GameConfig.storage_used(inventory))
```

- can_cook 检查材料和制作后的仓位。它会计算扣掉材料、留出一份成品所需的空间，所以满仓也可以做出能腾出仓位的菜。口碑单独通过 get_unlocked_recipes 或 is_unlocked 检查。
- get_unlocked_recipes 返回按配置顺序排列的菜谱副本。
- calc_sell_price 接收天气 ID（clear、rain、cold）或带 id 的天气字典。负数火候焦糊，0 或 1 为标准，2 及以上为完美。可传第四个参数作为菜单档位倍率。先取整档位菜单价，再乘火候及天气系数，最后四舍五入到整数。
- storage_used 可传第二个参数预留仓位。正常营业时，灶台里已扣料的菜预留 1 格。采购和收获也使用同一个 40 格上限。

## 增加数据和兼容旧档

GameData 自动从 GameConfig 生成游戏运行时的下标视图。作物、种子库存和快捷位按作物 ID 保存，原六种作物的旧档下标会迁移到对应 ID。新增作物可放在任意位置，ID 保持唯一且稳定。种子箱和种子包每页显示六种，按 Tab 翻页，在种子包按 4–9 可绑定到工具栏。辅料和菜谱仍按原下标保存，新增条目追加到表尾。新增菜品会进入料理和今晚菜价列表。顾客可点已解锁的菜，做成成品后会进入夜晚道具栏。

从项目根目录运行配置专项检查。

```powershell
godot --headless --path . --script res://tools/game_config_test.gd
```
