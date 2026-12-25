#!/usr/bin/env bash
# install-brcmfmac-sleep-hook.sh — 安装 brcmfmac 睡眠钩子。
#
# 适用：BCM4350 机型 deep S3 恢复后固件/PCIe 失联。
# 仅当 /sys/power/mem_sleep 选中 deep 时卸载 brcmfmac_wcc/brcmfmac；
# s2idle 下不做任何改动。
#
# 用法：
#   sudo ./install-brcmfmac-sleep-hook.sh
#   sudo ./install-brcmfmac-sleep-hook.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/system-sleep/brcmfmac-unload"
DEST="/usr/lib/systemd/system-sleep/brcmfmac-unload"
LEGACY="/etc/systemd/system-sleep/brcmfmac-unload"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$SRC" ] || { echo "缺少 $SRC" >&2; exit 1; }

log "安装 brcmfmac 睡眠钩子"
run install -Dm755 "$SRC" "$DEST"
if [ -f "$LEGACY" ]; then
  run rm -f "$LEGACY"
fi
run systemctl daemon-reload
ok "已安装：$DEST"
echo "仅 deep 睡眠生效；s2idle 下不会卸载 Wi-Fi。"
