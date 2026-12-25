#!/usr/bin/env bash
# install-lid0-wakeoff.sh — 关闭 LID0 唤醒源。
#
# 适用：deep S3 在合盖/开盖状态下会立刻被 LID0 唤醒的机型（MacBookPro12,1 实测）。
# 代价：停用后开盖不会唤醒，需按电源键；USB 键鼠/Ethernet 等唤醒源不受影响。
#
# 用法：
#   sudo ./install-lid0-wakeoff.sh
#   sudo ./install-lid0-wakeoff.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
HELPER_SRC="$REPO_DIR/configs/lid0-wakeoff/lid0-wakeoff"
UNIT_SRC="$REPO_DIR/configs/systemd/lid0-wakeoff.service"
HELPER_DEST="/usr/local/lib/macbook-revived/lid0-wakeoff"
UNIT_DEST="/etc/systemd/system/lid0-wakeoff.service"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$HELPER_SRC" ] && [ -f "$UNIT_SRC" ] || { echo "缺少 configs/lid0-wakeoff 文件" >&2; exit 1; }

log "安装 LID0 唤醒关闭服务"
run install -Dm755 "$HELPER_SRC" "$HELPER_DEST"
run install -Dm644 "$UNIT_SRC" "$UNIT_DEST"
run systemctl daemon-reload
run systemctl enable lid0-wakeoff.service
if [ "$DRY_RUN" -eq 0 ]; then
  "$HELPER_DEST" || true
fi
ok "已安装：$UNIT_DEST"
echo "重启后生效：LID0 唤醒源关闭；开盖唤醒改为电源键唤醒。"
