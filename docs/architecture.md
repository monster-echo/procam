# ProCam 架构说明

> 适用版本：V1.0.0（2026-11-28）
> 目标：在 HarmonyOS NEXT 上跑通「拍前构图引导 + 拍中风格 + 拍后交付/验真」闭环。

## 1. 设计约束

- **0 底部 TabBar**：取景器全屏优先，相册 / 设置 / 会员 / 验真通过缩略图、齿轮、Sheet 与路由进入。
- **单一画布定制 + 其余 HDS 原生**：取景器是唯一深度定制的画布；相册、项目、设置、会员、法律页尽量使用系统组件与资源限定词主题。
- **端侧优先**：构图、色卡、签名、验真全部本地完成；无自建服务器。
- **能力可降级**：HUKS / 定位 / 网络时间 / 分布式设备不可用时，功能降级并在 UI 中诚实标注，不阻断单机拍摄。
- **可独立编译**：当前仓库以 OpenHarmony SDK 26.0.0 验证编译；上架时切换 HarmonyOS SDK，业务代码无需改动。

## 2. 分层

```mermaid
flowchart TD
  UI["ArkUI 表现层\nIndex / Gallery / Detail / Verify / Projects / Monitor"] --> STORE["AppStore\n@ObservedV2 单一状态源"]
  UI --> SVC["能力服务\nCapture / Watermark / Location / Time / Permission / Form"]
  STORE --> PREF["Preferences\n设置 / 索引 / 模板 / 表单快照"]
  STORE --> FS["应用沙箱\nfilesDir/photos · backups"]
  SVC --> HUKS["HUKS\nECDSA P-256 + TEE"]
  SVC --> CRYPTO["Crypto Architecture Kit\nSHA-256"]
  SVC --> MEDIA["Media Library Kit\nSaveButton / 安全保存"]
  SVC --> LOC["Location Kit\nGPS + 逆地理"]
  UI --> CAM["CameraKit（接入点）\nPreview + PhotoOutput"]
  UI --> VISION["Core Vision Kit（接入点）\n主体 / 骨骼点"]
```

### 2.1 状态层 `services/AppStore.ets`

- `@ObservedV2` 单例，字段用 `@Trace`，页面 `@Local store` 直接绑定。
- 负责：设置、照片索引、项目、水印模板、会员状态、表单快照、存储统计。
- 持久化：`preferences`（`procam_prefs_v1`），JSON 序列化；照片文件在 `filesDir/photos`。
- 首启种子：3 张演示成片复制到沙箱，并通过真实的 `WatermarkService.createProof` 生成签名；即使用户不拍摄，也能完整体验验真流程。
- 抹除数据：删除照片文件、清空索引、删除 HUKS 密钥；相册空态提供「恢复演示成片」。

### 2.2 拍摄与合成 `services/CaptureService.ets`

当前实现使用**快照合成**，避免依赖真实相机即可端到端跑通：

1. 快门触发 `captureMode = true`，隐藏辅助线、引导框、分数与对焦框，保留水印层。
2. `this.getUIContext().getComponentSnapshot().get('procam_viewfinder_capture')` 把取景器 Stack 渲染为 `PixelMap`。
3. `ImagePacker` 以 JPEG 94 写入沙箱，得到最终成片。
4. `WatermarkService` 计算图像 SHA-256 与元数据摘要，HUKS 签名，写入 `TamperProofSignature`。
5. `AppStore.addPhoto` 入索引、刷新服务卡片快照；可选调用 `showAssetsCreationDialog` 保存到系统图库。

真实 CameraKit 接入时，把第 2 步换成 `PhotoOutput` 得到的 `PixelMap` 即可；水印合成、签名、入库不需要改。

```ts
// 生产接入示意（伪代码）
const photoOutput = cameraManager.createPhotoOutput(profile);
photoOutput.on('photoAssetAvailable', async (err, asset) => {
  const pixelMap = await image.createImageSource(asset.uri).createPixelMap();
  await CaptureService.capture(context, { pixelMap, ...options });
});
```

### 2.3 构图引导 `components/GridOverlay.ets` + `pages/Index.ets`

- 逻辑坐标固定为 360×500，`Shape.viewPort` 缩放到真实取景器，避免不同屏幕尺寸的几何漂移。
- `Index` 维护 `panRatioX/Y`（模拟相机平移）、`zoomScale`、`target(0.666, 0.38)`；`GridOverlay` 负责绘制：
  - 三分 / 螺旋 / 对角 / 中心 / 骨骼网格；
  - 目标半透明框、主体角标、方向箭头、目标点；
  - 对齐后边框由 `#FFD60A` → `#30D158`，1 秒后收敛为白色细线（`settled`）。
- 评分：`98 - 距离×210`，姿势模式再走 `PoseLibrary.scoreFor`；距离阈值 `0.052` 判定对齐。
- 反馈：`PromptService` 轻振动 / 语音模式（当前 Toast + 振动，正式版替换 Core Speech Kit 离线 TTS）；自动快门在 `autoShutter` 或姿势达标自动拍开启时触发，带去抖 guard。

### 2.4 色卡 `services/ColorCardLibrary.ets`

- 40 款预设，每款一个 4×5 颜色矩阵（饱和度、对比、亮度、通道缩放、偏移、单色）。
- 运行时按强度在单位矩阵与目标矩阵之间线性插值，`Image.colorFilter(matrix)` 直接作用在取景器图片上。
- 色卡只影响预览 / 成片快照；签名元数据写入 `toneId`，便于详情页展示与复现。

### 2.5 水印与防伪 `services/WatermarkService.ets` / `HuksSigner.ets`

```mermaid
sequenceDiagram
  participant U as 用户
  participant C as CaptureService
  participant W as WatermarkService
  participant H as HUKS / TEE
  participant S as AppStore
  U->>C: 按下快门
  C->>C: 快照 + JPEG 落盘
  C->>W: createProof(filePath, meta)
  W->>W: SHA-256(JPEG)
  W->>W: 规范化元数据 + SHA-256
  W->>H: ECDSA P-256 签名
  H-->>W: signature (HUKS 或软件降级)
  W-->>C: TamperProofSignature
  C->>S: addPhoto(record)
  C-->>U: 水印 + 短码 + 二维码
```

- 规范化元数据包含：版本、短码、图像哈希、拍摄时间、时间来源、定位来源、经纬度、地址、项目、部位、色卡、构图评分、设备型号。
- 短码：元数据摘要前 8 个十六进制字符，格式 `PC-XXXX-XXXX`。
- 签名：HUKS ECDSA P-256 / SHA-256 / PADDING_NONE；私钥不出 TEE。HUKS 不可用时生成持久化本机密钥做 SHA-256 软件签名，`signatureType = SOFT`。
- 验真：重新哈希当前文件 → 对比 `imageSha256`；重建规范化元数据 → 对比 `metadataSha256`；导出公钥并用 `cryptoFramework` 验签。任一失配返回 `TAMPERED` / `SIGNATURE_INVALID`。
- 二维码：`QRCode(procam://verify?code=...&h=...)`，当前为 App 内验真入口；V1.1 可接入扫码直达。

### 2.6 存储模型

| 数据 | 位置 | 说明 |
|---|---|---|
| 设置 / 会员 / 表单快照 | Preferences `procam_prefs_v1` | JSON，启动同步读取避免主题闪烁 |
| 照片索引 / 项目 / 水印模板 | Preferences 同库 | `PhotoRecord[]` / `ProjectRecord[]` / `WatermarkTemplate[]` |
| 成片 JPEG | `filesDir/photos` | 应用沙箱；可保存到系统图库 |
| 备份 JSON | `filesDir/backups` | 导出设置、项目、模板、照片索引 |
| HUKS 私钥 | TEE | 别名 `procam_watermark_ecdsa_p256_v1`，不可导出 |

> V1.1 若照片量增大，可把索引迁移到 `relationalStore`；`AppStore` 的读写入口已经收敛，迁移不影响页面。

### 2.7 分布式监看

- `DeviceDiscoveryService` 调用 `distributedDeviceManager.getAvailableDeviceListSync()` 做同账号设备发现；失败时回退到本机演示设备。
- `MonitorPage` 实现完整的监看端交互：主机推流状态、副机取景、点击远端对焦、镜像、色卡、即时 / 3s / 10s 倒计时、双端黑场、已拍计数。
- 正式版接入路线：预览 GPU FBO → AVCodec H.265 硬编（720p@30、CBR 2–3Mbps、禁用 B 帧）→ 分布式软总线字节流 → 监看端低延迟硬解 → XComponent 渲染；遥控信令 JSON（对焦 / 色卡 / 快门 / 倒计时）。

### 2.8 服务卡片

- `EntryFormAbility` 只读 Preferences 中的 `form_snapshot_v1`，不查数据库、不发网络，避免卡片进程卡顿。
- 主进程在拍摄 / 项目切换后调用 `FormService.push()` 更新已添加卡片。
- 2×2 光学速启：四个入口通过 `postCardAction` 路由回 `EntryAbility` 的 `menuCode`。
- 2×4 工程打卡：项目、今日张数、HUKS 短码状态、打卡 / 验真。

### 2.9 主题与多端

- `ThemeManager`：`ApplicationContext.setColorMode` + `resources/dark` 限定词；相机主页恒为暗房，HDS 页面跟随浅 / 深色。
- `EntryAbility` 在 `windowSizeChange` 中写入 `windowWidthVp` / `currentBreakpoint`；`Index` 在 ≥840vp 时切换左右分栏（取景器 + 侧控台）。
- 折叠屏 / 平板 / 2in1 的断点策略与 PRD 一致：`sm` 单列、`md` 居中、`lg/xl` 分栏。

## 3. 性能与温控

- 预览层：真实相机接入后，预览 Surface 与 AI 分析 Surface 双路隔离；分析路降采样到 640×480、单槽覆盖式环形缓冲、忙则丢帧。
- 色卡：矩阵在 GPU 采样阶段完成，目标单帧 ≤ 4ms；当前 `Image.colorFilter` 由渲染管线处理。
- 温控：预留 `ThermalGovernor` 状态机（NORMAL / WARM / HOT），按系统温控事件降低分析频率、关峰值对焦、锁 30fps；页面退后台释放相机与编码器。
- 水印签名：SHA-256 分块读取 64KB，避免大图一次性占内存；签名失败降级不阻断保存。

## 4. 权限与安全

| 权限 | 时机 | 降级 |
|---|---|---|
| CAMERA | 真实取景接入时 | 演示画面 / 相册 / 验真仍可用 |
| LOCATION / APPROXIMATELY_LOCATION | 工程水印开启时 | 项目手填地址，元数据标 `MANUAL` |
| DISTRIBUTED_DATASYNC | 双机协同 | 单机拍摄不受影响 |
| INTERNET | 网络时间校准 | 系统本地时间，标 `LOCAL` |

- 不申请通讯录、短信、麦克风、后台定位。
- 不采集人脸特征；照片默认不上传。
- 签名私钥由 HUKS 管理；软件降级密钥保存在 Preferences，并在 UI 明示强度差异。

## 5. 测试与验收建议

1. 首启隐私弹窗：不同意退出；同意后展示 3 屏引导。
2. 取景器：拖拽 / 对齐 / 重置；点击对焦；6 种网格循环；变焦与翻转。
3. 拍摄：快门黑场、缩略图弹入、相册计数 +1；详情页签名校验通过。
4. 篡改：验真页「模拟裁剪篡改」→ 红色「检测到篡改」。
5. 水印：切换项目 / 模板 / 定位 / 网络时间；重进后设置持久化。
6. 相册：搜索项目 / 短码；全部 / 水印照 / 收藏筛选；删除与恢复演示。
7. 会员：本地体验解锁后 Pro 角标与权益变化；恢复购买提示。
8. 双机：设备发现权限拒绝仍显示演示设备；监看页倒计时、镜像、远端对焦、计数。
9. 服务卡片：添加 2×2 / 2×4，拍摄后卡片今日张数与短码更新。
10. 多端：平板 / 2in1 宽度 ≥840vp 时左右分栏；浅色 / 深色主题切换。
