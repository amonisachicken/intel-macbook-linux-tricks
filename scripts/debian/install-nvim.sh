#!/usr/bin/env bash
# install-nvim.sh — P2：注入 Neovim 配置与离线 Lazy 插件树。
#
# 用法：
#   sudo ./scripts/debian/install-nvim.sh --user apple
#   sudo ./scripts/debian/install-nvim.sh --user apple --dry-run
#   sudo ./scripts/debian/install-nvim.sh --user apple --no-cache

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONF_SRC="$REPO_DIR/configs/debian/nvim"
LAZY_TAR="$REPO_DIR/cache/nvim-lazy/lazy.tar.zst"
SHA_FILE="$REPO_DIR/cache/nvim-lazy/lazy.tar.zst.sha256"
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
WITH_CACHE=1

while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --no-cache) WITH_CACHE=0 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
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
[ -d "$CONF_SRC" ] || die "缺少 $CONF_SRC"
command -v nvim >/dev/null 2>&1 || die "nvim 未安装；先跑 install-cli-tools.sh"
if ! command -v zstd >/dev/null 2>&1; then
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] apt-get install -y --no-install-recommends zstd"
  else
    log "安装 zstd（tar --zstd 需要）"
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends zstd
  fi
fi
[ -f "$LAZY_TAR" ] || die "缺少 $LAZY_TAR"
[ -f "$SHA_FILE" ] || die "缺少 $SHA_FILE"

HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
GROUP="$(id -gn "$TARGET_USER")"
CONF_DEST="$HOME_DIR/.config/nvim"
DATA_ROOT="$HOME_DIR/.local/share/nvim"
LAZY_DEST="$DATA_ROOT/lazy"
TS="$(date +%Y%m%d-%H%M%S)"

EXPECTED="$(tr -d '[:space:]' < "$SHA_FILE")"
ACTUAL="$(sha256sum "$LAZY_TAR" | awk '{print $1}')"
[ -n "$EXPECTED" ] && [ "$EXPECTED" = "$ACTUAL" ] || die "lazy.tar.zst SHA256 不匹配（期望 $EXPECTED，实际 $ACTUAL）"
ok "lazy.tar.zst SHA256：$ACTUAL"

log "目标用户 $TARGET_USER（$HOME_DIR）"
if [ -e "$CONF_DEST" ]; then
  run mv "$CONF_DEST" "$CONF_DEST.bak.$TS"
  log "备份现有 nvim 配置 -> $CONF_DEST.bak.$TS"
fi
log "注入 nvim 配置到 $CONF_DEST"
run install -d -o "$TARGET_USER" -g "$GROUP" "$CONF_DEST"
run cp -a "$CONF_SRC/." "$CONF_DEST/"

if [ "$WITH_CACHE" -eq 1 ]; then
  if [ -e "$LAZY_DEST" ]; then
    run mv "$LAZY_DEST" "$LAZY_DEST.bak.$TS"
    log "备份现有 lazy 插件树 -> $LAZY_DEST.bak.$TS"
  fi
  log "解出离线 Lazy 插件树（7 个插件）"
  run install -d -o "$TARGET_USER" -g "$GROUP" "$DATA_ROOT"
  run tar --zstd -xf "$LAZY_TAR" -C "$DATA_ROOT"
else
  warn "已按 --no-cache 跳过插件树；首次 nvim 启动会尝试联网"
fi
run chown -R "$TARGET_USER:$GROUP" "$CONF_DEST"
if [ "$WITH_CACHE" -eq 1 ]; then
  run chown -R "$TARGET_USER:$GROUP" "$DATA_ROOT"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
  exit 0
fi

log "验收：插件数 / checkhealth"
COUNT="$(runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" \
  nvim --headless "+lua print('PLUGINS=' .. #require('lazy').plugins())" +qa 2>&1 | tee /tmp/nvim-check.log | grep -o 'PLUGINS=[0-9]*' | tail -1 || true)"
echo "$COUNT"
if [ "$COUNT" != "PLUGINS=7" ]; then
  warn "插件数不是 7；输出："
  tail -40 /tmp/nvim-check.log
  warn "按计划：在 Debian 0.10.4 上重建离线缓存，不默认联网 sync。"
  exit 1
fi
ok "插件数 7，配置/缓存就绪"

log "checkhealth"
runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR"   nvim --headless "+checkhealth" +qa > /tmp/nvim-health.log 2>&1 || true
if grep -qiE 'E5108|Error detected|module .* not found' /tmp/nvim-health.log; then
  warn "checkhealth 发现错误："
  tail -40 /tmp/nvim-health.log
  exit 1
fi
ok "checkhealth 无致命错误（详情 /tmp/nvim-health.log）"
