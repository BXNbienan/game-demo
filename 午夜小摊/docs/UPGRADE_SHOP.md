# 灯下杂货升级商店

走到夜市街上的灯下杂货门口，提示出现后按 **E**。在面板上用 **1–4**、**↑ / ↓** 或鼠标选择商品，按 **Enter** 或点击「购买」。面板随现金和等级更新购买状态。**Esc** 关闭，**F** 进入原有杂货铺室内。

| 商品 | 价格 | 效果 |
|---|---:|---|
| 储物柜扩容 Lv.1 | ¥180 | 共享仓储 40 → 70 格，解锁 Lv.2 |
| 储物柜扩容 Lv.2 | ¥550 | 共享仓储 70 → 120 格 |
| 自动洒水器 | ¥160／个 | 限购 4 个，清晨浇水覆盖 3×3 格 |
| 吧台进货扩容 | ¥240 | 每种辅料的库存上限 10 → 25 份，采购仍受共享仓储约束 |
| 双灶台升级 | ¥320 | 制作时间缩短 35%，可批量做两份 |

白天在农场按 **P** 切换到洒水器放置模式，面朝空的已开垦田格，按 **E** 或点鼠标左键放置。天亮先结算前一天的生长，再给每个洒水器周围 3×3 内的已开垦田格浇水。覆盖到农田边缘时仅浇田内格子，播种会保留当天已浇水状态。已有固定洒水器的存档继续保留该设施。

买完双灶台后，在料理台按 **Enter** 做一份，按 **Shift+Enter** 做两份。批量制作开灶前检查两倍材料，并为两份成品预留仓位。火候判定执行一次，两份成品同品质，分别记录实际食材成本。升级、未用洒水器、田里安装位置和做到一半的批次随存档保存。

## 场景与接口

```text
Main (Node2D)
├─ WorldYSort (Node2D)
│  └─ FarmSprinklers (Node2D)
│     └─ Sprinkler (Node2D) [每次放置或读档时实例化]
└─ UILayer (CanvasLayer)
   └─ UpgradeShopPanel (Control)
      └─ Purchase (Button)
```

- [GameState.gd](../scripts/autoload/GameState.gd) 是全局单例。购买状态存于 `GameState.upgrades`，放置坐标存于 `GameState.sprinkler_tiles`，坐标类型为 `Vector2i`。
- `GameState.get_storage_limit()` 返回当前共享仓储容量。检查菜谱时可调用 `GameConfig.can_cook(recipe_id, inventory, servings, limit)`，将当前容量作为最后一个参数。
- `GameState.get_seasoning_buy_limit()` 返回单种辅料的采购库存上限。 `GameState.has_double_stove()` 返回当前是否拥有双灶台。
- [UpgradeShopPanel.gd](../scripts/ui/UpgradeShopPanel.gd) 绘制商品行与占位图标。[Sprinkler.gd](../scripts/world/Sprinkler.gd) 绘制田里的像素洒水器。结算账单单独列出设施升级支出。

```powershell
godot --headless --path . --script res://tools/upgrade_shop_test.gd
```
