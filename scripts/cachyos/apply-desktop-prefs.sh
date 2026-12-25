#!/usr/bin/env bash
# apply-desktop-prefs.sh — 应用 Pantheon/浏览器的主机偏好。
#
# 内容：
#   * 顶部时钟：12h，不显示日期/秒/星期
#   * 窗口按钮：close,minimize,maximize 在左
#   * Dock：永不隐藏；默认固定 Files / Podium / Chromium / Mail / Tasks / Calendar / Music / Videos / Photos
#     （AppCenter 不固定）
#   * Files：单击只选中，双击打开
#   * 触摸板：自然滚动、双指滚动、轻点不触发点击、打字防误触
#   * Firefox / Chromium / Chrome：主页 hao268、搜索百度、语言中文
#   * Chromium：已安装时设为默认浏览器
#   * 顶部 panel：默认隐藏 wingpanel 网络/蓝牙插件，保留 blueman-applet + nm-applet
#
# 用法：
#   sudo ./apply-desktop-prefs.sh --user apple
#   sudo ./apply-desktop-prefs.sh --user apple --dry-run
#   sudo ./apply-desktop-prefs.sh --user apple --with-pantheon-indicators

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
WITH_PANTHEON_INDICATORS=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user)     TARGET_USER="${2:-}"; shift ;;
    --dry-run)  DRY_RUN=1 ;;
    --with-pantheon-indicators) WITH_PANTHEON_INDICATORS=1 ;;
    -h|--help)  sed -n '2,16p' "$0"; exit 0 ;;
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
[ -n "$TARGET_USER" ] || warn "未指定 --user，只写系统默认值"

backup() {
  [ -e "$1" ] || return 0
  run cp -a "$1" "$1.bak.$(date +%Y%m%d-%H%M%S)"
}

log "写入 dconf 系统默认值"
run install -Dm644 "$REPO_DIR/configs/pantheon/dconf/profile/user" /etc/dconf/profile/user
run install -Dm644 "$REPO_DIR/configs/pantheon/dconf/local.d/00-pantheon-defaults" \
  /etc/dconf/db/local.d/00-pantheon-defaults
run dconf update

log "安装 Pantheon Files 地址栏留白（系统级 GTK3 CSS）"
GTK_CSS=/etc/xdg/gtk-3.0/gtk.css
run install -Dm644 "$REPO_DIR/configs/gtk-3.0/pantheon-files.css" /etc/xdg/gtk-3.0/pantheon-files.css
if [ "$DRY_RUN" -eq 0 ]; then
  if [ ! -f "$GTK_CSS" ]; then
    install -Dm644 "$REPO_DIR/configs/gtk-3.0/pantheon-files.css" "$GTK_CSS"
    ok "已创建 $GTK_CSS"
  elif ! grep -q 'intel-macbook-linux-tricks: Pantheon Files pathbar' "$GTK_CSS"; then
    backup "$GTK_CSS"
    tmp="$(mktemp)"
    { cat "$GTK_CSS"; printf '\n'; cat "$REPO_DIR/configs/gtk-3.0/pantheon-files.css"; } > "$tmp"
    install -Dm644 "$tmp" "$GTK_CSS"
    rm -f "$tmp"
    ok "已把地址栏规则追加到 $GTK_CSS"
  else
    ok "$GTK_CSS 已包含地址栏规则"
  fi
else
  echo "    [dry-run] install pantheon-files.css and append rule to $GTK_CSS"
fi

if [ -n "$TARGET_USER" ] && [ -f "$REPO_DIR/scripts/cachyos/install-easysur-qt.sh" ]; then
  log "安装 EasySur-Qt 主题（Kvantum/qt6ct）"
  es_args=(--user "$TARGET_USER")
  [ "$DRY_RUN" -eq 1 ] && es_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-easysur-qt.sh" "${es_args[@]}" || warn "EasySur-Qt 安装失败"
fi

if [ -n "$TARGET_USER" ]; then
  id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
  HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
  GROUP="$(id -gn "$TARGET_USER")"
  USER_CSS="$HOME_DIR/.config/gtk-3.0/gtk.css"
  log "写入用户级 GTK3 CSS（$TARGET_USER，GTK 不读系统 gtk.css 时兜底）"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] append pantheon-files.css -> $USER_CSS"
  else
    install -d -o "$TARGET_USER" -g "$GROUP" "$HOME_DIR/.config/gtk-3.0"
    if [ ! -f "$USER_CSS" ]; then
      install -m644 "$REPO_DIR/configs/gtk-3.0/pantheon-files.css" "$USER_CSS"
    elif ! grep -q 'intel-macbook-linux-tricks: Pantheon Files pathbar' "$USER_CSS"; then
      backup "$USER_CSS"
      tmp="$(mktemp)"
      { cat "$USER_CSS"; printf '\n'; cat "$REPO_DIR/configs/gtk-3.0/pantheon-files.css"; } > "$tmp"
      install -m644 "$tmp" "$USER_CSS"
      rm -f "$tmp"
    fi
    chown "$TARGET_USER:$GROUP" "$USER_CSS"
    ok "$USER_CSS"
  fi
fi

log "补齐 WhiteSur 的 indicator-bluetooth 图标"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 为 WhiteSur 的 bluetooth-*.svg 创建 indicator-* 符号链接"
else
  for theme in /usr/share/icons/WhiteSur*; do
    [ -d "$theme" ] || continue
    find "$theme" -name 'bluetooth-*.svg' -print0 2>/dev/null |
      while IFS= read -r -d '' f; do
        d="$(dirname "$f")"
        b="$(basename "$f")"
        ln -sfn "$b" "$d/indicator-$b"
      done
    gtk-update-icon-cache -f -t "$theme" >/dev/null 2>&1 || true
  done
  ok "已补齐 indicator-bluetooth 图标"
fi

log "安装 wingpanel 蓝牙图标补丁"
if [ -f "$REPO_DIR/cache/pantheon-bluetooth/libbluetooth.so" ]; then
  bt_args=()
  [ "$DRY_RUN" -eq 1 ] && bt_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-bluetooth-indicator.sh" "${bt_args[@]}" || warn "蓝牙图标补丁安装失败"
else
  warn "缺少 cache/pantheon-bluetooth/libbluetooth.so，跳过"
fi

# 默认隐藏 wingpanel 的网络/蓝牙指示器（包不卸载），改用 blueman-applet + nm-applet。
# 只有两个替代入口都在时才隐藏，避免在精简/手工环境里把网络和蓝牙入口全部拿掉。
log "配置顶部 panel 网络/蓝牙入口"
ind_args=()
[ "$DRY_RUN" -eq 1 ] && ind_args+=(--dry-run)
[ -n "$TARGET_USER" ] && ind_args+=(--user "$TARGET_USER")
if [ "$WITH_PANTHEON_INDICATORS" -eq 1 ]; then
  "$REPO_DIR/scripts/cachyos/wingpanel-indicators.sh" enable "${ind_args[@]}" \
    || warn "恢复 wingpanel 网络/蓝牙插件失败"
elif ! command -v blueman-applet >/dev/null 2>&1 || ! command -v nm-applet >/dev/null 2>&1; then
  warn "未同时安装 blueman-applet / nm-applet；跳过隐藏 wingpanel 网络/蓝牙插件，避免没有设置入口"
else
  "$REPO_DIR/scripts/cachyos/wingpanel-indicators.sh" disable "${ind_args[@]}" \
    || warn "隐藏 wingpanel 网络/蓝牙插件失败"
fi

log "修复 Switchboard 显示器/电源页闪退"
if [ -f "$REPO_DIR/scripts/cachyos/fix-pantheon-settings.sh" ]; then
  fix_args=()
  [ "$DRY_RUN" -eq 1 ] && fix_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/fix-pantheon-settings.sh" "${fix_args[@]}" || warn "Switchboard 修复失败"
fi

log "安装 Firefox / Chromium / Chrome 主页/搜索/语言策略"
run pacman -S --needed --noconfirm firefox-i18n-zh-cn
backup /etc/firefox/policies/policies.json
backup /etc/chromium/policies/managed/00-homepage.json
backup /etc/opt/chrome/policies/managed/00-homepage.json
run install -Dm644 "$REPO_DIR/configs/browsers/firefox-policies.json" \
  /etc/firefox/policies/policies.json
run install -Dm644 "$REPO_DIR/configs/browsers/chromium-policies.json" \
  /etc/chromium/policies/managed/00-homepage.json
run install -Dm644 "$REPO_DIR/configs/browsers/chrome-policies.json" \
  /etc/opt/chrome/policies/managed/00-homepage.json

if [ -n "$TARGET_USER" ]; then
  id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
  HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

  log "写入用户级 dconf（$TARGET_USER）"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] dbus-run-session -- gsettings set ...（时钟/按钮/触摸板/Dock 顺序/Files 双击/默认浏览器）"
  else
    runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" dbus-run-session -- bash -s <<'EOS'
set -e
gsettings set io.elementary.desktop.wingpanel.datetime clock-format "12h"
gsettings set io.elementary.desktop.wingpanel.datetime clock-show-date false
gsettings set io.elementary.desktop.wingpanel.datetime clock-show-seconds false
gsettings set io.elementary.desktop.wingpanel.datetime clock-show-weekday false
gsettings set io.elementary.desktop.wingpanel.datetime show-weeks false

gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:"

gsettings set org.gnome.desktop.peripherals.touchpad accel-profile "default"
gsettings set org.gnome.desktop.peripherals.touchpad click-method "fingers"
gsettings set org.gnome.desktop.peripherals.touchpad disable-while-typing true
gsettings set org.gnome.desktop.peripherals.touchpad disable-while-typing-timeout 500
gsettings set org.gnome.desktop.peripherals.touchpad edge-scrolling-enabled false
gsettings set org.gnome.desktop.peripherals.touchpad left-handed "mouse"
gsettings set org.gnome.desktop.peripherals.touchpad middle-click-emulation false
gsettings set org.gnome.desktop.peripherals.touchpad natural-scroll true
gsettings set org.gnome.desktop.peripherals.touchpad scroll-speed 1.0
gsettings set org.gnome.desktop.peripherals.touchpad send-events "enabled"
gsettings set org.gnome.desktop.peripherals.touchpad speed 0.0
gsettings set org.gnome.desktop.peripherals.touchpad tap-and-drag true
gsettings set org.gnome.desktop.peripherals.touchpad tap-and-drag-lock false
gsettings set org.gnome.desktop.peripherals.touchpad tap-button-map "default"
gsettings set org.gnome.desktop.peripherals.touchpad tap-to-click false
gsettings set org.gnome.desktop.peripherals.touchpad two-finger-scrolling-enabled true
gsettings set io.elementary.dock autohide-mode "never"
gsettings set io.elementary.dock icon-size 64
gsettings set io.elementary.dock launchers "['io.elementary.files.desktop', 'dev.podium.Podium.desktop', 'chromium.desktop', 'io.elementary.mail.desktop', 'io.elementary.tasks.desktop', 'io.elementary.calendar.desktop', 'io.elementary.music.desktop', 'io.elementary.videos.desktop', 'io.elementary.photos.desktop']"
gsettings set io.elementary.files.preferences singleclick-select true
if command -v chromium >/dev/null 2>&1; then
  if command -v xdg-settings >/dev/null 2>&1; then
    xdg-settings set default-web-browser chromium.desktop || true
  fi
  if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default chromium.desktop x-scheme-handler/http x-scheme-handler/https text/html application/xhtml+xml || true
  fi
fi

EOS
    ok "用户级设置已写入"
    if pgrep -u "$TARGET_USER" -f '^io.elementary.dock' >/dev/null 2>&1; then
      warn "Pantheon Dock 正在运行：launchers 只在 dock 启动时读取，若顺序未更新需重启 dock/注销重登"
    fi
  fi
fi

log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  python3 -m json.tool /etc/firefox/policies/policies.json >/dev/null
  python3 -m json.tool /etc/chromium/policies/managed/00-homepage.json >/dev/null
  python3 -m json.tool /etc/opt/chrome/policies/managed/00-homepage.json >/dev/null
  ok "浏览器策略 JSON 有效"
  if [ -n "${HOME_DIR:-}" ]; then
    runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" dbus-run-session -- bash -c '
      printf "  clock: %s\n" "$(gsettings get io.elementary.desktop.wingpanel.datetime clock-format)"
      printf "  buttons: %s\n" "$(gsettings get org.gnome.desktop.wm.preferences button-layout)"
      printf "  touchpad natural-scroll: %s\n" "$(gsettings get org.gnome.desktop.peripherals.touchpad natural-scroll)"
      printf "  dock autohide-mode: %s\n" "$(gsettings get io.elementary.dock autohide-mode)"
      printf "  files singleclick-select: %s\n" "$(gsettings get io.elementary.files.preferences singleclick-select)"
      printf "  dock launchers: %s\n" "$(gsettings get io.elementary.dock launchers)"
      printf "  default browser: %s\n" "$(xdg-settings get default-web-browser 2>/dev/null || true)"
    ' 2>/dev/null || true
  fi
else
  ok "dry-run 结束，未改动系统"
fi
