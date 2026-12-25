#!/usr/bin/env bash
# install-t2-usb4-sleep-hook.sh — T2（Titan Ridge USB4）s2idle 前后 unbind xHCI。
#
# 场景：合盖睡眠后难以唤醒，日志里是
#   tb_cfg_read 超时 + xhci_hcd 0000:06:00.0 "Controller not ready at resume -19"
#   + t2bce_vhci URB 异常。见 configs/system-sleep/t2-usb4-unbind 的注释。
#
# 与 install-thunderbolt-sleep-hook.sh 互补：那个卸 thunderbolt 模块（NHI），
# 这个把 USB 控制器 06:00.0 从 xhci_hcd 解绑；两个都装才完整。
#
# 用法：
#   sudo ./install-t2-usb4-sleep-hook.sh
#   sudo ./install-t2-usb4-sleep-hook.sh --dry-run
#   sudo ./install-t2-usb4-sleep-hook.sh --device 0000:06:00.0

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/system-sleep/t2-usb4-unbind"
DEST="/usr/lib/systemd/system-sleep/t2-usb4-unbind"
DEVICE="0000:06:00.0"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --device) DEVICE="${2:?}"; shift ;;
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
[ -f "$SRC" ] || { echo "缺少 $SRC" >&2; exit 1; }

if [ ! -e "/sys/bus/pci/devices/$DEVICE" ]; then
  warn "找不到 PCI 设备 $DEVICE；这台机器可能不是 Titan Ridge（跳过）"
  exit 0
fi

log "安装 T2 USB4 睡眠 hook（$DEVICE）"
run install -Dm755 "$SRC" "$DEST"
if [ "$DRY_RUN" -eq 0 ] && [ "$DEVICE" != "0000:06:00.0" ]; then
  run sed -i "s|^DEV=\"\${T2_USB4_PCI:-0000:06:00.0}\"|DEV=\"${DEVICE}\"|" "$DEST"
fi
ok "已安装：$DEST"
echo "下次合盖生效；看日志：journalctl -b -k | grep -E 't2-usb4-sleep|tb_cfg_read|Controller not ready'"
