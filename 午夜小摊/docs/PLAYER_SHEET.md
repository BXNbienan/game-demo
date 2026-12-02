# 斗笠主角图集与控制

[透明 player_sheet.png](../assets/sprites/player_sheet.png) 是 256×256 的 RGBA 图集。每格 64×64，依次是下、上、右、左。每帧水平居中，底部边缘落在格内 y=61（从 0 计）。图集使用最近邻重采样，导入使用无损压缩和 Nearest 过滤。

## 场景节点

```text
WorldYSort
└─ Player (CharacterBody2D, PlayerController.gd)
   ├─ CollisionShape2D (8×9, position = (0, -4))
   ├─ AnimatedSprite2D (Nearest, scale = (0.5, 0.5), offset = (0, -29))
   ├─ GroundShadow (半透明像素椭圆, z_index = -1)
   ├─ Camera2D (沿用项目的跟随与物理插值)
   └─ CarryAnchor (Node2D, PlayerCarryVisual.gd)
```

精灵使用 64 px 帧中心 y=32。脚底边缘 y=61，故绘图偏移为 `32 − 61 = −29`，使脚底与角色原点对齐。半比例让斗笠角色的高度适合当前地图。

## 自动切帧与上菜

`build_sprite_frames(player_sheet, idle_sheet)` 为两张图集分别切帧。行走使用原图，每个方向以 8 FPS 播放四帧。松键后保留朝向，切到站姿图集。站姿同样按下、上、右、左排列，每行四帧，时长依次为 0.8、0.5、0.7、0.5 秒。脚掌固定，斗笠和肩膀随呼吸起伏。移动支持八方向，斜走时优先保持朝向轴，行走中换向延续步态进度。[站姿图集](../assets/sprites/player_idle.png) · [角色控制器](../scripts/actors/PlayerController.gd)

端菜脚本从现有夜晚快捷栏读取选中的菜，沿用餐盘图标与蒸气。控制器调整 `CarryAnchor`。朝下或侧面时餐盘画在角色前面，朝上时举到斗笠上方并降低一层。晃动与行走帧相位同步。选空槽后餐盘隐藏。 [PlayerCarryVisual.gd](../scripts/actors/PlayerCarryVisual.gd)

## 重新生成图集

```powershell
python tools/prepare_player_sheet.py "你的白底精灵表.png" assets/sprites/player_sheet.png
godot --headless --path . --script res://tools/prepare_player_idle.gd
```

[完整 Pillow 脚本](../tools/prepare_player_sheet.py) 在 4×4 原网格内检测每个角色的主体和轮廓，按露出的面部自动识别侧脸朝向。朝右循环采用源图第 4 行第 2 列、第 4 行第 1 列、第 4 行第 4 列、第 3 行第 1 列。每个左向格都是对应右向格的完整镜像。

```powershell
godot --headless --path . --fixed-fps 120 --script res://tools/player_controller_test.gd
```
