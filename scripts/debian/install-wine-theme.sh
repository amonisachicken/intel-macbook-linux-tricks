#!/usr/bin/env bash
# install-wine-theme.sh — 把 Embedded.msstyles 注入 Wine 前缀。
set -euo pipefail
THEME_DIR=""
PREFIX=""
TARGET_USER=""
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --theme-dir) THEME_DIR="${2:-}"; shift ;;
    --prefix) PREFIX="${2:-}"; shift ;;
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ -n "$THEME_DIR" ] && [ -f "$THEME_DIR/Embedded.msstyles" ] || die "需要 --theme-dir（含 Embedded.msstyles/*.reg）"
[ -n "$PREFIX" ] && [ -d "$PREFIX/drive_c" ] || die "Wine 前缀不存在：$PREFIX"
if [ "$(id -u)" -eq 0 ]; then
  [ -n "$TARGET_USER" ] || die "root 需要 --user"
  RUN=(runuser -u "$TARGET_USER" --)
else
  RUN=()
fi
if [ "$(id -u)" -eq 0 ]; then
  HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
else
  HOME_DIR="${HOME:-$(getent passwd "$(id -un)" | cut -d: -f6)}"
fi
DEST="$PREFIX/drive_c/windows/Resources/Themes/Embedded"
run "${RUN[@]}" install -d "$DEST"
run "${RUN[@]}" install -m644 "$THEME_DIR/Embedded.msstyles" "$DEST/Embedded.msstyles"
for r in "$THEME_DIR"/*.reg; do
  [ -f "$r" ] || continue
  run "${RUN[@]}" env -u DISPLAY -u WAYLAND_DISPLAY HOME="$HOME_DIR" WINEPREFIX="$PREFIX" WINEDEBUG=-all wine reg import "$r"
done
[ "$DRY_RUN" -eq 0 ] && "${RUN[@]}" env -u DISPLAY -u WAYLAND_DISPLAY HOME="$HOME_DIR" WINEPREFIX="$PREFIX" WINEDEBUG=-all wineserver -k >/dev/null 2>&1 || true
ok "Embedded.msstyles 已注入 $PREFIX"
