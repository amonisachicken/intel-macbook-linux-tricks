#!/usr/bin/env bash
# capture-fcitx5.sh — 把当前用户的 fcitx5 设置捕捉进仓库，供新机复用。
#
# 捕捉内容：
#   * profile（输入法组、默认输入法）
#   * conf/*.conf（拼音、标点、简繁转换、界面、通知等；跳过 cached_layouts 缓存）
#   * userdata/pinyin/user.dict（学到的词频；--with-history 才带 user.history）
#   * rime 配置（如果存在，只取顶层 yaml/txt，不含 build/ 缓存）
#   * environment.conf（新机需要写入的 IM 环境变量）
#   * manifest.txt（版本、包、哈希）
#
# 用法：
#   ./scripts/capture-fcitx5.sh
#   ./scripts/capture-fcitx5.sh --with-history
#   ./scripts/capture-fcitx5.sh --out /tmp/fcitx-snapshot

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$REPO_DIR/configs/fcitx5"
WITH_HISTORY=0

while [ $# -gt 0 ]; do
  case "$1" in
    --with-history) WITH_HISTORY=1 ;;
    --out)          OUT="${2:-}"; shift ;;
    -h|--help)      sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

die() { echo "[x] $*" >&2; exit 1; }
log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }

command -v fcitx5 >/dev/null 2>&1 || die "未安装 fcitx5"

CONF="${XDG_CONFIG_HOME:-$HOME/.config}/fcitx5"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/fcitx5"
[ -d "$CONF" ] || die "找不到 fcitx5 配置目录：$CONF"
[ -f "$CONF/profile" ] || die "缺少 $CONF/profile"

log "捕捉 fcitx5 设置 -> $OUT"
mkdir -p "$OUT/conf" "$OUT/userdata/pinyin"

install -m644 "$CONF/profile" "$OUT/profile"

shopt -s nullglob
for f in "$CONF"/conf/*.conf; do
  base="$(basename "$f")"
  [ "$base" = "cached_layouts" ] && continue
  install -m644 "$f" "$OUT/conf/$base"
done
shopt -u nullglob

if [ -f "$DATA/pinyin/user.dict" ]; then
  install -m644 "$DATA/pinyin/user.dict" "$OUT/userdata/pinyin/user.dict"
  ok "已捕捉拼音用户词库 user.dict"
fi
if [ "$WITH_HISTORY" -eq 1 ] && [ -f "$DATA/pinyin/user.history" ]; then
  install -m644 "$DATA/pinyin/user.history" "$OUT/userdata/pinyin/user.history"
  ok "已捕捉输入历史 user.history（含原始按键记录，注意隐私）"
fi

if [ -d "$DATA/rime" ]; then
  mkdir -p "$OUT/userdata/rime"
  for f in "$DATA"/rime/*.yaml "$DATA"/rime/*.txt; do
    [ -e "$f" ] || continue
    install -m644 "$f" "$OUT/userdata/rime/$(basename "$f")"
  done
  ok "已捕捉 rime 顶层配置（不含 build/ 缓存）"
fi

# 新机需要的环境变量；沿用 fcitx 官方推荐值
cat >"$OUT/environment.conf" <<'EOF'
# 由 capture-fcitx5.sh 生成；desktop-fcitx5.sh 会写入 /etc/environment
# 与 ~/.config/environment.d/90-fcitx5.conf。
# Wayland 下 GTK 也可以走 text-input 协议，但显式指定可兼顾 XWayland/X11 应用。
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
SDL_IM_MODULE=fcitx
EOF

default_im="$(sed -n 's/^DefaultIM=//p' "$CONF/profile" | head -1)"
enabled="$(awk '
  /^\[Groups\/0\/Items\// { initem=1; next }
  /^\[/ { initem=0 }
  initem && /^Name=/ { sub(/^Name=/, ""); printf "%s ", $0 }
' "$CONF/profile")"

{
  echo "# 由 capture-fcitx5.sh 生成"
  echo "captured_at=$(date -Is)"
  echo "host=$(uname -n)"
  echo "fcitx5_version=$(fcitx5 --version 2>/dev/null | head -1)"
  echo "default_im=$default_im"
  echo "enabled_ims=$enabled"
  echo "current_im=$(fcitx5-remote -n 2>/dev/null || echo unknown)"
  echo "packages=$(pacman -Qq 2>/dev/null | grep '^fcitx5' | tr '\n' ' ')"
  echo "# files"
  ( cd "$OUT" && find . -type f ! -name manifest.txt -print0 | sort -z | xargs -0 sha256sum )
} >"$OUT/manifest.txt"

ok "完成：$(find "$OUT" -type f | wc -l) 个文件"
echo "    默认输入法: ${default_im:-?}"
echo "    已启用: ${enabled:-?}"
echo "    下一步：sudo ./scripts/cachyos/desktop-fcitx5.sh"
