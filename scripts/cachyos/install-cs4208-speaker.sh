#!/usr/bin/env bash
# install-cs4208-speaker.sh — MacBook10,1 内置扬声器修复。
#
# 主线 snd_hda_codec_cs420x 只能让耳机出声；扬声器需要重放 A1534 的 HDA 初始化
# 序列（功放 GPIO + 数字转换器 0x0a）。用 out-of-tree 驱动：
#   https://github.com/leifliddy/macbook12-audio-driver
# 另需 WirePlumber 软件音量（内置扬声器没有可用硬件音量）。
#
# 参考：https://github.com/amonisachicken/omarchy-tricks/blob/main/macbook10-1-cs4208-speaker.md
#
# 内核源码默认从 USTC 镜像下载（macbook12-audio-driver 的 build 脚本会按内核版本取
# linux-<version>.tar.xz）；可用 MACBOOK12_AUDIO_KERNEL_MIRROR 覆盖镜像根地址。
#
# 用法：
#   sudo ./install-cs4208-speaker.sh [--driver-dir DIR] [--dry-run]
# 执行后必须重启。

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DRIVER_DIR="${MACBOOK12_AUDIO_DRIVER_DIR:-/tmp/macbook12-audio-driver}"
KERNEL_MIRROR="${MACBOOK12_AUDIO_KERNEL_MIRROR:-https://mirrors.ustc.edu.cn/kernel.org}"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --driver-dir) DRIVER_DIR="${2:?}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
if [ "$DRY_RUN" -eq 0 ]; then
  command -v dkms >/dev/null || { echo "缺少 dkms：sudo pacman -S --needed dkms base-devel linux-cachyos-headers" >&2; exit 1; }
  [ -d "/lib/modules/$(uname -r)/build" ] || { echo "缺少内核 headers：/lib/modules/$(uname -r)/build" >&2; exit 1; }
fi

if [ ! -x "$DRIVER_DIR/install.cirrus.driver.sh" ]; then
  log "克隆 macbook12-audio-driver 到 $DRIVER_DIR"
  run git clone --depth 1 https://github.com/leifliddy/macbook12-audio-driver.git "$DRIVER_DIR"
fi
if [ "$DRY_RUN" -eq 0 ]; then
  [ -x "$DRIVER_DIR/install.cirrus.driver.sh" ] || { echo "驱动目录不完整：$DRIVER_DIR" >&2; exit 1; }
fi

# 驱动的 prepare.cirrus.driver.sh 默认从 cdn.kernel.org 取内核源码；统一改用 USTC。
PREP="$DRIVER_DIR/prepare.cirrus.driver.sh"
if [ -f "$PREP" ]; then
  if grep -q 'https://cdn.kernel.org/pub/linux/kernel' "$PREP"; then
    log "内核源码镜像切换到 USTC：$KERNEL_MIRROR"
    run sed -i "s|https://cdn.kernel.org/pub/linux/kernel|${KERNEL_MIRROR}/linux/kernel|g" "$PREP"
  fi
else
  [ "$DRY_RUN" -eq 1 ] || warn "找不到 $PREP，无法把内核源码镜像切换到 USTC"
fi

log "安装 CS4208 音频驱动（DKMS，内核源码走 USTC 镜像）"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] (cd $DRIVER_DIR && ./install.cirrus.driver.sh -i)"
else
  ( cd "$DRIVER_DIR" && ./install.cirrus.driver.sh -i )
fi

log "安装 WirePlumber 软件音量配置"
run install -Dm644 \
  "$DRIVER_DIR/contrib/wireplumber/wireplumber.conf.d/51-macbook-cs4208-softvol.conf" \
  /etc/wireplumber/wireplumber.conf.d/51-macbook-cs4208-softvol.conf
# The upstream rule above only matches PCI 00:1f.3 (MacBook9,1/10,1).
# MacBook8,1's HDA controller is 00:1b.0; without a matching rule WirePlumber
# drives the hardware Master, which does not attenuate the internal speaker.
run install -Dm644 \
  "$REPO_DIR/configs/wireplumber/wireplumber.conf.d/51-macbook8-cs4208-softvol.conf" \
  /etc/wireplumber/wireplumber.conf.d/51-macbook8-cs4208-softvol.conf

# Find the actual CS4208 card (MacBook8,1: card1/PCH; card0 is HDMI).
card_index=""
for c in /proc/asound/card[0-9]*; do
  [ -d "$c" ] || continue
  if grep -qs 'Cirrus Logic CS4208' "$c"/codec#*; then
    card_index="${c##*card}"
    break
  fi
done
if [ -z "$card_index" ]; then
  warn "未找到 CS4208 声卡，按 card0 处理"
  card_index=0
else
  log "CS4208 声卡: card$card_index"
fi

log "把硬件增益拉满并持久化"
run amixer -c "$card_index" sset Master 100% unmute || warn "Master 控件设置失败"
run amixer -c "$card_index" sset 'Line Out' 100% unmute || warn "Line Out 控件设置失败"
run alsactl store || warn "alsactl store 失败"

# 留存源码并安装内核升级后的自动重建 hook（由 model.conf 的 AUDIO_REBUILD_HOOK 控制）。
if [ -x "$REPO_DIR/scripts/cachyos/install-audio-rebuild-hook.sh" ]; then
  log "留存驱动源码并安装内核更新自动重建 hook"
  hook_args=(--driver-dir "$DRIVER_DIR")
  [ "$DRY_RUN" -eq 1 ] && hook_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-audio-rebuild-hook.sh" "${hook_args[@]}" \
    || warn "音频重建 hook 安装失败；可稍后重试 install-audio-rebuild-hook.sh"
fi

ok "安装完成；必须重启后新 codec 模块才会加载。"
echo "重启后验证：modinfo -n snd_hda_codec_cs420x（应指向 updates/dkms）"
echo "然后：pactl list cards | grep soft-mixer；paplay 测试音。"
