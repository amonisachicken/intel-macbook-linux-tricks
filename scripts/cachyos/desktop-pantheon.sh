#!/usr/bin/env bash
# desktop-pantheon.sh — 在 CachyOS 上安装 Pantheon 桌面与本地缓存的外观组件。
#
# 安装内容（全部来自本地 cache/，可离线）：
#   * pantheon 包组 + LightDM + Pantheon greeter
#   * pantheon-tweaks 2.6.0（本地编译的 .pkg.tar.zst）
#   * WhiteSur 图标主题（默认启用 WhiteSur-light）
#   * EasySur GTK 主题（默认启用 EasySur-Light）
#   * Podium 启动台（预编译二进制，系统级安装 + 登录自启）
#   * blueman-applet + nm-applet 托盘入口（默认替代 wingpanel 网络/蓝牙插件）
#
# 用法：
#   sudo ./desktop-pantheon.sh                  # 安装并设为默认
#   sudo ./desktop-pantheon.sh --dry-run
#   sudo ./desktop-pantheon.sh --user amon      # 指定要写默认值的用户
#   sudo ./desktop-pantheon.sh --no-dm          # 不切换/启用 LightDM
#   sudo ./desktop-pantheon.sh --no-podium
#   sudo ./desktop-pantheon.sh --no-salayatana
#   sudo ./desktop-pantheon.sh --no-fcitx
#   sudo ./desktop-pantheon.sh --no-tweaks
#   sudo ./desktop-pantheon.sh --with-pantheon-indicators  # 保留 Pantheon 自带网络/蓝牙指示器（默认隐藏，只留 blueman/nm-applet）

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE="$REPO_DIR/cache"
CONF="$REPO_DIR/configs/pantheon"

DRY_RUN=0
WITH_DM=1
WITH_PODIUM=1
WITH_SALAYATANA=1
WITH_TWEAKS=1
WITH_FCITX=1
WITH_PANTHEON_INDICATORS=0
TARGET_USER="${SUDO_USER:-}"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)   DRY_RUN=1 ;;
    --no-dm)     WITH_DM=0 ;;
    --no-podium) WITH_PODIUM=0 ;;
    --no-salayatana) WITH_SALAYATANA=0 ;;
    --no-tweaks) WITH_TWEAKS=0 ;;
    --no-fcitx)  WITH_FCITX=0 ;;
    --with-pantheon-indicators) WITH_PANTHEON_INDICATORS=1 ;;
    --user)      TARGET_USER="${2:-}"; shift ;;
    -h|--help)   sed -n '2,22p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
. /etc/os-release
case "${ID:-}${ID_LIKE:-}" in *arch*|*cachyos*) : ;; *) echo "仅支持 CachyOS/Arch" >&2; exit 1 ;; esac
if [ -n "$TARGET_USER" ] && ! id "$TARGET_USER" >/dev/null 2>&1; then
  warn "未识别用户 $TARGET_USER，桌面默认值只写入系统级 dconf"
  TARGET_USER=""
fi

need() { [ -f "$1" ] || { echo "缺少缓存文件: $1" >&2; echo "见 cache/README.md" >&2; exit 1; }; }
need "$CACHE/pantheon-tweaks/pantheon-tweaks-2.6.0-1-x86_64.pkg.tar.zst"
need "$CACHE/whitesur-icon-theme/WhiteSur-icon-theme-2026-09-10.tar.gz"
need "$CACHE/easysur-gtk-theme/EasySur-v1.1.0-themes.tar.xz"
need "$CACHE/podium/podium-launcher-x86_64-linux.tar.gz"
if [ "$WITH_SALAYATANA" -eq 1 ]; then
  need "$CACHE/salayatana-indicator/wingpanel-indicator-salayatana-v0.2.0.tar.gz"
fi

# ---------------------------------------------------------------- 包
log "安装 Pantheon 包组与 LightDM"
# pantheon-camera-v4l2 与包组里的 pantheon-camera 冲突。
# 摄像头步骤在桌面之后运行，会重新装回 v4l2 版本。
if pacman -Q pantheon-camera-v4l2 >/dev/null 2>&1; then
  warn "暂时移除 pantheon-camera-v4l2（与 pantheon 包组的 pantheon-camera 冲突）"
  run pacman -Rdd --noconfirm pantheon-camera-v4l2
fi
# CachyOS 安装器/chwd 在 AMD 独显机器（如 MacBookPro11,5）上会装 xf86-video-amdgpu。
# 该 Xorg DDX 当前版本与 Pantheon 依赖的 cachyos-extra-v3 xorg-server 21.1.26
# （X-ABI-VIDEODRV_VERSION=25.2）冲突，pacman 会报 unresolvable package conflicts。
# Xorg 已有内核 amdgpu + modesetting 可用，因此仅在没有 xorg-server 的机器上移除这个可选 DDX。
if pacman -Q xf86-video-amdgpu >/dev/null 2>&1 && ! pacman -Q xorg-server >/dev/null 2>&1; then
  warn "暂时移除 xf86-video-amdgpu（与 Pantheon 依赖的 xorg-server ABI 冲突，改用 modesetting）"
  run pacman -R --noconfirm xf86-video-amdgpu
fi
run pacman -S --needed --noconfirm pantheon lightdm lightdm-pantheon-greeter network-manager-applet blueman

# ---------------------------------------------------------------- 主题
log "安装 WhiteSur 图标主题 -> /usr/share/icons"
if [ "$DRY_RUN" -eq 0 ]; then
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  tar xzf "$CACHE/whitesur-icon-theme/WhiteSur-icon-theme-2026-09-10.tar.gz" -C "$tmp"
  ( cd "$tmp"/WhiteSur-icon-theme-* && ./install.sh -d /usr/share/icons ) >/dev/null
  rm -rf "$tmp"; trap - EXIT
  ok "WhiteSur / WhiteSur-light / WhiteSur-dark 已安装"
else
  echo "    [dry-run] ./install.sh -d /usr/share/icons"
fi

log "安装 EasySur GTK 主题 -> /usr/share/themes"
run tar -xJf "$CACHE/easysur-gtk-theme/EasySur-v1.1.0-themes.tar.xz" -C /usr/share/themes
[ "$DRY_RUN" -eq 0 ] && ok "EasySur-Light / EasySur-Dark 已安装"

# ---------------------------------------------------------------- pantheon-tweaks
if [ "$WITH_TWEAKS" -eq 1 ]; then
  log "安装 pantheon-tweaks 2.6.0（本地二进制包）"
  run pacman -U --noconfirm "$CACHE/pantheon-tweaks/pantheon-tweaks-2.6.0-1-x86_64.pkg.tar.zst"
fi

# ---------------------------------------------------------------- Podium
if [ "$WITH_PODIUM" -eq 1 ]; then
  log "安装 Podium（系统级）"
  if [ "$DRY_RUN" -eq 0 ]; then
    tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
    tar xzf "$CACHE/podium/podium-launcher-x86_64-linux.tar.gz" -C "$tmp"
    install -Dm755 "$tmp/podium-launcher" /usr/bin/podium-launcher
    if [ -d "$tmp/hicolor" ]; then cp -R "$tmp/hicolor/." /usr/share/icons/hicolor/; fi
    install -Dm644 "$tmp/dev.podium.Podium.metainfo.xml" /usr/share/metainfo/dev.podium.Podium.metainfo.xml
    install -Dm644 "$CONF/applications/dev.podium.Podium.desktop" /usr/share/applications/dev.podium.Podium.desktop
    install -Dm644 "$CONF/autostart/dev.podium.Podium.desktop" /etc/xdg/autostart/dev.podium.Podium.desktop
    gtk4-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
    update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
    rm -rf "$tmp"; trap - EXIT
    ok "podium-launcher -> /usr/bin，已加入应用菜单与登录自启"
  else
    echo "    [dry-run] 安装 podium-launcher / 桌面项 / autostart"
  fi
fi

# ---------------------------------------------------------------- Salayatana
if [ "$WITH_SALAYATANA" -eq 1 ]; then
  log "安装 Salayatana SNI 托盘指示器（wingpanel-9）"
  sal_args=()
  [ "$DRY_RUN" -eq 1 ] && sal_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-salayatana-indicator.sh" "${sal_args[@]}"
fi

# ---------------------------------------------------------------- 托盘入口
# 顶部 panel 默认不显示 Pantheon 的网络/蓝牙插件；这两个 applet 是设置入口。
log "配置 blueman-applet / nm-applet 托盘入口"
run install -Dm644 "$CONF/autostart/nm-applet.desktop" /etc/xdg/autostart/nm-applet.desktop
if [ -n "$TARGET_USER" ] && id "$TARGET_USER" >/dev/null 2>&1; then
  UHOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
  UGROUP="$(id -gn "$TARGET_USER")"
  run install -d -m755 -o "$TARGET_USER" -g "$UGROUP" "$UHOME/.config/autostart"
  run install -m644 -o "$TARGET_USER" -g "$UGROUP" "$CONF/autostart/blueman.desktop" \
    "$UHOME/.config/autostart/blueman.desktop"
  ok "blueman-applet 自启：$UHOME/.config/autostart/blueman.desktop"
elif [ "$DRY_RUN" -eq 0 ]; then
  warn "未识别用户，跳过 blueman 自启覆盖；可稍后放到 ~/.config/autostart/"
fi

# ---------------------------------------------------------------- LightDM
if [ "$WITH_DM" -eq 1 ]; then
  log "配置 LightDM 为默认显示管理器"
  run install -Dm644 "$CONF/lightdm/50-pantheon.conf" /etc/lightdm/lightdm.conf.d/50-pantheon.conf
  for dm in gdm sddm ly greetd; do
    if systemctl is-enabled --quiet "$dm" 2>/dev/null; then
      warn "停用旧的显示管理器: $dm"
      run systemctl disable "$dm" || true
    fi
  done
  run systemctl enable lightdm.service
  warn "显示管理器切换在下次重启后生效（当前会话不会被中断）"
  [ "$DRY_RUN" -eq 0 ] && ok "LightDM + io.elementary.greeter"
fi

# ---------------------------------------------------------------- 默认外观
log "写入 dconf 系统默认值（GTK=EasySur-Light，图标=WhiteSur-light）"
run install -Dm644 "$CONF/dconf/profile/user" /etc/dconf/profile/user
run install -Dm644 "$CONF/dconf/local.d/00-pantheon-defaults" /etc/dconf/db/local.d/00-pantheon-defaults
run dconf update

if [ -n "$TARGET_USER" ] && [ "$DRY_RUN" -eq 0 ]; then
  uid="$(id -u "$TARGET_USER")"
  bus="/run/user/$uid/bus"
  if [ -S "$bus" ]; then
    log "同步到当前会话用户 $TARGET_USER"
    runuser -u "$TARGET_USER" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
      gsettings set org.gnome.desktop.interface gtk-theme 'EasySur-Light' || warn "gsettings 写入失败"
    runuser -u "$TARGET_USER" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
      gsettings set org.gnome.desktop.interface icon-theme 'WhiteSur-light' || warn "gsettings 写入失败"
  else
    warn "用户 $TARGET_USER 当前没有图形会话，默认值将在下次登录生效"
  fi
fi

# ---------------------------------------------------------------- 输入法
if [ "$WITH_FCITX" -eq 1 ]; then
  if [ -n "$TARGET_USER" ]; then
    log "安装 fcitx5 中文输入法"
    fcitx_args=(--user "$TARGET_USER")
    [ "$DRY_RUN" -eq 1 ] && fcitx_args+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/desktop-fcitx5.sh" "${fcitx_args[@]}"
  else
    warn "未指定用户，跳过 fcitx5；可稍后 sudo ./scripts/cachyos/desktop-fcitx5.sh --user <name>"
  fi
fi

# ---------------------------------------------------------------- 桌面/浏览器偏好
log "应用桌面与浏览器偏好（时钟/按钮/触摸板/Dock/主页）"
pref_args=()
[ -n "$TARGET_USER" ] && pref_args+=(--user "$TARGET_USER")
[ "$DRY_RUN" -eq 1 ] && pref_args+=(--dry-run)
[ "$WITH_PANTHEON_INDICATORS" -eq 1 ] && pref_args+=(--with-pantheon-indicators)
"$REPO_DIR/scripts/cachyos/apply-desktop-prefs.sh" "${pref_args[@]}" || warn "桌面偏好应用失败"

# ---------------------------------------------------------------- 验收
log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  for c in pantheon-tweaks podium-launcher; do
    command -v "$c" >/dev/null 2>&1 && ok "$c 可用" || warn "$c 不在 PATH"
  done
  if [ "$WITH_SALAYATANA" -eq 1 ]; then
    [ -f /usr/lib/wingpanel-9/libsalayatana.so ] && ok "Salayatana 已安装" || warn "缺少 libsalayatana.so"
  fi
  for d in /usr/share/themes/EasySur-Light /usr/share/icons/WhiteSur-light; do
    [ -e "$d" ] && ok "存在 $d" || warn "缺少 $d"
  done
  systemctl is-enabled --quiet lightdm && ok "lightdm 已启用" || warn "lightdm 未启用"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  ok "完成。重启后进入 Pantheon；应用菜单里可找到 Tweaks 与 Podium。"
else
  ok "dry-run 结束，未改动系统"
fi
