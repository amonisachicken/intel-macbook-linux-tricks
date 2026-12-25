#!/usr/bin/env bash
# install-macbook10-d3cold.sh — MacBook8,1 / MacBook9,1 / MacBook10,1 的 NVMe D3cold 修复。
#
# MacBook8,1: NVMe 03:00.0 / 根端口 00:1c.4；MacBook9,1/10,1: 01:00.0 / 00:1c.0。
# Apple NVMe 路径进入 D3cold 后 resume 时控制器失联，Btrfs 报 I/O failure /
# device missing。用 udev + sleep hook 禁止这些路径的 D3cold，并强制 s2idle。
#
# 用法：sudo ./install-macbook10-d3cold.sh [--dry-run]

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RULE_SRC="$REPO_DIR/configs/udev/rules.d/60-macbook10-no-d3cold.rules"
HOOK_SRC="$REPO_DIR/configs/system-sleep/macbook-no-d3cold"
RULE_DEST="/etc/udev/rules.d/60-macbook10-no-d3cold.rules"
HOOK_DEST="/usr/lib/systemd/system-sleep/macbook-no-d3cold"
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
[ -f "$RULE_SRC" ] && [ -f "$HOOK_SRC" ] || { echo "缺少 repo 内 udev/hook 文件" >&2; exit 1; }

log "安装 MacBook8,1/9,1/10,1 NVMe D3cold 修复"
run install -Dm644 "$RULE_SRC" "$RULE_DEST"
run install -Dm755 "$HOOK_SRC" "$HOOK_DEST"
for a in 0000:00:1c.0 0000:01:00.0 0000:03:00.0 0000:00:1c.4; do
  [ -e "/sys/bus/pci/devices/$a/d3cold_allowed" ] && run sh -c "echo 0 > /sys/bus/pci/devices/$a/d3cold_allowed"
done
run udevadm control --reload
run udevadm trigger --subsystem-match=pci --action=add || true
run systemctl daemon-reload
ok "已安装 $RULE_DEST 和 $HOOK_DEST"
echo "睡眠模式：s2idle；NVMe 路径 d3cold_allowed=0。"
