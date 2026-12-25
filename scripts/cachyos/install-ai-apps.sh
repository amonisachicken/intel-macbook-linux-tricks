#!/usr/bin/env bash
# install-ai-apps.sh — 全机型 AI 桌面应用。
#
# 安装：
#   * CachyOS 仓库：chatgpt-desktop claude-desktop cursor-bin antigravity paru
#   * AUR：workbuddy（通过 paru 安装）
#
# 用法：
#   sudo ./install-ai-apps.sh
#   sudo ./install-ai-apps.sh --dry-run
#   sudo ./install-ai-apps.sh --user xiaomaomi
#
# 说明：
#   * paru 拒绝以 root 构建 AUR 包，AUR 步骤会切到 SUDO_USER（或 --user）执行；
#     如该用户的 sudo 凭据未缓存，paru 会要求输入该用户的密码。
#   * base-devel 是 makepkg/AUR 构建依赖，和 paru 一并装好。

set -euo pipefail

DRY_RUN=0
TARGET_USER="${SUDO_USER:-}"

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --user)    TARGET_USER="${2:-}"; shift ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"

REPO_PKGS=(chatgpt-desktop claude-desktop cursor-bin antigravity paru base-devel)

log "安装 CachyOS 仓库中的 AI 桌面应用"
run pacman -S --needed --noconfirm "${REPO_PKGS[@]}"

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] runuser -u ${TARGET_USER:-<user>} -- paru -S --needed --noconfirm workbuddy"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

[ -n "$TARGET_USER" ] || die "无法确定 AUR 构建用户，请加 --user <普通用户>"
[ "$TARGET_USER" != "root" ] || die "paru 不能用 root 构建 AUR 包；请加 --user <普通用户>"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

if pacman -Q workbuddy >/dev/null 2>&1; then
  ok "workbuddy 已安装，跳过 AUR 构建"
else
  log "安装 AUR 包 workbuddy（以 $TARGET_USER 身份，paru 可能询问 sudo 密码）"
  runuser -u "$TARGET_USER" -- env HOME="$TARGET_HOME" \
    sh -c 'cd "$HOME" && exec /usr/bin/paru -S --needed --noconfirm workbuddy'
fi

missing=()
for p in "${REPO_PKGS[@]}" workbuddy; do
  pacman -Q "$p" >/dev/null 2>&1 || missing+=("$p")
done
if [ "${#missing[@]}" -ne 0 ]; then
  die "仍缺少：${missing[*]}"
fi
ok "AI 桌面应用全部已安装：${REPO_PKGS[*]} workbuddy"
