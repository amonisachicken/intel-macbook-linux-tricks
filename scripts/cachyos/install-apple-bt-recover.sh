#!/usr/bin/env bash
# install-apple-bt-recover.sh — 安装 Apple Broadcom USB 蓝牙温重启恢复。
#
# 适用：05ac:8290（BCM20703A1，MacBookPro12,1 / 11,5）和 05ac:8294（iMac17,1）。
# 现象：温重启后 btusb 首次 HCI reset 超时（BCM: Reset failed (-110)），BlueZ 无控制器。
# 处理：启动时/恢复后检测不到控制器就对该 USB 端口断电再上电；
#       端口复位后仍不可用时，再用 usbreset 做 USB 设备级 reset（11,5 实测需要）。
#
# 用法：
#   sudo ./install-apple-bt-recover.sh
#   sudo ./install-apple-bt-recover.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HELPER_SRC="$REPO_DIR/configs/apple-bt-recover/apple-bt-recover"
UNIT_SRC="$REPO_DIR/configs/systemd/apple-bt-recover.service"
HOOK_SRC="$REPO_DIR/configs/system-sleep/apple-bt-recover"
HELPER_DEST="/usr/local/lib/macbook-revived/apple-bt-recover"
UNIT_DEST="/etc/systemd/system/apple-bt-recover.service"
HOOK_DEST="/usr/lib/systemd/system-sleep/apple-bt-recover"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
for f in "$HELPER_SRC" "$UNIT_SRC" "$HOOK_SRC"; do
  [ -f "$f" ] || { echo "缺少 $f" >&2; exit 1; }
done

log "安装 Apple USB 蓝牙恢复（05ac:8290 / 8294）"
if ! command -v usbreset >/dev/null 2>&1; then
  log "安装 usbutils（usbreset 用于设备级 reset）"
  run pacman -S --needed --noconfirm usbutils
fi
run install -Dm755 "$HELPER_SRC" "$HELPER_DEST"
run install -Dm644 "$UNIT_SRC" "$UNIT_DEST"
run install -Dm755 "$HOOK_SRC" "$HOOK_DEST"
run systemctl daemon-reload
run systemctl enable apple-bt-recover.service
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] systemctl start --no-block apple-bt-recover.service"
else
  systemctl start --no-block apple-bt-recover.service 2>/dev/null || warn "立即启动恢复服务失败；下次启动仍会运行"
fi
ok "已安装：$UNIT_DEST"
echo "下次温重启/恢复会自动检查并恢复蓝牙；没有该 USB 设备时无操作。"
