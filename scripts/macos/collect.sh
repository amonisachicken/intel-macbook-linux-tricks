#!/bin/bash
# collect.sh — 在 macOS 上采集"装 Linux 前需要知道"的硬件信息。
#
# 用法（在 Mac 上）：
#   bash collect.sh [输出目录]
# 用法（从 Linux 经由 ssh，推荐）：
#   ssh apple@MacBook-Pro.local "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh
#   scp -r apple@MacBook-Pro.local:/tmp/mac-hw.tar.gz hardware/
#
# 输出：<目录>/raw/*.{json,txt} 原始数据 + <目录>/summary.md 人读摘要 + <目录>.tar.gz
#
# 设计约束：macOS 自带 bash 只有 3.2，勿用关联数组/mapfile；不依赖 Homebrew；
# 全部信息均为普通用户可读，无需 sudo。

set -u

OUT="${1:-$HOME/macbook-hardware-$(date +%Y%m%d-%H%M%S)}"
RAW="$OUT/raw"
mkdir -p "$RAW" || exit 1

MODEL="$(sysctl -n hw.model 2>/dev/null)"
SERIAL="$(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Serial Number \(system\)/ {print $2; exit}')"
[ -z "$SERIAL" ] && SERIAL="unknown"

say() { printf '%s\n' "$*"; }
run() { # run <filename> <cmd...>
  local f="$1"; shift
  "$@" >"$RAW/$f" 2>&1 || true
}

say "==> 采集 $MODEL 硬件信息 -> $OUT"

# ---------------------------------------------------------------- 原始数据
run hardware.txt        system_profiler SPHardwareDataType
run hardware.json       system_profiler -json SPHardwareDataType
run display.txt         system_profiler SPDisplaysDataType
run display.json        system_profiler -json SPDisplaysDataType
run wifi.txt            system_profiler SPAirPortDataType
run wifi.json           system_profiler -json SPAirPortDataType
run bluetooth.txt       system_profiler SPBluetoothDataType
run bluetooth.json      system_profiler -json SPBluetoothDataType
run audio.txt           system_profiler SPAudioDataType
run audio.json          system_profiler -json SPAudioDataType
run camera.txt          system_profiler SPCameraDataType
run nvme.txt            system_profiler SPNVMeDataType
run nvme.json           system_profiler -json SPNVMeDataType
run power.txt           system_profiler SPPowerDataType
run power.json          system_profiler -json SPPowerDataType
run usb.txt             system_profiler SPUSBDataType
run thunderbolt.txt     system_profiler SPThunderboltDataType
run ibridge.txt         system_profiler SPiBridgeDataType
run storage.txt         system_profiler SPStorageDataType
run ioreg-pci.txt       ioreg -r -c IOPCIDevice -l -w0
run ioreg-smc.txt       ioreg -c AppleSMC -l -w0
run kexts.txt           kextstat
run hda.txt             sh -c 'ioreg -l -w0 2>/dev/null | grep -iE "layout-id|IOHDACodecVendorID|IOHDACodecRevisionID|IOHDACodecFunctionSubsystemID"'
run camera-kext.txt     sh -c 'ls -laR /System/Library/Extensions/AppleCameraInterface.kext 2>/dev/null'
run pmset-batt.txt      pmset -g batt
run pmset-custom.txt    pmset -g custom
run diskutil-list.txt   diskutil list
run diskutil-apfs.txt   diskutil apfs list
run csrutil.txt         csrutil status
run filevault.txt       fdesetup status
run nvram.txt           nvram -p
run sw_vers.txt         sw_vers
run sysctl-hw.txt       sysctl hw.memsize hw.ncpu hw.cpufrequency machdep.cpu.brand_string

# EFI 分区容量（Apple 标配约 200–315 MB，视机型；装 Linux 前要确认余量）
EFI_DEV="$(diskutil list 2>/dev/null | awk '/EFI EFI/ {print $NF; exit}')"
if [ -n "$EFI_DEV" ]; then
  run efi.txt diskutil info "$EFI_DEV"
fi

# ---------------------------------------------------------------- 摘要
AUDIO_SUMMARY="$(awk -F': ' '/Codec|Vendor Product ID/ {print $2; exit}' "$RAW/audio.txt" 2>/dev/null)"
if [ -z "$AUDIO_SUMMARY" ]; then
  # 旧 macOS 的 SPAudioDataType 没有 codec 字段；从 ioreg 的 HDA 节点补。
  AUDIO_DEC="$(awk -F'= ' '/"IOHDACodecVendorID" = / {print $2; exit}' "$RAW/hda.txt" 2>/dev/null | tr -d ' ')"
  if [ -n "$AUDIO_DEC" ]; then
    AUDIO_HEX="$(printf '%08x' "$AUDIO_DEC" 2>/dev/null)"
    AUDIO_VENDOR="${AUDIO_HEX:0:4}"
    AUDIO_DEVICE="$(printf '%s' "${AUDIO_HEX:4:4}" | tr 'a-f' 'A-F')"
    case "$AUDIO_VENDOR" in
      1013) AUDIO_SUMMARY="CS$AUDIO_DEVICE" ;;
      10ec) AUDIO_SUMMARY="ALC$AUDIO_DEVICE" ;;
      11d4) AUDIO_SUMMARY="AD$AUDIO_DEVICE" ;;
      14f1) AUDIO_SUMMARY="CX$AUDIO_DEVICE" ;;
      *)    AUDIO_SUMMARY="0x$AUDIO_HEX" ;;
    esac
  fi
fi

{
  echo "# Mac 硬件摘要（collect.sh 生成）"
  echo
  echo "- 生成时间：$(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "- 机型：${MODEL}"
  echo "- 序列号：${SERIAL:0:4}****${SERIAL: -4}（已脱敏）"
  echo
  echo "## 关键结论"
  echo
  echo '```'
  say "机型: $MODEL"
  say "CPU:  $(sysctl -n machdep.cpu.brand_string 2>/dev/null)"
  say "内存: $(( $(sysctl -n hw.memsize 2>/dev/null) / 1024 / 1024 / 1024 )) GiB"
  say "macOS: $(sw_vers -productVersion 2>/dev/null) ($(sw_vers -buildVersion 2>/dev/null))"
  say "SIP: $(csrutil status 2>/dev/null)"
  say "FileVault: $(fdesetup status 2>/dev/null)"
  echo "PCI 设备（IOName）:"
  awk '/"IOName" = "pci[0-9a-f]+,/ {gsub(/.*= "/,""); gsub(/".*/,""); print "  - " $0}' "$RAW/ioreg-pci.txt" 2>/dev/null | sort -u
  echo
  echo "Wi-Fi: $(awk -F': ' '/Chipset:|Card Type:/ {print $2; exit}' "$RAW/wifi.txt" 2>/dev/null)"
  echo "蓝牙:  $(awk -F': ' '/Chipset:/ {print $2; exit}' "$RAW/bluetooth.txt" 2>/dev/null)"
  echo "音频:  $AUDIO_SUMMARY"
  echo "摄像头: $(awk -F': ' '/Model ID:/ {print $2; exit}' "$RAW/camera.txt" 2>/dev/null)"
  echo '```'
} > "$OUT/summary.md"

# ---------------------------------------------------------------- 打包
TARBALL="$OUT.tar.gz"
( cd "$(dirname "$OUT")" && tar -czf "$TARBALL" "$(basename "$OUT")" ) 2>/dev/null || true

say "==> 摘要: $OUT/summary.md"
say "==> 打包: $TARBALL"
say "==> 下一步: bash extract-firmware.sh <输出目录>   （再执行固件排查）"
