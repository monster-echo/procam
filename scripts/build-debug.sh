#!/usr/bin/env bash
# 构建 ProCam debug HAP（需已安装 DevEco Studio / hvigorw）
set -euo pipefail

PROJ="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJ"

if ! command -v hvigorw >/dev/null 2>&1; then
  echo "❌ 未找到 hvigorw，请先在 DevEco Studio 中 Sync，或把 DevEco 的 tools/hvigor/bin 加入 PATH"
  exit 1
fi

hvigorw --mode module \
  -p module=entry@default \
  -p product=default \
  -p buildMode=debug \
  assembleHap --no-daemon

OUT="$(find entry/build -name '*-unsigned.hap' | head -1)"
echo "✅ 未签名 HAP: ${OUT:-未找到}"
echo "   在 DevEco Studio 中运行会自动签名；或使用 hap-sign-tool + 你的调试证书手动签名。"
