#!/usr/bin/env bash
# install-macbook81-bt-uart-mux.sh — MacBook8,1 蓝牙 UART mux 修复。
#
# MacBook8,1 的 LPSS UART（00:15.5）经 PCH GPIO36 在蓝牙控制器（BCM4350C0，
# \_SB.PCI0.URT0.BLTH）与 SSD 调试口之间切换。DSDT 与 Linux 都不驱动该脚，
# 固件留下什么电平就是什么电平；为高时 hci_uart_bcm 虽能绑定 BLTH 并创建 hci0，
# 但所有 HCI 命令超时、控制器 CTS 恒低。本脚本安装 udev 规则，在 UART 控制器
# 出现时立即把 GPIO36 拉低（选择蓝牙），并立即应用一次。
#
# 用法：
#   sudo ./install-macbook81-bt-uart-mux.sh [--gpio 36] [--iobase 0x800] [--dry-run]

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HELPER_SRC="$REPO_DIR/configs/udev/macbook81-bt-uart-mux"
RULE_SRC="$REPO_DIR/configs/udev/rules.d/70-macbook81-bt-uart-mux.rules"
HELPER="/usr/lib/udev/macbook81-bt-uart-mux"
RULE="/etc/udev/rules.d/70-macbook81-bt-uart-mux.rules"
GPIO=36
IOBASE=0x800
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --gpio) GPIO="${2:?}"; shift ;;
    --iobase) IOBASE="${2:?}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$HELPER_SRC" ] && [ -f "$RULE_SRC" ] || { echo "缺少 repo 内 mux 修复文件" >&2; exit 1; }

log "安装 MacBook8,1 蓝牙 UART mux 修复（GPIO$GPIO）"
run install -Dm755 "$HELPER_SRC" "$HELPER"
run install -Dm644 "$RULE_SRC" "$RULE"
run udevadm control --reload
# 立即生效（当前引导）
run "$HELPER" --gpio "$GPIO" --iobase "$IOBASE"
ok "已安装：$RULE 与 $HELPER"
echo "下次启动会在 00:15.5 出现时把 GPIO$GPIO 拉低；hci_uart_bcm 绑定 BLTH 后 HCI 命令应可得到响应。"
