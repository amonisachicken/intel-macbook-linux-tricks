#!/usr/bin/env bash
# install-audio-rebuild-hook.sh — 安装 CS4208 扬声器驱动的“内核升级后自动重建”钩子。
#
# 适用：AUDIO_DRIVER="macbook12-audio-driver" 的机型（MacBook 12" A1534 系列）。
# 做四件事：
#   1. 把驱动源码留存到 /opt/macbook-revived/<slug>/speaker/macbook12-audio-driver/
#   2. 把驱动的内核源码下载地址改成 USTC 镜像
#   3. 安装重建脚本（/usr/local/bin/macbook12-audio-rebuild）和 pacman hook
#   4. 之后每次 linux-cachyos / lts / headers / dkms 升级，都会对所有已装内核重新 DKMS 构建
#
# 用法：
#   sudo ./install-audio-rebuild-hook.sh
#   sudo ./install-audio-rebuild-hook.sh --model macbook10-1
#   sudo ./install-audio-rebuild-hook.sh --driver-dir /var/tmp/macbook12-audio-driver
#   sudo ./install-audio-rebuild-hook.sh --dry-run

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

SLUG=""
DRIVER_DIR=""
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --model) SLUG="${2:?}"; shift ;;
    --driver-dir) DRIVER_DIR="${2:?}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"

SLUG="${SLUG:-$(model_slug "$(model_id_from_dmi)")}"
MODEL_DIR="$REPO_DIR/models/$SLUG"
CONF="$MODEL_DIR/model.conf"
[ -f "$CONF" ] || die "没有机型配置：$CONF"
# shellcheck disable=SC1090
. "$CONF"

[ "${AUDIO_DRIVER:-}" = "macbook12-audio-driver" ] || die "$SLUG 不是 macbook12-audio-driver 机型"
if [ "${AUDIO_REBUILD_HOOK:-yes}" = "no" ]; then
  die "$SLUG 的 AUDIO_REBUILD_HOOK 已关闭；不安装"
fi

# 找驱动源码：优先完整源码（含 install.cirrus.driver.sh），其次 DKMS 源码目录。
if [ -z "$DRIVER_DIR" ]; then
  for cand in /var/tmp/macbook12-audio-driver /tmp/macbook12-audio-driver \
              /usr/src/macbook12-audio-driver-0.1; do
    if [ -f "$cand/prepare.cirrus.driver.sh" ]; then
      DRIVER_DIR="$cand"
      break
    fi
  done
fi
[ -n "$DRIVER_DIR" ] && [ -f "$DRIVER_DIR/prepare.cirrus.driver.sh" ] \
  || die "找不到 macbook12-audio-driver 源码；先运行 install-cs4208-speaker.sh"

BASE="/opt/macbook-revived/$SLUG/speaker"
DST="$BASE/macbook12-audio-driver"
HOOK_SRC="$REPO_DIR/configs/pacman/hooks/75-macbook12-audio-rebuild.hook"
REBUILD_SRC="$REPO_DIR/scripts/cachyos/rebuild-macbook12-audio.sh"
HOOK_DST="/etc/pacman.d/hooks/75-macbook12-audio-rebuild.hook"
LINK="/usr/local/bin/macbook12-audio-rebuild"
KERNEL_MIRROR="${MACBOOK12_AUDIO_KERNEL_MIRROR:-https://mirrors.ustc.edu.cn/kernel.org}"

[ -f "$HOOK_SRC" ] || die "缺少 hook 文件：$HOOK_SRC"
[ -f "$REBUILD_SRC" ] || die "缺少重建脚本：$REBUILD_SRC"

log "机型：$SLUG"
log "驱动源码：$DRIVER_DIR"
log "留存目录：$BASE"

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] 复制驱动源码到 $DST（排除 .git/build）"
  echo "    [dry-run] 将 prepare.cirrus.driver.sh 的内核源码地址改为 $KERNEL_MIRROR"
  echo "    [dry-run] 安装 $BASE/rebuild-macbook12-audio.sh"
  echo "    [dry-run] ln -sfn $BASE/rebuild-macbook12-audio.sh $LINK"
  echo "    [dry-run] install $HOOK_SRC $HOOK_DST"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

run install -d -m755 "$BASE"
run rm -rf "$DST"
run install -d -m755 "$DST"
( cd "$DRIVER_DIR" && tar --exclude=.git --exclude=build -cf - . ) | ( cd "$DST" && tar -xf - )
run chmod -R u+rwX,go+rX "$DST"
# hook 以 root 运行；留存源码不应让普通用户可改。
run chown -R root:root "$DST"

# 内核源码从 USTC 取，避免每次构建 cdn.kernel.org 太慢。
if grep -q 'https://cdn.kernel.org/pub/linux/kernel' "$DST/prepare.cirrus.driver.sh"; then
  log "内核源码镜像切换到 USTC：$KERNEL_MIRROR"
  run sed -i "s|https://cdn.kernel.org/pub/linux/kernel|${KERNEL_MIRROR}/linux/kernel|g" \
    "$DST/prepare.cirrus.driver.sh"
fi

run install -Dm755 "$REBUILD_SRC" "$BASE/rebuild-macbook12-audio.sh"
run install -d -m755 /usr/local/bin
run ln -sfn "$BASE/rebuild-macbook12-audio.sh" "$LINK"
run install -Dm644 "$HOOK_SRC" "$HOOK_DST"
run install -m644 "$CONF" "$BASE/model.conf"

cat >"$BASE/README.md" <<EOF
# MacBook12 CS4208 扬声器修复留存

- 机型：$SLUG
- 驱动源码：\`$DST\`
- 手动重建：\`sudo /usr/local/bin/macbook12-audio-rebuild\`
- 触发：pacman hook \`$HOOK_DST\`，内核 linux-cachyos / lts / headers / dkms 升级后自动重建
- 日志：\`/var/log/macbook12-audio-rebuild.log\`
- 内核源码镜像：\`$KERNEL_MIRROR\`（由 \`prepare.cirrus.driver.sh\` 使用）

系统升级后如果扬声器仍然无声，先看上面的日志，再手动跑一次重建命令。
EOF

ok "已安装：$HOOK_DST"
ok "已安装：$LINK -> $BASE/rebuild-macbook12-audio.sh"
ok "驱动源码已留存：$DST"
