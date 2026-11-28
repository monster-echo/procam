# ProCam 构建产物

| 文件 | 说明 |
|---|---|
| `ProCam-1.0.0-unsigned.hap` | 未签名 HAP，用于本地检查包体 / 二次签名；不能直接 `hdc install` |

- 版本：1.0.0 (1000000)
- 包名：`tech.zhongbei.procam`
- 编译：OpenHarmony SDK 26.0.0.38，`assembleHap`，未签名
- SHA-256：`1f28d316828702b49e24e9f2f0c7f6bd2500aedfe39ffb4580d9e7a063cb3a86`

## 如何安装

在 DevEco Studio 中打开工程，配置自动签名后直接运行；或使用 `hap-sign-tool` 与你的调试 / 发布证书签名：

```bash
java -jar hap-sign-tool.jar sign-app \
  -mode localSign \
  -keyAlias <alias> \
  -keyPwd <keyPwd> \
  -appCertFile <cert.cer> \
  -profileFile <profile.p7b> \
  -inFile ProCam-1.0.0-unsigned.hap \
  -outFile ProCam-1.0.0-signed.hap \
  -signAlg SHA256withECDSA \
  -keystoreFile <keystore.p12> \
  -keystorePwd <keystorePwd> \
  -compatibleVersion 20
```

上架 AppGallery 前，请把 `build-profile.json5` 的 `runtimeOS` 改为 `"HarmonyOS"`，并使用 AGC 发布证书与 profile 重新构建。
