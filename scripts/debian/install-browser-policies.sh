#!/usr/bin/env bash
# install-browser-policies.sh — 写入 Chromium/Chrome/Firefox 策略。
#
# 用法：sudo ./scripts/debian/install-browser-policies.sh [--dry-run]
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DRY_RUN=0
[ "${1:-}" = "--dry-run" ] && DRY_RUN=1
[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

for f in chrome-policies.json chromium-policies.json firefox-policies.json; do
  [ -f "$REPO_DIR/configs/debian/browsers/$f" ] || { echo "缺少 $f" >&2; exit 1; }
done
run install -d /etc/chromium/policies/managed /etc/opt/chrome/policies/managed /etc/firefox/policies
run install -Dm644 "$REPO_DIR/configs/debian/browsers/chromium-policies.json" /etc/chromium/policies/managed/00-homepage.json
run install -Dm644 "$REPO_DIR/configs/debian/browsers/chrome-policies.json" /etc/opt/chrome/policies/managed/00-homepage.json
run install -Dm644 "$REPO_DIR/configs/debian/browsers/firefox-policies.json" /etc/firefox/policies/policies.json
if [ "$DRY_RUN" -eq 0 ]; then
  python3 -m json.tool /etc/chromium/policies/managed/00-homepage.json >/dev/null
  python3 -m json.tool /etc/opt/chrome/policies/managed/00-homepage.json >/dev/null
  python3 -m json.tool /etc/firefox/policies/policies.json >/dev/null
  echo "==> 浏览器策略已写入（重启浏览器生效）"
fi
