#!/usr/bin/env bash
# install-wallpapers.sh — 把缓存的 macOS 壁纸注入 CachyOS。
#
# 安装布局：
#   /usr/share/backgrounds/macos/<版本>/<文件>        真实文件（保留版本分组）
#   /usr/share/backgrounds/macos-<版本>-<文件>        指向真实文件的符号链接
#
# 为什么要顶层符号链接：Pantheon/GNOME 的壁纸选择器通常只扫
# /usr/share/backgrounds 这一层，不递归子目录；链接能保证它们出现在列表里。
#
# 用法：
#   sudo ./install-wallpapers.sh
#   sudo ./install-wallpapers.sh --dry-run
#   sudo ./install-wallpapers.sh --no-links     # 不建顶层链接

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/cache/wallpapers/images"
DEST="/usr/share/backgrounds/macos"
DRY_RUN=0
WITH_LINKS=1

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)  DRY_RUN=1 ;;
    --no-links) WITH_LINKS=0 ;;
    -h|--help)  sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ -d "$SRC" ] || die "缺少壁纸缓存 $SRC；先运行 scripts/capture-wallpapers.sh"
[ -n "$(find "$SRC" -type f -print -quit)" ] || die "$SRC 为空"
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"

log "安装壁纸 -> $DEST"
while IFS= read -r rel; do
  run install -Dm644 "$SRC/$rel" "$DEST/$rel"
done < <(cd "$SRC" && find . -type f -printf '%P\n' | sort)

if [ "$WITH_LINKS" -eq 1 ]; then
  log "创建顶层符号链接（保证出现在壁纸选择器里）"
  while IFS= read -r rel; do
    link="/usr/share/backgrounds/macos-${rel//\//-}"
    run ln -sfn "macos/$rel" "$link"
  done < <(cd "$SRC" && find . -type f -printf '%P\n' | sort)
fi

log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  n="$(find "$DEST" -type f | wc -l)"
  ok "已安装 $n 个壁纸文件"
  [ "$WITH_LINKS" -eq 1 ] && ok "顶层链接 $(find /usr/share/backgrounds -maxdepth 1 -type l -name 'macos-*' | wc -l) 个"
  ls "$DEST" | sed 's/^/    /' | head -10
else
  ok "dry-run 结束，未改动系统"
fi
