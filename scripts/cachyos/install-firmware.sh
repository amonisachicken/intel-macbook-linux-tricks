#!/usr/bin/env bash
# install-firmware.sh — 把已提取的固件放到 CachyOS 正确位置。
#
# 用法：
#   sudo ./install-firmware.sh                       # 用当前机型的 models/<slug>/firmware/
#   sudo ./install-firmware.sh <固件目录>             # 指定目录
#
# 只处理确实需要外部固件的情况：
#   * FaceTime HD (14e4:1570) -> /usr/lib/firmware/facetimehd/firmware.bin
#   * Wi-Fi / 蓝牙：不搬运（linux-firmware 已覆盖；BCM4350C0 用内置 ROM）
# 不确定的 blob 一律不装。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

MODEL_ID="$(model_id_from_dmi)"
MODEL_SLUG="$(model_slug "$MODEL_ID")"
DEFAULT_SRC="$REPO_DIR/models/$MODEL_SLUG/firmware"
SRC="${1:-$DEFAULT_SRC}"

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }

FW=""
for c in "$SRC/facetimehd/firmware.bin" "$SRC/firmware.bin" "$SRC/files/firmware.bin" \
         "$DEFAULT_SRC/facetimehd/firmware.bin"; do
  [ -f "$c" ] && FW="$c" && break
done

if [ -n "$FW" ]; then
  install -Dm644 "$FW" /usr/lib/firmware/facetimehd/firmware.bin
  echo "[+] 摄像头固件 -> /usr/lib/firmware/facetimehd/firmware.bin"
  echo "    还需要驱动: paru -S facetimehd-dkms-git && sudo modprobe facetimehd"
else
  echo "[-] 未找到摄像头固件（$SRC）"
  echo "    可用 scripts/fetch-facetimehd-firmware.sh 生成"
fi

if [ -f "$SRC/bt-hex/BCM4350-MiniDriver-uart.hex" ]; then
  echo "[-] 跳过 BCM4350 .hex：BCM4350C0 使用内置 ROM，加载 C5 固件会让蓝牙失效"
fi
