#!/usr/bin/env bash
# ensure-cdrom-group.sh — 有内置光驱的机型：确保目标用户在 cdrom 组，
# 并配置 Brasero/wodim 需要的 memlock 限制。
#
# 项目默认：带内置光驱（/dev/sr*）的机型，目标桌面用户必须属于 cdrom 组
# （/dev/sr0 通常 root:cdrom 0660），并安装 /etc/security/limits.d 的
# @cdrom memlock 65536（KB）配置；cdrkit/wodim 需要 >16MiB 的锁定内存，
# Debian 默认 8MiB 硬限制会让 Brasero 刻录失败（exit 11）。无光驱机型
# （如 MacBook Air）自动跳过，不报错。
#
# 用法：
#   sudo ./scripts/debian/ensure-cdrom-group.sh --user owner
#   sudo ./scripts/debian/ensure-cdrom-group.sh --user owner --dry-run
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MEMLOCK_CONF="$REPO_DIR/configs/debian/security/limits.d/90-optical-memlock.conf"
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
while [ $# -gt 0 ]; do
  case "$1" in
    --user) TARGET_USER="${2:-}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"

# 没有 /sys/block/sr*（或 /dev/sr*）就视为无内置光驱：这是无光驱机型的默认结果。
if ! ls /sys/block/sr* >/dev/null 2>&1 && ! ls /dev/sr* >/dev/null 2>&1; then
  ok "未发现光驱（sr*），跳过 cdrom 组检查"
  exit 0
fi

getent group cdrom >/dev/null 2>&1 || die "系统没有 cdrom 组"
if id -nG "$TARGET_USER" | tr ' ' '\n' | grep -qx cdrom; then
  ok "$TARGET_USER 已在 cdrom 组"
else
  say "把 $TARGET_USER 加入 cdrom 组"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '    [dry-run] usermod -aG cdrom %s\n' "$TARGET_USER"
  else
    usermod -aG cdrom "$TARGET_USER"
    if id -nG "$TARGET_USER" | tr ' ' '\n' | grep -qx cdrom; then
      ok "已加入 cdrom 组"
    else
      die "加入 cdrom 组失败"
    fi
  fi
fi

# Brasero 使用 cdrkit 的 wodim；Debian 默认 8MiB memlock 硬限制会导致
# "Cannot get mmap for 16781312 Bytes on /dev/zero" / exit 11。
if [ -f "$MEMLOCK_CONF" ]; then
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '    [dry-run] install %s /etc/security/limits.d/90-optical-memlock.conf\n' "$MEMLOCK_CONF"
  else
    install -Dm644 "$MEMLOCK_CONF" /etc/security/limits.d/90-optical-memlock.conf
    ok "已安装 /etc/security/limits.d/90-optical-memlock.conf（@cdrom memlock 65536 KB）"
  fi
else
  warn "缺少 $MEMLOCK_CONF；未配置 wodim memlock"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  ok "完成；组/限制在重新登录（或重启）后对桌面会话生效"
  printf '    当前会话可临时用：sudo prlimit --pid <pid> --memlock=67108864:67108864\n'
fi
