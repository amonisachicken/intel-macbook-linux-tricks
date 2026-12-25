#!/usr/bin/env bash
# use-ustc-mirrors.sh — 把 Arch 与 CachyOS 的 pacman 源切到中科大 USTC。
#
# 依据：
#   https://telecom.mirrors.ustc.edu.cn/help/archlinux.html
#   https://telecom.mirrors.ustc.edu.cn/help/cachyos.html
#
# 做四件事：
#   1. 在 Arch mirrorlist 顶部加 USTC（telecom 优先，mirrors.ustc.edu.cn 兜底）
#   2. 在 cachyos / cachyos-v3 / cachyos-v4 mirrorlist 顶部加对应 USTC 地址
#   3. 停用 cachyos-rate-mirrors.timer，避免它每周把 mirrorlist 重写回去
#   4. pacman -Syy 刷新数据库
#
# 用法：
#   sudo ./use-ustc-mirrors.sh
#   sudo ./use-ustc-mirrors.sh --dry-run
#   sudo ./use-ustc-mirrors.sh --keep-rate-mirrors   # 不碰定时器

set -euo pipefail

DRY_RUN=0
KEEP_TIMER=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)           DRY_RUN=1 ;;
    --keep-rate-mirrors) KEEP_TIMER=1 ;;
    -h|--help)           sed -n '2,18p' "$0"; exit 0 ;;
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

STAMP="$(date +%Y%m%d-%H%M%S)"
ARCH_MAIN='https://telecom.mirrors.ustc.edu.cn/archlinux/$repo/os/$arch'
ARCH_FALLBACK='https://mirrors.ustc.edu.cn/archlinux/$repo/os/$arch'
CACHY_MAIN='https://telecom.mirrors.ustc.edu.cn/cachyos/repo/$arch/$repo'
CACHY_FALLBACK='https://mirrors.ustc.edu.cn/cachyos/repo/$arch/$repo'
CACHY_V3_MAIN='https://telecom.mirrors.ustc.edu.cn/cachyos/repo/$arch_v3/$repo'
CACHY_V3_FALLBACK='https://mirrors.ustc.edu.cn/cachyos/repo/$arch_v3/$repo'
CACHY_V4_MAIN='https://telecom.mirrors.ustc.edu.cn/cachyos/repo/$arch_v4/$repo'
CACHY_V4_FALLBACK='https://mirrors.ustc.edu.cn/cachyos/repo/$arch_v4/$repo'

backup() {
  [ -f "$1" ] || return 0
  [ "$DRY_RUN" -eq 1 ] && { echo "    [dry-run] backup $1"; return 0; }
  cp -a "$1" "$1.bak.$STAMP"
}

# 去掉旧的 USTC 行（两个域名都算），再把新的放最前面
put_servers() { # file url...
  local file="$1"; shift
  [ -f "$file" ] || { [ "$DRY_RUN" -eq 1 ] && echo "    [dry-run] create $file" || : >"$file"; }
  [ "$DRY_RUN" -eq 1 ] && { printf '    [dry-run] prepend %s -> %s\n' "$*" "$file"; return 0; }

  local tmp
  tmp="$(mktemp)"
  grep -vE '^Server = https://(telecom\.)?mirrors\.ustc\.edu\.cn/' "$file" >"$tmp" || true
  {
    for url in "$@"; do printf 'Server = %s\n' "$url"; done
    echo
    cat "$tmp"
  } >"$file"
  rm -f "$tmp"
  chmod 644 "$file"
}

log "备份并写入 Arch mirrorlist"
backup /etc/pacman.d/mirrorlist
put_servers /etc/pacman.d/mirrorlist "$ARCH_MAIN" "$ARCH_FALLBACK"

log "备份并写入 CachyOS mirrorlist"
backup /etc/pacman.d/cachyos-mirrorlist
put_servers /etc/pacman.d/cachyos-mirrorlist "$CACHY_MAIN" "$CACHY_FALLBACK"

if grep -q 'cachyos-v3-mirrorlist' /etc/pacman.conf; then
  backup /etc/pacman.d/cachyos-v3-mirrorlist
  put_servers /etc/pacman.d/cachyos-v3-mirrorlist "$CACHY_V3_MAIN" "$CACHY_V3_FALLBACK"
fi
if grep -q 'cachyos-v4-mirrorlist' /etc/pacman.conf; then
  backup /etc/pacman.d/cachyos-v4-mirrorlist
  put_servers /etc/pacman.d/cachyos-v4-mirrorlist "$CACHY_V4_MAIN" "$CACHY_V4_FALLBACK"
fi

# pacman.conf 里应包含这些仓库；缺了说明不是标准 CachyOS
for repo in cachyos cachyos-v3 cachyos-extra-v3 cachyos-core-v3 core extra multilib; do
  grep -q "^\[$repo\]" /etc/pacman.conf || warn "pacman.conf 缺少 [$repo]"
done

# cachyos-rate-mirrors 每周会重写 mirrorlist，必须停掉才能保住 USTC
if [ "$KEEP_TIMER" -eq 0 ]; then
  if systemctl is-enabled --quiet cachyos-rate-mirrors.timer 2>/dev/null; then
    log "停用 cachyos-rate-mirrors.timer（否则会覆盖 USTC 源）"
    run systemctl disable --now cachyos-rate-mirrors.timer || warn "停用定时器失败"
  fi
else
  warn "保留 cachyos-rate-mirrors.timer：它下次运行可能覆盖 USTC 源"
fi

log "刷新 pacman 数据库"
if [ "$DRY_RUN" -eq 0 ]; then
  pacman -Syy || die "pacman -Syy 失败，请检查网络或 USTC 可达性"
else
  echo "    [dry-run] pacman -Syy"
fi

log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  for f in /etc/pacman.d/mirrorlist /etc/pacman.d/cachyos-mirrorlist; do
    echo "  $f:"
    grep -m2 '^Server' "$f" | sed 's/^/    /'
  done
  ok "USTC 源已置顶；备份后缀 .bak.$STAMP"
else
  ok "dry-run 结束，未改动系统"
fi
