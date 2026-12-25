#!/usr/bin/env bash
# configure-ntp.sh — 为所有机型配置国内 NTP（systemd-timesyncd）。
#
# CachyOS 默认 NTP=time.cloudflare.com，在国内网络经常超时；本脚本安装
# /etc/systemd/timesyncd.conf.d/10-timesyncd.conf 并重启时间同步。
#
# 用法：
#   sudo ./configure-ntp.sh
#   sudo ./configure-ntp.sh --dry-run
#   sudo ./configure-ntp.sh --no-restart

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/systemd/timesyncd.conf.d/10-timesyncd.conf"
DEST_DIR=/etc/systemd/timesyncd.conf.d
DEST="$DEST_DIR/10-timesyncd.conf"
DRY_RUN=0
RESTART=1

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --no-restart) RESTART=0 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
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
[ -f "$SRC" ] || die "缺少 $SRC"

log "安装国内 NTP 配置：$DEST"
run install -Dm644 "$SRC" "$DEST"
run systemctl enable systemd-timesyncd
run timedatectl set-ntp true

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] systemctl restart systemd-timesyncd"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

if [ "$RESTART" -eq 1 ]; then
  systemctl restart systemd-timesyncd
  sleep 2
  if timedatectl show-timesync --property=SystemNTPServers --value 2>/dev/null | grep -q 'ntp\.aliyun\.com\|ntp\.ntsc\.ac\.cn'; then
    ok "timesyncd 已加载国内 NTP 服务器"
  else
    warn "timesyncd 已重启，但尚未显示国内服务器；可稍后查看 timedatectl show-timesync"
  fi
fi

echo "  当前同步状态："
timedatectl timesync-status 2>/dev/null | head -8 || true
