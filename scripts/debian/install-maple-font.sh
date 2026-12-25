#!/usr/bin/env bash
# install-maple-font.sh — 安装本地缓存的 Maple Mono NF CN 字体。
# 用法：sudo ./scripts/debian/install-maple-font.sh --source /path/to/NF-CN
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC=""
DRY_RUN=0
DEST=/usr/local/share/fonts/maple-mono
while [ $# -gt 0 ]; do
  case "$1" in
    --source) SRC="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$SRC" ] && [ -d "$SRC" ] || die "请用 --source 指向 NF-CN 目录"
shopt -s nullglob
files=("$SRC"/*.ttf)
shopt -u nullglob
[ "${#files[@]}" -gt 0 ] || die "目录里没有 .ttf"
[ "$DRY_RUN" -eq 0 ] && install -d -m755 "$DEST"
for f in "${files[@]}"; do run install -m644 "$f" "$DEST/$(basename "$f")"; done
if [ "$DRY_RUN" -eq 0 ]; then fc-cache -f "$DEST" >/dev/null 2>&1 || true; fi
ok "已安装 ${#files[@]} 个 Maple Mono NF CN 字体到 $DEST"
