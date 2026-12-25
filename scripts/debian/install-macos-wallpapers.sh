#!/usr/bin/env bash
# install-macos-wallpapers.sh — 安装缓存的 macOS 壁纸（Debian/XFCE）。
# 用法：sudo ./scripts/debian/install-macos-wallpapers.sh --source /path/images [--user apple] [--dry-run]
# 可选层安装时同时把 lightdm-gtk-greeter 背景设为 10.7/10-7.png。
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC=""
DEST=/usr/share/backgrounds/macos
TARGET_USER=""
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --source) SRC="${2:-}"; shift ;;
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
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$SRC" ] && [ -d "$SRC" ] || die "请用 --source 指向壁纸目录"
[ "$DRY_RUN" -eq 0 ] && install -d -m755 "$DEST"
while IFS= read -r rel; do run install -Dm644 "$SRC/$rel" "$DEST/$rel"; done < <(cd "$SRC" && find . -type f -printf '%P\n' | sort)
while IFS= read -r rel; do
  run ln -sfn "macos/$rel" "/usr/share/backgrounds/macos-${rel//\//-}"
done < <(cd "$SRC" && find . -type f -printf '%P\n' | sort)
if [ -n "$TARGET_USER" ] && [ "$DRY_RUN" -eq 0 ]; then
  home=$(getent passwd "$TARGET_USER" | cut -d: -f6)
  [ -n "$home" ] || die "用户不存在：$TARGET_USER"
  mkdir -p "$home/.config/gtk-3.0"
  touch "$home/.config/gtk-3.0/bookmarks"
  grep -qF 'file:///usr/share/backgrounds/macos ' "$home/.config/gtk-3.0/bookmarks" || \
    echo 'file:///usr/share/backgrounds/macos macOS 壁纸' >> "$home/.config/gtk-3.0/bookmarks"
  chown -R "$TARGET_USER:$(id -gn "$TARGET_USER")" "$home/.config/gtk-3.0/bookmarks"
fi
if [ -f "$SRC/10.7/10-7.png" ]; then
  run install -d -m755 /etc/lightdm/lightdm-gtk-greeter.conf.d
  run install -m644 "$REPO_DIR/configs/debian/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf" \
    /etc/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf
  ok "LightDM greeter 背景已设为 10.7/10-7.png"
fi
n=$(find "$DEST" -type f | wc -l); ok "已安装 $n 个壁纸文件到 $DEST"
