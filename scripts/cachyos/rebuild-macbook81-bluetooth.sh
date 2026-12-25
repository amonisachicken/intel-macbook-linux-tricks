#!/usr/bin/env bash
# rebuild-macbook81-bluetooth.sh — MacBook8,1 蓝牙 DKMS 模块重建器。
#
# 由 install-macbook81-bluetooth.sh 安装到 /usr/local/bin/macbook81-bluetooth-rebuild，
# 并由 pacman hook（内核/headers/dkms 升级后）调用。做法：
#   1. 用最新安装的内核版本重新生成 DKMS 源码树（/usr/src/macbook81-bt-1.0）：
#      从内核源码缓存（或 USTC 镜像）取 drivers/bluetooth 与 drivers/tty/serial，
#      叠加 /opt/macbook-revived/macbook8-1/bluetooth/patches/ 下的补丁；
#   2. 对每个带 headers 且尚无模块的内核执行 dkms build/install；
#   3. 日志写到 /var/log/macbook81-bluetooth-rebuild.log。
#
# 用法：sudo /usr/local/bin/macbook81-bluetooth-rebuild [pacman-hook]

set -u
PKG=macbook81-bt
VER=1.0
SRC=/usr/src/$PKG-$VER
PATCHES=/opt/macbook-revived/macbook8-1/bluetooth/patches
CACHE=/var/cache/macbook12-audio-driver
MIRROR="${MACBOOK81_BT_KERNEL_MIRROR:-https://mirrors.ustc.edu.cn/kernel.org}"
LOG=/var/log/macbook81-bluetooth-rebuild.log

log() { echo "$(date '+%F %T') $*" | tee -a "$LOG"; }
[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$PATCHES/hci_bcm.patch" ] || { log "缺少补丁目录 $PATCHES，跳过"; exit 0; }

log "=== rebuild 开始（触发者：${1:-manual}）"
kernels=""
for kdir in /lib/modules/*/build; do
  [ -e "$kdir" ] || continue
  kernels="$kernels ${kdir%/build}"
done
[ -n "$kernels" ] || { log "没有带 headers 的内核"; exit 0; }

newest="$(echo $kernels | tr ' ' '\n' | sort -V | tail -1)"
ver="${newest%%-*}"
mkdir -p "$CACHE"
tarball="$CACHE/linux-$ver.tar.xz"
if [ ! -f "$tarball" ]; then
  log "下载内核源码 linux-$ver"
  curl -L --fail --retry 5 -C - -o "$tarball" "$MIRROR/linux/kernel/v${ver%%.*}.x/linux-$ver.tar.xz" \
    || { log "下载失败，保留现有模块"; exit 0; }
fi

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
tar -xJf "$tarball" -C "$tmp" --strip-components=1 "linux-$ver/drivers/bluetooth" "linux-$ver/drivers/tty/serial" \
  || { log "解包失败"; exit 0; }
if ! ( cd "$tmp" && patch -p1 --fuzz=3 < "$PATCHES/hci_bcm.patch" && patch -p1 --fuzz=3 < "$PATCHES/8250_lpss.patch" ) >>"$LOG" 2>&1; then
  log "补丁无法应用到 linux-$ver；内核源码有变化，需要更新 patches/。保留现有模块。"
  exit 0
fi
cp "$SRC/Makefile" "$SRC/dkms.conf" "$tmp/" 2>/dev/null || true
rm -rf "$SRC"; mv "$tmp" "$SRC"

dkms remove -m $PKG -v $VER --all >/dev/null 2>&1 || true
dkms add -m $PKG -v $VER >>"$LOG" 2>&1 || { log "dkms add 失败"; exit 0; }
for k in $kernels; do
  if dkms build -m $PKG -v $VER -k "$k" >>"$LOG" 2>&1 && dkms install -m $PKG -v $VER -k "$k" --force >>"$LOG" 2>&1; then
    log "OK $k"
  else
    log "构建失败 $k（见 $LOG）"
  fi
done
log "=== rebuild 结束"
