#!/usr/bin/env bash
# install-terminal-wrapper.sh — P3：安装 CLI 终端包装（默认不启用 desktop 覆盖）。
#
# 用法：
#   sudo ./scripts/debian/install-terminal-wrapper.sh --user apple
#   sudo ./scripts/debian/install-terminal-wrapper.sh --user apple --dry-run
#   sudo ./scripts/debian/install-terminal-wrapper.sh --user apple --with-desktop
#
# 默认只装 /usr/local/bin/macbook-terminal-run；--with-desktop 才会扫描并覆盖
# Terminal=true 的 desktop 条目（给 Podium X11 验收用）。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/debian/desktop/macbook-terminal-run"
DEST=/usr/local/bin/macbook-terminal-run
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
WITH_DESKTOP=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --with-desktop) WITH_DESKTOP=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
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
[ -f "$SRC" ] || die "缺少 $SRC"
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"
TS="$(date +%Y%m%d-%H%M%S)"

log "安装 $DEST"
run install -Dm755 "$SRC" "$DEST"

if [ "$WITH_DESKTOP" -eq 1 ]; then
  APPS="$HOME_DIR/.local/share/applications"
  log "扫描 Terminal=true 的 desktop 条目（$APPS）"
  run install -d -o "$TARGET_USER" -g "$GROUP" "$APPS"
  for src in /usr/share/applications/*.desktop; do
    [ -f "$src" ] || continue
    grep -q '^Terminal=true' "$src" 2>/dev/null || continue
    id="$(basename "$src")"
    case "$id" in
      open-me-in-terminal.desktop|geoclue-where-am-i.desktop) continue ;;
    esac
    orig_exec="$(grep -m1 '^Exec=' "$src" | cut -d= -f2-)"
    [ -n "$orig_exec" ] || continue
    dest="$APPS/$id"
    if [ -e "$dest" ]; then
      run mv "$dest" "$dest.bak.$TS"
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "    [dry-run] $dest: Exec=$DEST $orig_exec; Terminal=false"
      continue
    fi
    tmp="$(mktemp)"
    sed -e "s|^Exec=.*|Exec=$DEST $orig_exec|" \
        -e 's|^Terminal=true|Terminal=false|' "$src" > "$tmp"
    install -o "$TARGET_USER" -g "$GROUP" -m644 "$tmp" "$dest"
    rm -f "$tmp"
    ok "CLI 启动器：$id"
  done
  run runuser -u "$TARGET_USER" -- update-desktop-database "$APPS" >/dev/null 2>&1 || true
else
  ok "desktop 覆盖默认关闭；Podium 验收时加 --with-desktop"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  [ -x "$DEST" ] && ok "包装脚本已安装：$DEST" || die "包装脚本缺失"
else
  ok "dry-run 结束，未改动系统"
fi
