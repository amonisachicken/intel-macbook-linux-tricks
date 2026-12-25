#!/usr/bin/env bash
# install-easysur-qt.sh — 为指定用户安装 EasySur-Qt（Kvantum/qt6ct/qt5ct）。
#
# v0.8.0 起上游默认全局 X11：所有 Qt 应用由 Gala 用 EasySur 画标题栏。
# 想保留原生 Wayland 可加 --native-wayland。
#
# 用法：
#   sudo ./install-easysur-qt.sh --user apple
#   sudo ./install-easysur-qt.sh --user apple --dry-run
#   sudo ./install-easysur-qt.sh --user apple --native-wayland
#   sudo ./install-easysur-qt.sh --user apple --no-blur

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/cache/easysur-qt-theme/easysur-qt-theme-v0.8.0.tar.gz"
EXPECTED="ca5c9c65e7d58809fe928680fbc8bb6b787c590680ece246225d4af801c1bdd2"
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
X11_GLOBAL=1
BLUR=1

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --native-wayland|--no-x11-global) X11_GLOBAL=0 ;;
    --no-blur) BLUR=0 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$TARGET_USER" ] || die "请用 --user <用户> 指定目标用户"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
[ -f "$SRC" ] || die "缺少缓存 $SRC"

actual="$(sha256sum "$SRC" | awk '{print $1}')"
[ "$actual" = "$EXPECTED" ] || die "缓存 SHA256 不匹配：$actual"

uid="$(id -u "$TARGET_USER")"
home="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
group="$(id -gn "$TARGET_USER")"
runtime="/run/user/$uid"
bin="$home/.local/bin/easysur-qt"

# 早期 bootstrap 可能把 ~/.local/share 创建成 root:root；install.sh 以目标用户
# 运行时会在这里 EACCES 并早退，留下“依赖已装、Qt 配置为空”的假成功。
log "确保目标用户 XDG 目录所有权"
run install -d -m755 -o "$TARGET_USER" -g "$group" "$home/.local" "$home/.local/share" "$home/.config"
if [ "$DRY_RUN" -eq 0 ]; then
  chown "$TARGET_USER:$group" "$home/.local" "$home/.local/share" "$home/.config" 2>/dev/null || true
fi

log "安装 EasySur-Qt 依赖"
run pacman -S --needed --noconfirm kvantum kvantum-qt5 qt6ct qt5ct qqc2-desktop-style

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 解包 $SRC"
  if [ "$X11_GLOBAL" -eq 1 ]; then
    echo "    [dry-run] 以 $TARGET_USER 运行 install.sh --theme light --with-blur（全局 X11）"
  else
    echo "    [dry-run] 以 $TARGET_USER 运行 install.sh --theme light --native-wayland --with-blur"
  fi
  echo "    [dry-run] 清理 v0.7 的逐应用 X11 override"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
chmod 755 "$tmp"
tar xzf "$SRC" -C "$tmp"
src="$tmp/easysur-qt-theme-0.8.0"
[ -d "$src" ] || die "源码目录结构异常"
chmod -R a+rX "$src"

log "以 $TARGET_USER 身份安装 EasySur-Qt v0.8.0（light）"
install_cmd="./install.sh --theme light"
[ "$X11_GLOBAL" -eq 0 ] && install_cmd+=" --native-wayland"
[ "$BLUR" -eq 1 ] && install_cmd+=" --with-blur"
xauth="$(ls -1t "$runtime"/.mutter-Xwaylandauth.* 2>/dev/null | head -1 || true)"
blur_env=()
[ -n "$xauth" ] && blur_env=(DISPLAY=:0 XAUTHORITY="$xauth")
runuser -u "$TARGET_USER" -- env \
  HOME="$home" \
  XDG_RUNTIME_DIR="$runtime" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime/bus" \
  XDG_CURRENT_DESKTOP=Pantheon \
  XDG_SESSION_TYPE=wayland \
  PATH="$home/.local/bin:/usr/local/bin:/usr/bin:/bin" \
  "${blur_env[@]}" \
  bash -c "cd '$src' && $install_cmd"

# v0.7 的逐应用 override 与 v0.8 全局 X11 冲突，清掉。
log "清理旧版逐应用 X11 override"
runuser -u "$TARGET_USER" -- env \
  HOME="$home" XDG_RUNTIME_DIR="$runtime" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime/bus" \
  XDG_CURRENT_DESKTOP=Pantheon \
  "$bin" override --remove --kde 2>/dev/null || true
runuser -u "$TARGET_USER" -- env \
  HOME="$home" XDG_RUNTIME_DIR="$runtime" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime/bus" \
  XDG_CURRENT_DESKTOP=Pantheon \
  "$bin" override --remove org.qbittorrent.qBittorrent 2>/dev/null || true
runuser -u "$TARGET_USER" -- env \
  HOME="$home" XDG_RUNTIME_DIR="$runtime" \
  DBUS_SESSION_BUS_ADDRESS="unix:path=$runtime/bus" \
  XDG_CURRENT_DESKTOP=Pantheon \
  "$bin" override --remove kcalc 2>/dev/null || true

[ -x "$bin" ] || die "EasySur-Qt 安装后缺少 $bin；检查上面的 runuser/install.sh 输出"
[ -f "$home/.config/environment.d/90-easysur-qt.conf" ] || die "EasySur-Qt 安装后缺少 environment.d 配置；Qt 主题不会默认生效"

ok "EasySur-Qt 0.8.0 已安装到 $home"
if [ "$X11_GLOBAL" -eq 1 ]; then
  echo "全局 X11 已启用；注销重登后所有 Qt 应用都由 Gala 画 EasySur 标题栏。"
else
  echo "原生 Wayland 模式：Qt 标题栏仍为 Adwaita。"
fi
if [ "$BLUR" -eq 1 ]; then
  echo "Gala X11 blur 已启用并写入登录自启动。"
fi
echo "当前会话可执行："
echo "  eval \"\$($bin env)\""
echo "状态：$bin status"
