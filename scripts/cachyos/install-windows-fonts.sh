#!/usr/bin/env bash
# install-windows-fonts.sh — 把缓存的 Windows 字体安装到 CachyOS。
#
# 默认装到 /usr/share/fonts/windows（系统级，需 root）。
# 加 --user <name> 则装到该用户 ~/.local/share/fonts/windows。
#
# 用法：
#   sudo ./install-windows-fonts.sh
#   sudo ./install-windows-fonts.sh --user amon
#   sudo ./install-windows-fonts.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SRC="$REPO_DIR/cache/windows-fonts/fonts"
MANIFEST="$REPO_DIR/cache/windows-fonts/manifest.tsv"
DRY_RUN=0
TARGET_USER=""

while [ $# -gt 0 ]; do
  case "$1" in
    --user)    TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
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

[ -d "$SRC" ] || die "缺少字体缓存 $SRC；先运行 scripts/capture-windows-fonts.sh"
[ -n "$(find "$SRC" -maxdepth 1 -type f \( -iname '*.ttf' -o -iname '*.ttc' -o -iname '*.otf' \) -print -quit)" ] \
  || die "$SRC 里没有字体文件"

if [ -n "$TARGET_USER" ]; then
  [ "$(id -u)" -eq 0 ] || die "--user 模式也需要 sudo（要写用户目录并改属主）"
  id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
  HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
  GROUP="$(id -gn "$TARGET_USER")"
  DEST="$HOME_DIR/.local/share/fonts/windows"
else
  [ "$(id -u)" -eq 0 ] || die "系统级安装需要 sudo；或加 --user <name>"
  DEST="/usr/share/fonts/windows"
fi

log "安装字体 -> $DEST"
run install -d -m755 "$DEST"

shopt -s nullglob
files=("$SRC"/*.ttf "$SRC"/*.ttc "$SRC"/*.otf)
shopt -u nullglob
[ "${#files[@]}" -gt 0 ] || die "没有可安装的 ttf/ttc/otf"

for f in "${files[@]}"; do
  run install -m644 "$f" "$DEST/$(basename "$f")"
done

if [ "$DRY_RUN" -eq 0 ]; then
  if [ -n "$TARGET_USER" ]; then
    chown -R "$TARGET_USER:$GROUP" "$DEST"
    runuser -u "$TARGET_USER" -- fc-cache -f "$DEST" >/dev/null 2>&1 || warn "fc-cache 失败"
  else
    fc-cache -f "$DEST" >/dev/null 2>&1 || warn "fc-cache 失败"
  fi
fi

# 验收
log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  installed="$(find "$DEST" -maxdepth 1 -type f | wc -l)"
  ok "已安装 $installed 个字体文件"
  if command -v fc-list >/dev/null 2>&1; then
    n="$(fc-list --format '%{file}\n' 2>/dev/null | grep -cF "$DEST" || true)"
    ok "fontconfig 已识别 $n 个"
    fc-list --format '%{family}\n' 2>/dev/null | grep -qi "Microsoft YaHei" && ok "中文字体可用（Microsoft YaHei）" || warn "未检测到 Microsoft YaHei"
  fi
  [ -f "$MANIFEST" ] && ok "清单：$MANIFEST"
else
  ok "dry-run 结束，未改动系统"
fi
