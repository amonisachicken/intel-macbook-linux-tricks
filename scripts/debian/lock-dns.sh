#!/usr/bin/env bash
# lock-dns.sh — 全局 DNS 锁定为 180.76.76.76 + 8.8.8.8。
#
# 机制：
#   * NetworkManager 使用 dns=none / rc-manager=unmanaged（下次启动生效）
#   * /etc/resolv.conf 写静态 nameserver，并 chattr +i 锁定
#   * 不重启 NetworkManager，避免当前 SSH 会话断开
#
# 用法：
#   sudo ./scripts/debian/lock-dns.sh
#   sudo ./scripts/debian/lock-dns.sh --dry-run
#   sudo ./scripts/debian/lock-dns.sh --revert
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
RESOLV_SRC="$REPO_DIR/configs/debian/resolv.conf"
NM_SRC="$REPO_DIR/configs/debian/NetworkManager/conf.d/90-dns-lock.conf"
RESOLV=/etc/resolv.conf
NM_DEST=/etc/NetworkManager/conf.d/90-dns-lock.conf
DRY_RUN=0
REVERT=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --revert) REVERT=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$RESOLV_SRC" ] && [ -f "$NM_SRC" ] || die "缺少配置源文件"

if [ "$REVERT" -eq 1 ]; then
  log "恢复 DNS 配置"
  run chattr -i "$RESOLV" 2>/dev/null || true
  latest=$(ls -1t "$RESOLV".bak.dns-lock.* 2>/dev/null | head -1 || true)
  [ -n "$latest" ] && run cp -a "$latest" "$RESOLV" || die "找不到备份"
  run rm -f "$NM_DEST"
  ok "已恢复；NetworkManager 配置在下次重启后恢复默认"
  exit 0
fi

if [ "$DRY_RUN" -eq 1 ]; then
  log "将写入 $NM_DEST"
  cat "$NM_SRC"
  log "将写入 $RESOLV 并 chattr +i"
  cat "$RESOLV_SRC"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

backup="$RESOLV.bak.dns-lock.$(date +%Y%m%d-%H%M%S)"
chattr -i "$RESOLV" 2>/dev/null || true
cp -a "$RESOLV" "$backup"
log "已备份 $backup"
install -Dm644 "$NM_SRC" "$NM_DEST"
rm -f "$RESOLV"
install -Dm644 "$RESOLV_SRC" "$RESOLV"
chattr +i "$RESOLV"
ok "DNS 已锁定：180.76.76.76, 8.8.8.8"
lsattr "$RESOLV"
echo "  注意：NetworkManager 的 dns=none 在下次启动/重启 NM 后完全生效。"
echo "  恢复：sudo $0 --revert"
