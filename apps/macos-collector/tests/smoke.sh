#!/usr/bin/env bash
# smoke.sh — run the collector headlessly on a macOS host.
#
# Usage:
#   tests/smoke.sh [path-to-app] [path-to-AppleCameraInterface-binary]
#
# The optional camera binary can be any AppleCameraInterface sample that
# contains __DATA,ISP_FIRMWARE (the known 5.60.0 file hashes to
# 240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330).

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="${1:-$HERE/../../../cache/macos-collector/Intel Mac 机型适配实用工具.app}"
CAM_SAMPLE="${2:-}"
BIN="$APP/Contents/MacOS/IntelMacAdapter"
FACTS=""

[ "$(uname -s)" = "Darwin" ] || { echo "只能在 macOS 上运行" >&2; exit 2; }
[ -x "$BIN" ] || { echo "找不到应用：$BIN" >&2; exit 2; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/mbc-smoke.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

pass() { printf '  PASS  %s\n' "$*"; }
fail() { printf '  FAIL  %s\n' "$*" >&2; exit 1; }

echo "==> version"
[ "$("$BIN" --version)" = "1.0.3" ] || fail "版本不是 1.0.3"
pass "--version"

echo "==> headless collection (ordinary user, restricted PATH)"
env -i HOME="$HOME" USER="${USER:-$(id -un)}" PATH="/usr/bin:/bin:/usr/sbin:/sbin" \
  "$BIN" --collect --quiet --output "$WORK/package" >/dev/null
[ -d "$WORK/package" ] && [ -f "$WORK/package.zip" ] || fail "没有同时生成目录和 zip"
FACTS="$WORK/package/facts.json"
[ -f "$FACTS" ] && [ -f "$WORK/package/summary.md" ] || fail "缺少 facts/summary"
pass "生成目录和 zip"

echo "==> integrity"
( cd "$WORK/package" && shasum -a 256 -c SHA256SUMS >/dev/null ) || fail "SHA256SUMS 不通过"
pass "SHA256SUMS"

echo "==> privacy"
SERIAL="$(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Serial Number \(system\)/ {print $2; exit}')"
if [ -n "${SERIAL:-}" ] && grep -R -q "$SERIAL" "$WORK/package"; then fail "包里出现本机序列号"; fi
pass "未写入系统序列号"

echo "==> T2 Wi-Fi plan (if applicable)"
if grep -q '"t2" : true' "$FACTS"; then
  MAP="$WORK/package/firmware/wifi-map.tsv"
  [ -f "$MAP" ] || fail "T2 缺少 wifi-map.tsv"
  rows=0
  while IFS=$'\t' read -r role source linux_name sha requested note; do
    case "${role:-}" in ""|"#"*|"role") continue;; esac
    rows=$((rows + 1))
    [ -f "$WORK/package/firmware/macos-only/$source" ] || fail "map 源文件不存在: $source"
    [ -n "$linux_name" ] || fail "map 缺少 linux_name"
    [ -n "$sha" ] || fail "map 缺少 sha256"
    [ "$requested" = "yes" ] || fail "非 requested 行被写入: $role"
  done < "$MAP"
  [ "$rows" -gt 0 ] || fail "T2 没有采集到 Wi-Fi 文件"
  pass "T2 Wi-Fi 源文件与映射一致（$rows 项）"
else
  pass "非 T2，跳过 Wi-Fi map 检查"
fi

if [ -n "$CAM_SAMPLE" ]; then
  echo "==> camera firmware extraction"
  "$BIN" --test-camera-direct "$CAM_SAMPLE" "$WORK/camera.bin" >/dev/null
  [ "$(shasum -a 256 "$WORK/camera.bin" | awk '{print $1}')" = "240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330" ] \
    || fail "摄像头固件哈希不是已知的 5.60.0"
  pass "AppleCameraInterface 解出 5.60.0"
fi

echo "==> all passed"
