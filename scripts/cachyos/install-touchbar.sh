#!/usr/bin/env bash
# install-touchbar.sh — 为 2016/2017 Touch Bar MacBook Pro 安装 T1/iBridge
# Touch Bar / ALS 驱动（out-of-tree DKMS）。
#
# 适用：MacBookPro13,2 / 13,3 / 14,2 / 14,3（05ac:8600 iBridge）。
# 驱动：bgausden/mbp-t1-touchbar-driver（pinned a43c79f；含 Linux 7.3 的
#       platform_driver 移植与 s2idle resume 修复）。
#
# 用法：
#   sudo ./install-touchbar.sh
#   sudo ./install-touchbar.sh --dry-run
#
# 注意：
#   * 安装后必须重启；不要 live-reload apple_ib_tb / apple_ibridge。
#   * 会黑名单 hid_sensor_hub/als/trigger/iio_common，避免它们抢 iBridge 接口。
#   * 会修改 usbmuxd 的 udev 规则，排除 05ac:8600，避免 T1 被设成未配置。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

TB_REPO="https://github.com/bgausden/mbp-t1-touchbar-driver"
TB_COMMIT="a43c79f707aa4c9d97bae56e2ba32245d7cae509"
TB_TAR_URL="https://codeload.github.com/bgausden/mbp-t1-touchbar-driver/tar.gz/$TB_COMMIT"
TB_TAR_SHA256="84042c1118dd0783ca923ce29b58806ad1fbc99e4e01c38bddaf1d72ec36c9f1"
TB_NAME="apple-t1-touchbar"
TB_VERSION="0.1"
TB_SRC="/usr/src/${TB_NAME}-${TB_VERSION}"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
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

MODEL="$(model_id_from_dmi)"
case "$MODEL" in
  MacBookPro13,2|MacBookPro13,3|MacBookPro14,2|MacBookPro14,3) ;;
  *) die "本脚本只适用于 2016/2017 Touch Bar 机型，当前: $MODEL" ;;
esac

KVER="$(uname -r)"
case "$KVER" in
  *-lts) HDR_PKG="linux-cachyos-lts-headers" ;;
  *-cachyos*) HDR_PKG="linux-cachyos-headers" ;;
  *) HDR_PKG="linux-headers" ;;
esac

if ! lsusb 2>/dev/null | grep -q '05ac:8600'; then
  if lsusb 2>/dev/null | grep -q '05ac:1281'; then
    die "T1 处于 Recovery Mode（05ac:1281）；先回 macOS 进桌面正常关机"
  fi
  die "没有找到 iBridge 05ac:8600；确认机型/T1 固件"
fi

log "目标：$MODEL / $KVER；驱动 $TB_COMMIT"
log "安装 dkms / headers / 工具"
run pacman -S --needed --noconfirm dkms "$HDR_PKG" base-devel curl

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] curl $TB_TAR_URL"
  echo "    [dry-run] 安装源码到 $TB_SRC + dkms add/build/install"
  echo "    [dry-run] 写入 blacklist/modules-load/udev/usbmuxd 规则"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
log "下载 pinned 驱动源码"
curl -L --fail --retry 3 --connect-timeout 15 --max-time 120 -o "$WORK/tb.tar.gz" "$TB_TAR_URL"
echo "$TB_TAR_SHA256  $WORK/tb.tar.gz" | sha256sum --check --status || die "驱动 tarball SHA256 不匹配"
tar xzf "$WORK/tb.tar.gz" -C "$WORK" --strip-components=1

log "安装源码到 $TB_SRC"
rm -rf "$TB_SRC"
install -d "$TB_SRC"
tar -C "$WORK" -cf - --exclude=.git . | tar -C "$TB_SRC" -xf -
cat > "$TB_SRC/dkms.conf" <<'DKMS'
PACKAGE_NAME="apple-t1-touchbar"
PACKAGE_VERSION="0.1"
MAKE[0]="make -C /lib/modules/${kernelver}/build M=/var/lib/dkms/apple-t1-touchbar/0.1/build modules"
CLEAN="make -C /lib/modules/${kernelver}/build M=/var/lib/dkms/apple-t1-touchbar/0.1/build clean"
BUILT_MODULE_NAME[0]="apple-ibridge"
BUILT_MODULE_NAME[1]="apple-ib-tb"
BUILT_MODULE_NAME[2]="apple-ib-als"
DEST_MODULE_LOCATION[0]="/kernel/drivers/hid"
DEST_MODULE_LOCATION[1]="/kernel/drivers/hid"
DEST_MODULE_LOCATION[2]="/kernel/drivers/hid"
AUTOINSTALL="yes"
DKMS
cat > "$TB_SRC/.source" <<EOS
upstream=$TB_REPO
commit=$TB_COMMIT
EOS

log "DKMS 构建/安装"
dkms remove "${TB_NAME}/${TB_VERSION}" --all 2>/dev/null || true
dkms add -m "$TB_NAME" -v "$TB_VERSION"
dkms build -m "$TB_NAME" -v "$TB_VERSION" -k "$KVER"
dkms install -m "$TB_NAME" -v "$TB_VERSION" -k "$KVER"

log "写入 iBridge 配置"
install -Dm644 /dev/stdin /etc/modprobe.d/blacklist-hid-sensor-ibridge.conf <<'CONF'
# Apple T1 iBridge：HID sensor hub 会抢 Touch Bar/ALS 接口，交给 apple-ibridge 栈
blacklist hid_sensor_hub
blacklist hid_sensor_als
blacklist hid_sensor_trigger
blacklist hid_sensor_iio_common
CONF
install -Dm644 /dev/stdin /etc/modules-load.d/apple-t1-touchbar.conf <<'CONF'
apple-ibridge
apple-ib-tb
apple-ib-als
CONF
install -Dm644 /dev/stdin /etc/udev/rules.d/99-apple-t1-touchbar.rules <<'RULE'
# iBridge 05ac:8600：让 apple-ibridge 绑定，而不是被 usbhid/hid-generic 抢走
ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="05ac", ATTR{idProduct}=="8600", RUN+="/bin/sh -c 'echo -n %k > /sys/bus/usb/drivers/usb/unbind; echo -n %k > /sys/bus/usb/drivers_probe'"
RULE

USB_RULE=/lib/udev/rules.d/39-usbmuxd.rules
if [ -f "$USB_RULE" ] && grep -q '5ac/8600/\*' "$USB_RULE"; then
  cp -a "$USB_RULE" /etc/udev/rules.d/39-usbmuxd.rules
  sed -i 's#|5ac/8600/\*##g' /etc/udev/rules.d/39-usbmuxd.rules
  ok "usbmuxd 规则已排除 iBridge"
fi

udevadm control --reload-rules || true
depmod -a "$KVER" || true
ok "安装完成；请重启后检查 Touch Bar 亮起与 Esc/F1–F12"
warn "不要 live-reload apple_ib_tb / apple_ibridge；只能重启"
