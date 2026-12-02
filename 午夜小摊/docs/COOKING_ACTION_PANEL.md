# 可视化料理台

在店内靠近备菜台或灶台按 C。按 Tab 翻页，按 1–6 或点击左侧菜谱，然后按 Enter 开灶。左侧显示配方用量、成品库存和预计售价。已有成品时，预计售价采用库存中下一份成品的火候。购买[双灶台](UPGRADE_SHOP.md)后制作时间缩短 35%，按 Shift+Enter 可消耗两倍配方，用一次火候流程做出两份同品质成品。

| 锅具 | 操作 |
| --- | --- |
| 烤网 · 炙烤 | 第一次空格翻面，第二次空格起锅 |
| 平底锅 · 爆炒 | 第一次空格颠勺，第二次空格起锅 |
| 汤锅 · 慢煮 | 在金区轻点空格起锅，或长按让火候向金区收拢。连续保持 1.5 秒自动起锅 |

双动作的成品按两次里较低的等级结算。绿区是标准，金区是完美，两侧红区是焦糊。倒计时内未完成动作的成品会焦糊。主动收摊时，锅里已有判定的菜按已取得的火候入库，尚未判定的按标准入库。

完美成品的火候倍率为 1.3，成交额外获得 2 点口碑。焦糊倍率为 0.6，标准倍率为 1.0。天气系数一同计入实际报价。每连续三次达成完美火候，下一道菜触发一次「手气火热」。单灶游标每秒扫过的比例从 0.79 降为 0.57，金区在菜谱设定基础上增加 8 个百分点。

## 场景节点树

```
Main (Node2D)
├─ CookingSystem (Node) [cooking_system.gd]
└─ UILayer (CanvasLayer, layer = 10)
   ├─ GameUI (Node2D)             # 紧凑 HUD 与经营面板
   └─ CookingActionPanel (Control) [CookingActionPanel.gd]
      └─ Stage (Node2D) [CookingStage.gd]
         ├─ Rig (Node2D)
         │  ├─ Cookware (Node2D)
         │  ├─ Ingredients (Node2D)
         │  └─ Steam (CPUParticles2D)
         ├─ Product (Node2D)
         └─ FloatingFeedback (Label)
```

面板逻辑尺寸为 452×146，使用居中锚点。480×270 逻辑视口中，牌匾木框从 y=51 到 y=197，Toast 在 y=32–48 显示，道具栏名称提示从 y=200 开始。在 1440×810 下整数放大 3 倍。左侧菜谱约占 35%，右侧是锅具舞台、火候条和完美火候印章。

## 完整文件和接线

| 文件 | 职责 |
| --- | --- |
| [CookingActionPanel.tscn](../scenes/ui/CookingActionPanel.tscn) | 可实例化的面板场景 |
| [CookingActionPanel.gd](../scripts/ui/CookingActionPanel.gd) | 菜单、火候条、信号接线和短促相机震动 |
| [CookingStage.gd](../scripts/ui/CookingStage.gd) | 像素场景、锅具、食材、出锅动画和粒子贴图 |
| [CookingHeat.gd](../scripts/systems/CookingHeat.gd) | 独立的火候状态机和可存档游标 |
| [cooking_system.gd](../scripts/systems/cooking_system.gd) | 原料消耗、跨面板计时、火候入库和连击奖励 |
| [GameConfig.gd](../scripts/data/GameConfig.gd) | 菜谱的 cook_type、金区宽度与火候、天气售价倍率 |

CookingActionPanel 监听 CookingSystem 的 cook_started、cook_flipped、cook_finished 和 cook_restored。Main 转发按键，Cookware、Ingredients 和 Product 由代码绘制。Tween 负责下料、颠勺和成品弹跳，粒子使用代码生成的 3×3 像素图。场景不需要额外美术资源。换图时选中 Stage，在检查器填写 Grill Texture、Pot Texture 或 Pan Texture。每张锅具图以锅头上方 12 像素处为中心，锅具节点继续参与颠勺动画。

十二道菜按料理类型映射到三种锅具。制作中的游标、已完成动作、连击和下一道菜的奖励随存档保存。旧档里已经在锅中的菜会继续原倒计时，保留已判定火候。长按作为实时输入，读档后重新按键开始稳火。菜谱字段见[经营配置](GAME_CONFIG.md)。

## 无外部美术试玩

从项目目录运行以下命令。命令中的 godot 可以替换为 Godot 4 可执行文件的完整路径。演示直接打开有食材的厨房，使用实际游戏中的动作规则和 UI。演示进程禁用正式存档槽。

```powershell
godot --path . --script res://tools/cooking_action_demo.gd
```

运行自动检查可使用以下命令。测试覆盖鼠标选菜、缺料、两次空格、长按稳火、连击、出锅、旧档恢复、报价和入账。

```powershell
godot --headless --path . --script res://tools/cooking_action_test.gd
```
