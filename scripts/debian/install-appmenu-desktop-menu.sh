#!/usr/bin/env bash
# install-appmenu-desktop-menu.sh — 项目默认：修复 xfdesktop 桌面全局菜单。
#
# 背景：xfdesktop 窗口带 _GTK_UNIQUE_BUS_NAME，但 stock 插件先走 MENUMODEL，
# 点击桌面后顶部只显示单个 "Xfdesktop"。patches/vala-panel-appmenu-desktop-menu.patch
# 让 lookup_menu() 对 DESKTOP 窗口直接走 ModelType.DESKTOP。
#
# 做法：从 Debian 源码构建 vala-panel-appmenu（Debian 源包基线），应用补丁，
# 只替换 xfce4-appmenu-plugin 的 libappmenu-xfce.so；其余组件与 Wine 栈不动。
# 另应用 no-forced-expand 补丁：上游 construct() 会无条件 set_expand(true)，
# 导致 AppMenu 每次启动/重启后都居中；项目固定菜单紧贴 Apple 图标。
# 所有 Debian 机型默认执行；apt 升级插件后需要重跑。重启面板或重新登录后生效。
# 构建用 -Dprefix=/usr，使 GETTEXT localedir 为 /usr/share/locale，命中系统翻译
# （中文环境下桌面菜单显示 桌面/文件/文档/音乐/图片/视频）。
#
# 用法：
#   sudo ./scripts/debian/install-appmenu-desktop-menu.sh
#   sudo ./scripts/debian/install-appmenu-desktop-menu.sh --dry-run
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PATCHES=(
  "$REPO_DIR/patches/vala-panel-appmenu/vala-panel-appmenu-desktop-menu.patch"
  "$REPO_DIR/patches/vala-panel-appmenu/vala-panel-appmenu-no-forced-expand.patch"
)
SRC_PACKAGE=vala-panel-appmenu
BIN_PACKAGE=xfce4-appmenu-plugin
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
for p in "${PATCHES[@]}"; do
  [ -f "$p" ] || die "缺少补丁 $p"
done
command -v apt-get >/dev/null || die "需要 apt-get"
command -v dpkg-query >/dev/null || die "需要 dpkg-query"
if ! dpkg-query -W -f='${Status}\n' "$BIN_PACKAGE" 2>/dev/null | grep -q 'install ok installed'; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] 需要安装 $BIN_PACKAGE"
    exit 0
  fi
  log "安装 $BIN_PACKAGE"
  apt-get install -y "$BIN_PACKAGE"
fi
PKG_VERSION="$(dpkg-query -W -f='${Version}' "$BIN_PACKAGE")"
log "xfce4-appmenu-plugin 版本：$PKG_VERSION"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 安装/补齐 vala-panel-appmenu 构建依赖"
  echo "    [dry-run] apt-get source $SRC_PACKAGE=$PKG_VERSION"
  for p in "${PATCHES[@]}"; do
    echo "    [dry-run] patch -p1 < $p"
  done
  echo "    [dry-run] meson setup _build -Dxfce=enabled -Dvalapanel=disabled -Dmate=disabled -Dbudgie=disabled -Dregistrar=disabled -Dappmenu-gtk-module=disabled -Djayatana=disabled -Dwm_backend=wnck -Dprefix=/usr -Dlibdir=lib"
  echo "    [dry-run] install _build/applets/libappmenu-xfce.so $PLUGIN"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

WORK="$(mktemp -d /tmp/vala-panel-appmenu-build.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

log "安装/补齐构建依赖"
export DEBIAN_FRONTEND=noninteractive
apt-get build-dep -y "$SRC_PACKAGE"
apt-get install -y --no-install-recommends \
  meson ninja-build valac gettext cmake \
  libwnck-3-dev libxfce4panel-2.0-dev libxfce4ui-2-dev libxfconf-0-dev \
  libgtk-3-dev libdbusmenu-glib-dev libdbusmenu-gtk3-dev libjson-glib-dev \
  libgirepository1.0-dev >/tmp/appmenu-builddeps.log 2>&1

log "下载 $SRC_PACKAGE 源码（$PKG_VERSION）"
cd "$WORK"
apt-get source "$SRC_PACKAGE=$PKG_VERSION" >/tmp/appmenu-apt-source.log 2>&1 \
  || die "apt-get source 失败；请确认 deb-src 已启用（见 /tmp/appmenu-apt-source.log）"
SRC_DIR="$(find "$WORK" -mindepth 1 -maxdepth 1 -type d -name "$SRC_PACKAGE-*" | head -1)"
[ -n "$SRC_DIR" ] && [ -f "$SRC_DIR/lib/appmenu-wnck.vala" ] || die "源码目录异常：$SRC_DIR"

log "应用补丁"
cd "$SRC_DIR"
for p in "${PATCHES[@]}"; do
  log "  $(basename "$p")"
  patch -p1 --dry-run < "$p" >/dev/null
  patch -p1 < "$p"
done

log "编译（仅 xfce 插件与内嵌 translator）"
rm -rf _build
meson setup _build \
  -Dxfce=enabled -Dvalapanel=disabled -Dmate=disabled -Dbudgie=disabled \
  -Dregistrar=disabled -Dappmenu-gtk-module=disabled -Djayatana=disabled \
  -Dwm_backend=wnck -Dprefix=/usr -Dlibdir=lib >/tmp/appmenu-meson-setup.log 2>&1 \
  || die "meson setup 失败；见 /tmp/appmenu-meson-setup.log"
ninja -C _build >/tmp/appmenu-ninja.log 2>&1 \
  || die "ninja 编译失败；见 /tmp/appmenu-ninja.log"
[ -f _build/applets/libappmenu-xfce.so ] || die "未生成 libappmenu-xfce.so"

log "安装补丁插件"
MULTIARCH="$(dpkg-architecture -qDEB_HOST_MULTIARCH)"
PLUGIN_DIR="/usr/lib/$MULTIARCH/xfce4/panel/plugins"
PLUGIN="$PLUGIN_DIR/libappmenu-xfce.so"
[ -f "$PLUGIN" ] || die "未找到现有插件 $PLUGIN"
BACKUP="$PLUGIN.orig-${PKG_VERSION}.bak"
[ -e "$BACKUP" ] || cp -a "$PLUGIN" "$BACKUP"
install -m755 _build/applets/libappmenu-xfce.so "$PLUGIN"
ok "补丁插件已安装：$PLUGIN（原版备份：$BACKUP）"
echo "  重启面板（或重新登录）后生效；apt 升级 xfce4-appmenu-plugin 后需重跑本脚本。"
