#!/usr/bin/env bash
# install-nvm.sh — 用 nvm 安装 Node 24（用户级），不覆盖 Debian nodejs。
#
# 用法：
#   ./scripts/debian/install-nvm.sh
#   ./scripts/debian/install-nvm.sh --archive /path/nvm-v0.40.3.tar.gz
#   ./scripts/debian/install-nvm.sh --dry-run
set -euo pipefail
NVM_VERSION=v0.40.3
NODE_VERSION=24.24.0
NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
export NVM_DIR
ARCHIVE=""
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --archive) ARCHIVE="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -ne 0 ] || die "请以普通用户运行（nvm 是用户级）"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
  if [ -n "$ARCHIVE" ]; then
    [ -f "$ARCHIVE" ] || die "找不到 $ARCHIVE"
    log "从本地 archive 安装 nvm $NVM_VERSION"
    run mkdir -p "$NVM_DIR"
    run tar -xzf "$ARCHIVE" -C "$NVM_DIR" --strip-components=1
  else
    log "下载 nvm $NVM_VERSION"
    run mkdir -p "$NVM_DIR"
    run bash -c "curl -fL --retry 3 https://github.com/nvm-sh/nvm/archive/refs/tags/${NVM_VERSION}.tar.gz | tar -xz -C '$NVM_DIR' --strip-components=1"
  fi
fi
if [ "$DRY_RUN" -eq 0 ]; then
  for f in "$HOME/.zshrc" "$HOME/.bashrc"; do
    [ -f "$f" ] || touch "$f"
    grep -q '# >>> nvm >>>' "$f" || cat >>"$f" <<'BLOCK'

# >>> nvm >>>
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
# <<< nvm <<<
BLOCK
  done
fi
run env NVM_DIR="$NVM_DIR" NVM_NODEJS_ORG_MIRROR=https://npmmirror.com/mirrors/node \
  bash -c '. "$NVM_DIR/nvm.sh"; nvm install '"$NODE_VERSION"'; nvm alias default '"$NODE_VERSION"'; nvm use '"$NODE_VERSION"'; node -v; npm -v'
run bash -c '. "$NVM_DIR/nvm.sh"; nvm use '"$NODE_VERSION"' >/dev/null; npm config set registry https://registry.npmmirror.com; npm config set fetch-retries 5'
ok "nvm + Node $NODE_VERSION 已安装"
