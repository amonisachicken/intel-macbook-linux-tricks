#!/usr/bin/env bash
# redirect-tmp.sh — 把 /tmp 从 tmpfs 改到磁盘上的 /var/tmp（bind mount）。
#
# 适用：8 GB 内存的 Intel Mac。/tmp 默认只有约 3.9 GB，星火商店安装
# WPS（Installed-Size 约 4.06 GiB）等大包会因解包空间不足失败。
#
# 用法：
#   sudo ./redirect-tmp.sh
#   sudo ./redirect-tmp.sh --dry-run
#   sudo ./redirect-tmp.sh --revert
#
# 修改后需要重启，`/tmp` 才会切成 bind mount。

set -euo pipefail

FSTAB="/etc/fstab"
BIND_LINE='/var/tmp /tmp none bind,nosuid,nodev,nofail,x-systemd.requires-mounts-for=/var/tmp 0 0'
TMPFS_LINE='tmpfs /tmp tmpfs defaults,noatime,mode=1777 0 0'
DRY_RUN=0
REVERT=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --revert)  REVERT=1 ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$FSTAB" ] || die "找不到 $FSTAB"

action="redirect"
[ "$REVERT" -eq 1 ] && action="revert"

log "$([ "$REVERT" -eq 1 ] && echo '恢复 /tmp 为 tmpfs' || echo '把 /tmp 重定向到 /var/tmp')"
python3 - "$FSTAB" "$action" "$DRY_RUN" "$BIND_LINE" "$TMPFS_LINE" <<'PY'
import shutil
import sys
import time

path, action, dry_run, bind_line, tmpfs_line = sys.argv[1:6]
dry_run = dry_run == "1"

with open(path, encoding="utf-8") as f:
    lines = f.readlines()

idx = None
old = None
for i, line in enumerate(lines):
    s = line.strip()
    if not s or s.startswith("#"):
        continue
    parts = s.split()
    if len(parts) >= 2 and parts[1] == "/tmp":
        idx = i
        old = s
        break

if action == "revert":
    if idx is None:
        print("未找到 /tmp 的 fstab 条目，无需恢复")
        raise SystemExit(0)
    if "tmpfs" in old and "/var/tmp" not in old:
        print("当前已经是 tmpfs /tmp，无需恢复")
        raise SystemExit(0)
    new = tmpfs_line
else:
    if idx is not None and "bind" in old and "/var/tmp" in old:
        print("已经配置为 /var/tmp bind mount，无需重复修改")
        raise SystemExit(0)
    new = bind_line

if dry_run:
    print(f"    [dry-run] 旧: {old or '(无 /tmp 行，将追加)'}")
    print(f"    [dry-run] 新: {new}")
    raise SystemExit(0)

backup = f"{path}.bak.{time.strftime('%Y%m%d-%H%M%S')}"
shutil.copy2(path, backup)
if idx is None:
    lines.append(new + "\n")
else:
    lines[idx] = new + "\n"
with open(path, "w", encoding="utf-8") as f:
    f.writelines(lines)
print(f"    已备份: {backup}")
print(f"    已写入: {new}")
PY

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
  exit 0
fi

systemctl daemon-reload
if ! findmnt --verify --tab-file "$FSTAB" >/tmp/redirect-tmp-verify.log 2>&1; then
  warn "fstab 校验失败，正在恢复备份"
  latest="$(ls -1t "$FSTAB".bak.* 2>/dev/null | head -1 || true)"
  [ -n "$latest" ] && cat "$latest" > "$FSTAB"
  systemctl daemon-reload
  die "fstab 校验失败：$(tail -3 /tmp/redirect-tmp-verify.log)"
fi

ok "fstab 已更新并通过校验"
echo
echo "重启后生效："
echo "  findmnt /tmp"
echo "  df -h /tmp"
echo
echo "恢复 tmpfs：sudo $0 --revert && sudo reboot"
