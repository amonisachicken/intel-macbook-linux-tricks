#!/usr/bin/env bash
# install-facetimehd.sh — 按机型安装 FaceTime HD 摄像头。
#
# 所有机型参数来自 models/<slug>/model.conf：
#   CAMERA_DRIVER / CAMERA_DRIVER_PKG / CAMERA_DRIVER_SHA256
#   CAMERA_DATA_PKG / CAMERA_DATA_SHA256
#   CAMERA_FIRMWARE / CAMERA_FIRMWARE_CACHE / CAMERA_FIRMWARE_SHA256
#   CAMERA_APP / CAMERA_APP_PKG / CAMERA_APP_SHA256
#   CAMERA_DEVICE / CAMERA_IO_MODE / CAMERA_UDEV_NAME / CAMERA_CTRLS
#
# 用法：
#   sudo ./install-facetimehd.sh --model macbookpro14-1 --user apple
#   sudo ./install-facetimehd.sh --dry-run
#   sudo ./install-facetimehd.sh --firmware /path/to/firmware.bin

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

TARGET_USER="${SUDO_USER:-}"
MODEL_OVERRIDE=""
FW_OVERRIDE=""
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --model)    MODEL_OVERRIDE="${2:-}"; shift ;;
    --user)     TARGET_USER="${2:-}"; shift ;;
    --firmware) FW_OVERRIDE="${2:-}"; shift ;;
    --dry-run)  DRY_RUN=1 ;;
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
resolve() { case "$1" in /*) printf '%s\n' "$1" ;; *) printf '%s/%s\n' "$REPO_DIR" "$1" ;; esac; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"

MODEL_ID="${MODEL_OVERRIDE:-$(model_id_from_dmi)}"
MODEL_SLUG="$(model_slug "$MODEL_ID")"
MODEL_DIR="$REPO_DIR/models/$MODEL_SLUG"
[ -f "$MODEL_DIR/model.conf" ] || die "未登记机型：$MODEL_ID（$MODEL_DIR/model.conf 不存在）"
. "$MODEL_DIR/model.conf"

[ -n "${CAMERA_DRIVER:-}" ] || die "机型 $MODEL_SLUG 没有 CAMERA_DRIVER，跳过摄像头"
[ -n "${CAMERA_FIRMWARE:-}" ] || die "机型 $MODEL_SLUG 没有 CAMERA_FIRMWARE"
[ -n "${CAMERA_FIRMWARE_SHA256:-}" ] || die "机型 $MODEL_SLUG 没有 CAMERA_FIRMWARE_SHA256"

CAM_DEVICE="${CAMERA_DEVICE:?model.conf 缺少 CAMERA_DEVICE}"
CAM_IO_MODE="${CAMERA_IO_MODE:?model.conf 缺少 CAMERA_IO_MODE}"
CAM_UDEV_NAME="${CAMERA_UDEV_NAME:?model.conf 缺少 CAMERA_UDEV_NAME}"
CAM_CTRLS="${CAMERA_CTRLS:?model.conf 缺少 CAMERA_CTRLS}"
CAM_MODULE="${CAMERA_MODULE:-facetimehd}"
KERNEL_HEADERS="${CAMERA_KERNEL_HEADERS:-linux-cachyos-headers}"

DRIVER_PKG="$(resolve "${CAMERA_DRIVER_PKG:?model.conf 缺少 CAMERA_DRIVER_PKG}")"
[ -f "$DRIVER_PKG" ] || die "缺少驱动包 $DRIVER_PKG"
[ "$(sha256sum "$DRIVER_PKG" | awk '{print $1}')" = "${CAMERA_DRIVER_SHA256:?model.conf 缺少 CAMERA_DRIVER_SHA256}" ] \
  || die "驱动包 SHA256 不匹配"

DATA_PKG=""
if [ -n "${CAMERA_DATA_PKG:-}" ]; then
  DATA_PKG="$(resolve "$CAMERA_DATA_PKG")"
  [ -f "$DATA_PKG" ] || die "缺少校准包 $DATA_PKG"
  [ "$(sha256sum "$DATA_PKG" | awk '{print $1}')" = "${CAMERA_DATA_SHA256:?model.conf 缺少 CAMERA_DATA_SHA256}" ] \
    || die "校准包 SHA256 不匹配"
fi

if [ -n "$FW_OVERRIDE" ]; then
  FW="$FW_OVERRIDE"
elif [ -n "${CAMERA_FIRMWARE_CACHE:-}" ] && [ -f "$(resolve "$CAMERA_FIRMWARE_CACHE")" ]; then
  FW="$(resolve "$CAMERA_FIRMWARE_CACHE")"
else
  FW="$MODEL_DIR/$CAMERA_FIRMWARE"
fi
[ -f "$FW" ] || die "缺少固件 $FW"
[ "$(sha256sum "$FW" | awk '{print $1}')" = "$CAMERA_FIRMWARE_SHA256" ] || die "固件 SHA256 不匹配：$FW"

APP_PKG=""
if [ -n "${CAMERA_APP_PKG:-}" ]; then
  APP_PKG="$(resolve "$CAMERA_APP_PKG")"
  [ -f "$APP_PKG" ] || die "缺少 Camera 包 $APP_PKG"
  [ "$(sha256sum "$APP_PKG" | awk '{print $1}')" = "${CAMERA_APP_SHA256:?model.conf 缺少 CAMERA_APP_SHA256}" ] \
    || die "Camera 包 SHA256 不匹配"
fi

HOME_DIR=""
if [ -n "$TARGET_USER" ]; then
  id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
  HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
fi

log "机型：${MODEL_NAME:-$MODEL_ID}（$MODEL_SLUG）"
log "摄像头：$CAMERA_DRIVER / $CAM_MODULE / $CAM_DEVICE（io-mode=$CAM_IO_MODE）"
log "固件：$FW"

log "安装 DKMS / 内核头文件 / GStreamer GTK4 sink"
run pacman -S --needed --noconfirm dkms "$KERNEL_HEADERS" gst-plugin-gtk4 v4l-utils

log "安装固件与传感器校准数据"
run install -Dm644 "$FW" /usr/lib/firmware/facetimehd/firmware.bin
[ -n "$DATA_PKG" ] && run pacman -U --noconfirm "$DATA_PKG"

log "安装 $CAMERA_DRIVER"
run pacman -U --noconfirm --assume-installed facetimehd-firmware "$DRIVER_PKG"

if [ -n "$APP_PKG" ]; then
  log "安装 Camera 包：${CAMERA_APP:-$APP_PKG}"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] 如存在 pantheon-camera 则先 pacman -Rdd，再 pacman -U $APP_PKG"
  else
    if pacman -Qq 2>/dev/null | grep -qx 'pantheon-camera'; then
      pacman -Rdd --noconfirm pantheon-camera
    fi
    pacman -U --noconfirm "$APP_PKG"
  fi
fi

log "配置开机加载"
if [ "${CAMERA_AUTOLOAD:-yes}" = "yes" ]; then
  run install -Dm644 "$REPO_DIR/configs/modules-load/facetimehd.conf" /etc/modules-load.d/facetimehd.conf
fi

log "渲染机型 udev 规则与 Camera 环境"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] udev: name=$CAM_UDEV_NAME ctrls=$CAM_CTRLS"
  [ -n "$HOME_DIR" ] && echo "    [dry-run] camera env: $HOME_DIR/.config/environment.d/90-facetimehd-camera.conf（$CAM_DEVICE, $CAM_IO_MODE）"
else
  udev_tmp="$(mktemp)"
  sed -e "s|@CAMERA_UDEV_NAME@|$CAM_UDEV_NAME|g" \
      -e "s|@CAMERA_CTRLS@|$CAM_CTRLS|g" \
      "$REPO_DIR/configs/udev/99-facetimehd-brightness.rules.in" > "$udev_tmp"
  install -Dm644 "$udev_tmp" /etc/udev/rules.d/99-facetimehd-brightness.rules
  rm -f "$udev_tmp"

  if [ -n "$HOME_DIR" ]; then
    env_tmp="$(mktemp)"
    sed -e "s|@CAMERA_DEVICE@|$CAM_DEVICE|g" \
        -e "s|@CAMERA_IO_MODE@|$CAM_IO_MODE|g" \
        "$REPO_DIR/configs/environment.d/90-facetimehd-camera.conf.in" > "$env_tmp"
    install -d -m755 -o "$TARGET_USER" -g "$(id -gn "$TARGET_USER")" "$HOME_DIR/.config/environment.d"
    install -m644 -o "$TARGET_USER" -g "$(id -gn "$TARGET_USER")" "$env_tmp" "$HOME_DIR/.config/environment.d/90-facetimehd-camera.conf"
    rm -f "$env_tmp"
  fi
fi

run udevadm control --reload-rules
run udevadm trigger --subsystem-match=video4linux
run modprobe "$CAM_MODULE" 2>/dev/null || true

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
  exit 0
fi

sleep 1
if [ -e "$CAM_DEVICE" ]; then
  ok "摄像头就绪：$CAM_DEVICE"
  v4l2-ctl -d "$CAM_DEVICE" --set-ctrl="$CAM_CTRLS" 2>/dev/null || true
  v4l2-ctl -d "$CAM_DEVICE" --list-formats-ext 2>/dev/null | head -6 || true
  [ -n "$HOME_DIR" ] && ok "Camera 环境文件已写入；重新登录后从应用菜单启动"
else
  warn "模块已安装但 $CAM_DEVICE 未出现；检查 dmesg | grep -i facetime"
fi
