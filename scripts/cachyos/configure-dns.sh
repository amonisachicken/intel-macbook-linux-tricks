#!/usr/bin/env bash
# configure-dns.sh — 全机型固定 DNS 为 180.76.76.76 / 8.8.8.8。
#
# 方案：
#   * NetworkManager dns=none：不写 resolv.conf；
#   * 但 NM 仍会把 DHCP DNS 作为 per-link 发给 systemd-resolved，因此还要把每个
#     以太网/Wi-Fi 连接的 ipv4/ipv6.ignore-auto-dns 设为 yes，并安装 dispatcher
#     在每次链路 up/dhcp 变化时再次强制（否则重启或新 Wi-Fi 连接后链路 DNS 会回来）；
#   * systemd-resolved 全局 DNS + Domains=~.：所有查询走固定 DNS；
#   * /etc/resolv.conf 指向 systemd-resolved stub（127.0.0.53）。
#
# 用法：
#   sudo ./configure-dns.sh
#   sudo ./configure-dns.sh --dry-run
#   sudo ./configure-dns.sh --no-restart
#
# 注意：dns=none 后不再使用 DHCP/公司内网 DNS；需要内网域名解析时请手动调整。

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
NM_SRC="$REPO_DIR/configs/NetworkManager/90-global-dns.conf"
RESOLVED_SRC="$REPO_DIR/configs/systemd/resolved.conf.d/90-global-dns.conf"
NM_DEST=/etc/NetworkManager/conf.d/90-global-dns.conf
NM_DISPATCH_SRC="$REPO_DIR/configs/NetworkManager/dispatcher.d/90-macbook-dns-lock"
NM_DISPATCH_DEST=/etc/NetworkManager/dispatcher.d/90-macbook-dns-lock
RESOLVED_DEST=/etc/systemd/resolved.conf.d/90-global-dns.conf
DRY_RUN=0
RESTART=1

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --no-restart) RESTART=0 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

# dns=none 只阻止 NetworkManager 写 /etc/resolv.conf；它仍会把 DHCP DNS 作为 per-link
# 配置发给 systemd-resolved。逐连接忽略自动 DNS 才能持久锁死。
configure_nm_connections() {
  if ! command -v nmcli >/dev/null 2>&1; then
    warn "未找到 nmcli，跳过 NM 连接的 ignore-auto-dns"
    return 0
  fi
  local conns
  conns="$(nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2 ~ /^(802-3-ethernet|802-11-wireless)$/ {print $1}' || true)"
  if [ -z "$conns" ]; then
    warn "未找到 802-3-ethernet/802-11-wireless 的 NM 连接（无自动 DNS 可关）"
    return 0
  fi
  for uuid in $conns; do
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "    [dry-run] nmcli connection modify $uuid ipv4.ignore-auto-dns yes ipv6.ignore-auto-dns yes"
    else
      nmcli connection modify "$uuid" ipv4.ignore-auto-dns yes ipv6.ignore-auto-dns yes \
        || warn "设置 $uuid 的 ignore-auto-dns 失败"
    fi
  done
}

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$NM_SRC" ] || die "缺少 $NM_SRC"
[ -f "$RESOLVED_SRC" ] || die "缺少 $RESOLVED_SRC"
[ -f "$NM_DISPATCH_SRC" ] || die "缺少 $NM_DISPATCH_SRC"

log "安装全局 DNS 配置"
run install -Dm644 "$NM_SRC" "$NM_DEST"
run install -Dm644 "$RESOLVED_SRC" "$RESOLVED_DEST"
run install -Dm755 "$NM_DISPATCH_SRC" "$NM_DISPATCH_DEST"

# 逐连接关掉 DHCP/RA 自动 DNS（持久；重启后不再出现 per-link DNS）。
configure_nm_connections

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] systemctl enable --now systemd-resolved"
  echo "    [dry-run] systemctl reload NetworkManager"
  echo "    [dry-run] ln -sfn /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf"
  echo "    [dry-run] systemctl restart systemd-resolved"
  echo "    [dry-run] resolvectl revert <每个网络接口>; resolvectl flush-caches"
  echo "    [dry-run] 安装 /etc/NetworkManager/dispatcher.d/90-macbook-dns-lock"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

systemctl enable --now systemd-resolved
if ! systemctl is-active --quiet systemd-resolved; then
  die "systemd-resolved 未能启动；请检查 systemd-resolved.service"
fi

# NetworkManager 重新读取 dns=none；reload 不会断开现有连接。
if systemctl is-active --quiet NetworkManager; then
  systemctl reload NetworkManager || warn "NetworkManager reload 失败"
fi

# 确保 resolv.conf 指向 resolved stub；先备份原文件/链接。
if [ -e /etc/resolv.conf ] || [ -L /etc/resolv.conf ]; then
  if [ "$(readlink -f /etc/resolv.conf 2>/dev/null || true)" != "/run/systemd/resolve/stub-resolv.conf" ]; then
    cp -a /etc/resolv.conf "/etc/resolv.conf.bak.$(date +%Y%m%d-%H%M%S)"
  fi
fi
ln -sfn /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

if [ "$RESTART" -eq 1 ]; then
  systemctl restart systemd-resolved

  # 清掉 NM 在旧连接上留下的 per-link DNS，避免 DHCP DNS 继续生效。
  for iface in $(ip -brief link show 2>/dev/null | awk '$1 != "lo" {print $1}'); do
    resolvectl revert "$iface" >/dev/null 2>&1 || true
  done
  resolvectl flush-caches >/dev/null 2>&1 || true

  ok "已固定 DNS：180.76.76.76 / 8.8.8.8"
  echo "  resolv.conf: $(readlink -f /etc/resolv.conf)"
  resolvectl status 2>/dev/null | sed -n '/Global/,/Link/p' | head -16 || true
  perlink="$(resolvectl dns 2>/dev/null | grep -E '^Link [0-9]+.*: .+' || true)"
  if [ -n "$perlink" ]; then
    warn "仍有 per-link DNS：$perlink"
  else
    ok "无链路级 DNS"
  fi
  echo
  echo "  验证：getent ahostsv4 example.com"
else
  warn "配置已安装；按 --no-restart 未重启 systemd-resolved；需要时执行：sudo systemctl restart systemd-resolved"
fi
