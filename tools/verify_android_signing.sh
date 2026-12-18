#!/usr/bin/env bash
# 校验 Android release APK 的签名证书指纹，防止 CI 误用 debug key / 重新生成 keystore
# 导致已安装用户无法覆盖升级（v0.1.0-v0.1.2 就踩过这个坑）。
#
# 用法：bash tools/verify_android_signing.sh <apk>
# 依赖 CI（ubuntu-latest）自带的 Android SDK build-tools；本地无 SDK 时请在有 SDK 的环境运行。
set -euo pipefail

fail() {
  local msg="$1"
  msg="${msg//%/%25}"
  msg="${msg//$'\n'/%0A}"
  msg="${msg//$'\r'/%0D}"
  # GitHub Actions annotation stays visible even when raw logs need sign-in.
  echo "::error title=APK signing verification::${msg}"
  echo "$msg" >&2
  exit 1
}

APK="${1:?usage: verify_android_signing.sh <apk>}"
# Luyu App 签名证书（android/app/luyu-release.p12，别名 luyu）的 SHA-256 指纹。
# 这个值是发布契约：只有明确做签名轮换（v3 lineage + 迁移方案）时才能改。
EXPECTED_SHA256="8be4ff52e377a5c65c490b729b0e87648b3d9b284706c03d3400b9cc96b1ba7f"

if [ ! -f "$APK" ]; then
  fail "APK not found: $APK"
fi

APKSIGNER="$(command -v apksigner || true)"
if [ -z "$APKSIGNER" ]; then
  for SDK_ROOT in "${ANDROID_SDK_ROOT:-}" "${ANDROID_HOME:-}" "/usr/local/lib/android/sdk" "$HOME/Android/Sdk"; do
    [ -n "$SDK_ROOT" ] || continue
    [ -d "$SDK_ROOT/build-tools" ] || continue
    FOUND="$(find -L "$SDK_ROOT/build-tools" -maxdepth 2 -type f -name apksigner 2>/dev/null | sort -V | tail -n 1 || true)"
    if [ -n "$FOUND" ]; then
      APKSIGNER="$FOUND"
      break
    fi
  done
fi
if [ -z "$APKSIGNER" ]; then
  fail "apksigner not found. ANDROID_SDK_ROOT=${ANDROID_SDK_ROOT:-unset}; ANDROID_HOME=${ANDROID_HOME:-unset}; PATH=$PATH"
fi

set +e
RAW_OUTPUT="$("$APKSIGNER" verify --verbose --print-certs "$APK" 2>&1)"
VERIFY_EXIT=$?
set -e
OUTPUT="$(printf '%s\n' "$RAW_OUTPUT" | tr -d '\r')"
echo "apksigner: $APKSIGNER"
printf '%s\n' "$OUTPUT"
if [ "$VERIFY_EXIT" -ne 0 ]; then
  fail "apksigner exited ${VERIFY_EXIT}: ${OUTPUT}"
fi
# apksigner --print-certs 的 SHA-256 是证书 DER 的指纹。不同 build-tools
# 版本的行前缀 / 空格略有差异，因此只匹配证书摘要字段并提取 64 位十六进制，
# 不依赖整行格式；仍须有且仅有一个 256 位摘要（防止多签名包混入）。
SIGNER_LINES="$(printf '%s\n' "$OUTPUT" | grep -iE 'certificate SHA-256 digest' || true)"
SIGNER_COUNT="$(printf '%s\n' "$SIGNER_LINES" | grep -c '[0-9a-fA-F]\{64\}' || true)"
ACTUAL="$(printf '%s\n' "$SIGNER_LINES" | grep -oE '[0-9a-fA-F]{64}' | tr 'A-F' 'a-f' | sort -u | tr '\n' ';' || true)"
ACTUAL="${ACTUAL%;}"
if [ "$SIGNER_COUNT" -ne 1 ] || [ "$ACTUAL" != "$EXPECTED_SHA256" ]; then
  fail "APK signer does not match pinned Luyu certificate. Expected=${EXPECTED_SHA256}; signers=${SIGNER_COUNT}; actual=${ACTUAL:-none}; apksigner=${APKSIGNER}; output=$(printf '%s' "$OUTPUT" | head -c 1600)"
fi
echo "OK: APK signer matches pinned Luyu release certificate (SHA-256 ${EXPECTED_SHA256})."
