# HorrorCut — 第一人称心理恐怖 × 剪辑改命 Demo

> **Edit a film to change its events and survive.**  
> 一款基于 **Unreal Engine 5.8** 制作的第一人称心理恐怖交互 Demo。玩家在遭遇致命事件后进入“剪辑台”，通过重排事件镜头卡片的先后顺序改写因果，从而在现实中存活下来。

![HorrorCut 街区夜景封面](docs/images/street_after.png)

> 🎬 **实机演示视频**：*（可将录屏 mp4 直接拖到 GitHub README 编辑框内嵌播放，或贴上 B 站链接）*  
> 🎮 **免安装试玩包**：可在仓库右侧 **Releases** 页面下载 Windows `.zip` 可玩包（无需安装 UE）。

---

## 1. 核心玩法循环（Core Gameplay Loop）

```mermaid
flowchart LR
    A["第一人称探索与道具交互 (E)"] --> B["按当前镜头顺序依次触发事件"]
    B --> C{"因果顺序是否正确？"}
    C -- "错误（车祸 / 被抓）" --> D["片段中断 → 进入剪辑台 (Tab)"]
    D --> E["拖动重排镜头卡片 (SlotA / B / C)"]
    E --> F["确认重演 (Enter)"]
    F --> B
    C -- "正确" --> G["改写命运 → 推进至下一章节"]
```

### 双关卡设计递进

| 关卡 | 地图资产 | 场景与核心交互道具 | 设计目标 |
| :--- | :--- | :--- | :--- |
| **第一章：街区序章** | `Lvl_Opening_Neighborhood` | 主角民宅 + 夜间街区（失联报警信 `Film_PoliceEnvelope`、车边备胎 `Film_SpareTire`、保养提醒手机 `Film_MaintenancePhone`） | **规则教学关**：让玩家通过低压力的 3 步因果推理（`保养提醒 → 检查备胎 → 失联通知`）掌握“剪辑重排改写结局”的核心机制。 |
| **第二章：姐妹庄园** | `Lvl_Sisters_Manor_Blockout` | 多层封闭老宅（摄像机观察、衣柜躲藏、病床解救、多房间探索与看守压迫） | **压力升级关**：在密闭恐怖空间中将“时序解谜”与“潜行躲避”结合，强化心理压迫感与观察决策。 |

---

## 2. 视觉与场景迭代对比（Visual Polish）

为了在有限周期内快速摆脱白盒原型感并建立统一的恐怖电影氛围，项目经历了 **白盒搭建 → 轻度光影/程序化材质 → 中度资产替换与布局精修** 三个阶段：

### 街区夜景（白盒 → 光照/体积雾/程序化材质/Blender 写实资产替换）

| 初始白盒阶段 | 美化与资产替换后 |
| :---: | :---: |
| ![街区白盒](docs/images/street_before.png) | ![街区美化后](docs/images/street_after.png) |

### 庄园室内（穿模/悬空排查与布局优化）

| 房间 | 优化前（道具穿模/悬空/布局凌乱） | 优化后（动线清晰/合理贴地与靠墙） |
| :--- | :---: | :---: |
| **主卧** | ![主卧优化前](docs/images/manor_bedroom_before.png) | ![主卧优化后](docs/images/manor_bedroom_after.png) |
| **浴室** | ![浴室优化前](docs/images/manor_bath_before.png) | ![浴室优化后](docs/images/manor_bath_after.png) |

---

## 3. 技术与制作亮点（Technical Highlights）

- **状态机驱动的玩法总控（`BP_ManorGameplay`）**
  - 使用统一状态变量（`MenuMode`、`Playing`、`Editing`、`Phase`、`Step`、`Expected`、`SlotA/B/C`）管理双关卡完整流程，并通过 `BP_HorrorCutCheckpoint` 实现跨关存档与读档。
  - **第一关交互重构**：将原序章的自动计时播片重构为与第二关一致的“自由移动 + 距离与视线点积（`DotProduct`）判定 + `E` 键触发道具事件”交互循环（`OpeningPlayInteract` / `OpeningCheckProp`），统一两关玩法手感。
- **世界空间程序化母材质管线（`M_ArchSurface`）**
  - 基于 `WorldPosition` 构建无 UV 拉伸的多层程序化噪点母材质，统一输出反照率微变、粗糙度变化（`RoughnessVariation`）与微法线细节，一套母材质驱动 30+ 建筑与室内材质实例（柏油路、混凝土、砖墙、哑光乳胶漆、旧木地板等）。
- **恐怖电影级光影与后期氛围**
  - 开启 `ExponentialHeightFog` 体积雾，构建**冷蓝月光（DirectionalLight + SkyLight）vs 暖琥珀钠灯（街灯）**的冷暖对比；
  - `PostProcessVolume` 配置低饱和度冷阴影、强化接触 AO、暗角、轻微镜头色差与 35mm 胶片颗粒，贴合“剪辑胶片”主题。
- **Blender + AI 资产（Meshy）精修工作流**
  - 使用 **Blender 5.3** 制作并导出替换街区与庄园的占位体（带弯臂与自发光灯罩的鹅颈路灯 `SM_StreetLamp`、多级分叉夜树 `SM_HorrorTree`、不规则灌木 `SM_HorrorShrub`）；
  - 对 16 个 Meshy 角色与家具材质进行二次 PBR 精修（压沉反照率、分级重映射粗糙度去除“AI 塑料油光”、增强法线立体感）。

---

## 4. 操作说明（Controls）

| 按键 | 功能 |
| :--- | :--- |
| `W / A / S / D` | 移动 |
| `鼠标` | 旋转视角 / 剪辑台拖动卡片 |
| `E` | 与聚焦道具交互 / 触发当前镜头事件 |
| `Tab` | 打开剪辑台重排镜头顺序 |
| `Enter` | 确认开始 / 播放当前镜头顺序 |
| `R` | 重置当前阶段 |
| `Esc` / `P` | 暂停菜单 |

---

## 5. 本地运行方式（How to Run）

1. 安装 **Unreal Engine 5.8**（Epic Games Launcher）。
2. Clone 本仓库后，双击根目录下的 `HorrorCut.uproject` 打开项目。
3. 在内容浏览器中打开起始关卡 `/Game/Opening/Maps/Lvl_Opening_Neighborhood`，点击 **Play (PIE)** 即可完整体验两关内容。

---

## 6. 目录结构（Project Structure）

```text
HorrorCut/
├── HorrorCut.uproject          # UE 5.8 工程入口
├── Config/                     # 引擎、输入与渲染配置
├── Content/
│   ├── Architecture/           # 程序化母材质 M_ArchSurface 与建筑材质实例
│   ├── Characters/             # 角色模型与动画（HeShan / XuTang / XuWan）
│   ├── Opening/                # 第一关：街区序章地图
│   ├── StoryManor/             # 第二关：庄园地图、核心蓝图 BP_ManorGameplay、HUD 与音效
│   └── Props/                  # Blender 自制恐怖资产包 HorrorPack 与精修 Meshy 道具
└── docs/images/                # README 展示截图与迭代对比图
```
