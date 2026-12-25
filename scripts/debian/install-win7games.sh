#!/usr/bin/env bash
# install-win7games.sh — Debian: Windows 7 小游戏装入独立 Wine 前缀。
# 用法：sudo ./scripts/debian/install-win7games.sh --tarball /path/win7games...tar.xz --user apple
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARBALL=""
TARGET_USER="${SUDO_USER:-}"
FONTS_DIR=""
WITH_DESKTOP=1
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --tarball) TARBALL="${2:-}"; shift ;;
    --user) TARGET_USER="${2:-}"; shift ;;
    --fonts) FONTS_DIR="${2:-}"; shift ;;
    --no-desktop) WITH_DESKTOP=0 ;;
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
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$TARGET_USER" ] && id "$TARGET_USER" >/dev/null 2>&1 || die "需要 --user <用户>"
[ -n "$TARBALL" ] && [ -f "$TARBALL" ] || die "需要 --tarball <win7games.tar.xz>"
[ -x /opt/wine-devel/bin/wine ] || die "缺少 WineHQ /opt/wine-devel/bin/wine（Wine 11.23）"
install -Dm755 "$REPO_DIR/configs/debian/games/wine11" /usr/local/bin/wine11
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
DESKTOP_DIR="$(runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" xdg-user-dir DESKTOP 2>/dev/null || true)"
if [ -z "$DESKTOP_DIR" ]; then
  if [ -d "$HOME_DIR/桌面" ]; then DESKTOP_DIR="$HOME_DIR/桌面"; else DESKTOP_DIR="$HOME_DIR/Desktop"; fi
fi
PREFIX="$HOME_DIR/.wine-win7games11"
[ -z "$FONTS_DIR" ] && [ -d /usr/share/fonts/windows ] && FONTS_DIR=/usr/share/fonts/windows
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
tar -xJf "$TARBALL" -C "$tmp" --no-same-owner
chown -R "$TARGET_USER" "$tmp"
INSTALLER="$tmp/win7games-wine/install.sh"
[ -f "$INSTALLER" ] || die "压缩包缺少 win7games-wine/install.sh"
args=(--prefix "$PREFIX")
[ "$WITH_DESKTOP" -eq 0 ] && args+=(--no-desktop)
[ -n "$FONTS_DIR" ] && [ -d "$FONTS_DIR" ] && args+=(--fonts "$FONTS_DIR")
log "安装 Windows 7 游戏到 $PREFIX"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] runuser -u %s -- %s %s\n' "$TARGET_USER" "$INSTALLER" "${args[*]}"
else
  runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" USER="$TARGET_USER" LOGNAME="$TARGET_USER" DISPLAY=:0 XAUTHORITY="$HOME_DIR/.Xauthority" PATH="/opt/wine-devel/bin:$PATH" "$INSTALLER" "${args[@]}"
# generated .desktop files use "wine"; switch Win7 entries to wine11
for f in "$HOME_DIR"/.local/share/applications/wine-*.desktop "$DESKTOP_DIR"/wine-*.desktop; do
  [ -f "$f" ] || continue
  sed -i 's/ wine / wine11 /g' "$f"
done
# 游戏快捷方式统一放 ~/Games；应用菜单项必须保留（Podium 从
# ~/.local/share/applications 扫描），所以只移动桌面上的副本。
runuser -u "$TARGET_USER" -- mkdir -p "$HOME_DIR/Games"
for f in "$DESKTOP_DIR"/wine-*.desktop; do
  [ -f "$f" ] || continue
  runuser -u "$TARGET_USER" -- mv -f "$f" "$HOME_DIR/Games/"
done
fi
ok "Windows 7 游戏安装完成"
