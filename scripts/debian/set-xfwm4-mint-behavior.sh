#!/usr/bin/env bash
# set-xfwm4-mint-behavior.sh — 让 XFCE 的窗口贴靠/最大化行为接近 Mint XFCE。
#
# 以桌面用户运行（不要 sudo），需要 DISPLAY + DBUS_SESSION_BUS_ADDRESS。
set -euo pipefail
: "${DISPLAY:?需要图形会话（DISPLAY 未设置）}"

setp() {
  local prop="$1" value="$2"
  if xfconf-query -c xfwm4 -p "$prop" >/dev/null 2>&1; then
    xfconf-query -c xfwm4 -p "$prop" -s "$value"
  else
    xfconf-query -c xfwm4 -p "$prop" -n -t bool -s "$value"
  fi
}

# Mint XFCE 4.18 实际值（Xfce 4.20 通用部分）
setp /general/tile_on_move true
setp /general/snap_to_border true
setp /general/snap_to_windows true
setp /general/wrap_windows false
setp /general/wrap_workspaces false
setp /general/borderless_maximize true
setp /general/titleless_maximize false
setp /general/mousewheel_rollup true
setp /general/snap_resist false
# double_click_action 是 string，不是 bool
if xfconf-query -c xfwm4 -p /general/double_click_action >/dev/null 2>&1; then
  xfconf-query -c xfwm4 -p /general/double_click_action -s maximize
else
  xfconf-query -c xfwm4 -p /general/double_click_action -n -t string -s maximize
fi
xfconf-query -c xfwm4 -p /general/snap_width -s 10 2>/dev/null || true

# 项目默认：新窗口在屏幕正中。center 只负责“居中”模式，真正让大于默认
# placement_ratio（20%）的窗口也居中，需要把它升到 100。
if xfconf-query -c xfwm4 -p /general/placement_mode >/dev/null 2>&1; then
  xfconf-query -c xfwm4 -p /general/placement_mode -s center
else
  xfconf-query -c xfwm4 -p /general/placement_mode -n -t string -s center
fi
if xfconf-query -c xfwm4 -p /general/placement_ratio >/dev/null 2>&1; then
  xfconf-query -c xfwm4 -p /general/placement_ratio -s 100
else
  xfconf-query -c xfwm4 -p /general/placement_ratio -n -t int -s 100
fi

# Mint 4.18 有 restore_on_move=true；Xfce 4.20 已移除该属性，不再写入。
for p in /general/tile_on_move /general/snap_to_border /general/snap_to_windows \
         /general/wrap_windows /general/wrap_workspaces /general/double_click_action \
         /general/placement_mode /general/placement_ratio; do
  printf '%-38s ' "$p"; xfconf-query -c xfwm4 -p "$p"
done
