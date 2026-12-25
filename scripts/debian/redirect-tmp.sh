#!/usr/bin/env bash
# redirect-tmp.sh — 项目默认：把 /tmp bind 到磁盘 /var/tmp（跨机型）。
#
# 所有 Debian 机型默认启用，不再只针对 2 GB 的 MacBookAir3,1；tmpfs /tmp
# 在 2 GB 机器上尤其紧张。fstab 片段来自
# configs/fstab.d/10-tmp-var-tmp.conf，重启后生效。
#
# 用法：
#   sudo ./scripts/debian/redirect-tmp.sh
#   sudo ./scripts/debian/redirect-tmp.sh --dry-run
#   sudo ./scripts/debian/redirect-tmp.sh --revert
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FSTAB=/etc/fstab
BIND_SRC="$REPO_DIR/configs/debian/fstab.d/10-tmp-var-tmp.conf"
TMPFS_LINE='tmpfs /tmp tmpfs defaults,noatime,mode=1777 0 0'
DRY_RUN=0
REVERT=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --revert) REVERT=1 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$FSTAB" ] || die "找不到 $FSTAB"
[ -f "$BIND_SRC" ] || die "缺少默认配置 $BIND_SRC"
BIND_LINE="$(grep -m1 -vE '^[[:space:]]*(#|$)' "$BIND_SRC" || true)"
[ -n "$BIND_LINE" ] || die "默认配置 $BIND_SRC 没有 fstab 条目"
action=redirect
[ "$REVERT" -eq 1 ] && action=revert
log "$([ "$REVERT" -eq 1 ] && echo '恢复 /tmp 为 tmpfs' || echo '把 /tmp 重定向到 /var/tmp')"
python3 - "$FSTAB" "$action" "$DRY_RUN" "$BIND_LINE" "$TMPFS_LINE" <<'PY'
import shutil, sys, time
path, action, dry_run, bind_line, tmpfs_line = sys.argv[1:6]
dry_run = dry_run == "1"
with open(path, encoding="utf-8") as f:
    lines = f.readlines()
idx = None; old = None
for i, line in enumerate(lines):
    s = line.strip()
    if not s or s.startswith("#"):
        continue
    parts = s.split()
    if len(parts) >= 2 and parts[1] == "/tmp":
        idx, old = i, s
        break
if action == "revert":
    if idx is None:
        print("未找到 /tmp 的 fstab 条目，无需恢复"); raise SystemExit(0)
    if "tmpfs" in old and "/var/tmp" not in old:
        print("当前已经是 tmpfs /tmp，无需恢复"); raise SystemExit(0)
    new = tmpfs_line
else:
    if idx is not None and "bind" in old and "/var/tmp" in old:
        print("已经配置为 /var/tmp bind mount，无需重复修改"); raise SystemExit(0)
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
if [ "$DRY_RUN" -eq 1 ]; then ok "dry-run 结束，未改动系统"; exit 0; fi
systemctl daemon-reload
if ! findmnt --verify --tab-file "$FSTAB" >/tmp/redirect-tmp-verify.log 2>&1; then
  warn "fstab 校验失败，正在恢复备份"
  latest="$(ls -1t "$FSTAB".bak.* 2>/dev/null | head -1 || true)"
  [ -n "$latest" ] && cat "$latest" > "$FSTAB"
  systemctl daemon-reload
  die "fstab 校验失败：$(tail -3 /tmp/redirect-tmp-verify.log)"
fi
ok "fstab 已更新并通过校验；重启后生效"
echo "  findmnt /tmp"
echo "  df -h /tmp"
echo "  恢复 tmpfs：sudo $0 --revert && sudo reboot"
