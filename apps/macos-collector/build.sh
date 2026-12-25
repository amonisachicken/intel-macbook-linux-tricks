#!/usr/bin/env bash
# build.sh — build the standalone Intel Mac 机型适配实用工具.app on a Mac.
#
# Runtime target: Intel macOS 10.8+ (x86_64). Building requires the macOS
# Command Line Tools; the target machine does NOT need them.
#
# Usage:
#   ./build.sh [--out <directory>] [--no-sign]
#
# Default output: ../../cache/macos-collector/
# Produces:
#   Intel Mac 机型适配实用工具.app
#   Intel-Mac-机型适配实用工具-<version>.zip

set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SRC_DIR/../.." && pwd)"
OUT_DIR="$REPO_ROOT/cache/macos-collector"
DO_SIGN=1
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$SRC_DIR/Info.plist" 2>/dev/null || echo 1.0.3)"

while [ $# -gt 0 ]; do
  case "$1" in
    --out) OUT_DIR="${2:?--out 需要目录}"; shift ;;
    --no-sign) DO_SIGN=0 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

[ "$(uname -s)" = "Darwin" ] || { echo "只能在 macOS 上构建" >&2; exit 2; }

for tool in clang xcrun ditto plutil codesign; do
  command -v "$tool" >/dev/null 2>&1 || { echo "缺少构建工具: $tool" >&2; exit 2; }
done

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"
APP="$OUT_DIR/Intel Mac 机型适配实用工具.app"
STAGE="$SRC_DIR/.build"
BIN="$STAGE/IntelMacAdapter"
ZIP="$OUT_DIR/Intel-Mac-机型适配实用工具-${VERSION}.zip"

rm -rf "$STAGE"
mkdir -p "$STAGE"

CLANG_FLAGS=(
  -fobjc-arc
  -fblocks
  -O2
  -Wall
  -Wextra
  -Wunguarded-availability
  -Wno-unused-parameter
  -mmacosx-version-min=10.8
  -arch x86_64
  -isysroot "$(xcrun --sdk macosx --show-sdk-path)"
  -framework Cocoa
  -framework Foundation
  -lz
)

echo "==> 编译 $(basename "$BIN")"
clang "${CLANG_FLAGS[@]}" "$SRC_DIR"/src/*.m -o "$BIN"

echo "==> 组装应用包"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$SRC_DIR/Info.plist" "$APP/Contents/Info.plist"
chmod 644 "$APP/Contents/Info.plist"
cp "$BIN" "$APP/Contents/MacOS/IntelMacAdapter"
chmod 755 "$APP/Contents/MacOS/IntelMacAdapter"
if [ -d "$SRC_DIR/AppIcon.iconset" ] && command -v iconutil >/dev/null 2>&1; then
  iconutil -c icns "$SRC_DIR/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
fi
plutil -lint "$APP/Contents/Info.plist"

if [ "$DO_SIGN" -eq 1 ]; then
  echo "==> 临时签名（ad-hoc）"
  codesign --force --deep --sign - "$APP"
  codesign --verify --deep --strict --verbose=2 "$APP"
fi

echo "==> 打包 zip"
rm -f "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"

if [ "$DO_SIGN" -eq 1 ]; then
  echo "==> 校验 zip 内应用"
  TMP_ZIP_TEST="$STAGE/zip-test"
  mkdir -p "$TMP_ZIP_TEST"
  ditto -x -k "$ZIP" "$TMP_ZIP_TEST"
  codesign --verify --deep --strict --verbose=1 "$TMP_ZIP_TEST/Intel Mac 机型适配实用工具.app"
fi

rm -rf "$STAGE"

echo "==> 产物"
ls -lh "$APP/Contents/MacOS/IntelMacAdapter" "$ZIP"
echo "    $APP"
echo "    $ZIP"
