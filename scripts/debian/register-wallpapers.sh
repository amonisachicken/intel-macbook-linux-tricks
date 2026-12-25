#!/usr/bin/env bash
# register-wallpapers.sh — 注册 legacy-fruit-shell 壁纸资产（不设置当前/默认壁纸）。
#
# 用法：
#   sudo ./scripts/debian/register-wallpapers.sh --user apple
#   sudo ./scripts/debian/register-wallpapers.sh --user apple --dry-run
#
# 做了三件事：
#   1. 把六张壁纸软链到 XFCE 的系统壁纸目录 /usr/share/backgrounds/xfce；
#   2. 在 GTK 文件选择器侧栏加入 Legacy Fruit Shell 书签；
#   3. 在用户壁纸目录放一个目录链接。
# 不设置当前/默认壁纸，也不与明暗主题联动；当前壁纸由 XFCE 桌面设置决定。

set -euo pipefail

SRC=/usr/share/backgrounds/legacy-fruit-shell
DST=/usr/share/backgrounds/xfce
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
[ -d "$SRC" ] || die "缺少 $SRC；先运行 legacy-fruit-shell 的 install-wallpapers.sh"

HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"
BOOKMARK="$HOME_DIR/.config/gtk-3.0/bookmarks"
USER_BG="$HOME_DIR/.local/share/backgrounds"

log "把壁纸链接进系统壁纸目录 $DST（不改当前壁纸）"
run install -d "$DST"
shopt -s nullglob
for f in "$SRC"/*.jpg; do
  run ln -sfn "../legacy-fruit-shell/$(basename "$f")" "$DST/$(basename "$f")"
done
shopt -u nullglob

log "加入 GTK 文件选择器书签"
run install -d -o "$TARGET_USER" -g "$GROUP" "$(dirname "$BOOKMARK")"
if [ "$DRY_RUN" -eq 0 ]; then
  touch "$BOOKMARK"; chown "$TARGET_USER:$GROUP" "$BOOKMARK"
  if ! grep -qxF 'file:///usr/share/backgrounds/legacy-fruit-shell Legacy Fruit Shell' "$BOOKMARK"; then
    echo 'file:///usr/share/backgrounds/legacy-fruit-shell Legacy Fruit Shell' >> "$BOOKMARK"
  fi
else
  printf '    [dry-run] bookmark %s\n' "$BOOKMARK"
fi

log "用户壁纸目录加目录链接"
run install -d -o "$TARGET_USER" -g "$GROUP" "$USER_BG"
run ln -sfn "$SRC" "$USER_BG/legacy-fruit-shell"
[ "$DRY_RUN" -eq 0 ] && chown -h "$TARGET_USER:$GROUP" "$USER_BG/legacy-fruit-shell" || true

if [ "$DRY_RUN" -eq 0 ]; then
  echo "=== 验收 ==="
  for f in "$DST"/legacy-*.jpg; do
    [ -e "$f" ] && printf '%s -> %s\n' "$f" "$(readlink -f "$f")"
  done
  grep -F 'legacy-fruit-shell' "$BOOKMARK" || true
  ls -ld "$USER_BG/legacy-fruit-shell"
  echo "当前壁纸仍由 XFCE 桌面设置决定；本脚本不设置默认壁纸。"
else
  ok "dry-run 结束，未改动系统"
fi
