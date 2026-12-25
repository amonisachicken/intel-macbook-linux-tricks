#!/usr/bin/env bash
# bootstrap.sh — 在 CachyOS/Arch 上应用 MacBook 配置（幂等，可重复执行）。
#
# 配置来源分两层：
#   1. configs/                 所有 Intel Mac 通用
#   2. models/<slug>/config/    仅该机型（slug 由 DMI product_name 推导）
#
# 用法：
#   sudo ./bootstrap.sh                     # 安全项：蓝牙、Wi-Fi 省电、服务
#   sudo ./bootstrap.sh --audio             # 额外编译该机型的音频驱动（MacBookPro14,1 走带补丁的 DKMS 脚本）
#   sudo ./bootstrap.sh --power tlp         # 额外启用 TLP（会禁用 power-profiles-daemon）
#   sudo ./bootstrap.sh --keyd              # 额外安装并配置 keyd（Cmd<->Ctrl）
#   sudo ./bootstrap.sh --desktop pantheon  # 安装 Pantheon 桌面与缓存外观组件
#   sudo ./bootstrap.sh --with-pantheon-indicators  # 保留 Pantheon 自带网络/蓝牙指示器（默认隐藏，只留 blueman/nm-applet）
#   sudo ./bootstrap.sh --no-spark-store    # 不安装星火商店（默认安装）
#   sudo ./bootstrap.sh --no-windows-fonts  # 不注入 Windows 字体（默认注入）
#   sudo ./bootstrap.sh --no-wallpapers     # 不注入 macOS 壁纸（默认注入）
#   sudo ./bootstrap.sh --no-win7games      # 不装 Windows 7 小游戏（默认安装）
#   sudo ./bootstrap.sh --no-wine-games     # 不装 PvZ/愤怒的小鸟/水果忍者（默认安装；model.conf 可用 WINE_GAMES 限定子集）
#   sudo ./bootstrap.sh --no-camera        # 不装 FaceTime HD 摄像头驱动（机型支持时默认安装）
#   sudo ./bootstrap.sh --no-pwas           # 不装 PWA 应用（默认安装）
#   sudo ./bootstrap.sh --no-apps           # 不装基础应用包（默认安装）
#   sudo ./bootstrap.sh --no-ai-apps        # 不装 ChatGPT/Claude/Cursor/Antigravity/WorkBuddy（默认安装）
#   sudo ./bootstrap.sh --no-cli-tools      # 不装 htop/bottom/nvim/nethogs/tmux/bat，也不注入 nvim 配置
#   sudo ./bootstrap.sh --no-terminal       # 不装 Maple Mono NF CN 字体、不同步 Alacritty 配置（Pantheon 终端本来就不动）
#   sudo ./bootstrap.sh --no-ustc           # 不切换 pacman 源到 USTC（默认切换）
#   sudo ./bootstrap.sh --no-fan            # 不安装/启用 mbpfan（机型需要风扇控制时）
#   sudo ./bootstrap.sh --no-tmp-disk       # 保留 tmpfs /tmp；默认所有机型都重定向到 /var/tmp
#   sudo ./bootstrap.sh --no-ntp            # 不配置国内 NTP（默认配置）
#   sudo ./bootstrap.sh --no-dns            # 不锁定全局 DNS（默认锁定）
#   sudo ./bootstrap.sh --s2idle            # 把 Limine 首选睡眠模式设为 s2idle
#   sudo ./bootstrap.sh --deep-sleep       # 设为 deep S3（MacBookPro14,1 默认）
#   sudo ./bootstrap.sh --no-sleep-hooks   # 不安装 thunderbolt/brcmfmac/applespi 睡眠 hook
#   sudo ./bootstrap.sh --thunderbolt-sleep-hook  # 兼容旧参数：安装全部睡眠 hook
#   sudo ./bootstrap.sh --model macbookpro14-1   # 手动指定机型目录（调试/交叉配置）
#   sudo ./bootstrap.sh --list              # 列出已登记机型
#   sudo ./bootstrap.sh --dry-run           # 只打印
#   BOOTSTRAP_NO_INHIBIT=1 sudo ./bootstrap.sh  # 关闭 bootstrap 全程防休眠（默认开启）
#
# 设计原则：
#   * 默认不做破坏性操作；改动前备份 .bak.<时间戳>。
#   * 不碰引导器、不碰分区、不卸载发行版自带包。
#   * T2 机型走"受限模式"：只应用通用层，音频/风扇/摄像头/睡眠 hook 交给 t2linux（见 docs/17-t2.md）。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

DRY_RUN=0
WITH_AUDIO=0
WITH_KEYD=0
POWER="none"
DESKTOP="none"
WITH_PANTHEON_INDICATORS=0
WITH_SPARK_STORE=1
WITH_WIN_FONTS=1
WITH_WALLPAPERS=1
WITH_WIN7GAMES=1
WITH_WINE_GAMES=1
WITH_CAMERA=1
WITH_PWAS=1
WITH_APPS=1
WITH_AI_APPS=1
WITH_CLI_TOOLS=1
WITH_TERMINAL=1
WITH_USTC=1
WITH_FAN=1
WITH_TMP_DISK=1
WITH_NTP=1
WITH_DNS=1
CLI_SLEEP_MODE=""
CLI_SLEEP_HOOKS=""
MODEL_OVERRIDE=""

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --audio)   WITH_AUDIO=1 ;;
    --keyd)    WITH_KEYD=1 ;;
    --power)   POWER="${2:-none}"; shift ;;
    --desktop) DESKTOP="${2:-none}"; shift ;;
    --with-pantheon-indicators) WITH_PANTHEON_INDICATORS=1 ;;
    --no-spark-store) WITH_SPARK_STORE=0 ;;
    --no-windows-fonts) WITH_WIN_FONTS=0 ;;
    --no-wallpapers) WITH_WALLPAPERS=0 ;;
    --no-win7games) WITH_WIN7GAMES=0 ;;
    --no-wine-games) WITH_WINE_GAMES=0 ;;
    --no-camera) WITH_CAMERA=0 ;;
    --no-pwas) WITH_PWAS=0 ;;
    --no-apps) WITH_APPS=0 ;;
    --no-ai-apps) WITH_AI_APPS=0 ;;
    --no-cli-tools) WITH_CLI_TOOLS=0 ;;
    --no-terminal) WITH_TERMINAL=0 ;;
    --no-ustc) WITH_USTC=0 ;;
    --no-fan)  WITH_FAN=0 ;;
    --no-tmp-disk) WITH_TMP_DISK=0 ;;
    --no-ntp) WITH_NTP=0 ;;
    --no-dns) WITH_DNS=0 ;;
    --s2idle) CLI_SLEEP_MODE="s2idle" ;;
    --deep-sleep) CLI_SLEEP_MODE="deep" ;;
    --no-sleep-hooks) CLI_SLEEP_HOOKS="0" ;;
    --thunderbolt-sleep-hook) CLI_SLEEP_HOOKS="all" ;;
    --model)   MODEL_OVERRIDE="${2:-}"; shift ;;
    --list)    list_models "$REPO_DIR"; exit 0 ;;
    -h|--help) sed -n '2,50p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
run()  {
  if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; return 0; fi
  "$@"
}

# ---------------------------------------------------------------- 基础检查
[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
. /etc/os-release
case "${ID:-}${ID_LIKE:-}" in
  *arch*|*cachyos*) : ;;
  *) echo "此脚本面向 CachyOS/Arch，当前: ${PRETTY_NAME:-unknown}" >&2; exit 1 ;;
esac

MODEL_ID="${MODEL_OVERRIDE:-$(model_id_from_dmi)}"
MODEL_SLUG="$(model_slug "$MODEL_ID")"
MODEL_DIR="$REPO_DIR/models/$MODEL_SLUG"
MODEL_KNOWN=0
if [ -f "$MODEL_DIR/model.conf" ]; then
  . "$MODEL_DIR/model.conf"
  MODEL_KNOWN=1
else
  warn "未登记机型：$MODEL_ID（期望目录 models/$MODEL_SLUG）"
  warn "将只应用通用配置；可运行 ./scripts/new-model.sh \"$MODEL_ID\" 建立机型目录"
fi

# ---------------------------------------------------------------- 防休眠
# bootstrap 可能持续十几分钟到几十分钟；下载/编译/安装期间合盖或系统空闲会 sleep，
# 导致远程 SSH 会话中断、包事务或 DKMS 编译被腰斩。这里在 bootstrap 全程持有
# systemd sleep/idle inhibitor；正常退出或脚本被杀后（最多 5 秒）自动释放。
# 对所有机型生效；BOOTSTRAP_NO_INHIBIT=1 可显式关闭。
INHIBIT_PID=""
cleanup_inhibit() {
  if [ -n "${INHIBIT_PID:-}" ]; then
    kill "$INHIBIT_PID" 2>/dev/null || true
    INHIBIT_PID=""
  fi
}
trap cleanup_inhibit EXIT
trap 'cleanup_inhibit; exit 130' INT
trap 'cleanup_inhibit; exit 143' TERM
if [ "${DRY_RUN:-0}" -eq 0 ] \
   && [ "${BOOTSTRAP_NO_INHIBIT:-0}" != "1" ] \
   && command -v systemd-inhibit >/dev/null 2>&1; then
  systemd-inhibit --what=sleep:idle --who=macbook-revived-bootstrap \
    --why="macbook-revived bootstrap is running" --mode=block \
    sh -c 'while kill -0 "$1" 2>/dev/null; do sleep 5; done' sh "$$" \
    >/dev/null 2>&1 &
  INHIBIT_PID=$!
  sleep 0.2
  if kill -0 "$INHIBIT_PID" 2>/dev/null; then
    log "已启用防休眠：systemd-inhibit sleep:idle（bootstrap 全程）"
  else
    warn "未能启用防休眠；bootstrap 期间可能被系统 sleep 中断"
  fi
fi

# 机型默认睡眠配置，可被命令行覆盖。
SLEEP_MODE="${SLEEP_MODE:-}"
SLEEP_HOOKS="${SLEEP_HOOKS:-0}"
# 机型可用 WINE_GAMES 限定要装的 Wine 游戏（空格分隔）；未设置时装全部四个。
WINE_GAMES="${WINE_GAMES:-}"
[ -n "$CLI_SLEEP_MODE" ] && SLEEP_MODE="$CLI_SLEEP_MODE"
[ -n "$CLI_SLEEP_HOOKS" ] && SLEEP_HOOKS="$CLI_SLEEP_HOOKS"

# T2 机型（docs/17-t2.md）：通用层（镜像源/NTP/DNS/桌面/应用/挂载）照常可用，
# 但机型层里的 applespi、8250_dw 蓝牙、mbpfan、CS8409/CS4208 音频、facetimehd、
# 以及三个睡眠 hook 全部不适用 —— 这些由 t2linux 的 t2bce / t2fanrd / t2 音频栈负责。
T2_MODE=0
T2_FAN_WANTED=0
if [ "${T2:-no}" = "yes" ]; then
  T2_MODE=1
  warn "T2 机型（$MODEL_ID）：进入受限模式，只应用通用层；见 docs/17-t2.md"
  if [ "$WITH_AUDIO" -eq 1 ]; then
    warn "T2 音频不是 CS8409/CS4208，忽略 --audio；请用 t2-better-audio 或 apple-t2-audio-config"
  fi
  if [ "$WITH_FAN" -eq 1 ]; then
    warn "T2 风扇用 t2fanrd 而不是 mbpfan：跳过风扇安装"
  fi
  if [ "$WITH_CAMERA" -eq 1 ]; then
    warn "T2 摄像头是 t2bce 暴露的 UVC：跳过 facetimehd 安装"
  fi
  if [ "$SLEEP_HOOKS" != "0" ]; then
    warn "thunderbolt/brcmfmac/applespi 睡眠 hook 都是非 T2 机型的：跳过"
  fi
  T2_FAN_WANTED=$WITH_FAN
  WITH_AUDIO=0
  WITH_FAN=0
  WITH_CAMERA=0
  SLEEP_MODE=""
  SLEEP_HOOKS="0"
fi

VENDOR="$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo unknown)"
[ "$VENDOR" = "Apple Inc." ] || warn "非 Apple 机器（$VENDOR），仍继续，但多数配置不会生效"

log "机型 ${MODEL_NAME:-$MODEL_ID}（$MODEL_SLUG）"
[ "$MODEL_KNOWN" -eq 1 ] && ok "模型目录: models/$MODEL_SLUG"
if [ "$MODEL_KNOWN" -eq 1 ] && [ -x "$REPO_DIR/scripts/check-model.sh" ]; then
  if ! "$REPO_DIR/scripts/check-model.sh" --quiet --path "$MODEL_DIR" >/dev/null 2>&1; then
    warn "model.conf 自检未通过：./scripts/check-model.sh $MODEL_SLUG"
  fi
fi

# ---------------------------------------------------------------- T2 专属动作
# 顺序：内核参数（s2idle/IOMMU）→ macOS Wi-Fi 固件 → 风扇曲线（若内核支持）。
# 三个脚本都是幂等的，各自带 --dry-run。
if [ "$T2_MODE" -eq 1 ]; then
  t2a=()
  [ "$DRY_RUN" -eq 1 ] && t2a+=(--dry-run)
  log "T2：内核参数（s2idle / intel_iommu / pm_async）"
  "$REPO_DIR/scripts/cachyos/apply-t2-kernel-params.sh" "${t2a[@]}" || warn "T2 内核参数写入失败；重启前手工确认 /etc/default/limine"

  if [ -d "$MODEL_DIR/firmware/macos-only" ]; then
    log "T2：安装 macOS Wi-Fi 固件（apple 变体 + 裸名）"
    wfa=(--model "$MODEL_SLUG")
    [ "$DRY_RUN" -eq 1 ] && wfa+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-t2-wifi-firmware.sh" "${wfa[@]}" || warn "T2 Wi-Fi 固件安装失败"
  else
    warn "没有 models/$MODEL_SLUG/firmware/macos-only：跳过 Wi-Fi 固件（先在 macOS 上跑 scripts/macos/dump-all-firmware.sh）"
  fi

  # T2 的睡眠坑：thunderbolt(NHI) 与 Titan Ridge USB4(06:00.0) 的 resume 失败
  # 会让机器"难以唤醒"。装这两个 hook（applespi/brcmfmac 的仍然不要）。
  log "T2：安装睡眠 hook（thunderbolt-unload + t2-usb4-unbind）"
  ha=()
  [ "$DRY_RUN" -eq 1 ] && ha+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-thunderbolt-sleep-hook.sh" "${ha[@]}" || warn "thunderbolt 睡眠 hook 安装失败"
  "$REPO_DIR/scripts/cachyos/install-t2-usb4-sleep-hook.sh" "${ha[@]}" || warn "USB4 睡眠 hook 安装失败"

  if [ "$T2_FAN_WANTED" -eq 1 ] && [ "${FAN_DRIVER:-}" = "t2-macsmc" ]; then
    log "T2：风扇曲线（macsmc fan1_target）"
    fa=()
    [ "$DRY_RUN" -eq 1 ] && fa+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-t2-fan.sh" "${fa[@]}" || warn "T2 风扇曲线安装失败"
  fi
fi

# ---------------------------------------------------------------- 镜像源
if [ "$WITH_USTC" -eq 1 ]; then
  log "切换 pacman 源到 USTC（Arch + CachyOS）"
  ustc_args=()
  [ "$DRY_RUN" -eq 1 ] && ustc_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/use-ustc-mirrors.sh" "${ustc_args[@]}" || warn "USTC 源切换失败，继续使用现有源"
fi

# ---------------------------------------------------------------- 终端（字体 + Alacritty）
# 所有机型默认：装 Maple Mono NF CN（16 字重，系统级）并同步 ~/.config/alacritty。
# Pantheon 终端（io.elementary.terminal）刻意不碰。
if [ "$WITH_TERMINAL" -eq 1 ]; then
  if [ -n "${SUDO_USER:-}" ]; then
    log "安装终端字体（Maple Mono NF CN）与 Alacritty 配置"
    term_args=(--user "$SUDO_USER")
    [ "$DRY_RUN" -eq 1 ] && term_args+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-terminal.sh" "${term_args[@]}" \
      || warn "终端字体/Alacritty 同步失败；可稍后重跑 install-terminal.sh"
  else
    warn "未识别用户，跳过终端字体/Alacritty"
  fi
fi

# ---------------------------------------------------------------- 快照
if command -v snapper >/dev/null 2>&1 && snapper -c root list >/dev/null 2>&1; then
  log "创建 btrfs 快照（回滚点）"
  run snapper -c root create -d "pre-macbook-bootstrap $(date +%Y%m%d-%H%M%S)" --userdata "reason=bootstrap" || \
    warn "快照失败，继续（请自行确保有回滚手段）"
else
  warn "未检测到可用的 snapper 配置，跳过快照"
fi

# ---------------------------------------------------------------- 包
log "安装基础包"
run pacman -S --needed --noconfirm bluez bluez-utils thermald iw brightnessctl bolt

# thermald 负责持续负载下的 CPU 热保护；PPD 管 profile/EPP，mbpfan 管风扇。
log "启用 thermald"
run systemctl enable --now thermald

# ---------------------------------------------------------------- 时间同步（全机型）
if [ "$WITH_NTP" -eq 1 ]; then
  log "配置国内 NTP（systemd-timesyncd）"
  ntp_args=()
  [ "$DRY_RUN" -eq 1 ] && ntp_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/configure-ntp.sh" "${ntp_args[@]}" || warn "NTP 配置失败，继续"
else
  warn "已按 --no-ntp 跳过国内 NTP 配置"
fi

# ---------------------------------------------------------------- 命令行工具 + Neovim
if [ "$WITH_CLI_TOOLS" -eq 1 ]; then
  if [ -n "${SUDO_USER:-}" ]; then
    log "安装命令行工具与 nvim 配置"
    cli_args=(--user "$SUDO_USER")
    [ "$DRY_RUN" -eq 1 ] && cli_args+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-cli-tools.sh" "${cli_args[@]}" \
      || warn "命令行工具/nvim 注入失败；可稍后重试 install-cli-tools.sh"
  else
    warn "未识别用户，跳过程序/nvim 注入"
  fi
fi

# 所有机型默认把 /tmp 绑到磁盘 /var/tmp（8 GB 机型尤其必要）：
# tmpfs 只有约 3.9G，星火装 WPS 这类 4G+ 大包会 ENOSPC。
if [ "$WITH_TMP_DISK" -eq 1 ]; then
  log "把 /tmp 重定向到磁盘 /var/tmp"
  tmp_args=()
  [ "$DRY_RUN" -eq 1 ] && tmp_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/redirect-tmp.sh" "${tmp_args[@]}" || warn "重定向 /tmp 失败，继续"
else
  warn "已按 --no-tmp-disk 保留 tmpfs /tmp"
fi

if [ -n "$SLEEP_MODE" ]; then
  log "把 Limine 首选睡眠模式设为 $SLEEP_MODE"
  tmp_args=("$SLEEP_MODE")
  [ "$DRY_RUN" -eq 1 ] && tmp_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/set-mem-sleep.sh" "${tmp_args[@]}" || warn "设置睡眠模式失败，继续"
fi

# 某些机型（MacBookPro12,1）开盖状态下 deep S3 会被 LID0 立刻唤醒；
# 由 model.conf 的 SLEEP_LID_WAKE="off" 明确开启，默认不改变盖子唤醒行为。
if [ "${SLEEP_LID_WAKE:-}" = "off" ]; then
  log "关闭 LID0 唤醒源（避免 deep 睡眠后被立刻唤醒）"
  lid_args=()
  [ "$DRY_RUN" -eq 1 ] && lid_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-lid0-wakeoff.sh" "${lid_args[@]}" \
    || warn "LID0 唤醒关闭失败；deep 睡眠可能立刻醒来"
fi

if [ "$SLEEP_HOOKS" != "0" ]; then
  log "安装睡眠钩子（thunderbolt + brcmfmac）"
  tb_args=()
  [ "$DRY_RUN" -eq 1 ] && tb_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-thunderbolt-sleep-hook.sh" "${tb_args[@]}" || warn "安装 Thunderbolt 钩子失败，继续"
  "$REPO_DIR/scripts/cachyos/install-brcmfmac-sleep-hook.sh" "${tb_args[@]}" || warn "安装 brcmfmac 钩子失败，继续"
  if [ "${BRCMFMAC_S2IDLE_RELOAD:-no}" = "yes" ] || [ "${SLEEP_WIFI_RELOAD:-}" = "s2idle" ]; then
    "$REPO_DIR/scripts/cachyos/install-brcmfmac-s2idle-reload.sh" "${tb_args[@]}" || warn "安装 brcmfmac s2idle 重载钩子失败，继续"
  fi
  "$REPO_DIR/scripts/cachyos/install-applespi-sleep-hook.sh" "${tb_args[@]}" || warn "安装 applespi 钩子失败，继续"
elif [ "$SLEEP_MODE" = "deep" ]; then
  warn "deep 模式未安装睡眠 hook；BCM4350 可能在恢复后失联"
fi

# MacBook8,1 / 9,1 / 10,1：NVMe 路径 D3cold 导致 resume 后根文件系统只读。
# MacBook8,1: 03:00.0 / 00:1c.4；MacBook9,1/10,1: 01:00.0 / 00:1c.0。
# 这是机型级修复，不随 --no-sleep-hooks 关闭。
if [ "$MODEL_SLUG" = "macbook10-1" ] || [ "$MODEL_SLUG" = "macbook9-1" ] || [ "$MODEL_SLUG" = "macbook8-1" ]; then
  d3_args=()
  [ "$DRY_RUN" -eq 1 ] && d3_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-macbook10-d3cold.sh" "${d3_args[@]}" \
    || warn "MacBook8,1/9,1/10,1 D3cold 修复安装失败，睡眠可能不可靠"
fi

# Limine：顶层 direct 条目 + 两个维护钩子（initramfs 重建后刷新 BLAKE2b 哈希）。
if [ -f "$REPO_DIR/scripts/cachyos/install-limine-default.sh" ]; then
  limine_args=()
  [ "$DRY_RUN" -eq 1 ] && limine_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-limine-default.sh" "${limine_args[@]}" \
    || warn "Limine direct 默认项安装失败；重启可能停在子菜单，可稍后重试"
fi

install_aur() { # install_aur <pkg>
  if command -v paru >/dev/null 2>&1; then
    run paru -S --needed --noconfirm "$1"
  elif command -v yay >/dev/null 2>&1; then
    run yay -S --needed --noconfirm "$1"
  else
    warn "没有 paru/yay，无法安装 AUR 包 $1；请手动安装后重跑"
    return 1
  fi
}

backup() {
  [ -e "$1" ] || return 0
  [ "$DRY_RUN" -eq 1 ] && { printf '    [dry-run] backup %s\n' "$1"; return 0; }
  cp -a "$1" "$1.bak.$(date +%Y%m%d-%H%M%S)"
}

# ---------------------------------------------------------------- 配置分发
# 目录名 -> 系统目标目录
declare -A CONFIG_TARGETS=(
  [modules-load.d]="/etc/modules-load.d"
  [modprobe.d]="/etc/modprobe.d"
  [sysctl.d]="/etc/sysctl.d"
  [keyd]="/etc/keyd"
  [NetworkManager]="/etc/NetworkManager/conf.d"
  [systemd]="/etc/systemd"
  [tlp.d]="/etc/tlp.d"
  [udev.rules]="/etc/udev/rules.d"
)

apply_tree() { # apply_tree <源目录> <标签>
  local src="$1" tag="$2" sub f dst
  [ -d "$src" ] || return 0
  for sub in "${!CONFIG_TARGETS[@]}"; do
    [ -d "$src/$sub" ] || continue
    for f in "$src/$sub"/*; do
      [ -f "$f" ] || continue
      dst="${CONFIG_TARGETS[$sub]}/$(basename "$f")"
      run install -Dm644 "$f" "$dst"
      printf '    %-8s %s\n' "$tag" "$dst"
    done
  done
  if [ -f "$src/mbpfan.conf" ]; then
    run install -Dm644 "$src/mbpfan.conf" /etc/mbpfan.conf
    printf '    %-8s %s\n' "$tag" /etc/mbpfan.conf
  fi
}

log "应用通用配置（configs/）"
apply_tree "$REPO_DIR/configs" "shared"

if [ "$MODEL_KNOWN" -eq 1 ]; then
  log "应用机型配置（models/$MODEL_SLUG/config）"
  apply_tree "$MODEL_DIR/config" "model"
fi

# ---------------------------------------------------------------- 全局 DNS（全机型）
if [ "$WITH_DNS" -eq 1 ]; then
  log "锁定全局 DNS 为 180.76.76.76 / 8.8.8.8"
  dns_args=()
  [ "$DRY_RUN" -eq 1 ] && dns_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/configure-dns.sh" "${dns_args[@]}" || warn "全局 DNS 配置失败，继续"
else
  warn "已按 --no-dns 跳过全局 DNS 锁定"
fi

# ---------------------------------------------------------------- 蓝牙
log "配置蓝牙"
if [ -f /etc/modprobe.d/blacklist-serial.conf ] && grep -qE '^\s*(blacklist|install)\s+8250_dw' /etc/modprobe.d/blacklist-serial.conf; then
  warn "发现会禁用 8250_dw 的 blacklist-serial.conf，备份并移除相关行"
  backup /etc/modprobe.d/blacklist-serial.conf
  if [ "$DRY_RUN" -eq 0 ]; then
    sed -i -E '/^\s*(blacklist|install)\s+8250_dw/d' /etc/modprobe.d/blacklist-serial.conf
  fi
fi

# 机型没给 modules-load 时，按 BT_TRANSPORT 兜底（UART 蓝牙需要 8250_dw）
BT_ML_SRC=""
for _d in "$MODEL_DIR/config/modules-load.d" "$REPO_DIR/configs/modules-load.d"; do
  [ -d "$_d" ] && ls "$_d"/* >/dev/null 2>&1 && { BT_ML_SRC="$_d"; break; }
done
# T2 的蓝牙不是 8250_dw/hci_uart 那条路（芯片由 t2bce/T2 侧管理），别给 T2 写这个兜底。
if [ "$T2_MODE" -eq 1 ]; then
  : # 不写 modules-load；t2linux 侧自行处理
elif [ "${BT_TRANSPORT:-}" = "uart" ] && [ -z "$BT_ML_SRC" ]; then
  warn "机型未提供 modules-load 配置，按 UART 蓝牙写入 8250_dw/hci_uart"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] 写 /etc/modules-load.d/apple-bluetooth.conf"
  else
    printf '8250_dw\nhci_uart\n' >/etc/modules-load.d/apple-bluetooth.conf
  fi
fi

run systemctl enable --now bluetooth.service

if [ -e /lib/firmware/brcm/BCM.hcd ]; then
  warn "检测到 /lib/firmware/brcm/BCM.hcd：BCM4350C0 用内置 ROM，若蓝牙异常请删除并重启"
fi

# MacBook12 的 BCM4350C0 在部分内核上需要 hci_bcm 补丁；驱动源码和 hook 一起安装。
if [ "$MODEL_KNOWN" -eq 1 ] && [ "${BT_DRIVER:-}" = "macbook12-bluetooth-driver" ]; then
  log "安装 MacBook12 蓝牙 hci_bcm/hci_uart 驱动（DKMS）"
  run pacman -S --needed --noconfirm dkms base-devel wget
  bt_args=(--model "$MODEL_SLUG")
  [ "$DRY_RUN" -eq 1 ] && bt_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-macbook12-bluetooth.sh" "${bt_args[@]}" \
    || warn "蓝牙驱动安装失败；可稍后重试 install-macbook12-bluetooth.sh"
fi

# MacBook8,1：BCM4350C0 经 LPSS UART，需要 DSDT 覆盖 + macbook81-bt DKMS + 冷启动服务
# （见 models/macbook8-1/bluetooth/README.md）。
if [ "$MODEL_KNOWN" -eq 1 ] && [ "${BT_FIX:-}" = "macbook81-bluetooth" ]; then
  log "安装 MacBook8,1 蓝牙修复（DSDT 覆盖 / DKMS / 冷启动服务 / UART mux）"
  bt81_args=()
  [ "$DRY_RUN" -eq 1 ] && bt81_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-macbook81-bluetooth.sh" "${bt81_args[@]}" \
    || warn "MacBook8,1 蓝牙修复安装失败；可稍后重试 install-macbook81-bluetooth.sh"
fi

# Apple USB Broadcom 蓝牙（05ac:8290/8294，BCM20703A1/A2）：温重启后芯片可能仍在供电，
# btusb 首次 HCI reset 超时（BCM: Reset failed (-110)）。启动/恢复时如无控制器，
# 对相应 xHCI 端口断电再上电。没有该 USB 设备的机器运行时会自动 no-op。
case "${BT_CHIP:-}" in
  BCM20703*) BT_NEEDS_USB_RECOVER=1 ;;
  *) BT_NEEDS_USB_RECOVER=0 ;;
esac
if [ "$T2_MODE" -eq 0 ] && [ "${BT_TRANSPORT:-}" = "usb" ] && [ "$BT_NEEDS_USB_RECOVER" -eq 1 ]; then
  log "安装 Apple USB 蓝牙温重启恢复（05ac:8290/8294）"
  btr_args=()
  [ "$DRY_RUN" -eq 1 ] && btr_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-apple-bt-recover.sh" "${btr_args[@]}" \
    || warn "Apple USB 蓝牙恢复安装失败；温重启后可能没有控制器"
fi

# ---------------------------------------------------------------- Wi-Fi
log "关闭 Wi-Fi 省电（NetworkManager）"
if [ "$DRY_RUN" -eq 0 ] && systemctl is-active --quiet NetworkManager; then
  systemctl reload NetworkManager || warn "NetworkManager reload 失败"
fi

# ---------------------------------------------------------------- 电源/风扇
if [ "$POWER" = "tlp" ]; then
  log "启用 TLP"
  run pacman -S --needed --noconfirm tlp
  if systemctl is-enabled --quiet power-profiles-daemon 2>/dev/null; then
    warn "禁用 power-profiles-daemon（与 TLP 冲突）"
    run systemctl disable --now power-profiles-daemon || true
  fi
  run systemctl enable --now tlp.service
elif [ "$POWER" = "ppd" ]; then
  log "使用 power-profiles-daemon（系统默认）"
  run pacman -S --needed --noconfirm power-profiles-daemon
  run systemctl enable --now power-profiles-daemon
fi

if [ "${FAN_DRIVER:-}" = "mbpfan" ] && [ "$WITH_FAN" -eq 1 ]; then
  if ! command -v mbpfan >/dev/null 2>&1; then
    log "安装 mbpfan（codeload 构建）"
    if [ -n "${SUDO_USER:-}" ]; then
      fan_args=(--user "$SUDO_USER")
      [ "$DRY_RUN" -eq 1 ] && fan_args+=(--dry-run)
      "$REPO_DIR/scripts/cachyos/install-mbpfan.sh" "${fan_args[@]}" || warn "mbpfan 安装失败"
    else
      warn "未识别用户，跳过 mbpfan；可稍后 sudo ./scripts/cachyos/install-mbpfan.sh --user <name>"
    fi
  fi
  run systemctl enable --now mbpfan.service
elif [ "${FAN_DRIVER:-}" = "mbpfan" ]; then
  warn "已按 --no-fan 跳过 mbpfan"
fi

# ---------------------------------------------------------------- keyd
if [ "$WITH_KEYD" -eq 1 ]; then
  log "安装并配置 keyd（Cmd<->Ctrl 互换）"
  run pacman -S --needed --noconfirm keyd brightnessctl
  run install -Dm755 "$REPO_DIR/scripts/cachyos/macbook-key-action.sh" /usr/local/bin/macbook-key-action
  run install -Dm644 "$REPO_DIR/configs/keyd/macbook.conf" /etc/keyd/macbook.conf
  run systemctl enable --now keyd.service
  # systemctl --now 只保证 start job 已提交；keyd reload 需要 socket 已就绪。
  # 刚装完包时立即 reload 会偶发 "Failed to connect to /var/run/keyd.socket"，
  # 导致 bootstrap 在 set -e 下提前退出（音频/桌面就不会执行）。先 restart 并等 socket。
  run systemctl restart keyd.service
  run sleep 1
  run keyd reload
fi

# ---------------------------------------------------------------- 音频
if [ "$WITH_AUDIO" -eq 1 ]; then
  if [ -z "${AUDIO_DRIVER:-}" ]; then
    ok "该机型音频由内核原生支持，无需第三方驱动"
  else
    log "安装音频驱动：$AUDIO_DRIVER"
    if [ "$AUDIO_DRIVER" = "macbook12-audio-driver" ]; then
      log "安装 CS4208 构建依赖（dkms / base-devel）"
      run pacman -S --needed --noconfirm dkms base-devel
      audio_args=()
      [ "$DRY_RUN" -eq 1 ] && audio_args+=(--dry-run)
      if "$REPO_DIR/scripts/cachyos/install-cs4208-speaker.sh" "${audio_args[@]}"; then
        ok "CS4208 音频驱动已安装；重启后检查扬声器"
      else
        warn "CS4208 音频驱动安装失败；可稍后重试 install-cs4208-speaker.sh"
      fi
    elif [ "$AUDIO_DRIVER" = "snd-hda-macbookpro-dkms-git" ]; then
      if [ -n "${SUDO_USER:-}" ]; then
        audio_args=(--user "$SUDO_USER")
        [ "$DRY_RUN" -eq 1 ] && audio_args+=(--dry-run)
        if "$REPO_DIR/scripts/cachyos/install-audio-macbook.sh" "${audio_args[@]}"; then
          ok "音频驱动已安装；重启后检查扬声器"
        else
          warn "音频驱动安装失败；可稍后重试 install-audio-macbook.sh"
        fi
      else
        warn "未识别用户，跳过音频；可稍后 sudo ./scripts/cachyos/install-audio-macbook.sh --user <name>"
      fi
    else
      if ! pacman -Q linux-cachyos-headers >/dev/null 2>&1 && ! pacman -Q linux-headers >/dev/null 2>&1; then
        warn "缺少内核头文件，先装：sudo pacman -S --needed linux-cachyos-headers dkms"
      fi
      run pacman -S --needed --noconfirm dkms base-devel
      if install_aur "$AUDIO_DRIVER"; then
        ok "音频驱动已安装；重启后检查扬声器"
      else
        warn "音频驱动未安装；可稍后手动: paru -S $AUDIO_DRIVER"
      fi
    fi
  fi
elif [ -n "${AUDIO_DRIVER:-}" ]; then
  warn "该机型音频需要 $AUDIO_DRIVER；加 --audio 才会安装"
fi

# CS4208 扬声器 DKMS：对所有使用 macbook12-audio-driver 的机型安装“内核升级后重建”钩子。
if [ "$MODEL_KNOWN" -eq 1 ] && [ "${AUDIO_DRIVER:-}" = "macbook12-audio-driver" ] \
   && [ "${AUDIO_REBUILD_HOOK:-yes}" != "no" ]; then
  log "安装音频驱动重建钩子（内核/头文件/dkms 升级后自动重建）"
  audio_hook_args=(--model "$MODEL_SLUG")
  [ "$DRY_RUN" -eq 1 ] && audio_hook_args+=(--dry-run)
  "$REPO_DIR/scripts/cachyos/install-audio-rebuild-hook.sh" "${audio_hook_args[@]}" \
    || warn "音频重建钩子安装失败；可稍后重试 install-audio-rebuild-hook.sh"
fi

# ---------------------------------------------------------------- 桌面
if [ "$DESKTOP" = "pantheon" ]; then
  log "安装 Pantheon 桌面"
  desktop_args=()
  [ "$DRY_RUN" -eq 1 ] && desktop_args+=(--dry-run)
  [ "$WITH_PANTHEON_INDICATORS" -eq 1 ] && desktop_args+=(--with-pantheon-indicators)
  [ -n "${SUDO_USER:-}" ] && desktop_args+=(--user "$SUDO_USER")
  "$REPO_DIR/scripts/cachyos/desktop-pantheon.sh" "${desktop_args[@]}"
elif [ "$DESKTOP" != "none" ]; then
  warn "未知桌面: $DESKTOP（目前支持 pantheon）"
fi

# ---------------------------------------------------------------- 摄像头
if [ "$WITH_CAMERA" -eq 1 ] && [ -n "${CAMERA_APP:-}" ] && [ -z "${CAMERA_DRIVER:-}" ]; then
  # UVC / iBridge 机型：不装 facetimehd，只装打过 v4l2src 补丁的 Camera。
  log "安装 UVC 摄像头应用：$CAMERA_APP"
  camapp_args=(--user "${SUDO_USER:-apple}")
  [ "$DRY_RUN" -eq 1 ] && camapp_args+=(--dry-run)
  if "$REPO_DIR/scripts/cachyos/install-camera-app.sh" "${camapp_args[@]}"; then
    ok "Camera 应用已安装；预览走 v4l2src"
  else
    warn "Camera 应用安装失败；可稍后重试 install-camera-app.sh"
  fi
elif [ -n "${CAMERA_DRIVER:-}" ] && [ "$WITH_CAMERA" -eq 1 ]; then
  log "安装摄像头驱动：$CAMERA_DRIVER"
  cam_args=(--model "$MODEL_SLUG")
  [ -n "${SUDO_USER:-}" ] && cam_args+=(--user "$SUDO_USER")
  [ "$DRY_RUN" -eq 1 ] && cam_args+=(--dry-run)
  if "$REPO_DIR/scripts/cachyos/install-facetimehd.sh" "${cam_args[@]}"; then
    ok "摄像头驱动已安装；/dev/video0 应可用"
    if [ "$MODEL_SLUG" = "macbook10-1" ] || [ "$MODEL_SLUG" = "macbook9-1" ]; then
      patch_args=()
      [ "$DRY_RUN" -eq 1 ] && patch_args+=(--dry-run)
      "$REPO_DIR/scripts/cachyos/patch-facetimehd-suspend.sh" "${patch_args[@]}" \
        || warn "facetimehd suspend 补丁失败；MacBook10,1 挂起可能卡住"
    fi
  else
    warn "摄像头驱动安装失败；可稍后重试 install-facetimehd.sh"
  fi
elif [ -n "${CAMERA_DRIVER:-}" ]; then
  warn "已按 --no-camera 跳过 $CAMERA_DRIVER"
fi

# ---------------------------------------------------------------- Windows 字体
if [ "$WITH_WIN_FONTS" -eq 1 ]; then
  if [ -d "$REPO_DIR/cache/windows-fonts/fonts" ] && \
     [ -n "$(find "$REPO_DIR/cache/windows-fonts/fonts" -maxdepth 1 -type f -print -quit)" ]; then
    log "注入 Windows 字体"
    font_args=()
    [ "$DRY_RUN" -eq 1 ] && font_args+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-windows-fonts.sh" "${font_args[@]}"
  else
    warn "未找到 Windows 字体缓存，跳过（先运行 scripts/capture-windows-fonts.sh）"
  fi
fi

# ---------------------------------------------------------------- 壁纸
if [ "$WITH_WALLPAPERS" -eq 1 ]; then
  if [ -d "$REPO_DIR/cache/wallpapers/images" ] && \
     [ -n "$(find "$REPO_DIR/cache/wallpapers/images" -type f -print -quit)" ]; then
    log "注入 macOS 壁纸"
    wp_args=()
    [ "$DRY_RUN" -eq 1 ] && wp_args+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-wallpapers.sh" "${wp_args[@]}"
  else
    warn "未找到壁纸缓存，跳过（先运行 scripts/capture-wallpapers.sh）"
  fi
fi

# ---------------------------------------------------------------- win7games
if [ "$WITH_WIN7GAMES" -eq 1 ]; then
  W7_TAR="$REPO_DIR/cache/win7games/win7games-wine-20261205.tar.xz"
  if [ -f "$W7_TAR" ]; then
    if [ -n "${SUDO_USER:-}" ]; then
      log "安装 Windows 7 小游戏（独立 Wine 前缀）"
      w7_args=(--user "$SUDO_USER")
      [ "$DRY_RUN" -eq 1 ] && w7_args+=(--dry-run)
      "$REPO_DIR/scripts/cachyos/install-win7games.sh" "${w7_args[@]}"
    else
      warn "未识别用户，跳过 win7games；可稍后 sudo ./scripts/cachyos/install-win7games.sh --user <name>"
    fi
  else
    warn "未找到 win7games 缓存，跳过（从 ~/inbox 复制到 cache/win7games/）"
  fi
fi

# ---------------------------------------------------------------- 其他 Wine 游戏
if [ "$WITH_WINE_GAMES" -eq 1 ]; then
  if [ -n "${SUDO_USER:-}" ]; then
    if [ -n "$WINE_GAMES" ]; then
      log "安装 model.conf 指定的 Wine 游戏：$WINE_GAMES（独立 Wine 前缀）"
    else
      log "安装 PvZ / 愤怒的小鸟 / 水果忍者（独立 Wine 前缀）"
    fi
    wg_args=(--user "$SUDO_USER")
    [ "$DRY_RUN" -eq 1 ] && wg_args+=(--dry-run)
    if [ -n "$WINE_GAMES" ]; then
      for _g in $WINE_GAMES; do wg_args+=(--game "$_g"); done
    fi
    "$REPO_DIR/scripts/cachyos/install-wine-games.sh" "${wg_args[@]}" || warn "Wine 游戏安装失败（可稍后重试）"
  else
    warn "未识别用户，跳过 Wine 游戏；可稍后 sudo ./scripts/cachyos/install-wine-games.sh --user <name>"
  fi
fi

# ---------------------------------------------------------------- PWA
if [ "$WITH_PWAS" -eq 1 ]; then
  if [ -f "$REPO_DIR/cache/pwas/manifest.tsv" ]; then
    log "注入 PWA 应用（网易云音乐/元宝/豆包/小红书/爱奇艺）"
    pwa_args=()
    [ "$DRY_RUN" -eq 1 ] && pwa_args+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-pwas.sh" "${pwa_args[@]}"
  else
    warn "未找到 PWA manifest，跳过（先运行 scripts/capture-pwas.sh）"
  fi
fi

# ---------------------------------------------------------------- 基础应用
if [ "$WITH_APPS" -eq 1 ]; then
  log "安装基础应用（浏览器/媒体/远程/NAS/截图/写作/字体）"
  app_args=()
  [ "$DRY_RUN" -eq 1 ] && app_args+=(--dry-run)
  [ -n "${SUDO_USER:-}" ] && app_args+=(--user "$SUDO_USER")
  "$REPO_DIR/scripts/cachyos/install-apps.sh" "${app_args[@]}"
fi

# ---------------------------------------------------------------- AI 桌面应用
if [ "$WITH_AI_APPS" -eq 1 ]; then
  log "安装 AI 桌面应用（ChatGPT / Claude / Cursor / Antigravity / WorkBuddy）"
  ai_args=()
  [ "$DRY_RUN" -eq 1 ] && ai_args+=(--dry-run)
  [ -n "${SUDO_USER:-}" ] && ai_args+=(--user "$SUDO_USER")
  "$REPO_DIR/scripts/cachyos/install-ai-apps.sh" "${ai_args[@]}"
fi
