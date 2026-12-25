#!/usr/bin/env bash
# capture-wallpapers.sh — 把本地 macOS 壁纸集缓存进仓库。
#
# 默认源：~/front/macos-wallpaper（按 macOS 版本分目录）
# 缓存位置：cache/wallpapers/images/（已被 .gitignore 排除）
# 清单：cache/wallpapers/manifest.tsv（路径/大小/SHA256/分辨率）
#
# 用法：
#   ./scripts/capture-wallpapers.sh
#   ./scripts/capture-wallpapers.sh --from /path/to/wallpapers

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="~/front/macos-wallpaper"
OUT="$REPO_DIR/cache/wallpapers"
IMAGES="$OUT/images"

while [ $# -gt 0 ]; do
  case "$1" in
    --from)     SRC="${2:-}"; shift ;;
    -h|--help)  sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ -d "$SRC" ] || die "源目录不存在：$SRC"
count="$(find "$SRC" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.heic' -o -iname '*.webp' \) | wc -l)"
[ "$count" -gt 0 ] || die "$SRC 下没有图片"

log "缓存 $count 张壁纸：$SRC -> $IMAGES"
rm -rf "$IMAGES"
mkdir -p "$IMAGES"
cp -a "$SRC/." "$IMAGES/"

log "生成 manifest"
{
  printf 'path\tbytes\tsha256\tdimensions\n'
  ( cd "$IMAGES" && find . -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \
      -o -iname '*.heic' -o -iname '*.webp' \) -printf '%P\n' | sort | while IFS= read -r rel; do
      f="$IMAGES/$rel"
      size="$(stat -c%s "$f")"
      sha="$(sha256sum "$f" | awk '{print $1}')"
      dims="$(identify -format '%wx%h' "$f[0]" 2>/dev/null || echo '-')"
      printf '%s\t%s\t%s\t%s\n' "$rel" "$size" "$sha" "$dims"
    done )
} >"$OUT/manifest.tsv"

{
  echo "# macOS 壁纸校验（相对 images/）"
  ( cd "$IMAGES" && find . -type f -printf '%P\n' | sort | while IFS= read -r rel; do
      sha256sum "$rel"
    done )
} >"$OUT/checksums.sha256"

ok "已缓存 $(find "$IMAGES" -type f | wc -l) 个文件，共 $(du -sh "$IMAGES" | cut -f1)"
ok "清单：$OUT/manifest.tsv"
