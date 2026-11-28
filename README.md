# ProCam 构图大师

**会教你拍、帮你拍、替你证明的鸿蒙原生相机。**

ProCam 是一款面向 HarmonyOS NEXT 的垂直相机应用：端侧 AI 实时构图引导、30+ 姿势描边、XMAGE / 胶片色卡直出、分布式双机监看，以及带 HUKS 硬件签名的工程防伪水印。所有照片、构图分析与签名默认只在本机完成。

> 状态：可独立编译运行的 V1.0 MVP 实现。取景器在无相机硬件的模拟器 / 预览器中使用内置演示画面；CameraKit、分布式 H.265 推流与 HMS IAP 的接入点已在架构中预留，详见 [实现状态](docs/implementation-status.md)。

![ProCam 取景器设计原型](docs/screenshots/prototype_camera.png)

> 本机验证（2026-11-28）：DevEco Studio 6.1.1 + HarmonyOS 6.1.1 SDK / API 24 构建通过；`build-profile.json5` 的 target/compile SDK 为 `6.1.1(24)`，`modelVersion` 为 `5.0.0`。

---

## 它解决什么问题

| 人群 | 痛点 | ProCam 的做法 |
|---|---|---|
| 帮人拍照的「小李」 | 不懂构图，拍完才发现切脚、地平线歪 | 端侧主体识别 + 几何箭头 + 轻振动，把人放回黄金点位 |
| 摄影爱好者「老陈」 | 系统相机手动参数不直观，风格要后期 | 专业参数面板、实时直方图、40 款 XMAGE / 胶片颜色矩阵 |
| 小红书博主「Momo」 | 一个人拍要反复跑动 | 双机无线监看、远程对焦、镜像、3s / 10s 倒计时快门 |
| 工程监理「王工」 | 水印易被质疑篡改，归档耗时 | HUKS 硬件签名 + 短校验码 + 二维码，离线验真、按项目归档 |

## 核心能力

- **AI 实时构图引导**：三分 / 螺旋 / 对角 / 中心 / 骨骼 / 无网格 6 种辅助线；主体偏离时显示半透明目标框、方向箭头与「向右半步 / 降低机位」提示；对齐瞬间琥珀黄过渡到信号绿并轻振动。
- **30+ 姿势模板**：站姿 / 坐姿 / 倚靠 / 半身 / 合影五类，骨骼点描边实时评分，≥85 分可开启达标自动拍。
- **40 款 XMAGE / 胶片色卡**：原色、鲜艳、明快、黑白，XMAGE 自然 / 胶片 / 电影，Portra、Velvia、Cinestill 等，4×5 颜色矩阵实时预览，强度 0–100% 可调。
- **工程水印与防伪**：8 套模板，时间、经纬度、海拔、天气、项目、部位、拍摄人、备注字段可配；HUKS ECDSA P-256 签名，短校验码 + 二维码，离线验真与裁剪篡改模拟。
- **本地相册**：按时间倒序、项目 / 校验码搜索、全部 / 水印照 / 收藏筛选；详情页展示 EXIF、色卡、构图评分、签名类型、公钥指纹与时间/定位来源。
- **项目管理**：多工程项目增删改、当前项目切换、按项目归档与今日打卡统计。
- **双机监看**：同账号可信设备发现、主机推流状态、副机无线取景、点击远端对焦、镜像、色卡、同步倒计时快门。
- **服务卡片**：2×2 光学速启（构图 / 水印 / 色卡 / 监看）与 2×4 工程打卡（项目、今日张数、HUKS 状态、打卡 / 验真）。
- **隐私优先**：构图分析、超分、签名全部端侧；无广告 / 统计 SDK；相机、位置、分布式权限按需申请，可随时撤回。

## 工程水印的防伪链路

1. 首次开启防伪水印时，在 **HUKS** 内生成不可导出的 ECDSA P-256 密钥对，私钥常驻 TEE。
2. 拍摄后对成片 JPEG 像素流计算 **SHA-256**，并把时间、经纬度、项目、部位、色卡、构图评分拼接为规范化元数据计算摘要。
3. 使用 HUKS 对摘要签名，生成 `PC-XXXX-XXXX` 短校验码；短码与二维码写入水印角标，签名与公钥指纹写入本地索引。
4. 任何人可在「防伪验真」页重新计算图像哈希并用本机公钥验签：原图通过；裁剪、重新压缩或修改时间 / 项目字段都会失配标红。
5. 若设备不提供 HUKS（如部分模拟器），自动降级为软件演示签名，并在 UI 与结果中明确标注，不伪装成硬件签名。

> 防篡改校验用于内部工程留痕与核验，不构成司法鉴定、公证或权威时间戳。如需司法采信，请结合可信时间戳或第三方鉴定服务。

## 演示素材

| 取景器演示场景 | 工程水印演示成片 |
|---|---|
| ![演示场景](entry/src/main/resources/rawfile/demo/scene_gallery.jpg) | ![工程水印成片](entry/src/main/resources/rawfile/demo/gallery_01.jpg) |

> 演示场景与成片由生成式模型生成，仅用于展示取景、色卡与工程水印效果；正式上架前请替换为原创或已获授权的摄影素材。应用图标、UI 与图标资源为本工程原创。

## 设计原型

| 取景器 | 相册 |
|---|---|
| ![取景器](docs/screenshots/prototype_camera.png) | ![相册](docs/screenshots/prototype_gallery.png) |

| 设置 | 双机监看 |
|---|---|
| ![设置](docs/screenshots/prototype_settings.png) | ![双机监看](docs/screenshots/prototype_dual.png) |

> 以上为 `prototype.html` 的界面原型，用于展示设计语言与信息架构；ArkTS 实现遵循同一套 Design Tokens 与交互逻辑。

## 快速开始

### 环境

- DevEco Studio 6.0 及以上（HarmonyOS SDK，API 20+；工程 `compileSdkVersion` 为 26.0.0）
- 手机 / 平板 / 2in1 模拟器或真机
- 工程包名：`tech.zhongbei.procam`

### DevEco Studio

1. 打开 `ProCam` 工程，等待 `Sync` 完成。
2. 在 `File > Project Structure > Signing Configs` 勾选自动签名，或配置自己的调试证书。
3. 选择 `entry` 模块，运行到设备。
4. 首次启动会展示隐私说明与 3 屏能力引导；同意后即可进入取景器。

### 命令行（已有 DevEco SDK / hvigor 环境）

```bash
export DEVECO_SDK_HOME="/Applications/DevEco-Studio.app/Contents/sdk"
export PATH="$DEVECO_SDK_HOME/../tools/node/bin:$DEVECO_SDK_HOME/../tools/hvigor/bin:$PATH"

hvigorw --mode module -p module=entry@default -p product=default -p buildMode=debug assembleHap --no-daemon
# 未签名包：entry/build/default/outputs/default/entry-default-unsigned.hap
```

上架前请把 `build-profile.json5` 的 `runtimeOS` 切回 `"HarmonyOS"`、`compatibleSdkVersion` 改为 `"6.0.0(20)"`，并使用 DevEco 的 HarmonyOS SDK 与发布证书签名。当前仓库为便于在 OpenHarmony SDK 上独立编译，使用了 `"OpenHarmony"` 运行时。

## 工程结构

```text
ProCam/
├── AppScope/                       # 应用级配置、图标、名称
├── entry/
│   ├── src/main/
│   │   ├── ets/
│   │   │   ├── entryability/       # 窗口、主题、断点、快捷方式意图
│   │   │   ├── entryformability/   # 2×2 / 2×4 服务卡片数据
│   │   │   ├── pages/              # 取景器、相册、详情、验真、项目、会员、监看…
│   │   │   ├── components/         # HDS 组件、构图层、水印层、姿势缩略图、隐私弹窗
│   │   │   ├── services/           # AppStore、HUKS、水印、定位、时间、表单、设备发现
│   │   │   └── widget/pages/       # 服务卡片 ArkTS UI
│   │   ├── resources/
│   │   │   ├── base/media/         # 40+ 单色 SVG 图标、演示场景、应用图标
│   │   │   ├── base/profile/       # 路由、卡片、快捷方式配置
│   │   │   └── rawfile/            # 演示成片、法律文档
│   │   └── module.json5            # 权限、Ability、Form Extension
│   └── build-profile.json5
├── docs/                           # 架构、实现状态、上架文案、截图
├── prototype.html                  # 高保真交互原型（设计基准）
├── 需求与设计文档.md                # PRD / UI / 技术设计
└── README.md
```

## 已实现 / 演示 / 待接入

| 范围 | 状态 |
|---|---|
| 取景器 UI、6 种辅助线、几何引导、对齐反馈、触感 | ✅ 已实现（演示画面） |
| 40 款色卡、强度调节、实时颜色矩阵 | ✅ 已实现 |
| 32 个姿势模板、骨骼描边、评分、达标自动拍 | ✅ 已实现（评分为演示算法） |
| 8 套水印模板、项目字段、实时水印、项目管理 | ✅ 已实现 |
| SHA-256 + HUKS / 软件签名、二维码、离线验真、篡改模拟 | ✅ 已实现（HUKS 不可用时诚实降级） |
| 相册、搜索、筛选、详情、收藏、删除、保存到系统图库 | ✅ 已实现 |
| 设置、隐私、法律文档、备份导出、抹除本地数据 | ✅ 已实现 |
| 会员页、Pro 权益、恢复购买入口 | ✅ 已实现（本地体验解锁，IAP 接入点预留） |
| 2×2 / 2×4 服务卡片 | ✅ 已实现 |
| 双机监看 UI、设备发现、遥控快门、倒计时、镜像 | ✅ 已实现（真实 H.265 软总线推流待接入） |
| CameraKit 实时预览与真实拍照 | 🔌 接入点已预留（`CaptureService` / `Viewfinder`） |
| Core Vision Kit 真实骨骼点 / 主体分割 | 🔌 接入点已预留（`CompositionGuidance` / `PoseLibrary`） |
| Core Speech Kit 离线 TTS | 🔌 语音模式当前降级为 Toast + 振动 |
| HMS IAP Kit / 团队云归档 / PC 端 PDF | 🔌 商业版接入 |
| 手表 HAP / 小艺意图 / 实况窗系统集成 | 🔌 V1.1 接入 |

详见 [实现状态](docs/implementation-status.md)。

## 隐私与合规

- 全部照片、构图分析、色卡与签名默认端侧处理，不上传云端；
- 防伪私钥由 HUKS 在 TEE 内生成与保管，私钥不出端；
- 不采集人脸特征、不读取通讯录 / 短信、不包含广告或第三方统计 SDK；
- 相机、位置、分布式数据协同权限按需申请；拒绝任一权限不影响单机拍摄、相册与离线验真；
- 应用内提供《用户协议》《隐私政策》《个人信息收集清单》《第三方信息共享清单》与《会员服务协议》全文；
- 支持导出本地备份与抹除全部本地数据及签名密钥。

## 文档

- [架构说明](docs/architecture.md)
- [实现状态与接入清单](docs/implementation-status.md)
- [上架文案与素材建议](docs/store-listing.md)
- [1.0.0 发布说明](docs/release-notes-1.0.0.md)
- [素材来源与授权说明](docs/asset-sources.md)
- [PRD / 需求与设计文档](需求与设计文档.md)
- [高保真原型](prototype.html)

## 反馈

- 邮箱：hello@zhongbei.tech
- 应用内：设置 → 意见反馈
- 工程问题请附设备型号、系统版本与复现步骤（如涉及 HUKS，请说明是否真机）。

---

ProCam 是独立第三方应用，与华为技术有限公司无隶属关系。XMAGE、HarmonyOS、HUKS 等名称归其权利人所有。
