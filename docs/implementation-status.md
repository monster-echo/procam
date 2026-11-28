# 实现状态与接入清单

> 更新：2026-11-28 · 版本 1.0.0
> 说明：本工程是一个可独立编译运行的 V1.0 MVP。硬件 / 云服务相关能力以「接入点」形式预留，UI 与本地闭环已完整实现。

## 1. 功能清单

| 编号 | 功能 | 状态 | 实现位置 |
|---|---|---|---|
| F01 | 相机取景与拍照 | 🟡 演示画面 + 快照成片；CameraKit 接入点已留 | `pages/Index.ets`、`services/CaptureService.ets` |
| F02 | 构图辅助线（6 种 + 水平仪） | ✅ | `components/GridOverlay.ets` |
| F03 | AI 实时构图引导 | 🟡 几何引导 / 评分 / 提示完整；真实骨骼点待 Core Vision Kit | `pages/Index.ets`、`GridOverlay.ets` |
| F04 | 姿势模板对齐（32 个） | ✅ 模板 / 描边 / 评分 / 达标自动拍 | `services/PoseLibrary.ets`、`PoseMini.ets` |
| F05 | 语音 / 振动提示 | 🟡 振动完整；语音降级 Toast，正式版接 Core Speech Kit | `services/PromptService.ets` |
| F06 | 风格色卡（40 款 + 强度） | ✅ | `services/ColorCardLibrary.ets` |
| F07 | 工程 / 打卡水印 | ✅ 8 模板、字段、实时预览、位置 / 透明度 | `components/WatermarkOverlay.ets`、`pages/WatermarkEditorPage.ets` |
| F08 | 防篡改校验码 | ✅ SHA-256 + HUKS / 软件降级 + 短码 + 二维码 + 离线验真 | `services/WatermarkService.ets`、`HuksSigner.ets` |
| F09 | 相册与详情 | ✅ 搜索 / 筛选 / 详情 / 收藏 / 删除 / 保存图库 | `pages/GalleryPage.ets`、`PhotoDetailPage.ets` |
| F10 | 权限与隐私引导 | ✅ 隐私弹窗、权限管理、法律全文、撤回说明 | `PrivacyDialog.ets`、`pages/LegalDocPage.ets` |
| F11 | 专业模式 | 🟡 可交互参数面板 + 直方图演示；真实参数待 CameraKit | `pages/Index.ets`（Pro Panel） |
| F12 | 分布式监看与遥控 | 🟡 UI / 设备发现 / 遥控交互完整；H.265 软总线推流待接入 | `pages/DevicesPage.ets`、`MonitorPage.ets` |
| F13 | 手表遥控 | 🔌 设备列表展示「遥控就绪」；Wear Engine HAP 待接入 | `DevicesPage.ets` |
| F14 | 主体分割换背景 | 🔌 未实现 | — |
| F15 | 图像超分 | 🔌 未实现 | — |
| F16 | 最佳一张推荐 | 🔌 未实现 | — |
| F17 | 服务卡片 2×2 / 2×4 | ✅ | `entryformability/EntryFormAbility.ets`、`widget/pages/*` |
| F18 | 实况窗 | 🟡 应用内胶囊 / 监看状态；Live View Kit 待接入 | `pages/Index.ets` |
| F19 | 小艺意图 | 🔌 快捷方式与 menuCode 已预留 | `module.json5`、`shortcuts_config.json` |
| F20 | 团队水印版 | 🔌 未实现 | — |
| F21 | 多机位 3 台+ | 🔌 未实现 | — |
| F22 | 模板商店 | 🔌 未实现（会员页预留） | — |
| F23 | AI 拍摄助手 | 🔌 未实现 | — |
| F24 | 自定义 LUT 导入 | 🔌 未实现 | — |

图例：✅ 已实现；🟡 本地可运行 / 演示或部分依赖系统能力；🔌 接入点 / 规划中。

## 2. 已落地的工程细节

- **单一状态源**：`AppStore` 使用 `@ObservedV2` + `@Trace`，页面通过 `@Local store` 绑定；设置、项目、模板、照片索引持久化到 Preferences。
- **首启种子数据**：3 张演示成片复制到沙箱并真实签名，保证空环境也能体验相册、验真与篡改检测。
- **HUKS 真实签名**：ECDSA P-256、SHA-256、PADDING_NONE；私钥 TEE 内生成，导出公钥指纹；HUKS 不可用时降级软件签名并明示。
- **UTF-8 规范化**：签名 payload 使用 `util.TextEncoder` 编码，避免中文项目名 / 部位在签名时被截断。
- **离线验真**：重新计算图像哈希 + 元数据哈希 + 公钥验签；区分 `VALID / TAMPERED / FILE_MISSING / SIGNATURE_INVALID / NO_SIGNATURE`。
- **表单卡片**：主进程写快照，FormAbility 只读快照；拍摄后主动 push 更新。
- **响应式**：窗口宽度写入 AppStorage，≥840vp 切换左右分栏；相册列数 3/4/5。
- **深浅主题**：相机恒暗；HDS 面板、相册、设置跟随 `resources/dark`；`ThemeManager` 统一切换状态栏 / 导航栏内容色。
- **隐私合规**：隐私弹窗含协议链接，拒绝退出；设置内可预览弹窗、导出备份、抹除全部数据；法律文档随包内置。

## 3. 正式上架前必须完成的接入

### 3.1 CameraKit 实时预览与拍照

1. 新建 `services/HardwareCameraService.ets`，使用 `camera.getCameraManager()` 创建前 / 后摄、`PreviewOutput` 绑定 `XComponent`。
2. 申请 `ohos.permission.CAMERA`；拒绝时回退到当前演示画面，不阻断相册 / 验真。
3. 拍照使用 `PhotoOutput.capture()`，通过 `photoAssetAvailable` 或临时文件拿到 `PixelMap`。
4. 把 `PixelMap` 传给 `CaptureService.capture()` 替换快照来源；水印 / 签名 / 入库链路无需改动。
5. 如需把水印烧进真实原图，可在 `CaptureService` 中增加 `Canvas` 合成：`OffscreenCanvas` 绘制原图 + 水印文字 / 二维码，再 `ImagePacker` 输出。

### 3.2 Core Vision Kit / MindSpore Lite

- 新建 `CompositionAnalyzer`，从 `ImageReceiver` 降采样 YUV 帧，10–15Hz 识别人体框 / 骨骼点。
- 复用 `CompositionGuidance` 数据结构与 `PoseLibrary.scoreFor`；`GridOverlay` 已支持 13 个骨骼点的绘制。
- 采用「忙则丢帧」的单槽缓冲，禁止阻塞预览线程；温控降级到 5–8Hz。
- 端侧超分 / 主体分割可放在 `services/EditorService.ets`，从相册详情页进入。

### 3.3 分布式监看

- 使用 `distributedDeviceManager` 做同账号发现（已接入 `DeviceDiscoveryService`）。
- 预览 FBO → AVCodec H.265 硬编（720p@30、CBR 2–3Mbps、无 B 帧）→ 分布式软总线字节流。
- 监看端硬解 → `XComponent` 渲染；遥控信令 JSON 复用 `MonitorPage` 的交互状态。
- 手表端：Wear Engine 消息 / 文件通道，手机回传压缩缩略图。

### 3.4 商业与系统入口

- **IAP**：在 HarmonyOS 构建中引入 `@kit.IAPKit`，替换 `IapService` 的 `isSupported / purchase / restore`；商品 ID 与会员页 `IAP_PLANS` 保持一致。
- **Core Speech Kit**：在 `PromptService.notify` 的 `voice` 分支接入 `textToSpeech.createEngine`，离线优先；静音模式自动降级振动。
- **Live View Kit**：监看 / 倒计时期间创建实况窗，更新胶囊与展开态进度。
- **Intents Kit**：注册 `@InsightIntentPage` / `@InsightIntentFunction`，支持「打开工程水印」「人像构图」「校验照片」。
- **团队版**：模板锁定、成员打卡、端到端加密项目同步、PC 端 PDF 导出。

## 4. 已知限制

- 当前取景器使用 `rawfile/demo/scene_gallery.jpg` 演示画面，遥测中标注 `DEMO`；真实相机未接入。
- 构图评分、姿势相似度、专业参数面板为可交互演示算法，不代表真实 NPU 结果。
- 双机监看为 UI + 设备发现演示，不传输真实视频流。
- 会员购买为「本地体验解锁」，不产生真实扣款；正式版必须接入 IAP。
- 语音提示为 Toast + 振动降级；未接入离线 TTS。
- 服务卡片在部分模拟器 / 未安装桌面卡片的环境不可见，属系统能力差异。
- 未实现 F14–F16、F20–F24；路线图见 README 与 PRD。

## 5. 验收命令

```bash
# 静态编译
hvigorw --mode module -p module=entry@default -p product=default -p buildMode=debug assembleHap --no-daemon

# 真机 / 模拟器（需签名）
hdc install -r entry-default-signed.hap
hdc shell aa start -a EntryAbility -b tech.zhongbei.procam
```

建议按 [架构说明 · 测试与验收建议](architecture.md#5-测试与验收建议) 逐项走查。
