#!/usr/bin/env bash
# install-podium-x11.sh — 跨机型更新 Podium X11（含 Xfce 壁纸探测修复）。
#
# 用法：
#   sudo ./scripts/debian/install-podium-x11.sh --user owner
#   sudo ./scripts/debian/install-podium-x11.sh --user apple --tarball /path/podium-x11-x86_64-linux.tar.gz
#   sudo ./scripts/debian/install-podium-x11.sh --user apple --dry-run
#
# 默认从本仓库 cache/podium-x11/ 取固定的已修复 tarball。与
# legacy-fruit-shell/install-dock.sh 的下载源相互独立；这个脚本只更新
# 用户级 ~/.local/bin/podium-x11、桌面项、图标与自启动，并重启启动台服务。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER="${SUDO_USER:-}"
TARBALL="$REPO_DIR/cache/podium-x11/podium-x11-x86_64-linux.tar.gz"
DRY_RUN=0
RESTART=1

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --tarball) TARBALL="${2:-}"; shift ;;
    --no-restart) RESTART=0 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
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
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
[ -f "$TARBALL" ] || die "缺少 $TARBALL"
SUM="$TARBALL.sha256"
if [ -f "$SUM" ]; then
  ( cd "$(dirname "$TARBALL")" && sha256sum -c --status "$(basename "$SUM")" ) || die "校验失败：$TARBALL"
fi
[ "$DRY_RUN" -eq 0 ] || { ok "dry-run 结束，未改动系统"; exit 0; }

command -v xfconf-query >/dev/null 2>&1 || warn "本机没有 xfconf-query（仅当使用其他壁纸来源时才可忽略）"

HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"
UID_NUM="$(id -u "$TARGET_USER")"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
tar -xzf "$TARBALL" -C "$tmp"
[ -x "$tmp/podium-x11" ] || die "tarball 缺少 podium-x11"
[ -f "$tmp/dev.podium.PodiumX11.desktop" ] || die "tarball 缺少 desktop 项"

log "安装 Podium X11 到 $HOME_DIR"
install -Dm755 -o "$TARGET_USER" -g "$GROUP" "$tmp/podium-x11" "$HOME_DIR/.local/bin/podium-x11"
install -d -o "$TARGET_USER" -g "$GROUP" "$HOME_DIR/.local/share/applications" \
  "$HOME_DIR/.local/share/metainfo" "$HOME_DIR/.local/share/icons/hicolor" \
  "$HOME_DIR/.config/autostart"
cp -a "$tmp/hicolor/." "$HOME_DIR/.local/share/icons/hicolor/"
chown -R "$TARGET_USER:$GROUP" "$HOME_DIR/.local/share/icons/hicolor"
install -m644 -o "$TARGET_USER" -g "$GROUP" "$tmp/dev.podium.PodiumX11.desktop" \
  "$HOME_DIR/.local/share/applications/dev.podium.PodiumX11.desktop"
install -m644 -o "$TARGET_USER" -g "$GROUP" "$tmp/dev.podium.PodiumX11.metainfo.xml" \
  "$HOME_DIR/.local/share/metainfo/dev.podium.PodiumX11.metainfo.xml"
sed -i "s|^Exec=podium-x11|Exec=$HOME_DIR/.local/bin/podium-x11|" \
  "$HOME_DIR/.local/share/applications/dev.podium.PodiumX11.desktop"
cat > "$HOME_DIR/.config/autostart/dev.podium.PodiumX11.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Podium X11
Name[zh_CN]=Podium X11 启动台
Comment=Launchpad-style application launcher for X11
Exec=$HOME_DIR/.local/bin/podium-x11 service
Icon=dev.podium.PodiumX11
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
DESKTOP
chown "$TARGET_USER:$GROUP" "$HOME_DIR/.config/autostart/dev.podium.PodiumX11.desktop"
gtk-update-icon-cache -f -t "$HOME_DIR/.local/share/icons/hicolor" >/dev/null 2>&1 || true
update-desktop-database "$HOME_DIR/.local/share/applications" >/dev/null 2>&1 || true

if [ "$RESTART" -eq 1 ]; then
  log "重启 Podium X11 服务"
  pkill -u "$TARGET_USER" -x podium-x11 2>/dev/null || true
  sleep 1
  runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" USER="$TARGET_USER" LOGNAME="$TARGET_USER" \
    DISPLAY="${DISPLAY:-:0}" XAUTHORITY="$HOME_DIR/.Xauthority" \
    XDG_RUNTIME_DIR="/run/user/$UID_NUM" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_NUM/bus" \
    sh -c 'nohup "$HOME/.local/bin/podium-x11" service >>"$HOME/.cache/legacy-fruit-podium.log" 2>&1 &'
  sleep 2
  if pgrep -u "$TARGET_USER" -x podium-x11 >/dev/null; then
    ok "Podium X11 已重启"
  else
    warn "Podium X11 未启动；查看 $HOME_DIR/.cache/legacy-fruit-podium.log"
  fi
fi

if [ -x "$HOME_DIR/.local/bin/podium-x11" ]; then
  log "壁纸检测"
  runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" USER="$TARGET_USER" LOGNAME="$TARGET_USER" \
    DISPLAY="${DISPLAY:-:0}" XAUTHORITY="$HOME_DIR/.Xauthority" \
    XDG_RUNTIME_DIR="/run/user/$UID_NUM" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$UID_NUM/bus" \
    "$HOME_DIR/.local/bin/podium-x11" doctor 2>&1 | grep -E '^wallpaper:' || true
fi
ok "Podium X11 更新完成（含 Xfce 壁纸探测修复）"
