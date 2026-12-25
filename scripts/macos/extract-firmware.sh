#!/bin/bash
# extract-firmware.sh — 在 macOS 上排查/提取 CachyOS 可能需要的固件。
#
# 用法（在 Mac 上）：
#   bash extract-firmware.sh [输出目录]
# 用法（从 Linux 经由 ssh）：
#   ssh apple@MacBook-Pro.local "bash -s -- /tmp/mac-fw" < scripts/macos/extract-firmware.sh
#   scp -r apple@MacBook-Pro.local:/tmp/mac-fw.tar.gz firmware/
#
# 输出：
#   <目录>/bt-hex/           蓝牙 .hex（参考，通常不需要）
#   <目录>/facetimehd/       摄像头 firmware.bin（仅老系统有）
#   <目录>/manifest.tsv      每个组件的结论：需要/不需要/不可得
#   <目录>/README.md         人读说明
#
# 重要：不是所有固件都应该从 macOS 抄。BCM4350C0 蓝牙用芯片内置 ROM，
# 抄 C5 的 .hcd 反而会让蓝牙变砖；Wi-Fi 由 linux-firmware 提供。
# 本脚本的职责是"给出证据"，而不是"能抄就抄"。

set -u

OUT="${1:-$HOME/macbook-firmware-$(date +%Y%m%d-%H%M%S)}"
BT_DIR="$OUT/bt-hex"
CAM_DIR="$OUT/facetimehd"
WIFI_DIR="$OUT/wifi-ref"
mkdir -p "$BT_DIR" || exit 1

MODEL="$(sysctl -n hw.model 2>/dev/null)"
MAN="$OUT/manifest.tsv"
printf 'component\tstatus\tfile\tlinux_target\tsource\tsha256\tnote\n' >"$MAN"

record() { # component status file linuxtarget source note
  local comp="$1" st="$2" f="$3" tgt="$4" src="$5" note="$6" sum="-"
  [ -n "$f" ] && [ -f "$f" ] && sum="$(shasum -a 256 "$f" | awk '{print $1}')"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$comp" "$st" "${f##*/}" "$tgt" "$src" "$sum" "$note" >>"$MAN"
}

say() { printf '%s\n' "$*"; }
plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null; }

# 从 AppleCameraInterface 的 Mach-O 里解出 __DATA,ISP_FIRMWARE 段。
# 该段是 gzip 压缩的 BCM1570 固件（Mojave 10.14.6 实测为 5.60.0，
# 解压后 1,417,220 字节）。macOS 11+ 的 kext 已没有这个段。
extract_isp_firmware() { # <kext 二进制> <输出文件>
  local bin="$1" out="$2" py=""
  # macOS 自带 /usr/bin/python3 是 shim；未装 Command Line Tools 时一执行就弹
  # "安装命令行工具"的 GUI 对话框，而且必然失败。用 xcode-select -p 先判断。
  if command -v python3 >/dev/null 2>&1 && \
     { ! command -v xcode-select >/dev/null 2>&1 || xcode-select -p >/dev/null 2>&1; }; then
    py=python3
  elif command -v python >/dev/null 2>&1; then py=python
  else return 1; fi
  "$py" - "$bin" "$out" <<'PY'
import struct, sys, zlib, os
path, out = sys.argv[1], sys.argv[2]
data = open(path, 'rb').read()
if len(data) < 32 or struct.unpack_from('<I', data, 0)[0] != 0xfeedfacf:
    sys.exit(2)
ncmds = struct.unpack_from('<I', data, 16)[0]
off = 32
found = None
for _ in range(ncmds):
    if off + 72 > len(data):
        break
    cmd, cmdsize = struct.unpack_from('<II', data, off)
    if cmdsize < 8:
        break
    if cmd == 0x19:  # LC_SEGMENT_64
        nsects = struct.unpack_from('<I', data, off + 64)[0]
        so = off + 72
        for _ in range(nsects):
            if so + 80 > len(data):
                break
            sect = data[so:so + 16].split(b'\0')[0]
            size = struct.unpack_from('<Q', data, so + 40)[0]
            foff = struct.unpack_from('<I', data, so + 48)[0]
            if sect == b'ISP_FIRMWARE':
                found = (foff, size)
            so += 80
    off += cmdsize
if not found:
    sys.exit(3)
foff, size = found
d = zlib.decompressobj(16 + zlib.MAX_WBITS)
blob = d.decompress(data[foff:foff + size]) + d.flush()
if len(blob) < 1024:
    sys.exit(4)
f = open(out, 'wb')
f.write(blob)
f.close()
PY
}

say "==> 机型 $MODEL，固件排查输出 -> $OUT"

# ---------------------------------------------------------------- 设备识别
IOREG_PCI="$(ioreg -r -c IOPCIDevice -l -w0 2>/dev/null)"
# 注意：不能只 grep "pci14e4,43a3"——AirPort 驱动的 IONameMatch 列表里
# 同时列了 43ba/43a3/43a0，会把 BCM43602 误判成 BCM4350。这里只认设备自己的 IOName。
has_pci() { printf '%s' "$IOREG_PCI" | grep -q "\"IOName\" = \"pci14e4,$1\""; }
pci_name() { printf '%s' "$IOREG_PCI" | grep -o "\"IOName\" = \"pci14e4,$1\"" | head -1; }

BT_CHIP="$(system_profiler SPBluetoothDataType 2>/dev/null | awk -F': ' '/Chipset:/ {print $2; exit}' | tr -d ' ')"
BT_CHIP="${BT_CHIP#BCM_}"   # BCM_4350 -> 4350

# T2 / T1 判断（T2 走 t2linux/CachyOS 的 T2 路径，见 docs/17-t2.md）
# 注意：macOS 12+ 的 `ioreg -l` 里已经搜不到 "AppleT2"，要用 SPiBridgeDataType
# 或 T2 在 PCI 上的桥（106b:1801/1802/1803）。本项目在 Air8,2(macOS 14.8.8) 上踩过这个坑。
T2="no"
if system_profiler SPiBridgeDataType 2>/dev/null | grep -qi "Apple T2"; then T2="yes"; fi
if ioreg -r -c IOPCIDevice -l -w0 2>/dev/null | grep -q "pci106b,180[123]"; then T2="yes"; fi
T1="no"
if system_profiler SPiBridgeDataType 2>/dev/null | grep -qi "Apple T1"; then T1="yes"; fi
IBRIDGE="no"
if ioreg -l 2>/dev/null | grep -q 'iBridge'; then IBRIDGE="yes"; fi  # 不要 -i：会误匹配 PCIBridge

# ---------------------------------------------------------------- Wi-Fi
# macOS 的 Wi-Fi 固件按 芯片+板型 存在 /usr/share/firmware/wifi/C-<chip>__s-<step>/
# 但 linux-firmware 里的 brcmfmac 固件与之同名同源，绝大多数机型无需搬运。
WIFI_FW=""
WIFI_NOTE=""
WIFI_SRC="linux-firmware"
if [ "$T2" = "yes" ]; then
  # T2 机型的 Broadcom 芯片按板级 OTP 请求带 apple 前缀的固件名，
  # linux-firmware 里的同名文件（如 brcmfmac4355c1-pcie.bin）加载不了。
  WIFI_FW="brcm/brcmfmac<chip><rev>-pcie.apple,<platform>-<OTP>.<bin|clm_blob|txcap_blob|txt>"
  WIFI_SRC="macOS /usr/share/firmware/wifi"
  WIFI_NOTE="T2：必须用 macOS /usr/share/firmware/wifi/ 的 apple 变体；名字按 ioreg RequestedFiles 展开（本仓库 models/macbookair8-2/firmware/wifi-map.tsv 已验证）；全量提取用 dump-all-firmware.sh"
  RF="$(ioreg -l -w0 2>/dev/null | grep -i RequestedFiles | head -1)"
  record wifi-requested info "" "brcm/brcmfmac*-pcie.apple,*" "ioreg RequestedFiles" "${RF:-未取到 RequestedFiles}"
elif has_pci 43a3; then
  WIFI_FW="brcm/brcmfmac4350c2-pcie.bin";  WIFI_NOTE="BCM4350C2（2016 非 Touch Bar、2017 13\"/15\"）；linux-firmware 已含"
elif has_pci 43ba; then
  WIFI_FW="brcm/brcmfmac43602-pcie.bin";  WIFI_NOTE="BCM43602（2016 Touch Bar 13\"/15\"）；Linux 能加载，但国家码检测缺陷导致通常只能看到 2.4G、连接不稳（kernel bug 193121）"
elif has_pci 43b1; then
  WIFI_FW="brcm/brcmfmac4355c1-pcie.bin"; WIFI_NOTE="BCM4355；linux-firmware 已含"
elif has_pci 43a0; then
  WIFI_FW="none";   WIFI_NOTE="BCM4360（含 MacBookAir7,x / MacBookPro11,x）；linux-firmware 无 4360 固件，brcmfmac 不支持，需 broadcom-wl-dkms；勿从 macOS 抄固件"
elif has_pci 4331; then
  WIFI_FW="brcm/brcmfmac4360-pcie.bin";   WIFI_NOTE="BCM4360 变体；brcmfmac 支持有限"
elif has_pci 4353; then
  WIFI_FW="brcm/bcm43xx-0.fw"; WIFI_NOTE="BCM43224（14e4:4353）：bcma+brcmsmac（softmac），需 brcm/bcm43xx-0.fw + brcm/bcm43xx_hdr-0.fw（linux-firmware 已含）；不要用 brcmfmac/broadcom-wl"
else
  WIFI_NOTE="未识别的 Broadcom PCI ID，可能无需专有固件或需 broadcom-wl"
fi
record wifi yes "" "${WIFI_FW:-unknown}" "$WIFI_SRC" "$WIFI_NOTE"

# 若 macOS 本地恰好有同名 trx/clmb（新芯片 4377/4378/4387 等），仅作版本比对参考
for d in /usr/share/firmware/wifi/C-*; do
  [ -d "$d" ] || continue
  chip="$(basename "$d" | sed -e 's/^C-//' -e 's/__s-.*//')"
  case "$WIFI_FW" in
    *"${chip}"*) mkdir -p "$WIFI_DIR" && cp -R "$d" "$WIFI_DIR/" 2>/dev/null && \
      record wifi-ref local "$WIFI_DIR/$(basename "$d")" "" "macOS /usr/share/firmware/wifi" "仅作版本比对，勿直接替换 linux-firmware" ;;
  esac
done

# ---------------------------------------------------------------- 蓝牙
if [ "$T2" = "yes" ]; then
  record bluetooth no "" "" "/usr/share/firmware/bluetooth" \
    "T2 机型：BCM${BT_CHIP:-?} 是 UART 老芯片，走芯片内置 ROM；t2linux 的 firmware.sh 明确跳过，不需要 .hcd"
elif [ -n "$BT_CHIP" ]; then
  found=0
  for f in /usr/share/firmware/bluetooth/BCM"$BT_CHIP"-*; do
    [ -f "$f" ] || continue
    cp "$f" "$BT_DIR/" 2>/dev/null && found=1
    record bluetooth ref "$BT_DIR/$(basename "$f")" "brcm/BCM-0a5c-XXXX.hcd" "macOS /usr/share/firmware/bluetooth" \
      "参考用；Apple BCM${BT_CHIP} 走内置 ROM，通常不需要 .hcd"
  done
  if [ "$found" -eq 0 ]; then
    case "$BT_CHIP" in
      4350|20703A2|20703) record bluetooth ok "" "" "" "BCM${BT_CHIP} 走芯片内置 ROM，无需 .hcd" ;;
      20702A1|20702B0) record bluetooth info "" "btusb" "USB" "BCM${BT_CHIP} 是 USB 蓝牙：btusb；macOS 的 .dfu 不是 .hcd；若 dmesg 请求 .hcd 再补 broadcom-bt-firmware" ;;
      *) record bluetooth none "" "" "" "macOS 未提供 BCM${BT_CHIP} 固件；该芯片用内置 ROM 即可" ;;
    esac
  fi
  case "$BT_CHIP" in
    4350) record bluetooth-advice info "" "" "" "BCM4350C0：内核 8250_dw + hci_uart 即可，切勿安装 bcm4350-firmware 的 C5 hcd" ;;
    20703A2|20703) record bluetooth-advice info "" "" "" "BCM20703A2：UART + 芯片内置 ROM；Touch Bar 机型开箱可用，不需要 .hcd" ;;
  esac
else
  record bluetooth none "" "" "" "未检测到 UART 蓝牙（可能为 USB 蓝牙或已关闭）"
fi

# ---------------------------------------------------------------- 摄像头
# FaceTime HD = Broadcom BCM1570 (14e4:1570)。
# * 老系统（≤10.14）把固件以 gzip 内嵌在 AppleCameraInterface 的
#   __DATA,ISP_FIRMWARE 段里，可从 kext 直接解出；
# * macOS 11+ 的 kext 只剩壳，固件不在本地磁盘，需要 AUR facetimehd-firmware
#   从 10.11.5 安装镜像按偏移提取。
if has_pci 1570; then
  CAM_HIT=""
  for cand in \
    /System/Library/Extensions/AppleCameraInterface.kext/Contents/Resources/firmware.bin \
    /System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/firmware.bin
  do
    [ -f "$cand" ] && CAM_HIT="$cand" && break
  done
  KEXT_BIN="/System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface"
  if [ -n "$CAM_HIT" ]; then
    mkdir -p "$CAM_DIR" && cp "$CAM_HIT" "$CAM_DIR/" 2>/dev/null
    record camera yes "$CAM_DIR/firmware.bin" "facetimehd/firmware.bin" "$CAM_HIT" "可直接供 facetimehd-dkms 使用"
  elif [ -f "$KEXT_BIN" ] && mkdir -p "$CAM_DIR" && extract_isp_firmware "$KEXT_BIN" "$CAM_DIR/firmware.bin"; then
    record camera yes "$CAM_DIR/firmware.bin" "facetimehd/firmware.bin" "$KEXT_BIN (ISP_FIRMWARE 段，gzip)" \
      "从 kext 内嵌段解出；版本/大小以解压结果为准（12\" 为 5.60.0 / 1,417,220 字节）"
  else
    record camera none "" "facetimehd/firmware.bin" "" \
      "本机 macOS 已把驱动收进 KernelCollections，固件不在磁盘；需用 AUR facetimehd-firmware（从 10.11.5 安装镜像按偏移提取）"
  fi
  record camera-driver info "" "" "" "CachyOS 内核默认未启用 facetimehd；需 DKMS，成功率视内核版本而定"
elif [ "$T2" = "yes" ]; then
  record camera info "" "uvcvideo" "T2 虚拟总线（05ac:8514）" \
    "T2 机型：FaceTime HD 由 T2 以 UVC 暴露，uvcvideo 开箱；没有 t2bce 时设备不出现；不要装 facetimehd"
elif [ "$IBRIDGE" = "yes" ]; then
  record camera info "" "uvcvideo" "iBridge (05ac:8600)" \
    "Touch Bar 机型：FaceTime HD 走 iBridge UVC，uvcvideo 开箱可用，无需 facetimehd 固件"
else
  if system_profiler SPCameraDataType 2>/dev/null | grep -qi 'UVC Camera'; then
    record camera info "" "uvcvideo" "USB UVC" "本机不是 14e4:1570；摄像头是 USB UVC，uvcvideo 开箱，无需 facetimehd/固件"
  else
    record camera none "" "" "" "未检测到 14e4:1570 摄像头"
  fi
fi

# ---------------------------------------------------------------- T2 / T1
if [ "$T2" = "yes" ]; then
  record t2 warn "" "" "" "检测到 T2：内核/引导走 t2linux 或 CachyOS 的 T2 路径；本项目只提供通用层与机型档案（docs/17-t2.md）"
else
  record t2 ok "" "" "" "无 T2，标准 Linux 驱动栈可用"
fi
if [ "$T1" = "yes" ]; then
  record t1 info "" "" "" "Apple T1 (iBridge)：Touch Bar/摄像头/ALS 挂在 T1 上；Linux 摄像头走 uvcvideo，Touch Bar 需 apple-ib-tb；不要抹掉 Apple ESP 上的 iBridge 固件"
fi

# ---------------------------------------------------------------- 说明文件
{
  echo "# 固件排查结果 — ${MODEL}"
  echo
  echo "生成时间：$(date '+%Y-%m-%d %H:%M')"
  echo
  echo "## 结论"
  echo
  awk -F'\t' 'NR>1 {printf "- **%s** [%s] %s：%s\n", $1, $2, ($4==""?"—":$4), $7}' "$MAN"
  echo
  echo "## 关键提醒"
  echo
  echo "1. Wi-Fi 由 \`linux-firmware\` 提供，**不要**用 macOS 的 blob 覆盖。"
  echo "2. BCM4350C0 蓝牙用芯片内置 ROM，**不要**安装 C5 修订的 \`.hcd\`（会把蓝牙搞挂）。"
  echo "3. 摄像头固件：Mojave 及更老的 kext 里可解出（ISP_FIRMWARE 段）；macOS 11+ 已不在磁盘上，需要 AUR \`facetimehd-firmware\`。"
  echo "4. Touch Bar 机型（MacBookPro13,2/13,3/14,2/14,3）的摄像头走 iBridge UVC，uvcvideo 开箱可用；**不要**抹掉 Apple ESP 上的 \`EFI/APPLE\`（iBridge 固件依赖它）。"
  echo "5. \`bt-hex/\` 与 \`facetimehd/\` 仅作参考/备份，属 Apple 版权固件，请勿再分发。"
} >"$OUT/README.md"

TARBALL="$OUT.tar.gz"
( cd "$(dirname "$OUT")" && tar -czf "$TARBALL" "$(basename "$OUT")" ) 2>/dev/null || true

say "==> manifest: $MAN"
say "==> 打包: $TARBALL"
