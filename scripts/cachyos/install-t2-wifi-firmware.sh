#!/usr/bin/env bash
# install-t2-wifi-firmware.sh — 把本仓库备份的 macOS Wi-Fi 固件装进 Linux（T2 机型）。
#
# 为什么需要：T2 机型的 Broadcom 芯片（本机 BCM4355）要 macOS 的固件；
# linux-firmware 里没有，驱动会报 "Direct firmware load failed" 然后
# "Dongle setup failed"，网卡能枚举但扫不到任何 AP。
#
# 本脚本读 <model>/firmware/wifi-map.tsv（macOS 源文件 → Linux 文件名 + sha256），
# 装两套名字：
#   1) apple 变体（t2linux 命名，如 brcmfmac4355c1-pcie.apple,hawaii.bin）
#   2) 无前缀裸名（如 brcmfmac4355c1-pcie.bin）
# 因为实测 CachyOS 7.3.8 的 brcmfmac 只请求裸名，而另一些内核/芯片请求 apple 变体；
# 两套都放最省事，内容相同。
#
# 用法：
#   sudo ./install-t2-wifi-firmware.sh                # 自动按 DMI 找机型目录
#   sudo ./install-t2-wifi-firmware.sh --model macbookair8-2
#   sudo ./install-t2-wifi-firmware.sh --dry-run
#   sudo ./install-t2-wifi-firmware.sh --no-reload    # 不重载 brcmfmac

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

DRY_RUN=0
RELOAD=1
MODEL_SLUG_ARG=""

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --no-reload) RELOAD=0 ;;
    --model) MODEL_SLUG_ARG="${2:?}"; shift ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }

SLUG="${MODEL_SLUG_ARG:-$(model_slug "$(model_id_from_dmi)")}"
MODEL_DIR="$REPO_DIR/models/$SLUG"
MAP="$MODEL_DIR/firmware/wifi-map.tsv"
FW_ROOT="$MODEL_DIR/firmware/macos-only"
DEST="/lib/firmware/brcm"

[ -f "$MAP" ] || { echo "缺少 $MAP（需要 macOS 侧 dump-all-firmware.sh 的产物 + wifi-map.tsv）" >&2; exit 1; }
[ -d "$FW_ROOT" ] || { echo "缺少 $FW_ROOT（全量固件备份，gitignore，仅本机）" >&2; exit 1; }
[ -d "$DEST" ] || { echo "没有 $DEST" >&2; exit 1; }

log "机型 $SLUG：按 wifi-map.tsv 安装固件"
n=0
while IFS=$'\t' read -r role src name sha requested note; do
  # 去空白后跳过空行/注释行/表头
  role="$(printf '%s' "${role:-}" | tr -d '[:space:]')"
  case "$role" in ''|\#*) continue ;; esac
  [ "$role" = "role" ] && continue
  f="$FW_ROOT/$src"
  [ -f "$f" ] || { warn "缺源文件 $src，跳过"; continue; }
  if [ -n "$sha" ] && [ "$sha" != "-" ]; then
    got="$(sha256sum "$f" | awk '{print $1}')"
    [ "$got" = "$sha" ] || { warn "$src 哈希不符（$got != $sha），跳过"; continue; }
  fi
  run install -Dm644 "$f" "$DEST/$name"
  n=$((n + 1))
  # 裸名（驱动实际请求的那个）：只给本机 requested=yes 的四项复制，
  # 避免把 7 个候选 NVRAM 都塞成裸名。qualifier 里可能带点（如 -4.3），用参数展开而不是 sed。
  if [ "$requested" = "yes" ]; then
    ext=".${name##*.}"
    stem="${name%.*}"
    bare="${stem%%.apple,*}$ext"
    if [ "$bare" != "$name" ]; then
      run install -Dm644 "$f" "$DEST/$bare"
      n=$((n + 1))
    fi
  fi
done <"$MAP"

[ "$n" -gt 0 ] || { warn "没有装任何文件"; exit 1; }
ok "已安装 $n 个文件到 $DEST"

if [ "$RELOAD" -eq 1 ]; then
  log "重载 brcmfmac（会短暂影响同一芯片上的蓝牙）"
  run modprobe -r brcmfmac_wcc 2>/dev/null || true
  run modprobe -r brcmfmac 2>/dev/null || true
  sleep 1
  run modprobe brcmfmac || true
  sleep 5
  if [ "$DRY_RUN" -eq 0 ]; then
    if journalctl -k -b --no-pager 2>/dev/null | grep -q "Firmware: BCM"; then
      ok "固件已加载：$(journalctl -k -b --no-pager | grep 'Firmware: BCM' | tail -1 | sed 's/.*Firmware: /Firmware: /')"
    else
      warn "dmesg 里没看到 Firmware: BCM —— 看 journalctl -k --grep=brcmfmac"
    fi
    iw dev 2>/dev/null | grep -q "Interface" && ok "无线接口已出现" || warn "还没有无线接口"
  fi
fi

echo "下一步：NetworkManager 用 iwd 后端（models/<slug>/config/NetworkManager/wifi_backend.conf，bootstrap 会装）"
