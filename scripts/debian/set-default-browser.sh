#!/usr/bin/env bash
# set-default-browser.sh — 把 Chromium 设为桌面默认浏览器（当前用户）。
# 用法：./scripts/debian/set-default-browser.sh
set -euo pipefail
command -v xdg-settings >/dev/null || { echo "需要 xdg-utils" >&2; exit 1; }
xdg-settings set default-web-browser chromium.desktop
xdg-mime default chromium.desktop x-scheme-handler/http
xdg-mime default chromium.desktop x-scheme-handler/https
xdg-mime default chromium.desktop text/html
xdg-mime default chromium.desktop application/xhtml+xml
echo "==> 默认浏览器：$(xdg-settings get default-web-browser)"
