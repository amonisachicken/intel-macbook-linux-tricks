#!/usr/bin/env bash
# install-limine-default.sh — 安装 Limine 顶层 direct 默认项及其维护钩子。
#
# 解决的问题：limine-entry-tool 把内核放在 /+CachyOS 子菜单，Limine 默认只能停在该
# 子菜单。本脚本安装：
#   - /usr/local/bin/fix-limine-default（修复当前 limine.conf 并重加顶层 direct）
#   - /etc/pacman.d/hooks/99-limine-default.hook（内核/Limine 包事务后重跑）
#   - /etc/boot/hooks/post.d/80-limine-default（每次 limine-mkinitcpio 生成配置后重跑）
# 最后一个钩子覆盖非内核事务（例如 facetimehd-dkms 重装）触发的 initramfs 重建，
# 避免 direct 条目里的 BLAKE2b 哈希过期导致 Limine 校验失败/启动 panic。
#
# 用法：
#   sudo ./install-limine-default.sh
#   sudo ./install-limine-default.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f /boot/limine.conf ] || die "缺少 /boot/limine.conf（不是 Limine 启动）"
[ -f "$REPO_DIR/scripts/cachyos/fix-limine-default.sh" ] || die "缺少 fix-limine-default.sh 源文件"
[ -f "$REPO_DIR/configs/pacman/hooks/99-limine-default.hook" ] || die "缺少 99-limine-default.hook"
[ -f "$REPO_DIR/configs/boot/hooks/post.d/80-limine-default" ] || die "缺少 80-limine-default 钩子"

log "安装 fix-limine-default 与两个维护钩子"
run install -Dm755 "$REPO_DIR/scripts/cachyos/fix-limine-default.sh" /usr/local/bin/fix-limine-default
run install -Dm644 "$REPO_DIR/configs/pacman/hooks/99-limine-default.hook" /etc/pacman.d/hooks/99-limine-default.hook
run install -Dm755 "$REPO_DIR/configs/boot/hooks/post.d/80-limine-default" /etc/boot/hooks/post.d/80-limine-default

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] /usr/local/bin/fix-limine-default"
  ok "dry-run 结束，未改动系统"
else
  /usr/local/bin/fix-limine-default
  ok "已安装：顶层 direct 条目会在每次 initramfs 重建后自动刷新"
fi
