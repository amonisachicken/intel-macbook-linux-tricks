#!/usr/bin/env bash
# set-mem-sleep.sh — 把 CachyOS/Limine 的首选睡眠模式设为 s2idle 或 deep。
#
# 背景：MacBookPro14,1 的 BCM4350 + brcmfmac 在 deep S3 恢复后会失联；
# 配合 thunderbolt/brcmfmac 两个 sleep hook 后，deep 实测 10h 仅掉 0.39Wh。
#
# 用法：
#   sudo ./set-mem-sleep.sh s2idle       # 设为 s2idle
#   sudo ./set-mem-sleep.sh deep         # 设为 deep S3
#   sudo ./set-mem-sleep.sh --dry-run
#   sudo ./set-mem-sleep.sh --revert     # 移除 mem_sleep_default 参数
#
# 修改的是 /etc/default/limine 的 KERNEL_CMDLINE[default]，
# 再调用 limine-update 重新生成 /boot/limine.conf；重启后生效。

set -euo pipefail

LIMINE_DEFAULT="/etc/default/limine"
LIMINE_CONFIG="/boot/limine.conf"
TARGET="s2idle"
DRY_RUN=0
REVERT=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --revert)  REVERT=1 ;;
    s2idle|deep) TARGET="$1" ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$LIMINE_DEFAULT" ] || die "未找到 $LIMINE_DEFAULT（不是 Limine 启动？）"
command -v limine-update >/dev/null 2>&1 || die "未找到 limine-update"

log "$([ "$REVERT" -eq 1 ] && echo '移除 mem_sleep_default' || echo "设置 mem_sleep_default=$TARGET")"

python3 - "$LIMINE_DEFAULT" "$TARGET" "$REVERT" "$DRY_RUN" <<'PY'
import re
import shutil
import sys
import time

path, target, revert, dry_run = sys.argv[1:5]
revert = revert == "1"
dry_run = dry_run == "1"

with open(path, encoding="utf-8") as f:
    text = f.read()

pattern = re.compile(r'(KERNEL_CMDLINE\[default\](?:\+=|=)")([^"]*)(")')
m = pattern.search(text)
if not m:
    print("未找到 KERNEL_CMDLINE[default]，未修改")
    raise SystemExit(1)

prefix, cmdline, suffix = m.groups()
tokens = [t for t in cmdline.split() if not t.startswith("mem_sleep_default=")]
if not revert:
    tokens.append(f"mem_sleep_default={target}")
new_cmdline = " ".join(tokens)
new = prefix + new_cmdline + suffix

if new == m.group(0):
    print("已经是目标状态，无需修改")
    raise SystemExit(0)

if dry_run:
    print(f"    [dry-run] 旧: {m.group(0)}")
    print(f"    [dry-run] 新: {new}")
    raise SystemExit(0)

backup = f"{path}.bak.{time.strftime('%Y%m%d-%H%M%S')}"
shutil.copy2(path, backup)
text = text[:m.start()] + new + text[m.end():]
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
print(f"    已备份: {backup}")
print(f"    已写入: {new}")
PY

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
  exit 0
fi

backup_cfg="${LIMINE_CONFIG}.bak.$(date +%Y%m%d-%H%M%S)"
[ -f "$LIMINE_CONFIG" ] && cp -a "$LIMINE_CONFIG" "$backup_cfg"

log "重新生成 Limine 配置"
if ! limine-update; then
  latest="$(ls -1t "$LIMINE_DEFAULT".bak.* 2>/dev/null | head -1 || true)"
  [ -n "$latest" ] && cat "$latest" > "$LIMINE_DEFAULT"
  die "limine-update 失败，已恢复 $LIMINE_DEFAULT"
fi

if [ "$REVERT" -eq 1 ]; then
  grep -q "mem_sleep_default=" "$LIMINE_CONFIG" && die "恢复后仍检测到 mem_sleep_default" || true
else
  grep -q "mem_sleep_default=$TARGET" "$LIMINE_CONFIG" || die "生成后的 limine.conf 未包含目标参数"
fi

ok "已写入 $LIMINE_DEFAULT 并重新生成 $LIMINE_CONFIG"
echo "重启后生效："
echo "  cat /sys/power/mem_sleep"
echo "  cat /proc/cmdline"
