#!/usr/bin/env bash
# apply-t2-kernel-params.sh — 给 T2 机型补上必需的内核参数（幂等）。
#
# 参数（t2linux 官方要求）：
#   mem_sleep_default=s2idle    T2 没有可用的 S3，必须 s2idle（否则合盖可能"睡死"）
#   intel_iommu=on iommu=pt     T2 的 BCE/音频/VHCI 依赖 IOMMU，且要 passthrough 域
#   pm_async=off                设备异步挂起会打乱 T2 的恢复顺序
#
# 支持的引导器：Limine（CachyOS 默认，写 /etc/default/limine + limine-update）、
# GRUB（写 /etc/default/grub + grub-mkconfig）。其余情况只打印手工步骤。
#
# 用法：
#   sudo ./apply-t2-kernel-params.sh
#   sudo ./apply-t2-kernel-params.sh --dry-run
#   sudo ./apply-t2-kernel-params.sh --params "intel_iommu=on"   # 自定义（调试用）

set -euo pipefail

PARAMS="mem_sleep_default=s2idle intel_iommu=on iommu=pt pm_async=off"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --params) PARAMS="${2:?}"; shift ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }

# 已经生效就不用改
missing=""
for p in $PARAMS; do
  grep -qw -- "$p" /proc/cmdline || missing="$missing $p"
done
if [ -z "$missing" ]; then
  ok "当前内核命令行已包含全部参数：$PARAMS"
  exit 0
fi
log "缺少参数：$missing"

if [ -f /etc/default/limine ]; then
  log "Limine：写入 /etc/default/limine 并 limine-update"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] 追加到 KERNEL_CMDLINE[default]：$PARAMS"
    echo "    [dry-run] limine-update"
  else
    cp -a /etc/default/limine "/etc/default/limine.bak.$(date +%Y%m%d-%H%M%S)"
    python3 - "$PARAMS" <<'PY'
import sys
add = " " + sys.argv[1]
p = "/etc/default/limine"
s = open(p).read()
out = []
for line in s.split("\n"):
    if line.startswith("KERNEL_CMDLINE[default]+=") and add.strip() not in line:
        line = line.rstrip()[:-1].rstrip() + add + '"'
    out.append(line)
open(p, "w").write("\n".join(out))
PY
    limine-update
    # 校验：注册的 path/module_path 哈希必须与磁盘一致，防止改配置导致引导失败
    python3 - <<'PY'
import re, subprocess, sys
conf = open('/boot/limine.conf').read()
bad = 0
for m in re.finditer(r'^\s*(path|module_path):\s*boot\(\):(\S+?)#([0-9a-f]+)\s*$', conf, re.M):
    real = '/boot' + m.group(2)
    h = subprocess.run(['b2sum', real], capture_output=True, text=True).stdout.split()
    if not h or h[0] != m.group(3):
        bad += 1
        print("  [!!] 哈希不一致:", real)
print("  [ok] 引导项哈希校验通过" if bad == 0 else "  [!!] 有 %d 项哈希不一致" % bad)
sys.exit(1 if bad else 0)
PY
  fi
  ok "已写入；重启后生效"
elif [ -f /etc/default/grub ]; then
  log "GRUB：写入 GRUB_CMDLINE_LINUX 并 grub-mkconfig"
  run cp -a /etc/default/grub "/etc/default/grub.bak.$(date +%Y%m%d-%H%M%S)"
  run sed -i "s|^GRUB_CMDLINE_LINUX=\"\\(.*\\)\"|GRUB_CMDLINE_LINUX=\"\\1 $PARAMS\"|" /etc/default/grub
  run grub-mkconfig -o /boot/grub/grub.cfg
  ok "已写入；重启后生效"
else
  warn "既没有 /etc/default/limine 也没有 /etc/default/grub；请手工把下面参数加到引导器："
  echo "    $PARAMS"
  exit 0
fi

echo "重启后自检：cat /proc/cmdline | grep mem_sleep_default；cat /sys/power/mem_sleep 应显示 [s2idle]"
