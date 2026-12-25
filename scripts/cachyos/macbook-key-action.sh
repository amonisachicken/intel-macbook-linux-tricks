#!/usr/bin/env bash
# macbook-key-action — keyd 以 root 运行，这里转到当前图形会话执行动作。
#
# 用法：
#   macbook-key-action overview   # Gala 多任务视图（三指上划同款）
#   macbook-key-action podium     # Podium 启动器；未安装则无效果

set -uo pipefail

action="${1:-}"
[ -n "$action" ] || exit 0

uid=""
user=""
runtime=""

while read -r sid; do
  [ -n "$sid" ] || continue
  state="$(loginctl show-session "$sid" -p State --value 2>/dev/null || true)"
  [ "$state" = "active" ] || continue
  type="$(loginctl show-session "$sid" -p Type --value 2>/dev/null || true)"
  [ "$type" = "wayland" ] || continue
  candidate="$(loginctl show-session "$sid" -p User --value 2>/dev/null || true)"
  case "$candidate" in
    ''|*[!0-9]*) continue ;;
  esac
  [ "$candidate" -ge 1000 ] || continue
  uid="$candidate"
  user="$(getent passwd "$uid" | cut -d: -f1)"
  runtime="/run/user/$uid"
  break
done < <(loginctl list-sessions --no-legend 2>/dev/null | awk '{print $1}')

[ -n "$uid" ] && [ -n "$user" ] || exit 0
[ -d "$runtime" ] || exit 0

command -v logger >/dev/null 2>&1 && logger -t macbook-key-action "$action uid=$uid"
home="$(getent passwd "$uid" | cut -d: -f6)"
wayland="$(cd "$runtime" 2>/dev/null && ls wayland-* 2>/dev/null | head -1 || true)"
[ -n "$wayland" ] || wayland="wayland-0"

env_args=(
  HOME="$home"
  XDG_RUNTIME_DIR="$runtime"
  DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime/bus"
  WAYLAND_DISPLAY="$wayland"
  PATH="/usr/local/bin:/usr/bin:/bin"
)

case "$action" in
  overview)
    runuser -u "$user" -- env "${env_args[@]}" \
      dbus-send --session --dest=org.pantheon.gala --print-reply \
      /org/pantheon/gala org.pantheon.gala.PerformAction int32:1 \
      >/dev/null 2>&1 || true
    ;;
  podium)
    for p in /usr/bin/podium-launcher /usr/local/bin/podium-launcher "$home/.local/bin/podium-launcher"; do
      [ -x "$p" ] || continue
      runuser -u "$user" -- env "${env_args[@]}" "$p" toggle >/dev/null 2>&1 || true
      break
    done
    ;;
esac
