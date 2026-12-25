#!/usr/bin/env bash
# fix-pantheon-settings.sh — 修复 Switchboard 显示器/电源页闪退。
#
# 1) wingpanel-indicator-power 提供 io.elementary.panel.power，而
#    switchboard-plug-power 期望 io.elementary.desktop.wingpanel.power；
#    补一个共享 dconf 路径的兼容 schema。
# 2) EasySur 的 GTK4 CSS 使用 currentColor，GTK 4.24 在显示器页快照时
#    会触发 gtk_css_color_value_get_rgba 断言；替换为 @window_fg_color。
#
# 用法：
#   sudo ./fix-pantheon-settings.sh
#   sudo ./fix-pantheon-settings.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCHEMA_SRC="$REPO_DIR/configs/pantheon/gschema/io.elementary.desktop.wingpanel.power.gschema.xml"
SCHEMA_DEST="/usr/share/glib-2.0/schemas/io.elementary.desktop.wingpanel.power.gschema.xml"
BACKUP_DIR="/var/backups/macbook-revived"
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
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
install -d -m755 "$BACKUP_DIR"

# ---------------------------------------------------------------- power schema
if gsettings list-schemas 2>/dev/null | grep -qx 'io.elementary.desktop.wingpanel.power'; then
  ok "power schema 已存在，跳过"
else
  log "补 power schema 兼容别名"
  if [ -f "$SCHEMA_SRC" ]; then
    run install -Dm644 "$SCHEMA_SRC" "$SCHEMA_DEST"
    run glib-compile-schemas /usr/share/glib-2.0/schemas/
    ok "已安装 $SCHEMA_DEST"
  else
    echo "缺少 $SCHEMA_SRC" >&2
    exit 1
  fi
fi

# ---------------------------------------------------------------- GTK4 CSS
patch_theme() {
  local theme="$1"
  local f="/usr/share/themes/$theme/gtk-4.0/gtk.css"
  [ -f "$f" ] || return 0
  if ! grep -q 'currentColor' "$f"; then
    ok "$theme GTK4 CSS 无需修改"
    return 0
  fi
  log "修复 $theme GTK4 currentColor"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '    [dry-run] 替换 %s 中的 currentColor -> @window_fg_color\n' "$f"
    return 0
  fi
  cp -a "$f" "$BACKUP_DIR/$(basename "$theme")-gtk4-gtk.css.$(date +%Y%m%d-%H%M%S)"
  python3 - "$f" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
s = s.replace('alpha(currentColor,', 'alpha(@window_fg_color,')
s = s.replace('currentColor', '@window_fg_color')
p.write_text(s)
PY
  ok "$theme 已修复"
}

patch_theme EasySur-Light
patch_theme EasySur-Dark

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
else
  ok "Switchboard 修复完成；关闭并重新打开设置后生效"
fi
