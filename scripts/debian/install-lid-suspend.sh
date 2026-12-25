#!/usr/bin/env bash
# install-lid-suspend.sh — MacBookAir3,1: lid close -> S3 suspend.
# Installs logind/sleep drop-ins and lets logind own the lid in XFCE.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER="${SUDO_USER:-apple}"
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
U=(runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" DISPLAY=:0 XAUTHORITY="$HOME_DIR/.Xauthority" DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000)
run install -d -m755 /etc/systemd/logind.conf.d /etc/systemd/sleep.conf.d
run install -m644 "$REPO_DIR/configs/debian/logind/10-legacy-air-lid.conf" /etc/systemd/logind.conf.d/10-legacy-air-lid.conf
run install -m644 "$REPO_DIR/configs/debian/systemd/sleep.conf.d/10-deep-suspend.conf" /etc/systemd/sleep.conf.d/10-deep-suspend.conf
if [ "$DRY_RUN" -eq 0 ]; then
  # XFCE must release its lid inhibitor; logind then handles the lid.
  if "${U[@]}" xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/logind-handle-lid-switch >/dev/null 2>&1; then
    "${U[@]}" xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/logind-handle-lid-switch -s true || warn "无法设置 logind-handle-lid-switch"
  else
    "${U[@]}" xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/logind-handle-lid-switch -n -t bool -s true || warn "无法创建 logind-handle-lid-switch"
  fi
  for k in lid-action-on-ac lid-action-on-battery; do
    p="/xfce4-power-manager/$k"
    if "${U[@]}" xfconf-query -c xfce4-power-manager -p "$p" >/dev/null 2>&1; then
      "${U[@]}" xfconf-query -c xfce4-power-manager -p "$p" -s 1 || warn "无法设置 $k"
    else
      "${U[@]}" xfconf-query -c xfce4-power-manager -p "$p" -n -t uint -s 1 || warn "无法创建 $k"
    fi
  done
  systemctl reload systemd-logind 2>/dev/null || warn "systemd-logind reload 失败；配置仍在下次登录/重启生效"
fi
log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  grep -q '^HandleLidSwitch=suspend$' /etc/systemd/logind.conf.d/10-legacy-air-lid.conf || die "logind drop-in 缺失"
  grep -q '^MemorySleepMode=deep$' /etc/systemd/sleep.conf.d/10-deep-suspend.conf || die "sleep drop-in 缺失"
  grep -q '^SuspendMode=' /etc/systemd/sleep.conf.d/10-deep-suspend.conf && die "sleep drop-in 仍含 systemd 257 已移除的 SuspendMode="
  ok "logind: HandleLidSwitch=suspend / ExternalPower=suspend"
  ok "sleep: SuspendState=mem / MemorySleepMode=deep"
  ok "mem_sleep: $(cat /sys/power/mem_sleep)"
  if "${U[@]}" systemd-inhibit --list --no-pager 2>/dev/null | grep 'xfce4-power-manager' | grep -q 'handle-lid-switch'; then
    warn "XFCE 仍持有 handle-lid-switch 抑制；重启 XFCE 会话或重新登录后再验证"
  else
    ok "XFCE 已不再持有 handle-lid-switch；合盖由 logind 处理"
  fi
fi
ok "完成；未触发实际睡眠测试"
