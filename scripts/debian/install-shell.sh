#!/usr/bin/env bash
# install-shell.sh — P1：注入 zsh 配置并切换默认 shell。
#
# 用法：
#   sudo ./scripts/debian/install-shell.sh --user apple
#   sudo ./scripts/debian/install-shell.sh --user apple --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/configs/debian/zsh/zshrc"
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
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
[ -f "$SRC" ] || die "缺少 $SRC"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"
ZSH_BIN="$(command -v zsh || true)"
[ -n "$ZSH_BIN" ] || die "zsh 未安装；先跑 install-cli-tools.sh"

log "目标用户 $TARGET_USER（$HOME_DIR），shell $ZSH_BIN"

if [ -e "$HOME_DIR/.zshrc" ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '    [dry-run] cp -a %s %s\n' "$HOME_DIR/.zshrc" "$HOME_DIR/.zshrc.bak.<ts>"
  else
    cp -a "$HOME_DIR/.zshrc" "$HOME_DIR/.zshrc.bak.$(date +%Y%m%d-%H%M%S)"
    log "已备份现有 .zshrc"
  fi
fi

log "注入 $HOME_DIR/.zshrc"
run install -o "$TARGET_USER" -g "$GROUP" -m644 "$SRC" "$HOME_DIR/.zshrc"

if ! grep -qx "$ZSH_BIN" /etc/shells 2>/dev/null; then
  log "把 $ZSH_BIN 加入 /etc/shells"
  run sh -c 'echo "$1" >> /etc/shells' _ "$ZSH_BIN"
fi

CURRENT_SHELL="$(getent passwd "$TARGET_USER" | cut -d: -f7)"
if [ "$CURRENT_SHELL" != "$ZSH_BIN" ]; then
  log "设置默认 shell：$CURRENT_SHELL -> $ZSH_BIN"
  run chsh -s "$ZSH_BIN" "$TARGET_USER"
else
  ok "默认 shell 已是 $ZSH_BIN"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  log "验收"
  runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" zsh -lic \
    'echo "ZSH=$ZSH_VERSION"; print -r -- "PROMPT=$PROMPT"' 2>&1 | tail -5
  for p in \
    /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
    /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  do
    [ -r "$p" ] && ok "插件存在：$p" || warn "缺少插件：$p"
  done
  ok "当前 shell：$(getent passwd "$TARGET_USER" | cut -d: -f7)"
else
  ok "dry-run 结束，未改动系统"
fi
