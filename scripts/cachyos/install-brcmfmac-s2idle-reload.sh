#!/usr/bin/env bash
# install-brcmfmac-s2idle-reload.sh — 安装 BCM43602 s2idle 唤醒后重载 Wi-Fi 的 hook。
#
# 适用：MacBookPro13,2（BCM43602）；s2idle 唤醒后 5G 能扫描但关联失败。
# deep 睡眠仍由 brcmfmac-unload hook 处理，本 hook 只处理 s2idle。

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/system-sleep/brcmfmac-s2idle-reload"
DEST="/usr/lib/systemd/system-sleep/brcmfmac-s2idle-reload"
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done
log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$SRC" ] || die "缺少 $SRC"
log "安装 $SRC -> $DEST"
run install -Dm755 "$SRC" "$DEST"
ok "已安装；s2idle 睡前会卸载 brcmfmac，唤醒后重载"
