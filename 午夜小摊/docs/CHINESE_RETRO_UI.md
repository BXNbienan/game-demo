# 中式像素界面接入

[ChineseRetroTheme.gd](../scripts/ui/ChineseRetroTheme.gd) 用 `Image` 生成宣纸纹、焦糖老木和铜钉，封装为可复用的 `StyleBoxTexture` 九宫格。默认正文为墨色，按钮按下整体下沉 2 个逻辑像素，填充条有青瓷水量和金色火候两个版本。纹理只在第一次取用时生成。

把已有的 CanvasLayer 或 Control 传给下列方法即可。主题会应用到已有子树，并开启最近邻过滤。直接传入 `Font` 资源就能换成你自己的像素中文字体。省略第二个参数时，会沿用节点已有的默认字体或 Godot 回退字体。桌面项目的 Main 节点已经接好，可在检查器里直接填写 `chinese_ui_font`。

```gdscript
ChineseRetroTheme.apply_to_root($UILayer, preload("res://fonts/my_chinese_pixel_font.ttf"))
```

普通 `PanelContainer` 自动使用宣纸木框。深褐标题块可设为 `RetroPlaque`，配套文字设为 `RetroPlaqueLabel`。普通 `ProgressBar` 是青瓷蓝，火候进度控件可设为 `RetroHeat`。多区间火候条继续在现有料理脚本里绘制红、绿、金三区，并复用主题的槽样式。

```gdscript
$Header.theme_type_variation = &"RetroPlaque"
$Header/Label.theme_type_variation = &"RetroPlaqueLabel"
$HeatProgress.theme_type_variation = &"RetroHeat"
```

项目原有的手绘界面也使用这套资源。新写的 `_draw()` 可以用 `ChineseRetroTheme.sheet(self, bounds)` 画宣纸和标题块，用 `ChineseRetroTheme.font_for(self)` 取同一字体。现有控件上手动添加的样式或字体覆盖仍按 Godot 的优先级生效。

## 盖章

实例化 [RedSealBadge.tscn](../scenes/ui/RedSealBadge.tscn)。设置 `seal_text` 为一到两个字。方印可打开 `vertical`，小圆印可打开 `round_seal`。默认倾斜 −4°。账簿和料理台把印章设为默认隐藏，在结算完成后播放。

```gdscript
$RedSealBadge.seal_text = "大吉"
$RedSealBadge.play_stamp_anim()
```

[RedSealBadge.gd](../scripts/ui/RedSealBadge.gd) 在 0.18 秒内把印章从两倍大、透明状态落到实际大小，落地后轻晃并回到原倾角。

## 布局尺寸

游戏的 480×270 逻辑画布在 1440×810 窗口整数放大 3 倍。下表均用逻辑像素。

| 界面 | 样式与布局 |
|---|---|
| HUD | 右上角 76 px 宣纸卡，白天两行，夜晚加一行成交与排队 |
| 农场道具栏 | 底部居中保留 9 槽。选中槽上浮 4 px，使用朱红和暖金双框。右下角单独显示青瓷蓝水量竖槽 |
| 业务弹窗 | 种子箱、吧台采购、灯下杂货和料理台统一从 y=51 到 y=197。Toast 留在 y=32–48，道具名称提示从 y=214 开始 |
| 打烊账簿 | 夜间单独显示 264×225 的竖版账簿。虚线分隔营收、支出、净收益和次日预告，右下为评价印 |
| 靠近提示 | `[C] 做菜` 这类文案拆成左边朱红键帽和右边操作名。房间管理器仍负责从多个接近的设施中选出最近一个 |

加业务面板时，标题区可复用 20 像素高的牌匾，配方或商品行保持紧凑，底部操作提示留在木框内。替换中文字体后，建议用最长菜名、最高库存和最长的次日风向文案检查排版。
