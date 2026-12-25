#!/bin/bash
# dump-all-firmware-legacy.sh — 全量备份 legacy Mac 上能找到的固件/固件容器。
# 只读；需要 root；不修改 NVRAM/EFI。产物仅供个人设备备份，Apple 版权，勿再分发。
#
# 用法: sudo bash dump-all-firmware-legacy.sh [--all-kexts] [输出目录]
#   --all-kexts  额外复制整个 /System/Library/Extensions、/usr/standalone/i386 与
#                /Library/Extensions：连与本机硬件无关、Linux 上不可用的驱动/固件
#                容器一并取回，供研究比对。默认仍是旧机型的已知固件容器清单。

set -u

ALL_KEXTS=0
if [ "${1:-}" = "--all-kexts" ]; then
  ALL_KEXTS=1
  shift
fi

[ "$(id -u)" -eq 0 ] || { echo "需要 root：sudo bash $0 [--all-kexts] [输出目录]" >&2; exit 1; }

OUT="${1:-/tmp/mac-all-fw-$(date +%Y%m%d-%H%M%S)}"
case "$OUT" in /|"") echo "拒绝输出目录: $OUT" >&2; exit 2;; esac
mkdir -p "$OUT" || exit 1

MAN="$OUT/manifest.tsv"
printf 'component\tstatus\tpath\tlinux_target\tsource\tsha256\tnote\n' >"$MAN"

MODEL="$(sysctl -n hw.model 2>/dev/null)"
OSVER="$(sw_vers -productVersion 2>/dev/null)"
BUILD="$(sw_vers -buildVersion 2>/dev/null)"
BOOTROM="$(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Boot ROM Version/ {print $2; exit}')"
SMCVER="$(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/SMC Version/ {print $2; exit}')"

say() { printf '%s\n' "$*"; }

# macOS 10.5 没有 shasum，且自带 OpenSSL 0.9.7 不支持 sha256；按可用性选择实现。
SHA256_KIND=""
if command -v shasum >/dev/null 2>&1; then
  SHA256_KIND="shasum"
elif command -v sha256sum >/dev/null 2>&1; then
  SHA256_KIND="sha256sum"
elif command -v openssl >/dev/null 2>&1 && openssl dgst -sha256 /dev/null >/dev/null 2>&1; then
  SHA256_KIND="openssl"
elif command -v python >/dev/null 2>&1 && python -c 'import hashlib' >/dev/null 2>&1; then
  SHA256_KIND="python"
fi

sha() {
  [ -f "$1" ] || { printf '%s' '-'; return; }
  case "$SHA256_KIND" in
    shasum) shasum -a 256 "$1" | awk '{print $1}' ;;
    sha256sum) sha256sum "$1" | awk '{print $1}' ;;
    openssl) openssl dgst -sha256 "$1" | awk '{print $NF}' ;;
    python) python -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1" ;;
    *) printf '%s' '-' ;;
  esac
}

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
    if cp -p "$src" "$OUT/$rel" 2>/dev/null; then
      record "$(basename "$rel")" ref "$rel" "$tgt" "$src" "$note"
    else
      record "$(basename "$rel")" error "$rel" "$tgt" "$src" "复制失败"
    fi
  else
    record "$(basename "$rel")" missing "$rel" "$tgt" "$src" "源文件不存在"
  fi
}

copy_dir() { # src rel linux_target note
  local src="$1" rel="$2" tgt="$3" note="$4"
  if [ -d "$src" ]; then
    mkdir -p "$OUT/$(dirname "$rel")"
    rm -rf "$OUT/$rel"
    if cp -R "$src" "$OUT/$rel" 2>/dev/null; then
      record "$(basename "$rel")" ref "$rel" "$tgt" "$src" "$note（$(size_of "$OUT/$rel")）"
    else
      record "$(basename "$rel")" error "$rel" "$tgt" "$src" "复制失败"
    fi
  else
    record "$(basename "$rel")" missing "$rel" "$tgt" "$src" "源目录不存在"
  fi
}

# ---------------------------------------------------------------- EFI 挂载（只读）
EFI_DEV="$(diskutil list 2>/dev/null | awk '/EFI EFI/ {print $NF; exit}')"
[ -n "$EFI_DEV" ] || EFI_DEV="$(diskutil list 2>/dev/null | awk '/EFI/ {print $NF; exit}')"
EFI_MNT=""
EFI_TMP=""
cleanup() {
  [ -n "$EFI_MNT" ] && umount "$EFI_MNT" 2>/dev/null
  [ -n "$EFI_TMP" ] && rmdir "$EFI_TMP" 2>/dev/null
}
trap cleanup EXIT INT TERM

if [ -n "$EFI_DEV" ]; then
  EFI_TMP="$(mktemp -d /tmp/mac-fw-efi.XXXXXX)" || EFI_TMP=""
  if [ -n "$EFI_TMP" ]; then
    if mount -t msdos -o ro "/dev/$EFI_DEV" "$EFI_TMP" 2>/dev/null; then
      EFI_MNT="$EFI_TMP"
    elif mount -t msdos "/dev/$EFI_DEV" "$EFI_TMP" 2>/dev/null; then
      EFI_MNT="$EFI_TMP"
    fi
  fi
fi

say "==> 机型 $MODEL / macOS $OSVER ($BUILD) / Boot ROM $BOOTROM / SMC $SMCVER"
say "==> 输出 $OUT"
[ -n "$EFI_MNT" ] && say "==> EFI: /dev/$EFI_DEV -> $EFI_MNT" || say "!! 未能挂载 EFI"

# ---------------------------------------------------------------- EFI 全量
if [ -n "$EFI_MNT" ]; then
  copy_dir "$EFI_MNT/EFI" "efi/EFI" "-" "EFI 分区全部内容（含 APPLE/EXTENSIONS/Firmware.scap）"
else
  record "efi" missing "" "-" "" "EFI 分区未挂载"
fi
for cap in "$OUT"/efi/EFI/APPLE/FIRMWARE/*.scap; do
  [ -f "$cap" ] || continue
  rel="efi/EFI/APPLE/FIRMWARE/$(basename "$cap")"
  record "firmware-capsule:$(basename "$cap")" ref "$rel" "-" "EFI 机型专用固件更新胶囊" "已随 EFI 备份；Linux 不刷写"
done
copy_dir "/System/Library/CoreServices/Firmware Updates" "firmware-updates" "-" \
  "macOS 系统固件更新包（机型专用 .scap，可能与 EFI capsule 相同；本机 10.5 的 MBP51 更新包）"
# 老系统（10.8 及更早）的固件更新胶囊在 root 卷 /usr/standalone/i386/
copy_file "/usr/standalone/i386/Firmware.scap" "efi/Firmware-standalone-i386.scap" "-" \
  "root 卷上的 EFI/SMC 固件更新胶囊（与 ESP 上的可能相同）"
copy_dir "/usr/standalone/firmware" "standalone-firmware" "-" \
  "旧系统 /usr/standalone/firmware（若存在；T1/iBridge 等）"
copy_dir "/usr/share/firmware" "usr-share-firmware" "-" \
  "旧系统 /usr/share/firmware（若存在；Wi-Fi/BT 按芯片分目录）"
if [ "$ALL_KEXTS" = "1" ]; then
  copy_dir "/usr/standalone/i386" "standalone-i386" "-" \
    "整个 /usr/standalone/i386（boot.efi、EfiLoginUI、Firmware.scap 等）"
fi

# ---------------------------------------------------------------- 驱动/固件容器
WIFI_PLUGINS="$(ls -1 /System/Library/Extensions/IO80211Family.kext/Contents/PlugIns 2>/dev/null | sed -n 's/\.kext$//p' | tr '\n' ' ')"
copy_dir "/System/Library/Extensions/IO80211Family.kext" "kexts/IO80211Family.kext" \
  "brcmsmac / brcmfmac / b43" "Wi-Fi 固件容器：含 ${WIFI_PLUGINS:-（未找到 PlugIns）}"
copy_dir "/System/Library/Extensions/IOBluetoothFamily.kext" "kexts/IOBluetoothFamily.kext" \
  "btusb" "蓝牙栈与 Broadcom USB transport"
copy_dir "/System/Library/Extensions/AppleHDA.kext" "kexts/AppleHDA.kext" \
  "snd-hda-codec-*" "HDA 音频 layout/Platforms 资源"
copy_dir "/System/Library/Extensions/AppleCameraInterface.kext" "kexts/AppleCameraInterface.kext" \
  "uvcvideo（USB UVC 机型不用）" "FaceTime HD/BCM1570 驱动壳；USB UVC 机型不需要"
copy_dir "/System/Library/Extensions/AppleUSBVideoSupport.kext" "kexts/AppleUSBVideoSupport.kext" \
  "uvcvideo（参考）" "旧 iSight 的 USB 视频支持（若存在）"
copy_dir "/System/Library/Extensions/AppleUSBMultitouch.kext" "kexts/AppleUSBMultitouch.kext" \
  "bcm5974" "触控板驱动（bcm5974 参考）"
copy_dir "/System/Library/Extensions/AppleUSBTopCase.kext" "kexts/AppleUSBTopCase.kext" \
  "hid-apple" "键盘/触控板 TopCase 驱动（参考）"
copy_dir "/System/Library/Extensions/AppleSMC.kext" "kexts/AppleSMC.kext" \
  "applesmc" "SMC 驱动；SMC 固件本身在 EFI capsule/SMC 芯片，不是独立文件"
copy_dir "/System/Library/Extensions/AppleBluetoothMultitouch.kext" "kexts/AppleBluetoothMultitouch.kext" \
  "-" "蓝牙触控板（参考）"
copy_dir "/System/Library/Extensions/NVDAStartup.kext" "kexts/NVDAStartup.kext" \
  "nouveau（参考）" "NVIDIA 启动驱动；VBIOS 在 GPU ROM/EFI，不在文件系统"
copy_dir "/System/Library/Extensions/NVDANV50Hal.kext" "kexts/NVDANV50Hal.kext" \
  "nouveau（参考）" "NV50 代硬件抽象层（GeForce 320M）"
copy_dir "/System/Library/Extensions/NVDAResman.kext" "kexts/NVDAResman.kext" \
  "nouveau（参考）" "NVIDIA 资源管理器"
copy_dir "/System/Library/Extensions/GeForce.kext" "kexts/GeForce.kext" \
  "nouveau（参考）" "NVIDIA GeForce 驱动"
copy_dir "/System/Library/Extensions/IOPlatformPluginFamily.kext" "kexts/IOPlatformPluginFamily.kext" \
  "-" "平台电源管理插件（参考）"

if [ "$ALL_KEXTS" = "1" ]; then
  copy_dir "/System/Library/Extensions" "kexts-all" "全部驱动/固件容器" \
    "整个 /System/Library/Extensions：含与本机硬件无关、Linux 上不可用的驱动与内嵌固件容器"
  copy_dir "/Library/Extensions" "kexts-local" "-" \
    "本地/第三方扩展（若存在）"
fi

# ---------------------------------------------------------------- 固件类文件兜底搜索
FOUND="$OUT/found"
mkdir -p "$FOUND"
find /System/Library/Extensions /usr/standalone/i386 /usr/share/firmware -type f \
  \( -iname '*.scap' -o -iname '*.hcd' -o -iname '*.hex' -o -iname '*.trx' \
     -o -iname '*.ucode' -o -iname '*.fw' -o -iname '*.dfu' -o -iname '*.bin' \
     -o -iname '*.mbn' -o -iname '*firmware*' \) 2>/dev/null \
| while IFS= read -r f; do
    case "$f" in
      */man/*|*/Image\ Capture/*) continue ;;
    esac
    rel="found/$(printf '%s' "$f" | sed 's#^/##')"
    mkdir -p "$OUT/$(dirname "$rel")"
    if cp -p "$f" "$OUT/$rel" 2>/dev/null; then
      record "found:$(basename "$f")" ref "$rel" "-" "$f" "兜底搜索结果"
    fi
  done

# ---------------------------------------------------------------- HDA XML 解压
HDA="$OUT/applehda"
mkdir -p "$HDA"
decompress_zlib() {
  local src="$1" dst="$2"
  [ -f "$src" ] || return 1
  python - "$src" "$dst" <<'PY' 2>/dev/null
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
}
for src in /System/Library/Extensions/AppleHDA.kext/Contents/Resources/*.xml.zlib; do
  [ -f "$src" ] || continue
  name="$(basename "$src" .zlib)"
  if decompress_zlib "$src" "$HDA/$name"; then
    record "applehda-$name" ref "applehda/$name" "snd-hda-codec" "$src" "解压后的 HDA 配置"
  else
    record "applehda-$name" missing "applehda/$name" "-" "$src" "解压失败"
  fi
done

# ---------------------------------------------------------------- 信息快照
INFO="$OUT/info"
mkdir -p "$INFO"
run_info() { local f="$1"; shift; "$@" >"$INFO/$f" 2>&1 || true; }
run_info hardware.txt system_profiler SPHardwareDataType
run_info software.txt system_profiler SPSoftwareDataType
run_info wifi.txt system_profiler SPAirPortDataType
run_info bluetooth.txt system_profiler SPBluetoothDataType
run_info camera.txt system_profiler SPCameraDataType
run_info audio.txt system_profiler SPAudioDataType
run_info display.txt system_profiler SPDisplaysDataType
run_info usb.txt system_profiler SPUSBDataType
run_info storage.txt system_profiler SPStorageDataType
run_info power.txt system_profiler SPPowerDataType
run_info ioreg.txt ioreg -l -w0
run_info ioreg-pci.txt ioreg -r -c IOPCIDevice -l -w0
run_info ioreg-usb.txt ioreg -p IOUSB -l -w0
run_info ioreg-battery.txt ioreg -rc AppleSmartBattery
run_info ioreg-smc.txt ioreg -rc AppleSMC
run_info kexts.txt kextstat
run_info nvram.txt nvram -p
run_info pmset.txt pmset -g custom
run_info pmset-therm.txt pmset -g therm
run_info diskutil.txt diskutil list
run_info diskutil-info.txt diskutil info disk0
run_info ifconfig.txt ifconfig -a
run_info networksetup.txt networksetup -listallhardwareports
run_info sysctl.txt sysctl hw hw.model hw.memsize hw.ncpu hw.cpufrequency machdep.cpu.brand_string
run_info hda.txt sh -c 'ioreg -l -w0 2>/dev/null | grep -iE "layout-id|IOHDACodecVendorID|IOHDACodecRevisionID|IOHDACodecFunctionSubsystemID"'
record "info" info "info" "-" "system_profiler/ioreg/kextstat" "硬件与驱动信息快照"

# ---------------------------------------------------------------- 不可提取项
# 以下动态值同时供 README 使用
CPU="$(sysctl -n machdep.cpu.brand_string 2>/dev/null)"
MEM_BYTES="$(sysctl -n hw.memsize 2>/dev/null)"
MEM="$(awk -v b="${MEM_BYTES:-0}" 'BEGIN { if (b > 0) printf "%.0f", b/1024/1024/1024; else print "?" }')"
GPU="$(awk -F': ' '/Chipset Model:/ {print $2; exit}' "$INFO/display.txt" 2>/dev/null)"
AUDIO_CODEC=""
AUDIO_DEC="$(awk -F'= ' '/"IOHDACodecVendorID" = / {print $2; exit}' "$INFO/hda.txt" 2>/dev/null | tr -d ' ')"
if [ -n "$AUDIO_DEC" ]; then
  AUDIO_CODEC="$(printf '0x%08x' "$AUDIO_DEC" 2>/dev/null)"
fi
STORAGE_NAME="$(awk -F': ' 'tolower($0) ~ /media name:/ {print $2; exit}' "$INFO/storage.txt" 2>/dev/null)"
BATT_DEV="$(awk -F': ' 'tolower($0) ~ /device name:/ {print $2; exit}' "$INFO/power.txt" 2>/dev/null)"
CAMID="$(awk -F': ' '/Model ID:/ {print $2; exit}' "$INFO/camera.txt" 2>/dev/null)"

FWSCAP="efi/EFI/APPLE/EXTENSIONS/Firmware.scap"
[ -f "$OUT/$FWSCAP" ] || FWSCAP="efi/Firmware-standalone-i386.scap"
record "smc-firmware" ref "$FWSCAP" "-" "EFI capsule" "SMC 等固件载荷封装在 EFI capsule 内，没有独立 SMC 固件文件"
record "gpu-vbios" none "" "-" "$GPU" "GPU VBIOS 在 GPU ROM/EFI 中，用户态无独立文件"
record "ssd-firmware" none "" "-" "$STORAGE_NAME" "SSD 控制器固件不可从 macOS 用户态提取"
record "battery-firmware" none "" "-" "$BATT_DEV" "电量计固件不可从 macOS 用户态提取"
record "camera-firmware" none "" "uvcvideo" "$CAMID" "UVC 摄像头固件在设备内，磁盘上无独立文件"
if [ -d "$OUT/kexts/IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext" ]; then
  record "bluetooth-firmware" ref "kexts/IOBluetoothFamily.kext" "btusb" "Broadcom USB BT" "IOBluetoothUSBDFU.kext 内含 .dfu；Linux 的 .hcd 一般不在 macOS 中"
else
  record "bluetooth-firmware" none "" "btusb" "Broadcom USB BT" "macOS 转储中无 IOBluetoothUSBDFU.kext/.dfu；旧 BCM 芯片由芯片 ROM/复位工作，Linux 是否需要 .hcd 以实机为准"
fi

# ---------------------------------------------------------------- SHA256SUMS
write_sha256sums() {
  case "$SHA256_KIND" in
    shasum)
      find . -type f ! -name SHA256SUMS -print0 | xargs -0 shasum -a 256 ;;
    sha256sum)
      find . -type f ! -name SHA256SUMS -print0 | xargs -0 sha256sum ;;
    openssl)
      find . -type f ! -name SHA256SUMS -print0 | xargs -0 openssl dgst -sha256 -r ;;
    python)
      python - <<'PY'
import hashlib, os
for root, dirs, files in os.walk('.'):
    for name in sorted(files):
        path = os.path.join(root, name)
        if name == 'SHA256SUMS' and root == '.':
            continue
        if os.path.islink(path) or not os.path.isfile(path):
            continue
        h = hashlib.sha256()
        f = open(path, 'rb')
        try:
            while True:
                b = f.read(1024 * 1024)
                if not b:
                    break
                h.update(b)
        finally:
            f.close()
        print('%s  %s' % (h.hexdigest(), path))
PY
      ;;
    *)
      return 1 ;;
  esac
}
( cd "$OUT" && write_sha256sums >SHA256SUMS ) 2>/dev/null || true

# ---------------------------------------------------------------- README
BATT="$(awk -F': ' 'tolower($0) ~ /cycle count/ {print $2; exit}' "$INFO/power.txt" 2>/dev/null)"
FULL="$(awk -F': ' 'tolower($0) ~ /full charge capacity/ {print $2; exit}' "$INFO/power.txt" 2>/dev/null)"
WIFI_CHIP="$(awk -F': ' '/Card Type/ {print $2; exit}' "$INFO/wifi.txt" 2>/dev/null)"
BTCHIP="$(awk -F': ' '/Chipset:/ {print $2; exit}' "$INFO/bluetooth.txt" 2>/dev/null)"
if [ "$ALL_KEXTS" = "1" ]; then
  DUMP_MODE="--all-kexts（连同全部驱动/固件容器）"
else
  DUMP_MODE="默认（已知固件容器清单）"
fi

cat >"$OUT/README.md" <<EOF
# 全量固件备份 — $MODEL

> 采集时间：$(date '+%Y-%m-%d %H:%M:%S %Z')
> macOS $OSVER ($BUILD)；Boot ROM $BOOTROM；SMC $SMCVER；电池循环 $BATT；满充 $FULL
> 采集模式：$DUMP_MODE
> 仅个人设备备份，Apple 版权，勿再分发。

## 本机识别

- 机型：$MODEL
- CPU：$CPU
- 内存：$MEM GiB
- GPU：$GPU
- Wi-Fi：$WIFI_CHIP
- 蓝牙：$BTCHIP
- 音频 codec：$AUDIO_CODEC
- 摄像头：$CAMID
- 存储：$STORAGE_NAME

## 目录

| 路径 | 内容 |
|---|---|
| \`efi/EFI/\` | EFI 分区 EFI/ 内容（固件更新胶囊、Apple 固件、缓存等） |
| \`firmware-updates/\` | /System/Library/CoreServices/Firmware Updates（系统固件更新包，若存在） |
| \`efi/Firmware-standalone-i386.scap\` | root 卷 /usr/standalone/i386/Firmware.scap |
EOF
if [ "$ALL_KEXTS" = "1" ]; then
  cat >>"$OUT/README.md" <<EOF
| \`standalone-i386/\` | 整个 /usr/standalone/i386（boot.efi、EfiLoginUI、Firmware.scap 等） |
| \`kexts-all/\` | 整个 /System/Library/Extensions（含本机无关、Linux 不可用驱动与内嵌固件） |
| \`kexts-local/\` | /Library/Extensions（若存在） |
EOF
fi
cat >>"$OUT/README.md" <<EOF
| \`kexts/\` | 已知固件容器（IO80211Family、IOBluetoothFamily、AppleHDA、GPU/摄像头/触控板/电源等） |
| \`applehda/\` | AppleHDA 的 layout*/Platforms .zlib 解压结果（若存在；10.5 内嵌在 Info.plist） |
| \`found/\` | 固件类文件兜底搜索（.scap/.hcd/.dfu/.fw/.bin 等） |
| \`info/\` | system_profiler / ioreg / kextstat / nvram / pmset 快照 |
| \`manifest.tsv\` | 逐组件清单（含已备份/缺失/无独立文件） |
| \`SHA256SUMS\` | 全部文件哈希 |

## 不可提取 / 没有独立文件的

- **SMC 等 EFI 载荷**：封装在 EFI capsule（Firmware.scap / 机型专用 MBP*/MBA*.scap）中，没有独立文件。
- **GPU VBIOS**：在 GPU ROM/EFI 中，用户态没有独立文件。
- **SSD 控制器固件**：$STORAGE_NAME 的固件不可从 macOS 用户态提取。
- **电池电量计固件**：$BATT_DEV 的固件不可从用户态提取。
- **摄像头固件**：$CAMID 是 USB UVC 设备，固件在设备内，磁盘上没有。
- **蓝牙固件**：若存在 IOBluetoothUSBDFU.kext，其中包含 Broadcom .dfu；Linux 常见的
  .hcd 一般不在 macOS 中，见 \`manifest.tsv\` 的 \`bluetooth-firmware\` 行。

## 与 Linux 的关系

- 本转储是备份与研究材料；逐机型“Linux 是否需要/能否使用”的结论写在
  \`models/<slug>/firmware/README.md\`，不要直接从本目录安装。
- Linux 驱动通常使用发行版 firmware 包（如 Debian \`firmware-brcm80211\` 等），
  这些原始容器用于芯片确认、格式比对和排障。
EOF

TARBALL="$OUT.tar.gz"
( cd "$(dirname "$OUT")" && tar -czf "$TARBALL" "$(basename "$OUT")" ) 2>/dev/null || true

say "==> manifest: $MAN"
say "==> README:   $OUT/README.md"
say "==> 打包:     $TARBALL"
say "==> 大小:     $(size_of "$TARBALL")"
