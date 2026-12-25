#!/usr/bin/env bash
# install-salayatana-indicator.sh — 构建并安装 wingpanel-indicator-salayatana。
#
# 适用：CachyOS / wingpanel 8.0.4（wingpanel-9，GTK4）。
# 安装后文件：/usr/lib/wingpanel-9/libsalayatana.so
#
# 用法：
#   sudo ./install-salayatana-indicator.sh
#   sudo ./install-salayatana-indicator.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE="$REPO_DIR/cache/salayatana-indicator"
SRC="$CACHE/wingpanel-indicator-salayatana-v0.2.0.tar.gz"
DEST="/usr/lib/wingpanel-9/libsalayatana.so"
BACKUP_DIR="/var/backups/macbook-revived"
EXPECTED="24814f164f75316ecccb0bca7ba0196fb27a0aa11a360aca5502e6bf63a7e40f"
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
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$SRC" ] || die "缺少缓存 $SRC"

actual="$(sha256sum "$SRC" | awk '{print $1}')"
[ "$actual" = "$EXPECTED" ] || die "缓存 SHA256 不匹配：$actual"

log "检查/安装构建依赖"
run pacman -S --needed --noconfirm meson ninja vala gtk4 granite7 libgee
if [ "$DRY_RUN" -eq 0 ]; then
  # wingpanel 由 desktop-pantheon.sh 的 pacman -S 安装；首次 dry-run 时还不存在，
  # 此时 pkg-config 检查必然失败，所以只在真实安装阶段检查。
  pkg-config --exists wingpanel-9 || die "缺少 wingpanel-9（需 CachyOS 的 wingpanel 8.0.4+）"
  pkg-config --exists gtk4 granite-7 gee-0.8 || die "缺少 gtk4 / granite-7 / gee-0.8"
else
  echo "    [dry-run] wingpanel-9 / gtk4 / granite-7 / gee-0.8 在 pacman 安装后检查"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 解包 $SRC 到临时目录"
  echo "    [dry-run] meson setup build --prefix=/usr --buildtype=release && ninja -C build"
  echo "    [dry-run] install -Dm755 build/libsalayatana.so $DEST"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
tar xzf "$SRC" -C "$tmp"
src_dir="$tmp/wingpanel-indicator-salayatana-0.2.0"
[ -d "$src_dir" ] || die "源码目录结构异常"

log "编译 Salayatana v0.2.0"
(
  cd "$src_dir"
  meson setup build --prefix=/usr --buildtype=release
  ninja -C build
)
[ -f "$src_dir/build/libsalayatana.so" ] || die "未生成 libsalayatana.so"

install -d -m755 "$BACKUP_DIR"
if [ -f "$DEST" ]; then
  cp -a "$DEST" "$BACKUP_DIR/libsalayatana.so.$(date +%Y%m%d-%H%M%S)"
fi
install -Dm755 "$src_dir/build/libsalayatana.so" "$DEST"

ok "已安装：$DEST"
echo "重启 wingpanel 或注销重登后生效："
echo "  killall io.elementary.wingpanel"
