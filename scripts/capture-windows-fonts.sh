#!/usr/bin/env bash
# capture-windows-fonts.sh — 把 Windows 容器里的字体缓存到本机。
#
# 默认只缓存 Linux 能用的 TrueType/OpenType：
#   *.ttf  *.ttc  *.otf
# Windows 专用的位图字体 *.fon 默认跳过（Linux/FreeType 不加载），可加 --with-fon。
#
# 用法：
#   ./scripts/capture-windows-fonts.sh
#   ./scripts/capture-windows-fonts.sh --with-fon
#   WINDOWS_HOST=win4wine ./scripts/capture-windows-fonts.sh
#
# 依赖：ssh 到 Windows 容器（默认 Host 别名 win）、tar（Windows 自带）、scp、fc-scan。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$REPO_DIR/cache/windows-fonts"
FONTS="$OUT/fonts"
HOST="${WINDOWS_HOST:-win}"
WITH_FON=0

while [ $# -gt 0 ]; do
  case "$1" in
    --with-fon) WITH_FON=1 ;;
    --host)     HOST="${2:-win}"; shift ;;
    -h|--help)  sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

command -v fc-scan >/dev/null 2>&1 || die "缺少 fc-scan（pacman -S fontconfig）"

log "连接 Windows（$HOST）"
ssh -o ConnectTimeout=10 "$HOST" 'ver' >/dev/null 2>&1 || die "无法 SSH 到 $HOST（容器可能未启动：docker start windows）"
winver="$(ssh "$HOST" 'ver' 2>/dev/null | tr -d '\r' | tr '\n' ' ')"

TMP="$(mktemp -d)"
trap 'chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT

log "在 Windows 内打包 C:\\Windows\\Fonts"
ssh "$HOST" 'tar -cf C:\fonts-all.tar -C C:\Windows\Fonts .' || die "Windows 打包失败"
log "下载归档"
scp -q "$HOST:C:/fonts-all.tar" "$TMP/fonts.tar" || die "scp 失败"
ssh "$HOST" 'del C:\fonts-all.tar' >/dev/null 2>&1 || true

log "解包并筛选字体"
mkdir -p "$TMP/extract"
tar xf "$TMP/fonts.tar" -C "$TMP/extract" --no-same-permissions

rm -rf "$FONTS"
mkdir -p "$FONTS"
find "$TMP/extract" -maxdepth 1 -type f \
  \( -iname '*.ttf' -o -iname '*.ttc' -o -iname '*.otf' \) \
  -exec cp -p {} "$FONTS/" \;
if [ "$WITH_FON" -eq 1 ]; then
  find "$TMP/extract" -maxdepth 1 -type f -iname '*.fon' -exec cp -p {} "$FONTS/" \;
fi

count="$(find "$FONTS" -type f | wc -l)"
[ "$count" -gt 0 ] || die "没有筛出字体"

log "生成 manifest（家族名 / 大小 / SHA256）"
{
  printf 'file\tbytes\tsha256\tfamilies\n'
  for f in "$FONTS"/*; do
    [ -f "$f" ] || continue
    size="$(stat -c%s "$f")"
    sha="$(sha256sum "$f" | awk '{print $1}')"
    fams="$(fc-scan --format '%{family}\n' "$f" 2>/dev/null | tr '\n' '/' | sed 's:/$::')"
    printf '%s\t%s\t%s\t%s\n' "$(basename "$f")" "$size" "$sha" "$fams"
  done
} >"$OUT/manifest.tsv"

{
  echo "# Windows 字体缓存校验"
  echo "# 生成时间 $(date -Is)"
  ( cd "$FONTS" && sha256sum * )
} >"$OUT/checksums.sha256"

total="$(du -sh "$FONTS" | cut -f1)"
ok "已缓存 $count 个字体，共 $total -> $FONTS"
ok "清单：$OUT/manifest.tsv"
printf '    Windows: %s\n' "$winver"
