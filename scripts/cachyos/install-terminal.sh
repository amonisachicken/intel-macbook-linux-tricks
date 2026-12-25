#!/usr/bin/env bash
# install-terminal.sh — 装终端字体（Maple Mono NF CN）与 Alacritty 配置。
#
# 范围（故意的）：
#   * 字体：把 cache/fonts/maple-mono/ 的 16 个字重装到 /usr/share/fonts/truetype/maple-mono/，
#           并刷新 fontconfig 缓存。系统级安装，多用户共享，不占用户家目录。
#   * Alacritty：装包（若缺）+ 把 configs/alacritty/ 的 alacritty.toml 与 themes/ 同步到
#           目标用户的 ~/.config/alacritty/（已有配置先备份）。
#   * **不碰 Pantheon 终端**（io.elementary.terminal）：不改它的 dconf、桌面项或字体设置。
#
# 用法：
#   sudo ./install-terminal.sh --user <name>
#   sudo ./install-terminal.sh --user <name> --dry-run
#   sudo ./install-terminal.sh --user <name> --no-fonts       # 只同步 alacritty 配置
#   sudo ./install-terminal.sh --user <name> --no-alacritty   # 只装字体

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FONT_SRC="$REPO_DIR/cache/fonts/maple-mono"
FONT_DEST="/usr/share/fonts/truetype/maple-mono"
ALA_SRC="$REPO_DIR/configs/alacritty"

TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
WITH_FONTS=1
WITH_ALACRITTY=1

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --no-fonts) WITH_FONTS=0 ;;
    --no-alacritty) WITH_ALACRITTY=0 ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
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
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"

# ---------------------------------------------------------------- 字体
if [ "$WITH_FONTS" -eq 1 ]; then
  [ -d "$FONT_SRC" ] || die "缺少 $FONT_SRC（跨机器先 rsync cache/fonts/maple-mono/）"
  COUNT="$(find "$FONT_SRC" -name '*.ttf' | wc -l)"
  [ "$COUNT" -gt 0 ] || die "$FONT_SRC 里没有 .ttf（字体不入 Git，需要 rsync）"

  log "校验 Maple Mono NF CN（$COUNT 个字重）"
  if [ -f "$FONT_SRC/SHA256SUMS" ] && [ "$DRY_RUN" -eq 0 ]; then
    ( cd "$FONT_SRC" && sha256sum -c --quiet SHA256SUMS ) || die "字体 SHA256 校验失败"
    ok "SHA256 校验通过"
  fi

  log "安装到 $FONT_DEST"
  run install -d -m755 "$FONT_DEST"
  for f in "$FONT_SRC"/*.ttf; do
    run install -m644 "$f" "$FONT_DEST/$(basename "$f")"
  done
  if [ "$DRY_RUN" -eq 0 ]; then
    fc-cache -f >/dev/null 2>&1 || warn "fc-cache 失败"
    N="$(fc-list 2>/dev/null | grep -ci 'Maple Mono NF CN')"
    [ "$N" -gt 0 ] && ok "fontconfig 已识别 Maple Mono NF CN（$N 个条目）" || warn "fontconfig 没认到字体"
  fi
else
  warn "按 --no-fonts 跳过字体"
fi

# ---------------------------------------------------------------- Alacritty
if [ "$WITH_ALACRITTY" -eq 1 ]; then
  [ -f "$ALA_SRC/alacritty.toml" ] || die "缺少 $ALA_SRC/alacritty.toml"

  if ! pacman -Qq alacritty >/dev/null 2>&1; then
    log "安装 alacritty（首次）"
    run pacman -S --needed --noconfirm alacritty
  fi

  ALA_DEST="$HOME_DIR/.config/alacritty"
  log "同步 Alacritty 配置到 $ALA_DEST"
  if [ -e "$ALA_DEST/alacritty.toml" ] && [ "$DRY_RUN" -eq 0 ]; then
    cp -a "$ALA_DEST/alacritty.toml" "$ALA_DEST/alacritty.toml.bak.$(date +%Y%m%d-%H%M%S)"
  fi
  run install -d -m755 -o "$TARGET_USER" -g "$GROUP" "$ALA_DEST" "$ALA_DEST/themes"
  run install -m644 -o "$TARGET_USER" -g "$GROUP" "$ALA_SRC/alacritty.toml" "$ALA_DEST/alacritty.toml"
  for t in "$ALA_SRC"/themes/*.toml; do
    [ -f "$t" ] || continue
    run install -m644 -o "$TARGET_USER" -g "$GROUP" "$t" "$ALA_DEST/themes/$(basename "$t")"
  done
  ok "已同步：alacritty.toml + $(ls "$ALA_SRC"/themes/*.toml 2>/dev/null | wc -l) 个主题"
  echo "  字体由 alacritty.toml 指定为 Maple Mono NF CN；Pantheon 终端未改动"
else
  warn "按 --no-alacritty 跳过 Alacritty"
fi

ok "完成"
