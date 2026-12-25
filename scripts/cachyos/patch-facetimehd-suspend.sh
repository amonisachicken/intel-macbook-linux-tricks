#!/usr/bin/env bash
# patch-facetimehd-suspend.sh — MacBook9,1 / MacBook10,1 的 facetimehd suspend/shutdown 修复。
#
# 0.7.2 的 fthd_pci_suspend() 调用 fthd_pci_remove() -> fthd_hw_deinit()，
# 在本机 deinit 会挂死；.shutdown 同样。补丁把 suspend/resume 改成 no-op，
# 并给 shutdown 一个空实现，避免挂起/关机卡死。
#
# 用法：sudo ./patch-facetimehd-suspend.sh [--dry-run]
# 注意：已加载的旧模块无法安全 rmmod，执行后需要重启（或强制断电）才生效。

set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PATCH="$REPO_DIR/models/macbook10-1/firmware/facetimehd/fthd-suspend-shutdown-noop.patch"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$PATCH" ] || { echo "缺少 $PATCH" >&2; exit 1; }

SRC="$(ls -d /usr/src/facetimehd-* 2>/dev/null | sort -V | tail -1 || true)"
[ -n "$SRC" ] && [ -f "$SRC/fthd_drv.c" ] || { echo "找不到 facetimehd DKMS 源码（先安装 facetimehd-dkms）" >&2; exit 1; }

log "facetimehd 源码：$SRC"
if grep -q 'fthd_pci_shutdown' "$SRC/fthd_drv.c"; then
  ok "补丁已存在，跳过编辑"
else
  [ -f "$SRC/fthd_drv.c.bak" ] || run cp -a "$SRC/fthd_drv.c" "$SRC/fthd_drv.c.bak"
  ( cd "$SRC" && run patch -p1 --forward < "$PATCH" )
  ok "已应用 suspend/shutdown no-op 补丁"
fi

if [ "$DRY_RUN" -eq 0 ]; then
  for k in $(dkms status | awk -F', ' '/facetimehd/ {print $2}' | sort -u); do
    log "重建 DKMS：$k"
    dkms install facetimehd/0.7.2 -k "$k" --force
  done
fi
warn "如果旧模块仍在运行，必须重启/强制断电后才会加载新模块；不要在加载旧模块时 rmmod。"
