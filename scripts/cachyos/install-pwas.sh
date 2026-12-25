#!/usr/bin/env bash
# install-pwas.sh — 把缓存的 PWA/Web App 注入 CachyOS。
#
# 形态与 noctalia webapp-maker 一致：Chromium --app=URL 的独立窗口，
# 但启动器由本仓库自带（/usr/local/bin/webapp-launch），不依赖 noctalia。
#
# 用法：
#   sudo ./install-pwas.sh
#   sudo ./install-pwas.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MANIFEST="$REPO_DIR/cache/pwas/manifest.tsv"
ICONS="$REPO_DIR/cache/pwas/icons"
LAUNCHER="/usr/local/bin/webapp-launch"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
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
[ -f "$MANIFEST" ] || die "缺少 $MANIFEST；先运行 scripts/capture-pwas.sh"

log "安装 Chromium"
run pacman -S --needed --noconfirm chromium

# ---------------------------------------------------------------- 启动器
log "写入 $LAUNCHER"
if [ "$DRY_RUN" -eq 0 ]; then
  install -d "$(dirname "$LAUNCHER")"
  cat >"$LAUNCHER" <<'EOF'
#!/bin/sh
# webapp-launch — 以 Chromium 系浏览器的应用窗口打开 URL（无地址栏/标签页）。
# 用法: webapp-launch <url> [browser flags...]
url=${1:?usage: webapp-launch <url> [browser flags...]}
shift
for b in chromium chromium-browser google-chrome-stable google-chrome \
         brave-browser brave microsoft-edge-stable vivaldi-stable; do
  if command -v "$b" >/dev/null 2>&1; then
    exec setsid "$b" --app="$url" "$@"
  fi
done
command -v notify-send >/dev/null 2>&1 && notify-send "Web app" "未找到 Chromium 系浏览器"
exit 1
EOF
  chmod 755 "$LAUNCHER"
else
  echo "    [dry-run] install -Dm755 <webapp-launch> $LAUNCHER"
fi

# ---------------------------------------------------------------- 桌面项
log "写入应用菜单项"
count=0
while IFS=$'\t' read -r name url icon wmclass sha; do
  if [ "$name" = "name" ]; then continue; fi
  [ -n "$name" ] || continue
  count=$((count + 1))

  iconname="chromium"
  if [ -f "$ICONS/$icon.png" ]; then
    run install -Dm644 "$ICONS/$icon.png" "/usr/share/icons/hicolor/256x256/apps/$icon.png"
    iconname="$icon"
  else
    warn "$name 没有图标，使用 chromium 图标"
  fi

  if [ "$DRY_RUN" -eq 0 ]; then
    cat >"/usr/share/applications/$name.desktop" <<EOF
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
EOF
    chmod 644 "/usr/share/applications/$name.desktop"
    ok "$name -> $url"
  else
    echo "    [dry-run] 写入 /usr/share/applications/$name.desktop（$url）"
  fi
done <"$MANIFEST"

# ---------------------------------------------------------------- 缓存刷新
if [ "$DRY_RUN" -eq 0 ]; then
  update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
  gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
  ok "共注入 $count 个 PWA"
  n="$(find /usr/share/applications -maxdepth 1 -name '*.desktop' | wc -l)"
  ok "应用菜单当前共 $n 个 .desktop"
else
  ok "dry-run 结束，未改动系统"
fi
