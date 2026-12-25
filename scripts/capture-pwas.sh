#!/usr/bin/env bash
# capture-pwas.sh — 把本机已安装的 PWA/Web App 快捷方式捕捉进仓库。
#
# 读取 ~/.local/share/applications/<名称>.desktop，提取 URL、图标、WMClass，
# 复制图标到 cache/pwas/icons/，生成 manifest.tsv。
#
# 用法：
#   ./scripts/capture-pwas.sh
#   ./scripts/capture-pwas.sh --apps "网易云音乐 元宝 豆包 小红书 爱奇艺"

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$REPO_DIR/cache/pwas"
ICONS="$OUT/icons"
APPS_STR="网易云音乐 元宝 豆包 小红书 爱奇艺"

while [ $# -gt 0 ]; do
  case "$1" in
    --apps)    APPS_STR="${2:-}"; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }

mkdir -p "$ICONS"
{
  printf 'name\turl\ticon\twmclass\ticon_sha256\n'
  for name in $APPS_STR; do
    f="$HOME/.local/share/applications/$name.desktop"
    if [ ! -f "$f" ]; then
      warn "跳过（没有 desktop 文件）：$name"
      continue
    fi
    url="$(sed -n 's/^Exec=.*"\(https\?:\/\/[^"]*\)".*/\1/p' "$f" | head -1)"
    icon="$(sed -n 's/^Icon=//p' "$f" | head -1)"
    cls="$(sed -n 's/^StartupWMClass=//p' "$f" | head -1)"
    [ -n "$url" ] || { warn "跳过（没解析到 URL）：$name"; continue; }

    sha="-"
    if [ -n "$icon" ]; then
      # 优先 256x256，退回其它尺寸
      src=""
      for cand in "$HOME/.local/share/icons/hicolor/256x256/apps/$icon.png" \
                  "$HOME/.local/share/icons/hicolor/128x128/apps/$icon.png" \
                  "$HOME/.local/share/icons/hicolor/512x512/apps/$icon.png"; do
        [ -f "$cand" ] && { src="$cand"; break; }
      done
      if [ -n "$src" ]; then
        cp -f "$src" "$ICONS/$icon.png"
        sha="$(sha256sum "$ICONS/$icon.png" | awk '{print $1}')"
      fi
    fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$url" "$icon" "$cls" "$sha"
    ok "$name  <- $url" >&2
  done
} >"$OUT/manifest.tsv"

ok "manifest: $OUT/manifest.tsv"
ok "图标: $(find "$ICONS" -type f | wc -l) 个（已 .gitignore）"
