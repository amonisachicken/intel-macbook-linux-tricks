#!/usr/bin/env bash
# use-ustc-mirrors.sh — 把 Debian 的 APT 源切到 USTC（全仓默认）。
#
# 用法：
#   sudo ./scripts/debian/use-ustc-mirrors.sh              # 写入 + apt update
#   sudo ./scripts/debian/use-ustc-mirrors.sh --dry-run    # 只打印
#   sudo ./scripts/debian/use-ustc-mirrors.sh --no-update  # 只写源
#
# 设计：
#   * 从 /etc/os-release 读 VERSION_CODENAME（trixie/bookworm/...）；
#   * 备份 sources.list 与 Debian 自带 deb822 文件；
#   * 只动 Debian 官方源，不碰第三方 sources.list.d 文件；
#   * 模板在 configs/apt/sources.list.in。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TPL="$REPO_DIR/configs/debian/apt/sources.list.in"
DRY_RUN=0
DO_UPDATE=1

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)  DRY_RUN=1 ;;
    --no-update) DO_UPDATE=0 ;;
    -h|--help)  sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$TPL" ] || die "缺少模板：$TPL"
[ -r /etc/os-release ] || die "缺少 /etc/os-release"
. /etc/os-release

CODENAME="${VERSION_CODENAME:-}"
[ -n "$CODENAME" ] || die "无法从 /etc/os-release 读取 VERSION_CODENAME"
case " ${ID:-} ${ID_LIKE:-} " in
  *debian*) : ;;
  *) warn "当前不是 Debian 系（ID=${ID:-unknown}），仍按 Debian 源模板写入" ;;
esac

RENDERED="$(sed "s/@CODENAME@/${CODENAME}/g" "$TPL")"

if [ "$DRY_RUN" -eq 1 ]; then
  say "dry-run：将写入 /etc/apt/sources.list（$CODENAME）"
  printf '%s\n' "$RENDERED"
  [ "$DO_UPDATE" -eq 1 ] && say "dry-run：将执行 apt-get update"
  exit 0
fi

TS="$(date +%Y%m%d-%H%M%S)-$$"
backup() {
  [ -e "$1" ] || return 0
  cp -a "$1" "$1.bak.$TS"
  say "备份 $1 -> $1.bak.$TS"
}

backup /etc/apt/sources.list
for f in /etc/apt/sources.list.d/debian.sources \
         /etc/apt/sources.list.d/debian-security.sources; do
  if [ -f "$f" ]; then
    backup "$f"
    rm -f "$f"
    say "移除 Debian 自带 deb822 源：$f"
  fi
done

printf '%s\n' "$RENDERED" > /etc/apt/sources.list
chmod 644 /etc/apt/sources.list
say "已写入 USTC 源：/etc/apt/sources.list（$CODENAME）"

if [ "$DO_UPDATE" -eq 1 ]; then
  say "apt-get update"
  apt-get update
fi

say "完成。当前源："
grep -E '^deb ' /etc/apt/sources.list || true
