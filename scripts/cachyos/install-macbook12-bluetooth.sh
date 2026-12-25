#!/usr/bin/env bash
# install-macbook12-bluetooth.sh — 安装 MacBook12 的 hci_bcm/hci_uart 修正驱动。
#
# 背景：MacBook 8,1/9,1/10,1/Pro 13,1/14,1 的 BCM4350C0 走 UART 内部 ROM。主线
# hci_bcm 在部分内核上会在 baudrate/reset 初始化时超时，表现为 Bluetooth 控制器
# 随机消失；leifliddy/macbook12-bluetooth-driver 的 hci_bcm.c 补丁可修复。
#
# 本脚本：
#   1. 克隆/复制驱动源码，叠加 USTC 内核源码 prepare 脚本与本仓库的 dkms.conf
#   2. 安装 DKMS 模块 macbook12-bluetooth/0.1（覆盖主线 hci_uart）
#   3. 留存源码到 /opt/macbook-revived/<slug>/bluetooth/
#   4. 安装内核/headers/dkms 更新后自动重建的 pacman hook
#   5. 立即为所有已安装且带 headers 的内核构建模块
#
# 用法：
#   sudo ./install-macbook12-bluetooth.sh [--model SLUG] [--driver-dir DIR] [--dry-run]
# 执行后重启，才会加载 out-of-tree hci_uart。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

SLUG=""
DRIVER_DIR="${MACBOOK12_BLUETOOTH_DRIVER_DIR:-/tmp/macbook12-bluetooth-driver}"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --model) SLUG="${2:?}"; shift ;;
    --driver-dir) DRIVER_DIR="${2:?}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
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

SLUG="${SLUG:-$(model_slug "$(model_id_from_dmi)")}"
MODEL_DIR="$REPO_DIR/models/$SLUG"
CONF="$MODEL_DIR/model.conf"
[ -f "$CONF" ] || die "没有机型配置：$CONF"
# shellcheck disable=SC1090
. "$CONF"

[ "${BT_DRIVER:-}" = "macbook12-bluetooth-driver" ] || die "$SLUG 的 BT_DRIVER 不是 macbook12-bluetooth-driver"
if [ "$DRY_RUN" -eq 0 ]; then
  for cmd in dkms make gcc wget tar; do
    command -v "$cmd" >/dev/null || die "缺少 $cmd；先装：sudo pacman -S --needed dkms base-devel wget"
  done
  [ -d "/lib/modules/$(uname -r)/build" ] || die "缺少当前内核 headers：/lib/modules/$(uname -r)/build"
fi

if [ ! -f "$DRIVER_DIR/Makefile" ] || [ ! -f "$DRIVER_DIR/patch_bluetooth/Makefile" ]; then
  log "克隆 macbook12-bluetooth-driver 到 $DRIVER_DIR"
  run git clone --depth 1 https://github.com/leifliddy/macbook12-bluetooth-driver.git "$DRIVER_DIR"
fi
if [ "$DRY_RUN" -eq 0 ]; then
  [ -f "$DRIVER_DIR/Makefile" ] && [ -f "$DRIVER_DIR/patch_bluetooth/hci_bcm.kernel_5.0_5.1.c" ] \
    || die "驱动目录不完整：$DRIVER_DIR"
fi

BASE="/opt/macbook-revived/$SLUG/bluetooth"
DST="$BASE/macbook12-bluetooth-driver"
REBUILD="/usr/local/bin/macbook12-bluetooth-rebuild"
HOOK_SRC="$REPO_DIR/configs/pacman/hooks/76-macbook12-bluetooth-rebuild.hook"
HOOK_DST="/etc/pacman.d/hooks/76-macbook12-bluetooth-rebuild.hook"
DKMS_CONF="$REPO_DIR/configs/bluetooth/macbook12-bluetooth/dkms.conf"
PREPARE_SRC="$REPO_DIR/configs/bluetooth/macbook12-bluetooth/prepare-kernel.sh"
REBUILD_SRC="$REPO_DIR/scripts/cachyos/rebuild-macbook12-bluetooth.sh"

[ -f "$HOOK_SRC" ] || die "缺少 hook 文件：$HOOK_SRC"
[ -f "$DKMS_CONF" ] || die "缺少 dkms.conf：$DKMS_CONF"
[ -f "$PREPARE_SRC" ] || die "缺少 prepare 脚本：$PREPARE_SRC"
[ -f "$REBUILD_SRC" ] || die "缺少重建脚本：$REBUILD_SRC"

log "机型：$SLUG"
log "驱动源码：$DRIVER_DIR"
log "留存目录：$BASE"

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 复制驱动源码到 $DST（排除 .git/build）"
  echo "    [dry-run] 叠加 dkms.conf 与 prepare-kernel.sh"
  echo "    [dry-run] 留存/安装重建脚本 $BASE/rebuild-macbook12-bluetooth.sh"
  echo "    [dry-run] install $HOOK_SRC $HOOK_DST（除非 BT_REBUILD_HOOK=no）"
  echo "    [dry-run] 为所有带 headers 的内核执行 dkms install --force"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

run mkdir -p "$BASE"
run rm -rf "$DST"
run mkdir -p "$DST"
( cd "$DRIVER_DIR" && tar --exclude=.git --exclude=build -cf - . ) | ( cd "$DST" && tar -xf - )
run install -m644 "$DKMS_CONF" "$DST/dkms.conf"
run install -m755 "$PREPARE_SRC" "$DST/prepare-kernel.sh"
# 上游安装脚本不参与本仓库的 DKMS 流程；顺手把 URL 换成 USTC，避免误用时走慢源。
if [ -f "$DST/install.bluetooth.sh" ]; then
  sed -i 's|https://cdn.kernel.org/pub/linux/kernel|https://mirrors.ustc.edu.cn/kernel.org/linux/kernel|g' \
    "$DST/install.bluetooth.sh" || true
fi
run chmod -R u+rwX,go+rX "$DST"
run chown -R root:root "$DST"

run install -Dm755 "$REBUILD_SRC" "$BASE/rebuild-macbook12-bluetooth.sh"
run install -d -m755 /usr/local/bin
run ln -sfn "$BASE/rebuild-macbook12-bluetooth.sh" "$REBUILD"
if [ "${BT_REBUILD_HOOK:-yes}" != "no" ]; then
  run install -Dm644 "$HOOK_SRC" "$HOOK_DST"
fi
run install -m644 "$CONF" "$BASE/model.conf"

cat >"$BASE/README.md" <<EOF
# MacBook12 蓝牙 hci_bcm 修复留存

- 机型：$SLUG
- 驱动源码：\`$DST\`
- 手动重建：\`sudo /usr/local/bin/macbook12-bluetooth-rebuild\`
- 触发：pacman hook \`$HOOK_DST\`（内核 linux-cachyos / lts / headers / dkms 升级后自动重建）
- 日志：\`/var/log/macbook12-bluetooth-rebuild.log\`
- 内核源码镜像：USTC；源码 tarball 缓存 \`/var/cache/macbook12-bluetooth/\`，会复用 \`/var/cache/macbook12-audio-driver/\` 已有的同名源码。

系统升级后如果蓝牙再次消失，先看上面的日志，再手动跑一次重建命令。
注意：BCM4350C0 使用内部 ROM，不要安装 macOS 的 \`BCM.hcd\`。
EOF

log "为已安装内核构建蓝牙模块（可能需要几分钟）"
"$BASE/rebuild-macbook12-bluetooth.sh" bluetooth-install || {
  warn "蓝牙模块构建失败；查看 /var/log/macbook12-bluetooth-rebuild.log"
  exit 1
}

ok "已安装 DKMS 模块 macbook12-bluetooth/0.1，并留存驱动源码"
ok "已安装重建入口：$REBUILD"
[ "${BT_REBUILD_HOOK:-yes}" != "no" ] && ok "已安装 hook：$HOOK_DST"
echo "需要重启才会加载 out-of-tree hci_uart：sudo reboot"
