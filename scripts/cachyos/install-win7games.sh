#!/usr/bin/env bash
# install-win7games.sh — 把缓存的 Windows 7 小游戏装进独立 Wine 前缀。
#
# 依赖：wine、xdg-utils（自动安装）。游戏本体来自本地缓存，不联网。
# 默认前缀：~/.wine-win7games（与 ~/.wine 隔离）。
#
# 用法：
#   sudo ./install-win7games.sh
#   sudo ./install-win7games.sh --dry-run
#   sudo ./install-win7games.sh --with-fonts    # 把 Windows 字体拷进前缀
#   sudo ./install-win7games.sh --no-desktop    # 不建桌面图标，只建应用菜单
#   sudo ./install-win7games.sh --no-theme      # 不注入 Wine Embedded 主题

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARBALL="$REPO_DIR/cache/win7games/win7games-wine-20261205.tar.xz"
FONTS_DIR="$REPO_DIR/cache/windows-fonts/fonts"
TARGET_USER="${SUDO_USER:-}"
PREFIX_NAME=".wine-win7games"
DRY_RUN=0
WITH_FONTS=0
WITH_DESKTOP=1
WITH_THEME=1

while [ $# -gt 0 ]; do
  case "$1" in
    --user)       TARGET_USER="${2:-}"; shift ;;
    --dry-run)    DRY_RUN=1 ;;
    --with-fonts) WITH_FONTS=1 ;;
    --no-desktop) WITH_DESKTOP=0 ;;
    --no-theme)   WITH_THEME=0 ;;
    -h|--help)    sed -n '2,16p' "$0"; exit 0 ;;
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
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>（通常就是 SUDO_USER）"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
[ -f "$TARBALL" ] || die "缺少 $TARBALL（从 ~/inbox 复制）"

HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
PREFIX="$HOME_DIR/$PREFIX_NAME"
GAMES_DEST="$PREFIX/drive_c/Program Files/Microsoft Games"

log "目标用户 $TARGET_USER，前缀 $PREFIX"

# ---------------------------------------------------------------- 依赖
log "安装 wine / xdg-utils"
run pacman -S --needed --noconfirm wine xdg-utils

# ---------------------------------------------------------------- 解包
TMP="$(mktemp -d)"
trap 'chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT
INSTALLER="$TMP/win7games-wine/install.sh"
if [ "$DRY_RUN" -eq 0 ]; then
  log "解包游戏包"
  tar xJf "$TARBALL" -C "$TMP" --no-same-owner
  chown -R "$TARGET_USER" "$TMP"
  [ -f "$INSTALLER" ] || die "压缩包里没有 win7games-wine/install.sh"
else
  printf '    [dry-run] tar xJf %s -C <tmp> --no-same-owner\n' "$TARBALL"
  printf '    [dry-run] chown -R %s <tmp>\n' "$TARGET_USER"
fi

ARGS=(--prefix "$PREFIX")
[ "$WITH_DESKTOP" -eq 0 ] && ARGS+=(--no-desktop)
if [ "$WITH_FONTS" -eq 1 ]; then
  if [ -d "$FONTS_DIR" ] && [ -n "$(find "$FONTS_DIR" -maxdepth 1 -type f -print -quit)" ]; then
    ARGS+=(--fonts "$FONTS_DIR")
  else
    warn "没有 Windows 字体缓存，忽略 --with-fonts（先运行 scripts/capture-windows-fonts.sh）"
  fi
fi
[ "$DRY_RUN" -eq 1 ] && ARGS+=(--dry-run)

# ---------------------------------------------------------------- 安装（以目标用户身份）
log "以 $TARGET_USER 身份运行 install.sh（无头创建 Wine 前缀）"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] runuser -u %s -- env HOME=%s %s %s\n' \
    "$TARGET_USER" "$HOME_DIR" "$INSTALLER" "${ARGS[*]}"
else
  runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" USER="$TARGET_USER" LOGNAME="$TARGET_USER" \
    "$INSTALLER" "${ARGS[@]}"
fi

# ---------------------------------------------------------------- 主题
if [ "$WITH_THEME" -eq 1 ]; then
  if [ -f "$REPO_DIR/cache/wine-theme/Embedded.msstyles" ]; then
    log "注入 Wine Embedded 主题（设为默认）"
    theme_args=(--user "$TARGET_USER" --prefix "$PREFIX")
    [ "$DRY_RUN" -eq 1 ] && theme_args+=(--dry-run)
    "$REPO_DIR/scripts/cachyos/install-wine-theme.sh" "${theme_args[@]}"
  else
    warn "缺少 cache/wine-theme/Embedded.msstyles，跳过主题"
  fi
fi

# ---------------------------------------------------------------- 验收
log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  if [ -d "$GAMES_DEST" ]; then
    n="$(find "$GAMES_DEST" -mindepth 1 -maxdepth 1 -type d | wc -l)"
    ok "游戏已安装：$n 个目录 -> $GAMES_DEST"
  else
    warn "未找到游戏目录 $GAMES_DEST"
  fi
  n="$(find "$HOME_DIR/.local/share/applications" -maxdepth 1 -name 'wine-*.desktop' 2>/dev/null | wc -l)"
  ok "应用菜单项：$n 个"
  if [ "$WITH_DESKTOP" -eq 1 ]; then
    desktop_dir="$HOME_DIR/Desktop"
    [ -d "$desktop_dir" ] || desktop_dir="$HOME_DIR/桌面"
    if [ -d "$desktop_dir" ]; then
      n="$(find "$desktop_dir" -maxdepth 1 -name 'wine-*.desktop' 2>/dev/null | wc -l)"
    else
      n=0
    fi
    ok "桌面图标：$n 个（$desktop_dir）"
  fi
else
  ok "dry-run 结束，未改动系统"
fi
