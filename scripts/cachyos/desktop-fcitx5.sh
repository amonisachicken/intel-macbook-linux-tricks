#!/usr/bin/env bash
# desktop-fcitx5.sh — 在新机上安装 fcitx5，并复用仓库里捕捉的设置。
#
# 做四件事：
#   1. 安装 fcitx5 及中文输入法组件（按捕捉到的 profile 自动加 rime）
#   2. 把 configs/fcitx5/ 的 profile/conf/词库写入目标用户
#   3. 写入 IM 环境变量（/etc/environment + 用户的 environment.d）
#   4. 重启 fcitx5 并报告当前输入法
#
# 用法：
#   sudo ./desktop-fcitx5.sh --user amon
#   sudo ./desktop-fcitx5.sh --user amon --dry-run
#   sudo ./desktop-fcitx5.sh --user amon --no-env     # 不改 /etc/environment

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/fcitx5"
TARGET_USER=""
DRY_RUN=0
NO_ENV=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user)    TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --no-env)  NO_ENV=1 ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>（通常就是 SUDO_USER）"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
[ -d "$SRC" ] && [ -f "$SRC/profile" ] || die "缺少 $SRC/profile；先在旧机运行 scripts/capture-fcitx5.sh"

HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"
log "目标用户 $TARGET_USER（$HOME_DIR）"

# ---------------------------------------------------------------- 包
PKGS=(fcitx5 fcitx5-configtool fcitx5-gtk fcitx5-qt fcitx5-chinese-addons fcitx5-lua fcitx5-pinyin-zhwiki)
if grep -qE '^Name=rime' "$SRC/profile"; then
  PKGS+=(fcitx5-rime)
  log "profile 含 rime，一并安装 fcitx5-rime"
fi

log "安装 fcitx5 组件"
run pacman -S --needed --noconfirm "${PKGS[@]}"

# ---------------------------------------------------------------- 配置
log "写入 fcitx5 配置（先备份旧配置）"
if [ "$DRY_RUN" -eq 0 ] && [ -d "$HOME_DIR/.config/fcitx5" ]; then
  bak="$HOME_DIR/.config/fcitx5.bak.$(date +%Y%m%d-%H%M%S)"
  cp -a "$HOME_DIR/.config/fcitx5" "$bak"
  ok "旧配置备份到 $bak"
fi

run install -d -m755 "$HOME_DIR/.config/fcitx5/conf"
run install -m644 "$SRC/profile" "$HOME_DIR/.config/fcitx5/profile"
shopt -s nullglob
for f in "$SRC"/conf/*.conf; do
  run install -m644 "$f" "$HOME_DIR/.config/fcitx5/conf/$(basename "$f")"
done
shopt -u nullglob

# 用户词库（有就带过去）
if [ -f "$SRC/userdata/pinyin/user.dict" ]; then
  log "恢复拼音用户词库"
  run install -d -m755 "$HOME_DIR/.local/share/fcitx5/pinyin"
  run install -m644 "$SRC/userdata/pinyin/user.dict" "$HOME_DIR/.local/share/fcitx5/pinyin/user.dict"
fi
if [ -f "$SRC/userdata/pinyin/user.history" ]; then
  run install -m644 "$SRC/userdata/pinyin/user.history" "$HOME_DIR/.local/share/fcitx5/pinyin/user.history"
fi
if [ -d "$SRC/userdata/rime" ]; then
  log "恢复 rime 配置"
  run install -d -m755 "$HOME_DIR/.local/share/fcitx5/rime"
  for f in "$SRC"/userdata/rime/*; do
    [ -e "$f" ] || continue
    run install -m644 "$f" "$HOME_DIR/.local/share/fcitx5/rime/$(basename "$f")"
  done
fi

if [ "$DRY_RUN" -eq 0 ]; then
  chown -R "$TARGET_USER:$GROUP" "$HOME_DIR/.config/fcitx5" "$HOME_DIR/.local/share/fcitx5" 2>/dev/null || true
  [ -f "$HOME_DIR/.config/environment.d/90-fcitx5.conf" ] && \
    chown "$TARGET_USER:$GROUP" "$HOME_DIR/.config/environment.d/90-fcitx5.conf" || true
fi

# ---------------------------------------------------------------- 环境变量
if [ "$NO_ENV" -eq 0 ]; then
  log "写入 IM 环境变量（/etc/environment + 用户 environment.d）"
  if [ "$DRY_RUN" -eq 0 ] && [ ! -f /etc/environment.fcitx5.bak ]; then
    cp -a /etc/environment /etc/environment.fcitx5.bak 2>/dev/null || true
  fi

  set_env_kv() { # key value
    local key="$1" val="$2" file=/etc/environment
    [ -f "$file" ] || { : >"$file"; }
    if grep -qE "^[[:space:]]*${key}=" "$file"; then
      sed -i -E "s|^[[:space:]]*${key}=.*|${key}=${val}|" "$file"
    else
      printf '%s=%s\n' "$key" "$val" >>"$file"
    fi
  }

  while IFS='=' read -r k v; do
    case "$k" in ''|\#*) continue ;; esac
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "    [dry-run] $k=$v -> /etc/environment"
    else
      set_env_kv "$k" "$v"
    fi
  done <"$SRC/environment.conf"

  run install -d -m755 "$HOME_DIR/.config/environment.d"
  [ "$DRY_RUN" -eq 0 ] && chown "$TARGET_USER:$GROUP" "$HOME_DIR/.config/environment.d" || true
  run install -m644 "$SRC/environment.conf" "$HOME_DIR/.config/environment.d/90-fcitx5.conf"
  [ "$DRY_RUN" -eq 0 ] && chown "$TARGET_USER:$GROUP" "$HOME_DIR/.config/environment.d/90-fcitx5.conf" || true
else
  warn "跳过环境变量写入（--no-env）；请确保 GTK_IM_MODULE/QT_IM_MODULE/XMODIFIERS 指向 fcitx"
fi

# ---------------------------------------------------------------- 自启
if [ -f /etc/xdg/autostart/org.fcitx.Fcitx5.desktop ]; then
  ok "fcitx5 自启项存在（/etc/xdg/autostart）"
else
  warn "缺少 /etc/xdg/autostart/org.fcitx.Fcitx5.desktop；登录后可能不会自动启动"
fi

# ---------------------------------------------------------------- 立即重启
if [ "$DRY_RUN" -eq 0 ]; then
  uid="$(id -u "$TARGET_USER")"
  bus="/run/user/$uid/bus"
  if [ -S "$bus" ]; then
    log "重启 fcitx5"
    runuser -u "$TARGET_USER" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
      fcitx5 -r -d >/dev/null 2>&1 || warn "fcitx5 重启失败（可注销后重试）"
    sleep 1
    im="$(runuser -u "$TARGET_USER" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
      fcitx5-remote -n 2>/dev/null || true)"
    [ -n "$im" ] && ok "当前输入法：$im" || warn "未能读取当前输入法"
  else
    warn "用户当前无图形会话；重新登录后生效"
  fi
fi

# ---------------------------------------------------------------- 验收
log "验收"
[ -f "$HOME_DIR/.config/fcitx5/profile" ] && ok "profile 已就位" || warn "profile 缺失"
[ -f "$HOME_DIR/.config/environment.d/90-fcitx5.conf" ] && ok "环境变量文件已就位" || warn "环境变量文件缺失"
default_im="$(sed -n 's/^DefaultIM=//p' "$SRC/profile" | head -1)"
ok "默认输入法：${default_im:-?}；切换键默认 Ctrl+Space"

if pacman -Qq ibus >/dev/null 2>&1; then
  warn "系统仍安装 ibus；若输入法切换异常，可考虑 sudo pacman -Rns ibus"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
else
  ok "完成。重新登录后 GTK/Qt/XWayland 应用都会使用 fcitx5"
fi
