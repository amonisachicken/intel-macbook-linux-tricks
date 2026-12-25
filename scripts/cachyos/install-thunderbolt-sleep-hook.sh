#!/usr/bin/env bash
# install-thunderbolt-sleep-hook.sh — 安装 Thunderbolt 睡眠钩子。
#
# 适用：BCM4350 机型 s2idle 唤醒慢（thunderbolt tb_cfg_read 超时）。
# 效果：仅 s2idle 时卸载 thunderbolt，恢复后重新加载；deep S3 保持驱动加载，
# 避免 host router 停在 D3cold 导致 probe -EINVAL。
#
# 用法：
#   sudo ./install-thunderbolt-sleep-hook.sh
#   sudo ./install-thunderbolt-sleep-hook.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/system-sleep/thunderbolt-unload"
DEST="/usr/lib/systemd/system-sleep/thunderbolt-unload"
LEGACY="/etc/systemd/system-sleep/thunderbolt-unload"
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

log "安装 Thunderbolt 睡眠钩子"
run install -Dm755 "$SRC" "$DEST"
if [ -f "$LEGACY" ]; then
  run rm -f "$LEGACY"
fi
run systemctl daemon-reload
ok "已安装：$DEST"
echo "下次挂起生效；扩展坞会在恢复后重新加载 thunderbolt。"
