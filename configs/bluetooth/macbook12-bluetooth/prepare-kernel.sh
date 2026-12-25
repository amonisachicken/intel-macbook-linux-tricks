#!/usr/bin/env bash
# prepare-kernel.sh — 为 MacBook12 的 hci_uart 准备指定内核的 drivers/bluetooth。
#
# 由 DKMS PRE_BUILD 调用：prepare-kernel.sh <kernel-release>
# 驱动本体来自 https://github.com/leifliddy/macbook12-bluetooth-driver，
# 补丁逻辑与其 install.bluetooth.sh 相同（去掉 hci_bcm.c 的 Apple wakeup 调用），
# 但改为从 USTC 镜像取内核源码，并复用 /var/cache/macbook12-bluetooth。
#
# 不直接 make：DKMS 随后用内核的 LLVM/编译器配置构建。

set -euo pipefail

KERNEL_RELEASE="${1:?需要内核版本，例如 7.3.8-1-cachyos}"
KERNEL_VERSION="${KERNEL_RELEASE%%-*}"
MAJOR_VERSION="${KERNEL_VERSION%%.*}"
REST="${KERNEL_VERSION#*.}"
MINOR_VERSION="${REST%%.*}"
KERNEL_SHORT="${MAJOR_VERSION}.${MINOR_VERSION}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
BT_DIR="$BUILD_DIR/bluetooth"
PATCH_DIR="$SCRIPT_DIR/patch_bluetooth"
CACHE="${MACBOOK12_BLUETOOTH_KERNEL_CACHE:-/var/cache/macbook12-bluetooth}"
MIRROR="${MACBOOK12_BLUETOOTH_KERNEL_MIRROR:-https://mirrors.ustc.edu.cn/kernel.org}"
AUDIO_CACHE="/var/cache/macbook12-audio-driver"

mkdir -p "$CACHE"
TARBALL=""

try_fetch() {
  local ver="$1"
  local name="linux-${ver}.tar.xz"
  local cache_file="$CACHE/$name"

  if [ -f "$cache_file" ]; then
    TARBALL="$cache_file"
    return 0
  fi
  # 音频修复已经下载过同一内核源码时直接复用，避免重复 150 MB。
  if [ -f "$AUDIO_CACHE/$name" ]; then
    TARBALL="$AUDIO_CACHE/$name"
    return 0
  fi
  echo "下载内核源码：$MIRROR/linux/kernel/v${MAJOR_VERSION}.x/$name"
  if wget -c "$MIRROR/linux/kernel/v${MAJOR_VERSION}.x/$name" -P "$CACHE"; then
    [ -f "$cache_file" ] || { echo "下载后没有找到 $cache_file" >&2; return 1; }
    TARBALL="$cache_file"
    return 0
  fi
  return 1
}

# 优先完整版本；某些老内核只有 major.minor 的源码包。
if ! try_fetch "$KERNEL_VERSION"; then
  try_fetch "$KERNEL_SHORT" || { echo "无法取得 $KERNEL_VERSION 的内核源码" >&2; exit 1; }
fi

TARBALL_BASE="$(basename "$TARBALL" .tar.xz)"
USED_VERSION="${TARBALL_BASE#linux-}"

rm -rf "$BT_DIR"
mkdir -p "$BUILD_DIR"
tar -xJf "$TARBALL" --strip-components=2 -C "$BUILD_DIR" \
  "linux-${USED_VERSION}/drivers/bluetooth"

[ -f "$BT_DIR/hci_bcm.c" ] || { echo "内核源码包里没有 drivers/bluetooth/hci_bcm.c" >&2; exit 1; }

# 内核里的 drivers/bluetooth/Makefile 会列出 hci_nokia 等额外模块；用驱动的
# 精简 Makefile 只构建 hci_uart 及其依赖对象。
mv "$BT_DIR/Makefile" "$BT_DIR/Makefile.orig"
cp -p "$BT_DIR/hci_bcm.c" "$BT_DIR/hci_bcm.c.orig"
cp "$PATCH_DIR/Makefile" "$BT_DIR/Makefile"

if [ "$KERNEL_SHORT" = "5.0" ] || [ "$KERNEL_SHORT" = "5.1" ]; then
  cp "$PATCH_DIR/hci_bcm.kernel_5.0_5.1.c" "$BT_DIR/hci_bcm.c"
else
  # 与上游 install.bluetooth.sh 完全相同的补丁。
  sed -i '/err = dev->set_device_wakeup(dev, powered);/,+3 d' "$BT_DIR/hci_bcm.c"
  sed -i '/^err_revert_shutdown:$/,+1 d' "$BT_DIR/hci_bcm.c"

  # 没有 ACPI reset GPIO 时，内核会把 oper_speed 设为 init_speed，导致 bcm_setup
  # 仍向固定 115200 的 BCM4350C0 内部 ROM 发送 0xfc18 设置波特率；该芯片不支持
  # 此命令，偶发超时后控制器就会消失。Broadcom UART 在 Intel Mac 上速度固定，
  # 只保留 init_speed，oper_speed 必须为 0。
  sed -i 's/bcmdev->oper_speed = bcmdev->init_speed;/bcmdev->oper_speed = 0;/' \
    "$BT_DIR/hci_bcm.c"
fi

# 确认补丁确实生效；如果内核改了代码导致匹配失败，宁可失败也不构建未修补的模块。
if [ "$KERNEL_SHORT" != "5.0" ] && [ "$KERNEL_SHORT" != "5.1" ]; then
  if grep -q 'err = dev->set_device_wakeup(dev, powered);' "$BT_DIR/hci_bcm.c" \
     || grep -q '^err_revert_shutdown:$' "$BT_DIR/hci_bcm.c" \
     || grep -q 'bcmdev->oper_speed = bcmdev->init_speed;' "$BT_DIR/hci_bcm.c"; then
    echo "hci_bcm.c 的 Apple wakeup/oper_speed 补丁没有完全应用" >&2
    exit 1
  fi
fi

echo "已准备 ${KERNEL_RELEASE} 的 drivers/bluetooth（源码：$TARBALL_BASE）"
