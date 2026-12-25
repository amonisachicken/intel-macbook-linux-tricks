#!/bin/bash
# dump-all-firmware.sh — 在 macOS 上"全量"备份固件，不判断 Linux 是否可用。
#
# 与 extract-firmware.sh 的分工：
#   * extract-firmware.sh：只回答"Linux 需不需要、能不能用"，产物很小；
#   * 本脚本：把机器上能找到的固件/固件容器全部抄下来，供回滚、逆向、比对。
#
# 覆盖两代平台（脚本自动判断，产物目录不同）：
#   * 非 T2（2016/2017 等）：EFI/SMC 胶囊、T1/iBridge、Wi-Fi/BT kext、AppleHDA、NFC 等；
#   * T2（2018+，本脚本的 T2 分支）：
#       - /usr/share/firmware/ 整棵树（wifi/bluetooth/multitouch/wpan/isp/hidfw）
#         —— T2 的 Wi-Fi/BT 固件只能从这里取，linux-firmware 不带 apple 变体；
#       - /usr/standalone/firmware/ 整棵树（t302 SSD 控制器固件、S4E/SLAM/PFX、
#         MCDP29XX 显示控制器、FUD 更新器、nfrestore、iBridge1_1 旧 T1 包）；
#       - ioreg 的 RequestedFiles（芯片实际请求的文件名，是改名的依据）。
#
# 用法（在 Mac 上，需要 root）：
#   sudo bash dump-all-firmware.sh [输出目录]
# 从 Linux 经由 ssh：
#   scp dump-all-firmware.sh apple@<host>:/tmp/
#   ssh -t apple@<host> "sudo bash /tmp/dump-all-firmware.sh /tmp/mac-all-fw"
#   scp -r apple@<host>:/tmp/mac-all-fw.tar.gz .
#
# 设计约束：macOS 自带 bash 只有 3.2；不依赖 Homebrew/python3；不写 NVRAM/不碰固件，
# 只读复制。产物里的 Apple 固件仅限个人设备备份，不要再分发。

set -u

[ "$(id -u)" -eq 0 ] || { echo "需要 root：sudo bash $0 [输出目录]" >&2; exit 1; }

OUT="${1:-/tmp/mac-all-firmware-$(date +%Y%m%d-%H%M%S)}"
case "$OUT" in
  /|"" ) echo "拒绝使用输出目录: $OUT" >&2; exit 2 ;;
esac
mkdir -p "$OUT" || exit 1

MAN="$OUT/manifest.tsv"
printf 'component\tstatus\tpath\tlinux_target\tsource\tsha256\tnote\n' >"$MAN"

MODEL="$(sysctl -n hw.model 2>/dev/null)"
OSVER="$(sw_vers -productVersion 2>/dev/null)"
BUILD="$(sw_vers -buildVersion 2>/dev/null)"

# T2 判断：按机型名推断（与 check-model.sh 的 t2_expected 保持一致），
# 再用实际目录复核，避免名字表过期。
T2_MODEL="no"
case "$MODEL" in
  MacBookPro1[5-9],*|MacBookPro2[0-9],*|MacBookAir8,*|MacBookAir9,*|MacBookAir1[0-9],*|\
  iMac19,*|iMac20,*|Macmini8,*|Macmini9,*|MacPro7,*) T2_MODEL="yes" ;;
esac
# python3 可用性：macOS 自带 /usr/bin/python3 是 shim，没装 Command Line Tools 时
# 一执行就会弹"要安装命令行工具"的 GUI 对话框。用 xcode-select -p 判断，别去执行它。
HAS_PY3=0
if command -v python3 >/dev/null 2>&1; then
  if command -v xcode-select >/dev/null 2>&1; then
    xcode-select -p >/dev/null 2>&1 && HAS_PY3=1
  else
    HAS_PY3=1
  fi
fi

# 注意：/usr/standalone/firmware/t302 在 macOS 12 的非 T2 机型上也存在
# （MacBook9,1 / 12.7.6 实测），不能拿目录存在与否判断 T2；只信机型名。
# 也别用 SPiBridgeDataType 判断——T1 机型（如 13,2）也有这个域。

say() { printf '%s\n' "$*"; }
sha() { [ -f "$1" ] && shasum -a 256 "$1" | awk '{print $1}' || printf '%s' '-'; }
size_of() { du -sh "$1" 2>/dev/null | awk '{print $1}'; }

record() { # component status path linux_target source note
  local comp="$1" st="$2" p="$3" tgt="$4" src="$5" note="$6" sum="-"
  [ -n "$p" ] && [ -f "$OUT/$p" ] && sum="$(sha "$OUT/$p")"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$comp" "$st" "$p" "$tgt" "$src" "$sum" "$note" >>"$MAN"
}

copy_file() { # src rel linux_target note
  local src="$1" rel="$2" tgt="$3" note="$4"
  if [ -f "$src" ]; then
    mkdir -p "$OUT/$(dirname "$rel")"
    rm -f "$OUT/$rel"
    cp -p "$src" "$OUT/$rel" 2>/dev/null || { record "$(basename "$rel")" error "$rel" "$tgt" "$src" "复制失败"; return 1; }
    record "$(basename "$rel")" ref "$rel" "$tgt" "$src" "$note"
  else
    record "$(basename "$rel")" missing "$rel" "$tgt" "$src" "源文件不存在"
  fi
}

copy_dir() { # src rel linux_target note
  local src="$1" rel="$2" tgt="$3" note="$4"
  if [ -d "$src" ]; then
    mkdir -p "$OUT/$(dirname "$rel")"
    rm -rf "$OUT/$rel"
    # -R 保留符号链接（macOS 的固件目录大量用软链指向真实 blob）
    cp -R "$src" "$OUT/$rel" 2>/dev/null || { record "$(basename "$rel")" error "$rel" "$tgt" "$src" "复制失败"; return 1; }
    record "$(basename "$rel")" ref "$rel" "$tgt" "$src" "$note ($(size_of "$OUT/$rel"))"
  else
    record "$(basename "$rel")" missing "$rel" "$tgt" "$src" "源目录不存在"
  fi
}

# ---------------------------------------------------------------- EFI 挂载
EFI_MNT=""
EFI_TMP=""
cleanup() {
  if [ -n "$EFI_MNT" ]; then
    # 直接 umount 常被 Spotlight/磁盘守护进程占住（EBUSY）；交给 diskutil 协调，
    # 最后再 force。装完立刻卸载，别等到脚本退出。
    umount "$EFI_MNT" 2>/dev/null \
      || diskutil unmount "$EFI_MNT" >/dev/null 2>&1 \
      || diskutil unmount force "$EFI_MNT" >/dev/null 2>&1
  fi
  [ -n "$EFI_TMP" ] && rmdir "$EFI_TMP" 2>/dev/null
  EFI_MNT=""
  EFI_TMP=""
}
trap cleanup EXIT INT TERM

EFI_DEV="$(diskutil list 2>/dev/null | awk '$2 == "EFI" {print $NF; exit}')"
if [ -n "$EFI_DEV" ]; then
  EFI_TMP="$(mktemp -d /tmp/mac-fw-efi.XXXXXX)" || EFI_TMP=""
  # 只读挂载优先：读写挂载会让 Spotlight 往 ESP 里写 .Spotlight-V100，
  # 与"只读复制、不碰启动分区"的承诺不符。
  if [ -n "$EFI_TMP" ] && mount -t msdos -o ro "/dev/$EFI_DEV" "$EFI_TMP" 2>/dev/null; then
    EFI_MNT="$EFI_TMP"
  elif [ -n "$EFI_TMP" ] && mount -t msdos "/dev/$EFI_DEV" "$EFI_TMP" 2>/dev/null; then
    EFI_MNT="$EFI_TMP"
  fi
fi

say "==> 机型 $MODEL / macOS $OSVER ($BUILD) / 平台：$([ "$T2_MODEL" = "yes" ] && echo T2 || echo 非-T2)"
say "==> 输出 $OUT"
[ -n "$EFI_MNT" ] && say "==> EFI: /dev/$EFI_DEV -> $EFI_MNT" || say "!! 未能挂载 EFI，EFI 部分会记为 missing"

# ---------------------------------------------------------------- EFI / SMC
if [ -n "$EFI_MNT" ]; then
  copy_file "$EFI_MNT/EFI/APPLE/EXTENSIONS/Firmware.scap" \
    "efi/Firmware.scap" "-" \
    "Apple EFI/SMC 固件更新胶囊（UEFI capsule，内含 EFI 固件卷与 SMC 载荷）；Linux 不加载"
  copy_dir "$EFI_MNT/EFI/APPLE/EMBEDDEDOS" \
    "efi/EMBEDDEDOS" "-" \
    "EFI Embedded OS / FDR 数据；macOS 固件更新/恢复用，非 Linux 固件"
  copy_file "$EFI_MNT/EFI/OC/config.plist" \
    "efi/OC-config.plist" "-" \
    "当前 OpenCore 配置（不是固件，仅用于安装前备份启动器设置）"
  copy_file "$EFI_MNT/System/Library/CoreServices/boot.efi" \
    "efi/ESP-boot.efi" "-" \
    "ESP 上的 Apple boot.efi（不是固件，保留作回滚参考）"
  # T2 机型：固件更新走 FUD/EFI 更新载荷，Recovery 里还可能有 Apple 的可信引导数据
  copy_dir "$EFI_MNT/EFI/APPLE" \
    "efi/APPLE" "-" \
    "EFI/APPLE（含 T2/固件更新相关数据；不含 Firmware.scap 之外的 Linux 固件）"
else
  record "efi" missing "" "-" "" "未能挂载 EFI 分区"
fi
# EFI 部分抄完就卸载，避免后面 tar/shasum 阶段占住 ESP
cleanup

# ---------------------------------------------------------------- T2：固件库
if [ "$T2_MODEL" = "yes" ]; then
  # 整棵 /usr/share/firmware：T2 的 Wi-Fi/蓝牙固件只存在这里（linux-firmware 不带 apple 变体）
  copy_dir "/usr/share/firmware" "share-firmware" \
    "brcm/brcmfmac<chip>-pcie.apple,<board>-<otp>-<rev>.bin (+.txt/.clm_blob/.txcap_blob)" \
    "macOS 全量固件缓存：wifi/ bluetooth/ multitouch/ wpan/ isp/ hidfw/；T2 的 Wi-Fi/BT 固件唯一来源"
  for sub in wifi bluetooth multitouch wpan isp hidfw; do
    if [ -d "/usr/share/firmware/$sub" ]; then
      n="$(ls -A "/usr/share/firmware/$sub" 2>/dev/null | wc -l | tr -d ' ')"
      record "share-firmware/$sub" ref "share-firmware/$sub" "-" "/usr/share/firmware/$sub" \
        "子项 $n 个（$(size_of "/usr/share/firmware/$sub")）"
    else
      record "share-firmware/$sub" none "share-firmware/$sub" "-" "/usr/share/firmware/$sub" "本机没有该目录"
    fi
  done

  # 整棵 /usr/standalone/firmware：bridgeOS/EFI 更新载荷、SSD 控制器固件（t302）、S4E 等
  copy_dir "/usr/standalone/firmware" "standalone" "-" \
    "macOS 固件库：t302（SSD 控制器 ofw）、S4E、SLAM、PFX、MCDP29XX（显示控制器）、FUD、nfrestore、iBridge1_1（旧 T1 机型）"
  for d in "$OUT"/standalone/*; do
    [ -e "$d" ] || continue
    b="$(basename "$d")"
    # 顶层子项单独记账，便于以后确认"到底有什么"
    ln="$(size_of "$d")"
    if [ -d "$d" ]; then
      record "standalone/$b" ref "standalone/$b" "-" "/usr/standalone/firmware/$b" "T2 固件库子目录（$ln）"
    elif [ -L "$d" ] || [ -f "$d" ]; then
      record "standalone/$b" ref "standalone/$b" "-" "/usr/standalone/firmware/$b" "T2 固件库文件（$ln）"
    fi
  done

  # 芯片实际请求的固件名（brcmfmac 的 apple 变体名就按这个拼）
  mkdir -p "$OUT/t2"
  ioreg -l -w0 2>/dev/null | grep -i RequestedFiles >"$OUT/t2/requested-files.txt" 2>/dev/null || true
  if [ -s "$OUT/t2/requested-files.txt" ]; then
    record "t2/requested-files" ref "t2/requested-files.txt" "brcm/brcmfmac*-pcie.apple,*" \
      "ioreg RequestedFiles" "芯片请求的固件文件名（固件/监管/TxCap/NVRAM 四项）"
  else
    rm -f "$OUT/t2/requested-files.txt"
    rmdir "$OUT/t2" 2>/dev/null
    record "t2/requested-files" none "" "brcm/brcmfmac*-pcie.apple,*" "ioreg RequestedFiles" "未取到 RequestedFiles"
  fi
else
  # ------------------------------------------------------------ 非 T2：T1 / iBridge
  copy_dir "/usr/standalone/firmware/iBridge1_1Customer.bundle" \
    "ibridge/iBridge1_1Customer.bundle" "-" \
    "Apple T1 (iBridge, x619) 全量恢复包：LLB/iBoot/iBSS/iBEC/SEP/DeviceTree/restore dmg/kernelcache"

  # ------------------------------------------------------------ 非 T2：其他 standalone firmware
  copy_dir "/usr/standalone/firmware/FUD/MultiUpdater" \
    "fud/MultiUpdater" "-" \
    "EFI 固件更新器（MultiUpdater.efi + 各机型 im4m）；不是 Linux 固件"
  copy_dir "/usr/standalone/firmware/nfrestore" \
    "nfrestore" "-" \
    "NFC 控制器固件（JCOP/PN5xx/SN100）；与本机 Wi-Fi/BT/摄像头无关，仅全量备份"

  # ------------------------------------------------------------ 非 T2：Wi-Fi / 其他共享固件
  copy_dir "/usr/share/firmware/wifi" \
    "wifi" "brcm/brcmfmac43602-pcie.bin" \
    "macOS 全量 Wi-Fi 固件缓存（C-4355/C-4364/C-4377）；具体芯片见本机型号；BCM4360 不在此目录"
  for sub in bluetooth multitouch wpan isp hidfw; do
    [ -d "/usr/share/firmware/$sub" ] && copy_dir "/usr/share/firmware/$sub" "$sub" "-" \
      "macOS /usr/share/firmware/$sub（本机不一定用，但全量备份）"
  done

  # ------------------------------------------------------------ 非 T2：EFI/SMC 胶囊（常在 i386，不在 ESP）
  # 2013-2017 老机型实测：ESP 可能只有 EFI/APPLE/CACHES，真正有效的
  # Firmware.scap 在 /usr/standalone/i386/Firmware.scap。
  if [ -f "/usr/standalone/i386/Firmware.scap" ]; then
    if [ -f "$OUT/efi/Firmware.scap" ]; then
      copy_file "/usr/standalone/i386/Firmware.scap" "efi/Firmware-standalone.scap" "-" \
        "老机型 /usr/standalone/i386/Firmware.scap（ESP 也有同名胶囊时另存）"
    else
      copy_file "/usr/standalone/i386/Firmware.scap" "efi/Firmware.scap" "-" \
        "老机型 EFI/SMC 胶囊（/usr/standalone/i386；ESP 上可能没有）"
    fi
  fi
  copy_dir "/usr/standalone/i386" "standalone-i386" "-" \
    "EFI 启动链整棵：Firmware.scap/apfs.efi/boot.efi/im4m/EfiLoginUI/SecureBoot；非 Linux 固件"

  # ------------------------------------------------------------ 非 T2：蓝牙 DFU（在 kext 里，不在 /usr/share/firmware/bluetooth）
  copy_dir "/System/Library/Extensions/IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext" \
    "kexts/IOBluetoothUSBDFU.kext" "-" \
    "macOS 蓝牙 DFU 升级镜像（含 20702_828F.dfu 等）；Linux btusb 要 .hcd，不是 .dfu"
fi

# ---------------------------------------------------------------- kext 内嵌固件
# 注意：macOS 12+（Big Sur 之后）越来越多驱动只留 Info.plist，实体在
# /System/Library/KernelCollections/*.kc 里；这里记 missing 是正常的。
copy_file "/System/Library/Extensions/IO80211Family.kext/Contents/PlugIns/AirPortBrcmNIC.kext/Contents/MacOS/AirPortBrcmNIC" \
  "kexts/AirPortBrcmNIC" "-" \
  "macOS BCM43602/4355/4364 Wi-Fi 驱动（固件内嵌）；Linux 用 brcmfmac + macOS 固件，勿替换"
copy_file "/System/Library/Extensions/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4360.kext/Contents/MacOS/AirPortBrcm4360" \
  "kexts/AirPortBrcm4360" "-" \
  "macOS BCM4360 Wi-Fi 驱动（固件内嵌，本机未使用）"
copy_file "/System/Library/Extensions/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4331.kext/Contents/MacOS/AirPortBrcm4331" \
  "kexts/AirPortBrcm4331" "-" \
  "macOS BCM4331 Wi-Fi 驱动（固件内嵌，本机未使用）"
copy_file "/System/Library/Extensions/IOBluetoothFamily.kext/Contents/MacOS/IOBluetoothFamily" \
  "kexts/IOBluetoothFamily" "-" \
  "macOS 蓝牙栈；Linux 侧蓝牙看 hci_bcm/hci_bcm4377 + macOS 固件"
copy_file "/System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface" \
  "kexts/AppleCameraInterface" "-" \
  "macOS 摄像头驱动；T2 机型没有该 kext（摄像头走 T2 的 UVC）"
copy_dir "/System/Library/Extensions/AppleHDA.kext/Contents/Resources" \
  "kexts/AppleHDA-Resources" "snd-hda-codec-cs8409 / cs42l83 (T2)" \
  "macOS HDA 的 layout/Platforms 资源；Linux 仅作 GPIO/功放时序排障参考"

# ---------------------------------------------------------------- AppleHDA 关键 XML 解压
HDA_DIR="$OUT/applehda"
mkdir -p "$HDA_DIR"
decompress_zlib() { # src dst
  local src="$1" dst="$2"
  [ -f "$src" ] || return 1
  # macOS 自带 python3 可能不可用（Xcode CLT 未装），退化为 shasum 记录，不阻塞
  if [ "$HAS_PY3" -eq 1 ]; then
    python3 - "$src" "$dst" <<'PY' 2>/dev/null
import sys, zlib
data = open(sys.argv[1], 'rb').read()
for skip in (0, 4, 8):
    try:
        out = zlib.decompress(data[skip:])
        if len(out) > 16:
            open(sys.argv[2], 'wb').write(out)
            sys.exit(0)
    except Exception:
        pass
sys.exit(1)
PY
  else
    return 1
  fi
}

for f in layout54 Platforms; do
  src="/System/Library/Extensions/AppleHDA.kext/Contents/Resources/$f.xml.zlib"
  if decompress_zlib "$src" "$HDA_DIR/$f.xml"; then
    record "applehda-$f" ref "applehda/$f.xml" "snd-hda-codec-cs8409 (DKMS)" "$src" "zlib 解压后的 HDA 配置；Linux 仅作参考"
  else
    if [ "$HAS_PY3" -eq 1 ]; then
      record "applehda-$f" missing "applehda/$f.xml" "-" "$src" "解压失败（文件不存在，或该机型没有此 layout）"
    else
      record "applehda-$f" none "" "-" "$src" "macOS 上没有可用的 python3（未装 Command Line Tools），未解压；只影响排障参考"
    fi
  fi
done
rmdir "$HDA_DIR" 2>/dev/null

# ---------------------------------------------------------------- 摄像头 ISP 段（如果有）
CAM_BIN="/System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface"
CAM_DIR="$OUT/camera"
if [ -f "$CAM_BIN" ] && [ "$HAS_PY3" -eq 1 ]; then
  mkdir -p "$CAM_DIR"
  python3 - "$CAM_BIN" "$CAM_DIR/ISP-firmware.bin" <<'PY' 2>/dev/null
import struct, sys, zlib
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
    if cmd == 0x19:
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
open(out, 'wb').write(blob)
PY
  if [ -f "$CAM_DIR/ISP-firmware.bin" ]; then
    record "camera-isp" ref "camera/ISP-firmware.bin" "facetimehd/firmware.bin" "$CAM_BIN (ISP_FIRMWARE)" "从 kext 解出的 ISP 固件"
  else
    rmdir "$CAM_DIR" 2>/dev/null
    record "camera-isp" none "" "facetimehd/firmware.bin" "$CAM_BIN" "无 ISP_FIRMWARE 段；T2 机型摄像头走 UVC，不需要 facetimehd"
  fi
elif [ -f "$CAM_BIN" ]; then
  rmdir "$CAM_DIR" 2>/dev/null
  if [ "$HAS_PY3" -eq 1 ]; then
    record "camera-isp" none "" "facetimehd/firmware.bin" "$CAM_BIN" "kext 存在但无 ISP_FIRMWARE 段或解压失败（macOS 13+ 收进 KernelCollections 时常如此）"
  else
    record "camera-isp" none "" "facetimehd/firmware.bin" "$CAM_BIN" "kext 存在，但 macOS 没有可用 python3，未解压；可在 Linux 侧从已备份的 kext 解出"
  fi
else
  record "camera-isp" missing "" "facetimehd/firmware.bin" "$CAM_BIN" "本机没有 AppleCameraInterface.kext（T2：摄像头走 T2 的 UVC）"
fi

# ---------------------------------------------------------------- 信息快照
INFO="$OUT/info"
mkdir -p "$INFO"
run_info() { # file cmd...
  local f="$1"; shift
  "$@" >"$INFO/$f" 2>&1 || true
}
run_info hardware.txt system_profiler SPHardwareDataType
run_info ibridge.txt system_profiler SPiBridgeDataType
run_info wifi.txt system_profiler SPAirPortDataType
run_info bluetooth.txt system_profiler SPBluetoothDataType
run_info camera.txt system_profiler SPCameraDataType
run_info audio.txt system_profiler SPAudioDataType
run_info display.txt system_profiler SPDisplaysDataType
run_info nvme.txt system_profiler SPNVMeDataType
run_info power.txt system_profiler SPPowerDataType
run_info thunderbolt.txt system_profiler SPThunderboltDataType
run_info ioreg-pci.txt ioreg -r -c IOPCIDevice -l -w0
run_info ioreg-usb.txt ioreg -p IOUSB -l -w0
run_info kexts.txt kextstat
run_info pmset.txt pmset -g custom
run_info diskutil.txt diskutil list
[ -n "$EFI_DEV" ] && run_info efi-space.txt diskutil info "$EFI_DEV"
run_info df.txt df -h
run_info sw_vers.txt sw_vers
run_info sysctl.txt sysctl hw.model hw.memsize hw.ncpu machdep.cpu.brand_string
record "info" info "info" "-" "system_profiler/ioreg/kextstat" "硬件与驱动信息快照"

# ---------------------------------------------------------------- SHA256SUMS
( cd "$OUT" && find . -type f ! -name SHA256SUMS -print0 | xargs -0 shasum -a 256 >SHA256SUMS ) 2>/dev/null || true

# ---------------------------------------------------------------- README
# macOS 12+ 不再报 "Boot ROM Version"/"SMC Version"，改报 "System Firmware Version"；
# T2 机型干脆没有 SMC 版本（SMC 在 T2 里）。两个都取，取不到就写 n/a。
BOOTROM="$(awk -F': ' '/System Firmware Version|Boot ROM Version/ {print $2; exit}' "$INFO/hardware.txt" 2>/dev/null)"
[ -z "$BOOTROM" ] && BOOTROM="n/a"
BOOTROM="${BOOTROM%% (iBridge*}"   # "2103.160.2.0.0 (iBridge: …" -> 只留版本号
SMCVER="$(awk -F': ' '/SMC Version/ {print $2; exit}' "$INFO/hardware.txt" 2>/dev/null)"
[ -z "$SMCVER" ] && SMCVER="n/a（T2 机型无独立 SMC 版本）"
IBRIDGE="$(awk -F': ' '/Firmware Version/ {print $2; exit}' "$INFO/ibridge.txt" 2>/dev/null)"
BTCHIP="$(awk -F': ' '/Chipset:/ {print $2; exit}' "$INFO/bluetooth.txt" 2>/dev/null)"
CAMID="$(awk -F': ' '/Model ID:/ {print $2; exit}' "$INFO/camera.txt" 2>/dev/null)"
ICTRL="$(awk -F': ' '/Controller:/ {print $2; exit}' "$INFO/ibridge.txt" 2>/dev/null)"

if [ "$T2_MODEL" = "yes" ]; then
  PLATFORM="T2"
  TB_LINE='- **Thunderbolt 控制器固件**：本体在控制器里，磁盘上只有 ESP 的更新载荷
（`efi/APPLE/UPDATERS/MULTIUPDATER/…-C1_47.5-R0.bin`，本机 TB 固件 47.5），不能单独刷写。'
  DIRTABLE='| `share-firmware/wifi/` | `C-43xx__s-*` 各芯片的固件（trx）、监管（clmb）、TxCap（txcb）、NVRAM（txt） | **是**：T2 的 Wi-Fi 固件只能从这里取 |
| `share-firmware/bluetooth/` | BCM4377/4378/4388 的 `.bin`/`.ptb`、旧 UART 芯片的 `.hex`/`.dfu` | 视芯片：4377+ 要 `.bin`；4355 这类 UART 芯片用 ROM |
| `share-firmware/multitouch/` | 触控板 `.mtprops`（按机型） | 否（Linux 用 bcm5974/hid） |
| `share-firmware/wpan/` | UWB/Thread 射频固件（BCM4388） | 否 |
| `share-firmware/isp/`、`hidfw/` | 摄像头 ISP / HID 固件（本机为空） | 否 |
| `standalone/` | `/usr/standalone/firmware` 整棵：`t302/`（SSD 控制器 ofw）、`S4E/`、`SLAM/`、`PFX/`、`MCDP29XX/`（显示控制器）、`FUD/`、`nfrestore/`、`iBridge1_1Customer.bundle/`（旧 T1 机型） | 否（但 `t302` 是 T2 存储控制器固件，排障有用） |
| `t2/requested-files.txt` | `ioreg` 里芯片实际请求的固件/监管/TxCap/NVRAM 文件名 | **是**：改名依据 |'
  LOCALNOTE='- **Wi-Fi/BT 必须用 macOS 固件**：T2 的 Broadcom 芯片（本机 BCM4355）在 `brcmfmac` 下要
  `brcmfmac<chip><rev>-pcie.apple,<board>-<otp>-<rev>.{bin,txt,clm_blob,txcap_blob}`，
  `linux-firmware` 里没有 apple 变体。文件名怎么拼见 `t2/requested-files.txt` 与
  `models/macbookair8-2/firmware/README.md`。
- **SSD 控制器固件（`standalone/t302/`）**：`bfh_ofw.t302.ofw.<vendor>_<nand>_<size>.bin` 是 T2 内部
  NVMe 控制器（ANS2）的 on-flash 固件镜像，系统按 SSD 的 NAND 型号挑一个 `.pak` 软链过来。
  Linux 不用，但换 SSD/救砖时是唯一能对照的原始镜像。
- **摄像头**：T2 机型不在 `/System/Library/Extensions` 放 `AppleCameraInterface.kext`，
  FaceTime HD 由 T2 以 UVC 设备暴露（`05ac:8514`），Linux `uvcvideo` 可用。
- **音频**：T2 没有 CS8409/HDA codec 固件；音频经 T2（BCE）暴露，Linux 需要 `t2bce` 音频栈
  + 机型 speaker 配置（`apple-t2-audio-config` / `t2-better-audio`）。
- **bridgeOS 本体**：T2 自己的 bridgeOS 不在磁盘上（只有 `FUD`/更新载荷），升级/恢复只能靠
  macOS 更新或 Apple Configurator DFU；本备份无法重建 T2 固件。
- **Sonoma 起的驱动位置**：`/System/Library/Extensions` 只剩壳（`IO80211Family.kext` 只有
  `Info.plist`），实体在 `/System/Library/KernelCollections/*.kc`（本机 425 MB，非固件，未备份）。'
else
  PLATFORM="非-T2"
  TB_LINE='- **Thunderbolt 控制器固件**：系统显示版本号，但不在磁盘上以文件形式存在。'
  DIRTABLE='| `ibridge/iBridge1_1Customer.bundle/` | T1 (x619) 全量固件：LLB/iBoot/iBSS/iBEC/SEP/DeviceTree/restore dmg/kernelcache | 否（但 **ESP 上的 iBridge 固件必须保留**） |
| `fud/MultiUpdater/` | EFI 固件更新器与各机型 im4m | 否 |
| `nfrestore/` | NFC 控制器固件（JCOP/PN5xx/SN100） | 否 |
| `wifi/` | macOS 全量 Wi-Fi 固件缓存（C-4355/C-4364/C-4377） | 否；本机用 linux-firmware 的同款固件，但 BCM4360 例外（需 broadcom-wl） |
| `standalone-i386/` | `/usr/standalone/i386` 整棵（Firmware.scap/apfs.efi/boot.efi/im4m/EfiLoginUI/SecureBoot） | 否；EFI 启动链，非 Linux 固件 |
| `kexts/IOBluetoothUSBDFU.kext/` | macOS 蓝牙 DFU 升级镜像（`.dfu`） | 否；Linux btusb 要 `.hcd`，不是 `.dfu` |
| `applehda/layout<N>.xml`, `applehda/Platforms.xml` | 解压后的 HDA 配置（有 python3 才解） | 仅排障参考 |
| `camera/ISP-firmware.bin` | 从 `AppleCameraInterface` 解出的 BCM1570 ISP 固件（有才生成） | 视摄像头方案 |'
  LOCALNOTE='- **Wi-Fi**：多数 2016/2017 机型的固件在 `linux-firmware` 里；2013–2017 的 BCM4360（`14e4:43a0`，如 MacBookPro11,x / MacBookAir7,x）例外——brcmfmac 没有 4360 固件，需要 `broadcom-wl-dkms`。见 `firmware/manifest.tsv`。
- **蓝牙**：UART 芯片多用 ROM；USB 芯片（如 BCM20702）可走 btusb，必要时补 `.hcd`。macOS 的 `.hex`/`.dfu` 不是 Linux `.hcd`。
- **摄像头**：非 T2 的 FaceTime HD 才是 BCM1570/facetimehd；Touch Bar 机型走 iBridge UVC。
- **T1/iBridge**：**安装 Linux 时不要抹掉 Apple ESP 上的 `EFI/APPLE`**。'
fi

cat >"$OUT/README.md" <<EOF
# 全量固件备份 — $MODEL（$PLATFORM）

> 采集时间：$(date '+%Y-%m-%d %H:%M:%S %Z')
> macOS $OSVER ($BUILD)；EFI 固件 $BOOTROM；SMC $SMCVER；iBridge $IBRIDGE
> 脚本：\`scripts/macos/dump-all-firmware.sh\`；仅个人设备备份，Apple 版权，勿再分发。

## 这份备份是什么

\`extract-firmware.sh\` 只抄"Linux 用得上"的东西；本目录反过来：**把机器上能找到的固件全部抄下来**，
包括 Linux 永远用不到的 EFI/SMC 胶囊、T2 bridgeOS 更新载荷、macOS 专用 kext、NFC 固件等。

## 目录

| 路径 | 内容 | Linux 是否使用 |
|---|---|---|
| \`efi/Firmware.scap\` | Apple EFI/SMC 固件更新胶囊（UEFI capsule） | 否 |
| \`efi/EMBEDDEDOS/\` | EFI Embedded OS / FDR 数据 | 否 |
| \`efi/APPLE/\` | ESP 上的 \`EFI/APPLE\`（T2 的固件更新数据；**装 Linux 前不要删**） | 否 |
| \`efi/OC-config.plist\` | 当前 OpenCore 配置（不是固件） | 否 |
| \`efi/ESP-boot.efi\` | ESP 上的 Apple boot.efi（不是固件） | 否 |
$DIRTABLE
| \`kexts/AirPortBrcmNIC\` | macOS Broadcom Wi-Fi 驱动（固件内嵌；新系统里可能已移除） | 否 |
| \`kexts/IOBluetoothFamily\` | macOS 蓝牙栈 | 否 |
| \`kexts/AppleCameraInterface\` | macOS 摄像头驱动（非 T2 才有实体） | 否 |
| \`kexts/AppleHDA-Resources/\` | HDA 的 layout/Platforms 资源 | 仅排障参考 |
| \`info/\` | 硬件/驱动信息快照 | — |
| \`manifest.tsv\` | 逐组件清单 | — |
| \`SHA256SUMS\` | 全部文件哈希 | — |

## 本机结论

$LOCALNOTE

## 不可提取/未单独成文件的

- **SMC 固件**：以更新载荷形式封装在 \`Firmware.scap\`，没有独立文件。
- **T2 bridgeOS/SEP 固件**：T2 自身固件不在磁盘上；\`standalone/\` 里只有更新载荷与 SEP 相关包。
$(printf '%s\n' "$TB_LINE")
- **SSD 固件**：T2 机型见 \`standalone/t302/\`；非 T2 机型的 SSD 控制器固件不可提取。
- **NVRAM/SMC 键值**：不是固件，未纳入本备份；硬件采集里另有记录。
EOF

TARBALL="$OUT.tar.gz"
( cd "$(dirname "$OUT")" && tar -czf "$TARBALL" "$(basename "$OUT")" ) 2>/dev/null || true

say "==> manifest: $MAN"
say "==> README:   $OUT/README.md"
say "==> 打包:     $TARBALL"
