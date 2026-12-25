#!/usr/bin/env bash
# wingpanel-indicators.sh — 隐藏/恢复 Wingpanel 的网络与蓝牙插件（项目默认跨机型）。
#
# 项目默认（desktop-pantheon.sh 会调用 disable）：
#   * 不卸载 wingpanel-indicator-network / wingpanel-indicator-bluetooth 软件包；
#   * 把 /usr/lib/wingpanel-9/libnetwork.so、libbluetooth.so 移到
#     /var/backups/macbook-revived/wingpanel-9-network-bluetooth/；
#   * 顶部 panel 只通过 blueman-applet + nm-applet（经 libsalayatana）提供入口。
#
# 用法：
#   sudo ./wingpanel-indicators.sh status
#   sudo ./wingpanel-indicators.sh disable [--dry-run] [--user NAME]
#   sudo ./wingpanel-indicators.sh enable  [--dry-run] [--user NAME]
#
# 说明：disable/enable 需要 root；--user 用于重启该用户的 wingpanel，
#       默认使用 SUDO_USER。若目标用户没有运行中的图形会话，登录后生效。
#       插件包升级可能重新写入 .so；再运行一次 disable 即可恢复本默认。

set -euo pipefail

PLUGIN_DIR="/usr/lib/wingpanel-9"
STASH="/var/backups/macbook-revived/wingpanel-9-network-bluetooth"
FILES=(libnetwork.so libbluetooth.so)
PKGS=(wingpanel-indicator-network wingpanel-indicator-bluetooth)

MODE="status"
DRY_RUN=0
TARGET_USER="${SUDO_USER:-}"

while [ $# -gt 0 ]; do
  case "$1" in
    status|disable|enable) MODE="$1" ;;
    --dry-run) DRY_RUN=1 ;;
    --user) TARGET_USER="${2:-}"; shift ;;
    -h|--help) sed -n '2,19p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

need_root() { [ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"; }

restart_wingpanel() {
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] 重启 ${TARGET_USER:-当前用户} 的 wingpanel"
    return 0
  fi
  if [ -z "$TARGET_USER" ]; then
    warn "未指定用户；下次登录或重启 wingpanel 后生效"
    return 0
  fi
  if pgrep -u "$TARGET_USER" -f '^io\.elementary\.wingpanel$' >/dev/null 2>&1; then
    log "重启 $TARGET_USER 的 wingpanel"
    pkill -u "$TARGET_USER" -f '^io\.elementary\.wingpanel$' 2>/dev/null || true
  else
    warn "未发现 $TARGET_USER 的 wingpanel（可能未登录图形会话）；登录后生效"
  fi
}

write_readme() {
  [ "$DRY_RUN" -eq 0 ] || { echo "    [dry-run] 写 $STASH/README.txt"; return 0; }
  cat >"$STASH/README.txt" <<'EOT'
Wingpanel 网络/蓝牙插件已被移出（不卸载软件包）。
位置：
  /var/backups/macbook-revived/wingpanel-9-network-bluetooth/
恢复：
  sudo /var/backups/macbook-revived/wingpanel-9-network-bluetooth/wingpanel-indicators.sh enable
再次隐藏：
  sudo /var/backups/macbook-revived/wingpanel-9-network-bluetooth/wingpanel-indicators.sh disable
本目录中的 wingpanel-indicators.sh 是隐藏/恢复脚本的副本。
顶栏保留的入口：blueman-applet、nm-applet（经 libsalayatana）。
EOT
}

status() {
  echo "宿主插件目录：$PLUGIN_DIR"
  for f in "${FILES[@]}"; do
    if [ -e "$PLUGIN_DIR/$f" ]; then
      echo "  $f: 存在（未隐藏）"
    elif [ -e "$STASH/$f" ]; then
      echo "  $f: 已移出到备份"
    else
      echo "  $f: 未找到"
    fi
  done
  for p in "${PKGS[@]}"; do
    if pacman -Q "$p" >/dev/null 2>&1; then
      printf '  包 %s: %s\n' "$p" "$(pacman -Q "$p" 2>/dev/null)"
    else
      echo "  包 $p: 未安装"
    fi
  done
  if [ -d "$STASH" ]; then
    echo "备份目录：$STASH"
  else
    echo "备份目录：不存在"
  fi
  local pid=""
  if [ -n "$TARGET_USER" ]; then
    pid="$(pgrep -u "$TARGET_USER" -f '^io\.elementary\.wingpanel$' 2>/dev/null | head -1 || true)"
  else
    pid="$(pgrep -f '^io\.elementary\.wingpanel$' 2>/dev/null | head -1 || true)"
  fi
  if [ -n "$pid" ] && [ -r "/proc/$pid/maps" ]; then
    echo "wingpanel 进程 $pid 已加载："
    grep -E '/(libnetwork|libbluetooth|libsalayatana)\.so$' "/proc/$pid/maps" 2>/dev/null \
      | awk '{print $6}' | sort -u | sed 's/^/  /' || true
  else
    echo "未找到运行中的 wingpanel（或无法读取 maps）"
  fi
}

disable() {
  need_root
  [ -d "$PLUGIN_DIR" ] || { warn "未找到 $PLUGIN_DIR（未安装 wingpanel）"; exit 0; }
  local changed=0
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] install -d -m755 $STASH"
  else
    install -d -m755 "$STASH"
  fi
  for f in "${FILES[@]}"; do
    if [ -e "$PLUGIN_DIR/$f" ]; then
      log "移出 $PLUGIN_DIR/$f"
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "    [dry-run] mv $PLUGIN_DIR/$f $STASH/$f"
      else
        mv -f "$PLUGIN_DIR/$f" "$STASH/$f"
      fi
      changed=1
    elif [ -e "$STASH/$f" ]; then
      log "$f 已是隐藏状态"
    else
      warn "未找到 $PLUGIN_DIR/$f（对应包可能未安装）"
    fi
  done
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] install -m755 $0 $STASH/wingpanel-indicators.sh"
  elif [ "$0" -ef "$STASH/wingpanel-indicators.sh" ]; then
    : # 已从备份目录的副本运行，无需复制自身
  else
    install -m755 "$0" "$STASH/wingpanel-indicators.sh"
  fi
  write_readme
  if [ "$DRY_RUN" -eq 1 ]; then
    restart_wingpanel
    ok "dry-run 结束，未改动系统"
  elif [ "$changed" -eq 1 ]; then
    restart_wingpanel
    ok "顶部 panel 的网络/蓝牙插件已隐藏；详情：wingpanel-indicators.sh status"
  else
    ok "网络/蓝牙插件已经是隐藏状态（软件包保留）"
  fi
}

enable() {
  need_root
  [ -d "$PLUGIN_DIR" ] || { warn "未找到 $PLUGIN_DIR（未安装 wingpanel）"; exit 0; }
  local changed=0
  for f in "${FILES[@]}"; do
    if [ -e "$PLUGIN_DIR/$f" ]; then
      log "$f 已存在，无需恢复"
    elif [ -e "$STASH/$f" ]; then
      log "恢复 $f -> $PLUGIN_DIR"
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "    [dry-run] install -Dm755 $STASH/$f $PLUGIN_DIR/$f"
      else
        install -Dm755 "$STASH/$f" "$PLUGIN_DIR/$f"
      fi
      changed=1
    else
      warn "备份中没有 $f；请重新安装 wingpanel-indicator-{network,bluetooth}"
    fi
  done
  if [ "$DRY_RUN" -eq 1 ]; then
    restart_wingpanel
    ok "dry-run 结束，未改动系统"
  elif [ "$changed" -eq 1 ]; then
    restart_wingpanel
    ok "wingpanel 网络/蓝牙插件已恢复"
  else
    ok "wingpanel 网络/蓝牙插件已经是原始状态"
  fi
}

case "$MODE" in
  status) status ;;
  disable) disable ;;
  enable) enable ;;
esac
