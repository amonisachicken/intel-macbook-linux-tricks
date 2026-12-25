#!/usr/bin/env bash
# install-nm-applet-autostart.sh — delayed/retrying nm-applet autostart for XFCE.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER="${SUDO_USER:-apple}"
[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
id "$TARGET_USER" >/dev/null 2>&1 || { echo "用户不存在：$TARGET_USER" >&2; exit 1; }
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
install -Dm755 "$REPO_DIR/configs/debian/apps/nm-applet-delayed" /usr/local/bin/nm-applet-delayed
install -d -o "$TARGET_USER" -g "$TARGET_USER" "$HOME_DIR/.config/autostart"
install -m644 -o "$TARGET_USER" -g "$TARGET_USER" "$REPO_DIR/configs/debian/autostart/nm-applet.desktop" "$HOME_DIR/.config/autostart/nm-applet.desktop"
echo "installed /usr/local/bin/nm-applet-delayed"
echo "installed $HOME_DIR/.config/autostart/nm-applet.desktop"
