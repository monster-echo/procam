# ProCam

**The HarmonyOS camera that teaches you composition, grades your shots, and proves your engineering photos.**

ProCam is a native HarmonyOS NEXT camera app built with ArkTS + ArkUI. It combines on-device composition guidance, 32 pose templates, 40 XMAGE / film color matrices, dual-device monitoring, and tamper-proof engineering watermarks signed by HUKS.

> Status: a buildable V1.0 MVP. The viewfinder uses a bundled demo scene on devices/emulators without camera access; CameraKit, distributed H.265 streaming, and HMS IAP integration points are documented in [implementation status](docs/implementation-status.md).

## Highlights

- **AI composition guidance** — thirds, golden spiral, diagonal, center, skeleton and off; target frame, direction arrow, alignment haptics, auto shutter.
- **32 pose templates** — standing, sitting, leaning, half-body, group; skeleton overlay, live score and auto-capture at ≥85.
- **40 XMAGE / film color cards** — realtime 4×5 color matrices, 0–100% intensity, direct output.
- **Engineering watermark** — 8 templates with time, GPS, altitude, weather, project, part, photographer and notes.
- **Tamper-proof verification** — SHA-256 image hash + HUKS ECDSA P-256 signature, short code + QR, offline verify, tamper simulation.
- **Local gallery** — search by project/code, filters, EXIF, signature details, favorite, delete, save to system gallery.
- **Dual-device monitoring** — trusted-device discovery, remote focus, mirror, color card, 3s/10s timer.
- **Service cards** — 2×2 quick actions and 2×4 engineering check-in with today's count and HUKS status.
- **Privacy by default** — composition, color and signing run on-device; no ads or analytics SDKs.

## Build

Requirements: DevEco Studio 6.0+, HarmonyOS SDK API 20+ (project compiles against API 26), a phone/tablet/2in1 target.

```bash
# DevEco Studio: open the project, configure signing, run entry.
# CLI (with DevEco toolchain available):
export DEVECO_SDK_HOME="/Applications/DevEco-Studio.app/Contents/sdk"
export PATH="$DEVECO_SDK_HOME/../tools/node/bin:$DEVECO_SDK_HOME/../tools/hvigor/bin:$PATH"
hvigorw --mode module -p module=entry@default -p product=default -p buildMode=debug assembleHap --no-daemon
```

For AppGallery, switch `runtimeOS` back to `"HarmonyOS"`, set `compatibleSdkVersion` to `"6.0.0(20)"`, and sign with your release profile.

## Project layout

```text
entry/src/main/ets/
├── entryability/       # window, theme, breakpoints, shortcut intents
├── entryformability/   # service-card data provider
├── pages/              # camera, gallery, detail, verify, projects, membership, monitor
├── components/         # HDS primitives, grid/guidance, watermark, pose thumbnails
├── services/           # AppStore, HUKS signer, watermark, capture, location, time, forms
└── widget/pages/       # 2×2 and 2×4 ArkTS service cards
```

## Docs

- [Architecture](docs/architecture.md)
- [Implementation status](docs/implementation-status.md)
- [Store listing](docs/store-listing.md)
- [Release notes](docs/release-notes-1.0.0.md)
- [PRD / design document](需求与设计文档.md)
- [Interactive prototype](prototype.html)

## Contact

hello@zhongbei.tech

ProCam is an independent third-party app and is not affiliated with Huawei. XMAGE, HarmonyOS and HUKS are trademarks of their respective owners.
