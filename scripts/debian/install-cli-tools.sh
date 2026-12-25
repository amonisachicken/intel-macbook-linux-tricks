#!/usr/bin/env bash
# install-cli-tools.sh — P0：把源项目的 CLI 包装到 Debian（apt only）。
#
# 范围：configs/cli/packages.txt 里的 30 个包 + bat/fd 命令名链接。
#
# 用法：
#   sudo ./scripts/debian/install-cli-tools.sh
#   sudo ./scripts/debian/install-cli-tools.sh --dry-run
#   sudo ./scripts/debian/install-cli-tools.sh --no-update

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LIST="$REPO_DIR/configs/debian/cli/packages.txt"
DRY_RUN=0
DO_UPDATE=1

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)   DRY_RUN=1 ;;
    --no-update) DO_UPDATE=0 ;;
    -h|--help)   sed -n '2,16p' "$0"; exit 0 ;;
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
[ -f "$LIST" ] || die "缺少 $LIST"
. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
  *debian*) : ;;
  *) warn "当前不是 Debian 系（ID=${ID:-unknown}），继续" ;;
esac

mapfile -t PKGS < <(grep -vE '^[[:space:]]*(#|$)' "$LIST")
[ "${#PKGS[@]}" -gt 0 ] || die "包列表为空：$LIST"
BASE=(git curl ca-certificates)

log "P0 包：${#PKGS[@]} 个 + 前置 ${BASE[*]}"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] apt-get update\n'
  printf '    [dry-run] apt-get install -y --no-install-recommends %s %s\n' "${BASE[*]}" "${PKGS[*]}"
  printf '    [dry-run] ln -sfn /usr/bin/batcat /usr/local/bin/bat\n'
  printf '    [dry-run] ln -sfn /usr/bin/fdfind /usr/local/bin/fd\n'
  ok "dry-run 结束，未改动系统"
  exit 0
fi

if [ "$DO_UPDATE" -eq 1 ]; then
  log "apt-get update"
  apt-get update
fi

log "安装包"
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${BASE[@]}" "${PKGS[@]}"

log "修正 Debian 命令名：batcat -> bat，fdfind -> fd"
install -d /usr/local/bin
[ -x /usr/bin/batcat ] && ln -sfn /usr/bin/batcat /usr/local/bin/bat
[ -x /usr/bin/fdfind ] && ln -sfn /usr/bin/fdfind /usr/local/bin/fd

log "验收"
declare -A CMD=(
  [htop]=htop [btop]=btop [neovim]=nvim [nethogs]=nethogs [tmux]=tmux
  [bat]=bat [7zip]=7z [ripgrep]=rg [fd-find]=fd [fzf]=fzf [jq]=jq
  [eza]=eza [duf]=duf [lsof]=lsof [sysstat]=iostat [pciutils]=lspci
  [usbutils]=lsusb [lm-sensors]=sensors [smartmontools]=smartctl
  [linux-cpupower]=cpupower [exfatprogs]=mkfs.exfat [udisks2]=udisksctl
  [ethtool]=ethtool [bind9-dnsutils]=dig [gh]=gh [powertop]=powertop [zsh]=zsh
  [fastfetch]=fastfetch
)
missing=()
for pkg in "${!CMD[@]}"; do
  if ! command -v "${CMD[$pkg]}" >/dev/null 2>&1; then
    missing+=("$pkg:${CMD[$pkg]}")
  fi
done
[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] || missing+=("zsh-autosuggestions:file")
[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ] || missing+=("zsh-syntax-highlighting:file")

if [ "${#missing[@]}" -eq 0 ]; then
  ok "30 个包的命令/文件全部就绪（btop 替代 btm；bat/fd 已链接）"
else
  warn "缺失：${missing[*]}"
  exit 1
fi

ok "P0 完成。下一步：zsh 配置（P1）、Neovim 配置/缓存（P2）、terminal wrapper（P3，默认关）。"
