#!/usr/bin/env bash
# install-chromium-wrapper.sh — 避免 appmenu-gtk-module 被 Chromium 重复加载。
#
# 用法：sudo ./scripts/debian/install-chromium-wrapper.sh
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
install -Dm755 "$REPO_DIR/configs/debian/apps/chromium-wrapper" /usr/local/bin/chromium
install -Dm644 "$REPO_DIR/configs/debian/apps/chromium.desktop" /usr/local/share/applications/chromium.desktop
echo "==> 已安装 /usr/local/bin/chromium 和桌面覆盖项"
grep -nE '^Exec=' /usr/local/share/applications/chromium.desktop
