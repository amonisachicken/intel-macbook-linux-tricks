#!/usr/bin/env bash
# install-applespi-sleep-hook.sh — 唤醒后重置 applespi 触摸板。
#
# 适用：MacBookPro14,1 等 applespi 机型，s2idle 唤醒后触摸板失联并报
# "Received corrupted packet ... tp-len 48"。
#
# 用法：
#   sudo ./install-applespi-sleep-hook.sh
#   sudo ./install-applespi-sleep-hook.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/system-sleep/applespi-reset"
DEST="/usr/lib/systemd/system-sleep/applespi-reset"
LEGACY="/etc/systemd/system-sleep/applespi-reset"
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

log "安装 applespi 唤醒重置钩子"
run install -Dm755 "$SRC" "$DEST"
if [ -f "$LEGACY" ]; then
  run rm -f "$LEGACY"
fi
run systemctl daemon-reload
ok "已安装：$DEST"
echo "下次唤醒会自动重载 applespi；键盘/触摸板会短暂重新枚举。"
