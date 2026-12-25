#!/usr/bin/env bash
# rebuild-macbook12-bluetooth.sh — MacBook12 hci_uart 蓝牙驱动重建器。
#
# 由 install-macbook12-bluetooth.sh 安装到
#   /opt/macbook-revived/<slug>/bluetooth/rebuild-macbook12-bluetooth.sh
# 并 symlink 成 /usr/local/bin/macbook12-bluetooth-rebuild；
# pacman hook 在内核/头文件/dkms 升级后调用它。
#
# 做三件事：
#   1. 把留存的驱动源码（含 USTC 内核源码 prepare 脚本）同步回
#      /usr/src/macbook12-bluetooth-0.1
#   2. 对每个已安装且带 headers 的内核执行 dkms install --force -k <krel>
#   3. 日志写到 /var/log/macbook12-bluetooth-rebuild.log
#
# 用法：
#   sudo /usr/local/bin/macbook12-bluetooth-rebuild
#   # 或直接跑 /opt/macbook-revived/<slug>/bluetooth/rebuild-macbook12-bluetooth.sh

set -u

SELF="$(readlink -f "$0" 2>/dev/null || printf '%s' "$0")"
BASE="$(cd "$(dirname "$SELF")" && pwd)"
SRC="$BASE/macbook12-bluetooth-driver"
DKMS_SRC="/usr/src/macbook12-bluetooth-0.1"
MODULE="macbook12-bluetooth"
VERSION="0.1"
LOG="/var/log/macbook12-bluetooth-rebuild.log"

if [ "$(id -u)" -ne 0 ]; then
  echo "请用 sudo 运行" >&2
  exit 1
fi

mkdir -p "$(dirname "$LOG")" 2>/dev/null || true
exec >>"$LOG" 2>&1
echo "=== $(date '+%F %T') 蓝牙重建开始（触发者：${1:-manual}）"

if [ ! -f "$SRC/dkms.conf" ] || [ ! -f "$SRC/prepare-kernel.sh" ] \
   || [ ! -f "$SRC/patch_bluetooth/Makefile" ]; then
  echo "缺少留存驱动源码：$SRC" >&2
  echo "=== $(date '+%F %T') 失败：源码缺失"
  exit 1
fi

# 把留存副本同步到 DKMS 默认的源码位置。
rm -rf "$DKMS_SRC"
mkdir -p "$DKMS_SRC"
if command -v rsync >/dev/null 2>&1; then
  rsync -a --exclude='.git/' --exclude='build/' "$SRC"/ "$DKMS_SRC"/
else
  ( cd "$SRC" && tar --exclude=.git --exclude=build -cf - . ) | ( cd "$DKMS_SRC" && tar -xf - )
fi
chmod +x "$DKMS_SRC/prepare-kernel.sh"

# 如果还没有注册到 DKMS，先 add；已注册则保持。
if ! dkms status -m "$MODULE" -v "$VERSION" 2>/dev/null | grep -q .; then
  dkms add -m "$MODULE" -v "$VERSION" || true
fi

rc=0
found=0
for kdir in /usr/lib/modules/*; do
  [ -d "$kdir" ] || continue
  [ -e "$kdir/build" ] || { echo "跳过 ${kdir##*/}：没有 headers/build"; continue; }
  krel="${kdir##*/}"
  found=1
  echo "--- 构建 $krel"
  if dkms build -m "$MODULE" -v "$VERSION" -k "$krel" --force \
     && dkms install -m "$MODULE" -v "$VERSION" -k "$krel" --force; then
    echo "OK $krel"
  else
    echo "FAILED $krel"
    rc=1
  fi
done

if [ "$found" -eq 0 ]; then
  echo "没有找到带 headers 的内核（是否装了 linux-cachyos-headers？）"
  rc=1
fi

echo "=== $(date '+%F %T') 蓝牙重建结束 rc=$rc"
exit "$rc"
