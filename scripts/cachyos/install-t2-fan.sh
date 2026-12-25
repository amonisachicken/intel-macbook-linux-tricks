#!/usr/bin/env bash
# install-t2-fan.sh — 装 T2 的 macsmc 风扇温度曲线（替代 t2fanrd）。
#
# 背景：t2fanrd 只认 applesmc 的 /sys/devices/.../APP0001:00/fan*；
# 新内核（macsmc 驱动）把风扇放在 .../APP0001:00/macsmc-hwmon/hwmon/hwmonN/fan1_*，
# t2fanrd 直接 "Fan not found" 退出。本脚本装一个 ~20 行的 bash 曲线服务写 fan1_target。
#
# 用法：
#   sudo ./install-t2-fan.sh
#   sudo ./install-t2-fan.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/t2-macsmc-fan"
UNIT="/etc/systemd/system/t2-macsmc-fan.service"
DEST="/usr/local/bin/t2-macsmc-fan"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$SRC" ] || { echo "缺少 $SRC" >&2; exit 1; }

# macsmc 布局检查：没有 fan1_target 就别装（非 macsmc 机型）
FAN_HW=""
for d in /sys/class/hwmon/hwmon*; do
  [ "$(cat "$d/name" 2>/dev/null)" = "macsmc_hwmon" ] && FAN_HW="$d"
done
if [ -z "$FAN_HW" ]; then
  warn "没有 macsmc_hwmon：这台机器不需要这个曲线服务（老 applesmc 机型请用 t2fanrd）"
  exit 0
fi
if [ ! -w "$FAN_HW/fan1_target" ]; then
  warn "$FAN_HW/fan1_target 权限不可写；跳过"
  exit 0
fi

# 真正试写一次（权限位是 rw 不代表驱动支持：macsmc 在部分机型上返回 EOPNOTSUPP）
CUR=$(cat "$FAN_HW/fan1_target" 2>/dev/null || echo "")
if ! printf '%s\n' "$CUR" > "$FAN_HW/fan1_target" 2>/dev/null; then
  warn "驱动拒绝写 fan1_target（$FAN_HW/fan1_target，EOPNOTSUPP）"
  warn "该内核/机型的风扇只能由 SMC 自动管理，曲线服务装了也不会动；跳过"
  exit 0
fi

# t2fanrd 会抢风扇，装了就先停掉
for u in t2fanrd.service mbpfan.service fancontrol.service; do
  if systemctl is-enabled "$u" >/dev/null 2>&1; then
    warn "检测到 $u：停用（与曲线服务冲突）"
    run systemctl disable --now "$u" || true
  fi
done

log "安装 t2-macsmc-fan"
run install -Dm755 "$SRC" "$DEST"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 写 $UNIT"
else
  cat >"$UNIT" <<'EOF'
[Unit]
Description=T2 macsmc fan curve (fan1_target)
After=multi-user.target

[Service]
Type=simple
ExecStart=/usr/local/bin/t2-macsmc-fan
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
fi
run systemctl daemon-reload
run systemctl enable --now t2-macsmc-fan.service
ok "已安装：$DEST + $UNIT"
echo "曲线：≤50℃ 最低；50–65℃ → 4000；65–80℃ → 6000；80–90℃ → 最高；>90℃ 满速"
echo "看效果：journalctl -t t2-macsmc-fan -f   /   sensors | grep Fan"
