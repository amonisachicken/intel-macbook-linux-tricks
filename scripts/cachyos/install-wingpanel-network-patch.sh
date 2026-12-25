#!/usr/bin/env bash
# install-wingpanel-network-patch.sh — 安装“Wi-Fi 密码框不闪”补丁的 wingpanel 网络插件。
#
# 症状：NMAWifiDialog 刚弹出闪一下/消失再出现（Wayland transient_for 异步 + GTK4 measure）。
# 补丁：去掉 transient_for，set_size_request(480,420)。
# 注意：项目默认隐藏 wingpanel 网络/蓝牙插件（wingpanel-indicators.sh disable）；
# 本补丁只在 --with-pantheon-indicators 保留 Pantheon 指示器时可见。
#
# 用法：
#   sudo ./install-wingpanel-network-patch.sh --user apple
#   sudo ./install-wingpanel-network-patch.sh --dry-run
#   sudo ./install-wingpanel-network-patch.sh --force   # 包版本不同也强装
#
# 包版本需为 wingpanel-indicator-network 8.0.1；版本变了请按 cache README 重建。

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE="$REPO_DIR/cache/wingpanel-network"
SO="$CACHE/libnetwork.so"
TARGET="/usr/lib/wingpanel-9/libnetwork.so"
TARGET_USER="${SUDO_USER:-apple}"
DRY_RUN=0
FORCE=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$SO" ] || die "缺少 $SO"
[ -f "$TARGET" ] || die "找不到 $TARGET"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"

VER="$(pacman -Q wingpanel-indicator-network 2>/dev/null | awk '{print $2}')"
log "wingpanel-indicator-network: ${VER:-未安装}"
if [ "${VER%%-*}" != "8.0.1" ] && [ "$FORCE" -eq 0 ]; then
  die "包版本不是 8.0.1；补丁 .so 可能 ABI 不兼容。确认要装可加 --force，或按 cache/wingpanel-network/README.md 重建。"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 备份 $TARGET"
  echo "    [dry-run] install -m755 $SO $TARGET"
  echo "    [dry-run] pkill -u $TARGET_USER -f io.elementary.wingpanel"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

BACKUP="$TARGET.bak.$(date +%Y%m%d-%H%M%S)"
cp -a "$TARGET" "$BACKUP"
install -m755 "$SO" "$TARGET"
ok "已安装补丁插件；原文件备份：$BACKUP"
pkill -u "$TARGET_USER" -f io.elementary.wingpanel 2>/dev/null || true
sleep 2
pgrep -a -u "$TARGET_USER" -f io.elementary.wingpanel >/dev/null 2>&1 \
  && ok "wingpanel 已重启" \
  || warn "wingpanel 未检测到；稍等或重新登录"
