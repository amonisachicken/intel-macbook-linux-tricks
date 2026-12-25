#!/usr/bin/env bash
# install-gui-apps.sh — 安装精选 GUI 应用（Debian 13）。
#
# 用法：sudo ./scripts/debian/install-gui-apps.sh [--dry-run]
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LIST="$REPO_DIR/configs/debian/apps/packages.txt"
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$LIST" ] || { echo "缺少 $LIST" >&2; exit 1; }

mapfile -t PKGS < <(grep -vE '^[[:space:]]*(#|$)' "$LIST")
echo "==> 安装 ${#PKGS[@]} 个包：${PKGS[*]}"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '    [dry-run] apt-get install -y --no-install-recommends %s\n' "${PKGS[*]}"
  exit 0
fi
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends "${PKGS[@]}"
install -Dm755 "$REPO_DIR/configs/debian/apps/webapp-launch" /usr/local/bin/webapp-launch
fc-cache -f >/dev/null 2>&1 || true
echo "==> 验收"
for p in "${PKGS[@]}"; do dpkg-query -W -f='${Status}\n' "$p" 2>/dev/null | grep -q 'install ok installed' || { echo "缺少 $p" >&2; exit 1; }; done
fc-list --format '%{family}\n' 2>/dev/null | grep -qi 'Noto Sans CJK' && echo "    Noto CJK OK"
fc-list --format '%{family}\n' 2>/dev/null | grep -qi 'Liberation Sans' && echo "    Liberation OK"
echo "    应用安装完成；webapp-launch 已写入 /usr/local/bin"
