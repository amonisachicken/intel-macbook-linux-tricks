#!/usr/bin/env bash
# install-wine-theme.sh — 把缓存里的 Wine "Embedded" 主题注入指定前缀，并设为默认。
#
# 做两件事：
#   1. 复制 Embedded.msstyles 到 <prefix>/drive_c/windows/Resources/Themes/Embedded/
#   2. 导入 ThemeManager / 颜色 / Personalize 注册表（ThemeActive=1）
#
# 用法：
#   ./install-wine-theme.sh --prefix ~/.wine-win7games          # 普通用户直接跑
#   sudo ./install-wine-theme.sh --user amon --prefix ~/.wine-win7games
#   ./install-wine-theme.sh --dry-run
#
# 默认前缀：~/.wine-win7games

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
THEME_DIR="$REPO_DIR/cache/wine-theme"
TARGET_USER=""
PREFIX=""
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --prefix)  PREFIX="${2:-}"; shift ;;
    --user)    TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ -f "$THEME_DIR/Embedded.msstyles" ] || die "缺少 $THEME_DIR/Embedded.msstyles（从 ~/.wine 复制）"
shopt -s nullglob
regs=("$THEME_DIR"/*.reg)
shopt -u nullglob
[ "${#regs[@]}" -gt 0 ] || die "缺少 $THEME_DIR/*.reg"

# 以谁的身份操作
if [ "$(id -u)" -eq 0 ]; then
  [ -n "$TARGET_USER" ] || TARGET_USER="${SUDO_USER:-}"
  [ -n "$TARGET_USER" ] || die "root 运行需要 --user <用户名>"
  id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
  RUN=(runuser -u "$TARGET_USER" --)
else
  [ -n "$TARGET_USER" ] && [ "$TARGET_USER" != "$(id -un)" ] && die "非 root 只能操作当前用户"
  TARGET_USER="$(id -un)"
  RUN=()
fi

HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
PREFIX="${PREFIX:-$HOME_DIR/.wine-win7games}"
if [ "$DRY_RUN" -eq 0 ] && [ ! -d "$PREFIX/drive_c" ]; then
  die "Wine 前缀不存在：$PREFIX（先装游戏或 wineboot -i）"
fi
command -v wine >/dev/null 2>&1 || die "未安装 wine"

log "注入 Embedded 主题 -> $PREFIX"
DEST="$PREFIX/drive_c/windows/Resources/Themes/Embedded"
run "${RUN[@]}" install -d "$DEST"
run "${RUN[@]}" install -m644 "$THEME_DIR/Embedded.msstyles" "$DEST/Embedded.msstyles"

log "导入主题注册表"
for r in "${regs[@]}"; do
  run "${RUN[@]}" env -u DISPLAY -u WAYLAND_DISPLAY HOME="$HOME_DIR" WINEPREFIX="$PREFIX" WINEDEBUG=-all \
    wine reg import "$r"
done

# 让已运行的程序重新加载主题
if [ "$DRY_RUN" -eq 0 ]; then
  "${RUN[@]}" env -u DISPLAY -u WAYLAND_DISPLAY HOME="$HOME_DIR" WINEPREFIX="$PREFIX" WINEDEBUG=-all \
    wineserver -k >/dev/null 2>&1 || true
fi

log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  dll_out="$("${RUN[@]}" env -u DISPLAY -u WAYLAND_DISPLAY HOME="$HOME_DIR" WINEPREFIX="$PREFIX" WINEDEBUG=-all \
    wine reg query 'HKCU\Software\Microsoft\Windows\CurrentVersion\ThemeManager' /v DllName 2>/dev/null | tr -d '\r')"
  active_out="$("${RUN[@]}" env -u DISPLAY -u WAYLAND_DISPLAY HOME="$HOME_DIR" WINEPREFIX="$PREFIX" WINEDEBUG=-all \
    wine reg query 'HKCU\Software\Microsoft\Windows\CurrentVersion\ThemeManager' /v ThemeActive 2>/dev/null | tr -d '\r')"
  echo "$dll_out" | grep -qi 'Embedded.msstyles' && ok "DllName 已指向 Embedded.msstyles" || warn "DllName 未生效：$dll_out"
  echo "$active_out" | grep -qi '1' && ok "ThemeActive=1" || warn "ThemeActive 异常：$active_out"
  ok "主题文件：$DEST/Embedded.msstyles"
else
  ok "dry-run 结束，未改动系统"
fi
