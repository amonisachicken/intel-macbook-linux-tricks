#!/usr/bin/env bash
# install-apps.sh — 新机基础应用分发（网课学生 / 职员 / 轻办公）。
#
# 范围（已与使用者确认）：
#   * 浏览器、媒体、远程、NAS、文本编辑、截图、写作、轻量绘图、计算器、录屏
#   * 蓝牙管理器 blueman（Pantheon 自带 io.elementary.bluetooth 之外再给一个完整管理器）
#   * Noto CJK + Liberation 字体
#   * xdg-desktop-portal（Wayland 屏幕共享，会议/录屏需要）
#
# 不包含：LibreOffice 等 B 档办公套件（另行决定）；微信/钉钉/飞书/腾讯会议等
# 国产生态留给星火商店自行下载。
#
# 用法：
#   sudo ./install-apps.sh
#   sudo ./install-apps.sh --dry-run
#   sudo ./install-apps.sh --no-obs     # 不装 OBS（仅需简单录屏时）

set -euo pipefail

DRY_RUN=0
WITH_OBS=1
TARGET_USER="${SUDO_USER:-}"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)  DRY_RUN=1 ;;
    --no-obs)   WITH_OBS=0 ;;
    --user)     TARGET_USER="${2:-}"; shift ;;
    -h|--help)  sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"

PKGS=(
  # 浏览器
  chromium
  firefox
  # 媒体
  vlc
  vlc-plugins-all
  # 远程 / 共享盘（只要客户端，不装 samba 服务端 / smb4k）
  remmina
  freerdp
  smbclient
  gvfs-smb
  # 文本编辑器 / 截图 / 写作 / 绘图 / 计算器
  xed
  pantheon-screenshot
  focuswriter
  pinta
  kcalc
  # 蓝牙管理器（图形化：适配器/配对/文件发送）
  blueman
  # 亮度键支持
  brightnessctl
  # 录屏
  obs-studio
  # 字体
  noto-fonts-cjk
  ttf-liberation
  # Wayland 屏幕共享
  xdg-desktop-portal
  xdg-desktop-portal-gtk
)

if [ "$WITH_OBS" -eq 0 ]; then
  PKGS=("${PKGS[@]/#obs-studio/}")
  # 去掉空元素
  TMP=(); for p in "${PKGS[@]}"; do [ -n "$p" ] && TMP+=("$p"); done; PKGS=("${TMP[@]}")
fi

log "安装 ${#PKGS[@]} 个应用包"
run pacman -S --needed --noconfirm "${PKGS[@]}"

# Chromium 默认浏览器（用户级 mimeapps）。这里是 Chromium 安装后的可靠落点；
# apply-desktop-prefs 也会在 Chromium 已存在时补设。
if [ -n "$TARGET_USER" ] && id "$TARGET_USER" >/dev/null 2>&1 && [ "$DRY_RUN" -eq 0 ] && command -v chromium >/dev/null 2>&1; then
  UHOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
  if command -v xdg-settings >/dev/null 2>&1; then
    runuser -u "$TARGET_USER" -- env HOME="$UHOME" xdg-settings set default-web-browser chromium.desktop || true
  fi
  if command -v xdg-mime >/dev/null 2>&1; then
    runuser -u "$TARGET_USER" -- env HOME="$UHOME" xdg-mime default chromium.desktop x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml || true
  fi
  ok "默认浏览器：Chromium"
fi

# blueman-applet 自启：包里的 /etc/xdg/autostart/blueman.desktop 没有 X-GNOME-Autostart-enabled，
# 在某些 Pantheon 会话里不会被拉起。这里给目标用户放一份同名覆盖（用户级优先于系统级）。
if [ -n "$TARGET_USER" ] && id "$TARGET_USER" >/dev/null 2>&1; then
  UHOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
  UGROUP="$(id -gn "$TARGET_USER")"
  AUTOSTART_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/configs/pantheon/autostart/blueman.desktop"
  if [ -f "$AUTOSTART_SRC" ]; then
    run install -d -m755 -o "$TARGET_USER" -g "$UGROUP" "$UHOME/.config/autostart"
    run install -m644 -o "$TARGET_USER" -g "$UGROUP" "$AUTOSTART_SRC" "$UHOME/.config/autostart/blueman.desktop"
    ok "blueman-applet 自启：$UHOME/.config/autostart/blueman.desktop"
  fi
elif [ "$DRY_RUN" -eq 0 ]; then
  warn "未识别用户，跳过 blueman 自启覆盖（可手动放到 ~/.config/autostart/）"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  log "刷新字体缓存"
  fc-cache -f >/dev/null 2>&1 || true

  log "验收"
  missing=()
  for p in "${PKGS[@]}"; do
    pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p")
  done
  if [ "${#missing[@]}" -eq 0 ]; then
    ok "全部 ${#PKGS[@]} 个包已安装"
  else
    die "仍缺少：${missing[*]}"
  fi
  fc-list --format '%{family}\n' 2>/dev/null | grep -i 'Noto Sans CJK' >/dev/null && ok "Noto CJK 可用" || die "Noto CJK 未生效"
  fc-list --format '%{family}\n' 2>/dev/null | grep -i 'Liberation Sans' >/dev/null && ok "Liberation 可用" || die "Liberation 未生效"
else
  ok "dry-run 结束，未改动系统"
fi
