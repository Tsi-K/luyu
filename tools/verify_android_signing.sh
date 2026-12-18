#!/usr/bin/env bash
# 校验 Android release APK 的签名证书指纹，防止 CI 误用 debug key / 重新生成 keystore
# 导致已安装用户无法覆盖升级（v0.1.0-v0.1.2 就踩过这个坑）。
#
# 用法：bash tools/verify_android_signing.sh <apk>
# 依赖 CI（ubuntu-latest）自带的 Android SDK build-tools；本地无 SDK 时请在有 SDK 的环境运行。
set -euo pipefail

APK="${1:?usage: verify_android_signing.sh <apk>}"
# Luyu App 签名证书（android/app/luyu-release.p12，别名 luyu）的 SHA-256 指纹。
# 这个值是发布契约：只有明确做签名轮换（v3 lineage + 迁移方案）时才能改。
EXPECTED_SHA256="8be4ff52e377a5c65c490b729b0e87648b3d9b284706c03d3400b9cc96b1ba7f"

if [ ! -f "$APK" ]; then
  echo "APK not found: $APK" >&2
  exit 1
fi

APKSIGNER="$(command -v apksigner || true)"
if [ -z "$APKSIGNER" ]; then
  SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
  if [ -z "$SDK_ROOT" ] || [ ! -d "$SDK_ROOT/build-tools" ]; then
    echo "apksigner not found (need Android SDK build-tools)" >&2
    exit 1
  fi
  APKSIGNER="$(find "$SDK_ROOT/build-tools" -maxdepth 2 -type f -name apksigner | sort -V | tail -n 1)"
  if [ -z "$APKSIGNER" ]; then
    echo "apksigner not found under $SDK_ROOT/build-tools" >&2
    exit 1
  fi
fi

OUTPUT="$("$APKSIGNER" verify --verbose --print-certs "$APK" 2>&1)"
printf '%s\n' "$OUTPUT"
# apksigner --print-certs 的 SHA-256 是证书 DER 的指纹（小写十六进制）；忽略大小写比较。
if ! printf '%s\n' "$OUTPUT" | grep -qiE "^Signer #[0-9]+ certificate SHA-256 digest: ${EXPECTED_SHA256}\r?$"; then
  echo "ERROR: APK is not signed by the pinned Luyu release certificate." >&2
  echo "       Expected SHA-256: ${EXPECTED_SHA256}" >&2
  echo "       In-place updates from v0.1.3+ would fail with INSTALL_FAILED_UPDATE_INCOMPATIBLE." >&2
  exit 1
fi
# 只要有一个 signer 不是期望证书也拒绝（防止多签名包混入）。
SIGNER_COUNT="$(printf '%s\n' "$OUTPUT" | grep -cE '^Signer #[0-9]+ certificate SHA-256 digest:' || true)"
if [ "$SIGNER_COUNT" -ne 1 ]; then
  echo "ERROR: expected exactly 1 APK signer, found ${SIGNER_COUNT}." >&2
  exit 1
fi
echo "OK: APK signer matches pinned Luyu release certificate (SHA-256 ${EXPECTED_SHA256})."
