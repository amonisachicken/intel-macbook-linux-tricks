#!/usr/bin/env bash
# install-cli-tools.sh — 全机型维护工具 + 本机 Neovim/LazyVim 配置注入。
#
# 包：Tier A 维护工具 + powertop + zsh 两个插件（含 7zip）
# Neovim：复制 configs/nvim（init.lua、lazy-lock.json、lua/plugins/init.lua），
#         并从 cache/nvim-lazy/lazy.tar.zst 解出 LazyVim/lazy.nvim 插件树。
#         缓存缺失时回退到 nvim --headless "+Lazy! sync" +qa（需要网络）。
# zsh：复制 configs/zsh/zshrc 到 ~/.zshrc，并把目标用户默认 shell 切到 zsh。
#
# 用法：
#   sudo ./install-cli-tools.sh --user <name>
#   sudo ./install-cli-tools.sh --user <name> --dry-run

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER=""
DRY_RUN=0
PKGS=(
  htop bottom neovim nethogs tmux bat 7zip
  ripgrep fd fzf jq eza duf lsof sysstat
  pciutils usbutils lm_sensors smartmontools nvme-cli btrfs-progs
  cpupower exfatprogs udisks2 ethtool bind github-cli powertop
  zsh zsh-syntax-highlighting zsh-autosuggestions
)
CONF_SRC="$REPO_DIR/configs/nvim"
LAZY_TAR="$REPO_DIR/cache/nvim-lazy/lazy.tar.zst"
ZSH_SRC="$REPO_DIR/configs/zsh/zshrc"
TERM_RUN_SRC="$REPO_DIR/configs/desktop/macbook-terminal-run"
TERM_RUN=/usr/local/bin/macbook-terminal-run

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -n "$TARGET_USER" ] || TARGET_USER="${SUDO_USER:-}"
[ -n "$TARGET_USER" ] || { echo "需要 --user <用户名>" >&2; exit 1; }
id "$TARGET_USER" >/dev/null 2>&1 || { echo "用户不存在：$TARGET_USER" >&2; exit 1; }
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"
[ -d "$CONF_SRC" ] || { echo "缺少 $CONF_SRC" >&2; exit 1; }

log "安装命令行工具：${PKGS[*]}"
run pacman -S --needed --noconfirm "${PKGS[@]}"

CONF_DEST="$HOME_DIR/.config/nvim"
DATA_ROOT="$HOME_DIR/.local/share/nvim"
LAZY_DEST="$DATA_ROOT/lazy"
STAMP="$(date +%Y%m%d-%H%M%S)"

if [ -e "$CONF_DEST" ] && [ "$DRY_RUN" -eq 0 ]; then
  log "备份现有 nvim 配置 -> $CONF_DEST.bak.$STAMP"
  mv "$CONF_DEST" "$CONF_DEST.bak.$STAMP"
fi
log "注入 nvim 配置到 $CONF_DEST"
run install -d -o "$TARGET_USER" -g "$GROUP" "$CONF_DEST"
run cp -a "$CONF_SRC/." "$CONF_DEST/"

if [ -f "$LAZY_TAR" ]; then
  if [ -e "$LAZY_DEST" ] && [ "$DRY_RUN" -eq 0 ]; then
    log "备份现有 lazy 插件树 -> $LAZY_DEST.bak.$STAMP"
    mv "$LAZY_DEST" "$LAZY_DEST.bak.$STAMP"
  fi
  log "解出 LazyVim/lazy.nvim 插件树"
  run install -d -o "$TARGET_USER" -g "$GROUP" "$DATA_ROOT"
  run tar --zstd -xf "$LAZY_TAR" -C "$DATA_ROOT"
  run chown -R "$TARGET_USER:$GROUP" "$CONF_DEST" "$DATA_ROOT"
else
  warn "未找到 $LAZY_TAR；回退为首次 nvim 启动时联网同步"
  run runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" \
    nvim --headless "+Lazy! sync" +qa
fi

if [ "$DRY_RUN" -eq 0 ]; then
  chown -R "$TARGET_USER:$GROUP" "$CONF_DEST" "$DATA_ROOT"
fi

if [ -f "$ZSH_SRC" ]; then
  [ -e "$HOME_DIR/.zshrc" ] && [ "$DRY_RUN" -eq 0 ] && \
    mv "$HOME_DIR/.zshrc" "$HOME_DIR/.zshrc.bak.$STAMP"
  log "注入 zsh 配置到 $HOME_DIR/.zshrc"
  run install -o "$TARGET_USER" -g "$GROUP" -m644 "$ZSH_SRC" "$HOME_DIR/.zshrc"
  if [ "$DRY_RUN" -eq 0 ] && [ "$(getent passwd "$TARGET_USER" | cut -d: -f7)" != "$(command -v zsh)" ]; then
    log "设置 $TARGET_USER 默认 shell -> $(command -v zsh)"
    chsh -s "$(command -v zsh)" "$TARGET_USER" || warn "chsh 失败；可手动 chsh -s /usr/bin/zsh $TARGET_USER"
  fi
else
  warn "缺少 $ZSH_SRC，跳过 zsh 配置"
fi

if [ -f "$TERM_RUN_SRC" ]; then
  run install -Dm755 "$TERM_RUN_SRC" "$TERM_RUN"
    log "给 Terminal=true 的 CLI 条目加终端包装"
    APPS="$HOME_DIR/.local/share/applications"
    for src in /usr/share/applications/*.desktop; do
      [ -f "$src" ] || continue
      grep -q '^Terminal=true' "$src" 2>/dev/null || continue
      id="$(basename "$src")"
      case "$id" in
        open-me-in-terminal.desktop|geoclue-where-am-i.desktop) continue ;;
      esac
      orig_exec="$(grep -m1 '^Exec=' "$src" | cut -d= -f2-)"
      [ -n "$orig_exec" ] || continue
      dest="$APPS/$id"
      if [ -e "$dest" ] && [ "$DRY_RUN" -eq 0 ]; then
        mv "$dest" "$dest.bak.$STAMP"
      fi
      if [ "$DRY_RUN" -eq 1 ]; then
        echo "    [dry-run] $dest: Exec=$TERM_RUN $orig_exec; Terminal=false"
        continue
      fi
      install -d -o "$TARGET_USER" -g "$GROUP" "$APPS"
      tmp="$(mktemp)"
      sed -e "s|^Exec=.*|Exec=$TERM_RUN $orig_exec|"           -e 's|^Terminal=true|Terminal=false|' "$src" > "$tmp"
      install -o "$TARGET_USER" -g "$GROUP" -m644 "$tmp" "$dest"
      rm -f "$tmp"
      ok "CLI 启动器：$id"
    done
    run runuser -u "$TARGET_USER" -- update-desktop-database "$APPS" >/dev/null 2>&1 || true
else
  warn "缺少 $TERM_RUN_SRC，跳过 CLI 终端包装"
fi

ok "完成：命令行工具 + zsh + nvim 配置/Lazy 插件已注入 $TARGET_USER"
