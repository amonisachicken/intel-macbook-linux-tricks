#!/usr/bin/env bash
# install-password-login.sh — disable LightDM autologin; require password at boot.
# Also makes lightdm-gtk-greeter show and preselect the local account so only
# the password is needed (the project-wide default).
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER="${SUDO_USER:-apple}"
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
if [ "$DRY_RUN" -eq 1 ]; then
  echo "[dry-run] comment autologin-user in /etc/lightdm/lightdm.conf"
  echo "[dry-run] install /etc/lightdm/lightdm.conf.d/60-no-autologin.conf"
  echo "[dry-run] install /etc/lightdm/lightdm.conf.d/50-greeter-show-users.conf"
  echo "[dry-run] remove $TARGET_USER from autologin group if present"
  exit 0
fi
cp -a /etc/lightdm/lightdm.conf "/etc/lightdm/lightdm.conf.bak-password-login-$(date +%Y%m%d-%H%M%S)"
sed -i -E 's/^[[:space:]]*autologin-user=.*/#autologin-user=/' /etc/lightdm/lightdm.conf
sed -i -E 's/^[[:space:]]*autologin-user-timeout=.*/#autologin-user-timeout=/' /etc/lightdm/lightdm.conf
install -d -m755 /etc/lightdm/lightdm.conf.d
install -m644 "$REPO_DIR/configs/debian/lightdm/60-no-autologin.conf" /etc/lightdm/lightdm.conf.d/60-no-autologin.conf
install -m644 "$REPO_DIR/configs/debian/lightdm/50-greeter-show-users.conf" /etc/lightdm/lightdm.conf.d/50-greeter-show-users.conf
if id -nG "$TARGET_USER" | tr ' ' '\n' | grep -qx autologin; then
  gpasswd -d "$TARGET_USER" autologin || true
fi
if lightdm --show-config 2>&1 | grep -qE '^[A-Z]  autologin-user='; then
  die "仍有 autologin-user 生效，请检查 /etc/lightdm/lightdm.conf"
fi
if ! lightdm --show-config 2>&1 | grep -qE '^[A-Z]  greeter-hide-users=false'; then
  die "greeter-hide-users=false 未生效，请检查 /etc/lightdm/lightdm.conf 与 lightdm.conf.d"
fi
ok "已禁用 LightDM autologin；下次开机需要密码登录"
ok "greeter 默认显示并选中本地用户；只需输入密码"
ok "当前会话不会被中断；无需重启 LightDM"
