#!/usr/bin/env bash
# install-bluetooth-indicator.sh — 安装补丁版 wingpanel 蓝牙插件。
#
# 适用于 wingpanel 8.0.4 + wingpanel-indicator-bluetooth 8.0.0：
# 蓝牙图标不显示但功能正常。
# 注意：项目默认隐藏 wingpanel 网络/蓝牙插件（wingpanel-indicators.sh disable）；
# 本补丁只在 --with-pantheon-indicators 保留 Pantheon 指示器时可见。
#
# 用法：
#   sudo ./install-bluetooth-indicator.sh
#   sudo ./install-bluetooth-indicator.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/cache/pantheon-bluetooth/libbluetooth.so"
PLUGIN_DIR="/usr/lib/wingpanel-9"
DEST="$PLUGIN_DIR/libbluetooth.so"
BACKUP_DIR="/var/backups/macbook-revived"
EXPECTED="0321767215c9a97c45293f52f2733f0e4bd5287f1e97ed072ee2f510bca27193"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$SRC" ] || die "缺少缓存：$SRC"

actual="$(sha256sum "$SRC" | awk '{print $1}')"
[ "$actual" = "$EXPECTED" ] || die "缓存校验失败：$actual"

log "安装补丁版蓝牙插件"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] install -Dm755 $SRC $DEST"
  echo "    [dry-run] 备份现有 $DEST -> $BACKUP_DIR"
  echo "    [dry-run] 把 $PLUGIN_DIR/libbluetooth.so.* 移出插件目录"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

install -d -m755 "$BACKUP_DIR"
if [ -f "$DEST" ]; then
  cp -a "$DEST" "$BACKUP_DIR/libbluetooth.so.$(date +%Y%m%d-%H%M%S)"
fi

# wingpanel 会把插件目录里的 .so.* 也当插件加载，必须移走
for f in "$PLUGIN_DIR"/libbluetooth.so.*; do
  [ -e "$f" ] || continue
  mv "$f" "$BACKUP_DIR/$(basename "$f").$(date +%Y%m%d-%H%M%S)"
done

install -Dm755 "$SRC" "$DEST"
ok "已安装：$DEST"
ok "备份：$BACKUP_DIR"
echo
echo "重启 wingpanel 或注销重登后生效："
echo "  killall io.elementary.wingpanel"
echo "  # 会话会自动重启面板；若没有，注销重登"
