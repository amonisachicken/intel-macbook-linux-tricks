#!/usr/bin/env bash
# install-camera-app.sh — 给非 facetimehd（UVC / iBridge）机型安装
# 已打 v4l2src 补丁的 Pantheon Camera，并写入 CAMERA_DEVICE/CAMERA_IO_MODE。
#
# 适用：MacBookPro13,2/13,3/14,2/14,3（Touch Bar，iBridge UVC 05ac:8600）。
# 普通 pantheon-camera 9.0.0 走 PipeWire/GStreamer 设备源，在这些机器上会黑屏/卡死；
# 本脚本安装缓存里的 pantheon-camera-v4l2 包，预览固定走 v4l2src。
#
# 用法：
#   sudo ./install-camera-app.sh --user apple
#   sudo ./install-camera-app.sh --dry-run
#
# 依赖 model.conf：
#   CAMERA_APP / CAMERA_APP_PKG / CAMERA_APP_SHA256
#   CAMERA_DEVICE / CAMERA_IO_MODE

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
KEEP_FIXES=1
while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --no-keep) KEEP_FIXES=0 ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
resolve() { case "$1" in /*) printf '%s\n' "$1" ;; *) printf '%s/%s\n' "$REPO_DIR" "$1" ;; esac; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
MODEL_ID="$(model_id_from_dmi)"
MODEL_SLUG="$(model_slug "$MODEL_ID")"
MODEL_DIR="$REPO_DIR/models/$MODEL_SLUG"
[ -f "$MODEL_DIR/model.conf" ] || die "未登记机型：$MODEL_ID"
. "$MODEL_DIR/model.conf"

APP_PKG="$(resolve "${CAMERA_APP_PKG:?model.conf 缺少 CAMERA_APP_PKG}")"
[ -f "$APP_PKG" ] || die "缺少 Camera 包 $APP_PKG"
[ "$(sha256sum "$APP_PKG" | awk '{print $1}')" = "${CAMERA_APP_SHA256:?model.conf 缺少 CAMERA_APP_SHA256}" ] \
  || die "Camera 包 SHA256 不匹配"
DEVICE="${CAMERA_DEVICE:-/dev/video0}"
IO_MODE="${CAMERA_IO_MODE:-mmap}"
[ -e "$DEVICE" ] || die "摄像头设备不存在：$DEVICE（先确认 uvcvideo / iBridge）"
[ -n "$TARGET_USER" ] && id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

log "机型：$MODEL_ID；Camera：${CAMERA_APP:-$APP_PKG}（$DEVICE, io-mode=$IO_MODE）"
run pacman -S --needed --noconfirm gst-plugin-gtk4 v4l-utils

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 如存在 pantheon-camera 则 pacman -Rdd，再 pacman -U $APP_PKG"
  echo "    [dry-run] 写 $HOME_DIR/.config/environment.d/90-facetimehd-camera.conf"
  echo "    [dry-run] 写 $HOME_DIR/.local/share/applications/io.elementary.camera.desktop（Exec 带 env）"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

if pacman -Qq 2>/dev/null | grep -qx 'pantheon-camera'; then
  pacman -Rdd --noconfirm pantheon-camera
fi
pacman -U --noconfirm "$APP_PKG"

install -d -m755 -o "$TARGET_USER" -g "$(id -gn "$TARGET_USER")" "$HOME_DIR/.config/environment.d"
cat > "$HOME_DIR/.config/environment.d/90-facetimehd-camera.conf" <<CONF
CAMERA_DEVICE=$DEVICE
CAMERA_IO_MODE=$IO_MODE
CONF
chown "$TARGET_USER:$(id -gn "$TARGET_USER")" "$HOME_DIR/.config/environment.d/90-facetimehd-camera.conf"

# environment.d 只在重新登录后生效；当前会话从应用菜单启动时不会带变量。
# 用户级 desktop 覆盖把 env 写进 Exec，保证“现在点菜单”也走 mmap。
DESKTOP_SRC=/usr/share/applications/io.elementary.camera.desktop
DESKTOP_DIR="$HOME_DIR/.local/share/applications"
DESKTOP_DEST="$DESKTOP_DIR/io.elementary.camera.desktop"
if [ -f "$DESKTOP_SRC" ]; then
  # 父目录若被 root 创建，后续桌面应用写数据会 EACCES。
  install -d -m755 -o "$TARGET_USER" -g "$(id -gn "$TARGET_USER")" "$HOME_DIR/.local" "$HOME_DIR/.local/share"
  chown "$TARGET_USER:$(id -gn "$TARGET_USER")" "$HOME_DIR/.local" "$HOME_DIR/.local/share"
  install -d -m755 -o "$TARGET_USER" -g "$(id -gn "$TARGET_USER")" "$DESKTOP_DIR"
  sed -e "s|^Exec=.*|Exec=env CAMERA_DEVICE=$DEVICE CAMERA_IO_MODE=$IO_MODE io.elementary.camera %U|" \
      "$DESKTOP_SRC" > "$DESKTOP_DEST"
  chown "$TARGET_USER:$(id -gn "$TARGET_USER")" "$DESKTOP_DEST"
  chmod 644 "$DESKTOP_DEST"
  update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true
fi

# 系统级 env：从菜单/ dock / 终端启动都能拿到（用户级 environment.d 只在重新登录后生效，
# 且 .desktop Exec 覆盖只对菜单项有效）
install -d -m755 /etc/environment.d
cat > /etc/environment.d/90-macbook-camera.conf <<CONF
CAMERA_DEVICE=$DEVICE
CAMERA_IO_MODE=$IO_MODE
CONF

update-desktop-database /usr/share/applications 2>/dev/null || true

if [ "$KEEP_FIXES" -eq 1 ] && [ -x "$REPO_DIR/scripts/cachyos/keep-local-fixes.sh" ]; then
  "$REPO_DIR/scripts/cachyos/keep-local-fixes.sh" --model "$MODEL_SLUG" --quiet || true
fi
ok "已安装 ${CAMERA_APP:-pantheon-camera-v4l2}；当前会话可直接启动，重新登录后环境变量生效"
echo "  启动: io.elementary.camera"
echo "  设备: $DEVICE"
