#!/usr/bin/env bash
# install-macbook81-bluetooth.sh — MacBook8,1 内置蓝牙（BCM4350C0，LPSS UART）修复。
#
# 这台机器的蓝牙要走通，需要下面几件事一起做（详见
# models/macbook8-1/bluetooth/README.md）：
#   1. DSDT 覆盖：把 \_SB.PCI0.URT0.SSDC 的 _STA 置 0，让真正的蓝牙设备 BLTH
#      （BCM2E7C）拿到唯一的 serdev 槽位（否则 hci_uart_bcm 根本绑不到 BLTH）。
#   2. DKMS 模块 macbook81-bt/1.0（补丁在 models/macbook8-1/bluetooth/patches/）：
#      - hci_bcm：serdev 路径开启硬件流控并拉高 RTS；ACPI _DSM 的 3 Mbaud 读不到时
#        以 3 Mbaud 作为初始速率；BCM2E7C 不做 0xfc18 早期波特率切换（这颗 ROM
#        固件会执行它，之后两端速率对不上，HCI 全部丢失）；MacBook8,1 上驱动自身
#        不再做 BTPD/BTPU 电源循环（交给冷启动服务）。
#      - 8250_lpss：强制 PIO（LPSS DMA 控制器在本机的中断送不出来）。
#   3. 冷启动服务 macbook81-bt-poweron.service：等 brcmfmac 初始化完成后用
#      acpi_call 做一次冷启动（BTPD → 0.7 s → BTLP 0 + BTPU），再加载 hci_uart；
#      hci_uart 的 udev 自动加载用 modprobe 黑名单关掉。
#   4. （保险）PCH GPIO36 的 UART mux 选择脚拉低（见 install-macbook81-bt-uart-mux.sh）。
#
# 用法：
#   sudo ./install-macbook81-bluetooth.sh [--dry-run] [--no-dsdt] [--no-mux]
#   MACBOOK81_BT_KERNEL_MIRROR=https://mirrors.ustc.edu.cn/kernel.org 可覆盖内核源码镜像。

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MODEL_DIR="$REPO_DIR/models/macbook8-1"
BT_DIR="$MODEL_DIR/bluetooth"
PATCH_DIR="$BT_DIR/patches"
KERNEL_MIRROR="${MACBOOK81_BT_KERNEL_MIRROR:-https://mirrors.ustc.edu.cn/kernel.org}"
# 与音频驱动共用内核源码缓存，避免重复下载 150 MB。
KERNEL_CACHE="/var/cache/macbook12-audio-driver"
DKMS_NAME="macbook81-bt"
DKMS_VER="1.0"
DKMS_SRC="/usr/src/${DKMS_NAME}-${DKMS_VER}"
OPT_DIR="/opt/macbook-revived/macbook8-1/bluetooth"
DRY_RUN=0
WITH_DSDT=1
WITH_MUX=1

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --no-dsdt) WITH_DSDT=0 ;;
    --no-mux) WITH_MUX=0 ;;
    -h|--help) sed -n '2,30p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$PATCH_DIR/hci_bcm.patch" ] && [ -f "$PATCH_DIR/8250_lpss.patch" ] \
  || die "缺少补丁：$PATCH_DIR/{hci_bcm,8250_lpss}.patch"
[ -x "$BT_DIR/macbook81-bt-poweron" ] || die "缺少 $BT_DIR/macbook81-bt-poweron"

# ---------------------------------------------------------------- 1. 依赖
log "安装依赖（acpi_call-dkms / dkms / base-devel / acpica）"
run pacman -S --needed --noconfirm acpi_call-dkms dkms base-devel acpica

kernels=""
for kdir in /lib/modules/*/build; do
  [ -e "$kdir" ] || continue
  k="$(basename "$(dirname "$kdir")")"
  [ -d "/usr/lib/modules/$k" ] || continue
  kernels="$kernels $k"
done
[ -n "$kernels" ] || die "没有任何已安装内核带 headers"
log "将为其构建的内核:${kernels}"

# ---------------------------------------------------------------- 2. DSDT 覆盖
if [ "$WITH_DSDT" -eq 1 ]; then
  if [ -f /etc/initcpio/acpi_override/DSDT.aml ] && grep -q 'acpi_override' /etc/mkinitcpio.conf; then
    ok "DSDT 覆盖已安装（/etc/initcpio/acpi_override/DSDT.aml）"
  else
    log "生成 DSDT 覆盖：SSDC._STA=0 + OEM revision +1（让 BLTH 独占 serdev 槽位）"
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    run acpidump -b > /dev/null
    if [ "$DRY_RUN" -eq 0 ]; then
      ( cd "$work" && acpidump -b >/dev/null && \
        iasl -e ssdt*.dat -d dsdt.dat >/dev/null 2>&1 || iasl -d dsdt.dat >/dev/null 2>&1 )
      [ -f "$work/dsdt.dsl" ] || die "DSDT 反编译失败"
      python3 - "$work/dsdt.dsl" <<'PY'
import re, sys
p = sys.argv[1]; s = open(p, encoding='utf-8').read()
n = s.count(r'Device (SSDC)')
if n != 1:
    sys.exit('期望恰好一个 Device (SSDC)，实际 %d' % n)
# SSDC._STA: Return (0x0F) -> Return (Zero)，仅改 SSDC 块内的第一个 _STA
m = re.search(r'Device \(SSDC\).*?Method \(_STA, 0, NotSerialized\)[^\n]*\n\s*\{\s*\n\s*Return \((0x0F|Zero)\)', s, re.S)
if not m:
    sys.exit('找不到 SSDC._STA（DSDT 结构与预期不同）')
if m.group(1) == '0x0F':
    s = s[:m.start(1)] + 'Zero' + s[m.end(1):]
    b = re.search(r'(DefinitionBlock \([^)]*,\s*)(0x[0-9A-Fa-f]+)\)', s, re.S)
    if not b:
        sys.exit('找不到 DefinitionBlock OEM revision')
    rev = int(b.group(2), 16) + 1
    s = s[:b.start(2)] + '0x%08X' % rev + s[b.end(2):]
    print('SSDC._STA=0, OEM revision -> 0x%08X' % rev)
else:
    # 本次启动已经在用覆盖后的 DSDT（live 表里 SSDC 已为 Zero），直接沿用。
    print('live DSDT 已经关闭 SSDC，直接沿用（OEM revision 不再递增）')
open(p, 'w', encoding='utf-8').write(s)
PY
      ( cd "$work" && iasl dsdt.dsl >/dev/null 2>&1 ) || die "iasl 编译 DSDT 失败"
      install -Dm644 "$work/dsdt.aml" /etc/initcpio/acpi_override/DSDT.aml
      mkdir -p "$OPT_DIR/acpi"
      cp -a "$work/dsdt.aml" "$OPT_DIR/acpi/DSDT-patched.aml"
      if ! grep -q 'acpi_override' /etc/mkinitcpio.conf; then
        sed -i 's/^HOOKS=(\(.*\))/HOOKS=(\1 acpi_override)/' /etc/mkinitcpio.conf
      fi
      if command -v limine-mkinitcpio >/dev/null; then limine-mkinitcpio; else mkinitcpio -P; fi
      ok "已安装 DSDT 覆盖并重建 initramfs"
    fi
  fi
fi

# ---------------------------------------------------------------- 3. DKMS 源码树
log "准备 DKMS 源码树 $DKMS_SRC"
if [ "$DRY_RUN" -eq 0 ]; then
  mkdir -p "$KERNEL_CACHE"
  cur="$(uname -r)"; ver="${cur%%-*}"
  tarball="$KERNEL_CACHE/linux-$ver.tar.xz"
  if [ ! -f "$tarball" ]; then
    log "下载内核源码 linux-$ver（$KERNEL_MIRROR）"
    curl -L --fail --retry 5 -C - -o "$tarball" \
      "$KERNEL_MIRROR/linux/kernel/v${ver%%.*}.x/linux-$ver.tar.xz"
  fi
  rm -rf "$DKMS_SRC"; mkdir -p "$DKMS_SRC"
  tar -xJf "$tarball" -C "$DKMS_SRC" --strip-components=1 \
    "linux-$ver/drivers/bluetooth" "linux-$ver/drivers/tty/serial"
  ( cd "$DKMS_SRC" && patch -p1 --fuzz=3 < "$PATCH_DIR/hci_bcm.patch" \
    && patch -p1 --fuzz=3 < "$PATCH_DIR/8250_lpss.patch" ) \
    || die "补丁无法应用到 linux-$ver（内核源码有变化，需要更新 patches/）"
  cat > "$DKMS_SRC/Makefile" <<'MK'
KVER ?= $(shell uname -r)
KDIR := /lib/modules/$(KVER)/build
HERE := $(CURDIR)
all:
	$(MAKE) -C $(KDIR) M=$(HERE)/drivers/bluetooth hci_uart.ko
	$(MAKE) -C $(KDIR) M=$(HERE)/drivers/tty/serial/8250 8250_lpss.ko
clean:
	-$(MAKE) -C $(KDIR) M=$(HERE)/drivers/bluetooth clean
	-$(MAKE) -C $(KDIR) M=$(HERE)/drivers/tty/serial/8250 clean
MK
  cat > "$DKMS_SRC/dkms.conf" <<'DK'
PACKAGE_NAME="macbook81-bt"
PACKAGE_VERSION="1.0"
AUTOINSTALL="yes"
MAKE[0]="make KVER=${kernelver}"
CLEAN="make clean KVER=${kernelver}"
BUILT_MODULE_NAME[0]="hci_uart"
BUILT_MODULE_LOCATION[0]="drivers/bluetooth"
DEST_MODULE_LOCATION[0]="/updates"
BUILT_MODULE_NAME[1]="8250_lpss"
BUILT_MODULE_LOCATION[1]="drivers/tty/serial/8250"
DEST_MODULE_LOCATION[1]="/updates"
DK
  dkms remove -m "$DKMS_NAME" -v "$DKMS_VER" --all >/dev/null 2>&1 || true
  dkms add -m "$DKMS_NAME" -v "$DKMS_VER"
  for k in $kernels; do
    if dkms build -m "$DKMS_NAME" -v "$DKMS_VER" -k "$k" && dkms install -m "$DKMS_NAME" -v "$DKMS_VER" -k "$k" --force; then
      ok "已为 $k 构建并安装 $DKMS_NAME"
    else
      warn "$k 构建失败（补丁只针对 7.x 内核；LTS 等旧内核需另行适配）"
    fi
  done
  dkms status | grep "$DKMS_NAME" || true
fi

# ---------------------------------------------------------------- 4. 冷启动服务、黑名单、mux、hook
log "安装冷启动服务与模块黑名单"
run install -Dm755 "$BT_DIR/macbook81-bt-poweron" /usr/local/sbin/macbook81-bt-poweron
run install -Dm644 "$BT_DIR/macbook81-bt-poweron.service" /etc/systemd/system/macbook81-bt-poweron.service
run install -Dm644 "$BT_DIR/macbook81-bt.conf" /etc/modprobe.d/macbook81-bt.conf
run systemctl daemon-reload
run systemctl enable macbook81-bt-poweron.service

if [ "$WITH_MUX" -eq 1 ] && [ -x "$REPO_DIR/scripts/cachyos/install-macbook81-bt-uart-mux.sh" ]; then
  log "安装 UART mux 修复（PCH GPIO36）"
  run "$REPO_DIR/scripts/cachyos/install-macbook81-bt-uart-mux.sh"
fi

log "安装内核更新自动重建 hook 与源码留存"
run install -Dm644 "$BT_DIR/77-macbook81-bluetooth-rebuild.hook" /etc/pacman.d/hooks/77-macbook81-bluetooth-rebuild.hook
run install -Dm755 "$REPO_DIR/scripts/cachyos/rebuild-macbook81-bluetooth.sh" /usr/local/bin/macbook81-bluetooth-rebuild
run install -d -m755 "$OPT_DIR"
run cp -a "$BT_DIR" "$OPT_DIR/package"
run cp -a "$PATCH_DIR" "$OPT_DIR/patches"
run cp -a "$DKMS_SRC" "$OPT_DIR/$DKMS_NAME-$DKMS_VER"

# 内核命令行：禁用 LPSS DMA（PIO 模块也会强制 PIO，这里是双保险）
if [ "$DRY_RUN" -eq 0 ] && [ -f /etc/default/limine ] && ! grep -q 'dw_dmac_pci' /etc/default/limine; then
  log "Limine 命令行追加 module_blacklist=dw_dmac_pci"
  sed -i 's/^KERNEL_CMDLINE\[default\]="\(.*\)"/KERNEL_CMDLINE[default]="\1 module_blacklist=dw_dmac_pci"/' /etc/default/limine
  if command -v limine-mkinitcpio >/dev/null; then limine-mkinitcpio; fi
fi

ok "完成。重启后：bluetoothctl list 应看到 hci0（BCM4350C0），hci_uart 由 macbook81-bt-poweron 在冷启动后加载。"
echo "验证：journalctl -b -u macbook81-bt-poweron；dmesg | grep -iE 'BCM4350|chip id'；bluetoothctl show"
