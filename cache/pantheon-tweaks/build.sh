#!/usr/bin/env bash
# build.sh — 重新编译 pantheon-tweaks 并放回本地缓存。
#
# 背景：上游 2.0+ 只发布 Flatpak；Arch/CachyOS 没有对应包，旧 AUR 包是 GTK3 的
# Switchboard 插件。本脚本用缓存的源码 + PKGBUILD 编译出系统包，GTK 大版本升级后
# 重跑一次即可。
#
# 用法：
#   ./build.sh                 # 检查依赖 -> 编译 -> 更新 checksums/build-info
#   ./build.sh --check-only    # 只做依赖与源码校验，不编译
#   ./build.sh --install-deps  # 用 pacman 安装缺失依赖（需要 root，装完退出）
#   ./build.sh --keep-build    # 保留 .build/ 目录，便于排错
#
# 依赖（普通用户即可编译；makepkg 不允许 root）：
#   base-devel meson vala sassc gettext gtk4 granite7 switchboard pango glib2

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CACHE="$(cd "$HERE/.." && pwd)"
BUILD_DIR="$HERE/.build"

CHECK_ONLY=0
INSTALL_DEPS=0
KEEP_BUILD=0

while [ $# -gt 0 ]; do
  case "$1" in
    --check-only)   CHECK_ONLY=1 ;;
    --install-deps) INSTALL_DEPS=1 ;;
    --keep-build)   KEEP_BUILD=1 ;;
    -h|--help)      sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- 环境
[ -r /etc/os-release ] || die "无法识别系统"
. /etc/os-release
case "${ID:-}${ID_LIKE:-}" in
  *arch*|*cachyos*) : ;;
  *) die "仅支持 CachyOS/Arch（当前 ${PRETTY_NAME:-unknown}）" ;;
esac

if [ "$INSTALL_DEPS" -eq 1 ]; then
  [ "$(id -u)" -eq 0 ] || die "--install-deps 需要 root：sudo ./build.sh --install-deps"
  log "安装编译依赖"
  pacman -S --needed --noconfirm base-devel meson vala sassc gettext gtk4 granite7 switchboard pango glib2
  ok "依赖已安装。请用普通用户重新运行 ./build.sh"
  exit 0
fi

[ "$(id -u)" -ne 0 ] || die "makepkg 不能以 root 运行；请用普通用户执行（依赖用 --install-deps）"

# ---------------------------------------------------------------- 元数据
[ -f "$HERE/PKGBUILD" ] || die "缺少 $HERE/PKGBUILD"
# PKGBUILD 只做变量赋值与函数定义，不会在 source 时执行构建
# shellcheck disable=SC1091
source "$HERE/PKGBUILD"

PKG_FILE="$HERE/${pkgname}-${pkgver}-${pkgrel}-x86_64.pkg.tar.zst"
SRC_FILE="$HERE/${pkgname}-${pkgver}.tar.gz"

[ -f "$SRC_FILE" ] || die "缺少源码包 $SRC_FILE（不应删除，离线构建依赖它）"
expected_src="${sha256sums[0]}"
actual_src="$(sha256sum "$SRC_FILE" | awk '{print $1}')"
[ "$expected_src" = "$actual_src" ] || die "源码 SHA256 不符：期望 $expected_src，实际 $actual_src"

log "pantheon-tweaks $pkgver-$pkgrel"

# ---------------------------------------------------------------- 依赖检查
MISSING=()
need_cmd() { command -v "$1" >/dev/null 2>&1 || MISSING+=("命令 $1（包 $2）"); }
need_pc()  { pkg-config --exists "$1" 2>/dev/null || MISSING+=("pkg-config $1（包 $2）"); }
need_pc_ver() {
  pkg-config --exists "$1" 2>/dev/null || { MISSING+=("pkg-config $1（包 $2）"); return; }
  pkg-config --atleast-version="$2" "$1" 2>/dev/null || MISSING+=("$1 >= $2（当前 $(pkg-config --modversion "$1")）")
}

need_cmd makepkg  base-devel
need_cmd fakeroot base-devel
need_cmd gcc      base-devel
need_cmd pkg-config base-devel
need_cmd ninja    ninja
need_cmd meson    meson
need_cmd valac    vala
need_cmd sassc    sassc
need_cmd msgfmt   gettext
need_cmd bsdtar   libarchive

need_pc gtk4        gtk4
need_pc granite-7   granite7
need_pc switchboard-3 switchboard
need_pc pango       pango
need_pc glib-2.0    glib2

need_pc_ver gtk4        4.18
need_pc_ver granite-7   7.7
need_pc_ver switchboard-3 8.0

# valac 必须能找到 gtk4.vapi（vala 包自带；某些残破安装会缺）
if command -v valac >/dev/null 2>&1; then
  probe="$(mktemp -d)"
  cat >"$probe/t.vala" <<'EOF'
using Gtk;
int main (string[] args) { return 0; }
EOF
  if ! valac --pkg gtk4 -C "$probe/t.vala" -d "$probe" >/dev/null 2>&1; then
    MISSING+=("valac 找不到 gtk4.vapi（重装 vala 包）")
  fi
  rm -rf "$probe"
fi

show_versions() {
  printf '    gtk4         %s\n' "$(pkg-config --modversion gtk4 2>/dev/null || echo -)"
  printf '    granite-7    %s\n' "$(pkg-config --modversion granite-7 2>/dev/null || echo -)"
  printf '    switchboard  %s\n' "$(pkg-config --modversion switchboard-3 2>/dev/null || echo -)"
  printf '    vala         %s\n' "$(valac --version 2>/dev/null | awk '{print $2}' || echo -)"
  printf '    meson        %s\n' "$(meson --version 2>/dev/null || echo -)"
  printf '    sassc        libsass %s\n' "$(sassc --version 2>/dev/null | sed -n 's/^libsass: //p')"
}

if [ "${#MISSING[@]}" -gt 0 ]; then
  warn "缺少依赖："
  printf '    - %s\n' "${MISSING[@]}"
  echo
  echo "安装：sudo pacman -S --needed base-devel meson vala sassc gettext gtk4 granite7 switchboard pango glib2"
  echo "或：  sudo ./build.sh --install-deps"
  exit 1
fi

log "依赖检查通过"
show_versions

# 与上次构建对比，提示 ABI 漂移
if [ -f "$HERE/build-info.env" ]; then
  prev_gtk="$(sed -n 's/^GTK4=//p' "$HERE/build-info.env")"
  prev_sb="$(sed -n 's/^SWITCHBOARD=//p' "$HERE/build-info.env")"
  prev_gr="$(sed -n 's/^GRANITE7=//p' "$HERE/build-info.env")"
  cur_gtk="$(pkg-config --modversion gtk4)"
  cur_sb="$(pkg-config --modversion switchboard-3)"
  cur_gr="$(pkg-config --modversion granite-7)"
  [ -n "$prev_gtk" ] && [ "$prev_gtk" != "$cur_gtk" ] && warn "GTK4 变化：$prev_gtk -> $cur_gtk"
  [ -n "$prev_gr" ]  && [ "$prev_gr"  != "$cur_gr"  ] && warn "granite7 变化：$prev_gr -> $cur_gr"
  [ -n "$prev_sb" ]  && [ "$prev_sb"  != "$cur_sb"  ] && warn "switchboard 变化：$prev_sb -> $cur_sb"
fi

[ "$CHECK_ONLY" -eq 1 ] && { ok "check-only 完成，未编译"; exit 0; }

# ---------------------------------------------------------------- 编译
log "清理并准备构建目录"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
cp "$HERE/PKGBUILD" "$SRC_FILE" "$BUILD_DIR/"

log "makepkg（离线，源码来自缓存）"
if ! ( cd "$BUILD_DIR" && PKGDEST="$HERE" makepkg --nodeps --force --noconfirm ); then
  warn "构建失败。排错：sudo ./build.sh --install-deps 重装依赖；或 --keep-build 保留目录"
  [ "$KEEP_BUILD" -eq 1 ] && warn "构建目录保留在 $BUILD_DIR"
  exit 1
fi
[ "$KEEP_BUILD" -eq 0 ] && rm -rf "$BUILD_DIR"

[ -f "$PKG_FILE" ] || die "构建结束但没找到 $PKG_FILE"
ok "产物：$(basename "$PKG_FILE")"

# ---------------------------------------------------------------- 冒烟测试
log "冒烟测试（解包 -> ldd -> --help）"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
bsdtar xf "$PKG_FILE" -C "$tmp"
bin="$tmp/usr/bin/pantheon-tweaks"
[ -x "$bin" ] || die "包内没有 pantheon-tweaks 可执行文件"
if ldd "$bin" 2>/dev/null | grep -q "not found"; then
  ldd "$bin" | grep "not found" | sed 's/^/    /' >&2
  die "存在未解析的动态库（缺运行时依赖？）"
fi
if ! GSETTINGS_SCHEMA_DIR="$tmp/usr/share/glib-2.0/schemas" timeout 20 "$bin" --help >/dev/null 2>&1; then
  die "pantheon-tweaks --help 运行失败"
fi
ok "二进制与 schema 可用"
rm -rf "$tmp"; trap - EXIT

# ---------------------------------------------------------------- 记录
new_sha="$(sha256sum "$PKG_FILE" | awk '{print $1}')"
rel="./pantheon-tweaks/$(basename "$PKG_FILE")"

if [ -f "$CACHE/checksums.sha256" ]; then
  if grep -qF "  $rel" "$CACHE/checksums.sha256"; then
    awk -v f="$rel" -v h="$new_sha" 'BEGIN{FS="  "} { if ($2==f) print h"  "f; else print }' \
      "$CACHE/checksums.sha256" >"$CACHE/checksums.sha256.tmp"
    mv "$CACHE/checksums.sha256.tmp" "$CACHE/checksums.sha256"
  else
    printf '%s  %s\n' "$new_sha" "$rel" >>"$CACHE/checksums.sha256"
  fi
  ok "checksums.sha256 已更新"
fi

cat >"$HERE/build-info.env" <<EOF
# 由 build.sh 生成，记录本次构建环境
BUILT_AT=$(date -Is)
PKG_FILE=$(basename "$PKG_FILE")
PKG_SHA256=$new_sha
GTK4=$(pkg-config --modversion gtk4)
GRANITE7=$(pkg-config --modversion granite-7)
SWITCHBOARD=$(pkg-config --modversion switchboard-3)
VALA=$(valac --version | awk '{print $2}')
MESON=$(meson --version)
SASSC=$(sassc --version 2>/dev/null | sed -n 's/^libsass: //p')
EOF
ok "build-info.env 已更新"

echo
ok "完成。安装：sudo pacman -U $PKG_FILE"
