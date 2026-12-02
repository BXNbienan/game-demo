# 打烊结算与次日风向

夜市 20:00 开张，最迟 02:00 打烊。可以用 G 主动收摊；当晚的客人都已处理、锅里没有在做的菜时，也会自动结算。时间到时，未接待的顾客会离开，锅里的菜按已取得的火候入库。

## 账本与预告

- [DailyStats.gd](../scripts/autoload/DailyStats.gd) 是账本 Autoload。种子箱、辅料采购和杂货店传入实际扣掉的现金，成交记录实际售价（含小费）、消耗的食材成本和菜品。现金净收益为营收减去本日种子、辅料与设施升级支出。售出食材成本包含以前备下的食材，单独显示。热销按成交份数，最赚按累计销售毛利计算。
- [DailyForecastManager.gd](../scripts/autoload/DailyForecastManager.gd) 从六条晴夜、雨夜、微凉夜事件随机抽出一条。打烊时生成，进入次日后成为当天预告，开市后生效。雨夜的月见汤屋客满给指定汤品增加 25% 售价；晴夜的老王烤串缺货会把指定菜在随机点单池里的权重乘二。已经有固定喜好的常客保留原来的偏好。
- [NightSummaryPanel.tscn](../scenes/ui/NightSummaryPanel.tscn) 和 [NightSummaryPanel.gd](../scripts/ui/NightSummaryPanel.gd) 绘制竖版宣纸账簿。数字滚动结束后按现金净收益盖章。¥100 起为「大吉」，¥40 起为「兴旺」，低于 ¥40 为「平顺」。按钮与 Enter 走同一条跨日流程，在淡到全黑时推进一天。

```text
Main (Node2D)
└─ UILayer (CanvasLayer)
   ├─ NightSummaryPanel (Control) [NightSummaryPanel.gd]
   │  ├─ NextDay (Button)
   │  └─ EvaluationSeal (Control) [RedSealBadge.gd]
   ├─ GameUI (Node2D)             # HUD 与黑屏淡入淡出
   └─ FarmForecastBadge (Control) [FarmForecastBadge.gd]
      ├─ Button                   # 运行时创建
      └─ Control                  # 运行时创建的风向卡片
```

## 接入风向查询

```gdscript
var premium := DailyForecastManager.get_price_multiplier("hot_soup")
var demand_weight := DailyForecastManager.get_demand_multiplier("veggie_roll")
```

查询使用生效中的那一夜。店内菜价预览和实际成交共用 ServeSystem。成交按基准价、火候、风向及连击倍率相乘后统一取整。想加风向时，在 EVENTS 中追加唯一 ID、天气、店铺文案、菜品 ID、作物 ID，以及售价或点单权重。

农场左上角可点击预告。卡片会把推荐作物限定为已解锁的种子品种。天亮时先结算昨天的浇水和生长，再由已放置的洒水器给周围 3×3 内的已开垦田格浇水。见[灯下杂货](UPGRADE_SHOP.md)。

预告和账单明细随存档保存。读档可以恢复正在显示的收据和预告。老存档原有的营收、成本与采购总额仍可读取，分项及单品销售从更新后的实际交易开始记录。

```powershell
godot --headless --path . --script res://tools/night_summary_test.gd
```
