#!/usr/bin/env bash
# install-pwas.sh — 把缓存的 PWA 图标/清单安装为 Chromium app 启动项。
#
# 用法：
#   sudo ./scripts/debian/install-pwas.sh --icons /path/to/pwas/icons
#   sudo ./scripts/debian/install-pwas.sh --icons ... --dry-run
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MANIFEST="$REPO_DIR/configs/debian/pwas/manifest.tsv"
ICONS=""
DRY_RUN=0
LAUNCHER=/usr/local/bin/webapp-launch
while [ $# -gt 0 ]; do
  case "$1" in
    --icons) ICONS="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$MANIFEST" ] || die "缺少 $MANIFEST"
[ -x "$LAUNCHER" ] || die "缺少 $LAUNCHER"
[ -n "$ICONS" ] && [ -d "$ICONS" ] || die "请用 --icons 指向图标目录"
count=0
while IFS=$'\t' read -r name url icon wmclass sha; do
  [ "$name" = "name" ] && continue
  [ -n "$name" ] || continue
  count=$((count+1))
  iconname=chromium
  if [ -f "$ICONS/$icon.png" ]; then
    run install -Dm644 "$ICONS/$icon.png" "/usr/share/icons/hicolor/256x256/apps/$icon.png"
    iconname="$icon"
  else
    warn "$name 缺少图标 $icon.png，使用 chromium"
  fi
  if [ "$DRY_RUN" -eq 0 ]; then
    cat >"/usr/share/applications/$name.desktop" <<DESK
[Desktop Entry]
Version=1.0
Name=$name
Comment=$name
Exec=$LAUNCHER "$url"
Terminal=false
Type=Application
Icon=$iconname
StartupNotify=true
StartupWMClass=$wmclass
Categories=Network;WebBrowser;
DESK
    chmod 644 "/usr/share/applications/$name.desktop"
    ok "$name -> $url"
  else
    echo "    [dry-run] $name -> $url"
  fi
done <"$MANIFEST"
if [ "$DRY_RUN" -eq 0 ]; then
  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
  ok "已安装 $count 个 PWA 启动项"
fi
