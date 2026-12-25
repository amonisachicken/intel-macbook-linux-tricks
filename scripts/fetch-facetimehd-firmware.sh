#!/usr/bin/env bash
# LEGACY：此脚本提取 10.11.5 的 1.43.00 固件；MacBookPro14,1 需要 1.57.00，
# 请直接使用 models/macbookpro14-1/firmware/facetimehd/firmware.bin
# 和 scripts/cachyos/install-facetimehd.sh，不要运行本脚本覆盖。
# fetch-facetimehd-firmware.sh — 从 Apple 官方 10.11.5 镜像提取 BCM1570 摄像头固件。
#
# 为什么不用本机 macOS：macOS 11+ 把 AppleCameraInterface 收进了 KernelCollections，
# AppleCameraInterface.kext 只剩壳，磁盘上已无 firmware.bin。
#
# 依赖：curl、xz、cpio、dd、gunzip、sha256sum（macOS 上 shasum -a 256 亦可）
# 用法：./fetch-facetimehd-firmware.sh [输出文件]
#       默认输出 <repo>/firmware/facetimehd/firmware.bin

set -euo pipefail

OUT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/firmware/facetimehd/firmware.bin}"
URL="https://updates.cdn-apple.com/2019/cert/041-88431-20191011-<uuid-redacted>/OSXUpd10.11.5.dmg"
RANGE="204909802-207733123"
DRV_HASH="f56e68a880b65767335071531a1c75f3cfd4958adc6d871adf8dbf3b788e8ee1"
FW_HASH="e3e6034a67dfdaa27672dd547698bbc5b33f47f1fc7f5572a2fb68ea09d32d3d"
OFFSET=81920
SIZE=603715

sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/x"
echo "==> 下载镜像片段（约 2.7 MB）"
curl -sL -r "$RANGE" "$URL" -o "$TMP/part.xz"
[ "$(wc -c <"$TMP/part.xz")" -gt 100000 ] || { echo "下载失败或片段过小" >&2; exit 1; }

echo "==> 解包"
( cd "$TMP/x" && xzcat -qq -Q "$TMP/part.xz" | cpio --format odc -i -d \
    "./System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface" 2>/dev/null ) || true
DRV="$TMP/x/System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface"
[ -f "$DRV" ] || { echo "未找到 AppleCameraInterface（Apple 可能改了镜像布局）" >&2; exit 1; }

got="$(sha "$DRV")"
[ "$got" = "$DRV_HASH" ] || { echo "驱动哈希不符: $got" >&2; exit 1; }
echo "   驱动校验通过"

echo "==> 提取固件"
dd bs=1 skip="$OFFSET" count="$SIZE" if="$DRV" of="$TMP/fw.gz" status=none 2>/dev/null
gunzip -c "$TMP/fw.gz" >"$TMP/firmware.bin"
got="$(sha "$TMP/firmware.bin")"
[ "$got" = "$FW_HASH" ] || { echo "固件哈希不符: $got" >&2; exit 1; }

mkdir -p "$(dirname "$OUT")"
cp "$TMP/firmware.bin" "$OUT"
chmod 644 "$OUT"
echo "[+] 已写入 $OUT"
echo "    sha256: $FW_HASH（已校验）"
echo "    使用: sudo paru -S facetimehd-dkms-git && sudo modprobe facetimehd"
