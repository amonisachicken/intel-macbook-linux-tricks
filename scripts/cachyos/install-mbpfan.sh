#!/usr/bin/env bash
# install-mbpfan.sh — 从 codeload tarball 构建并安装 mbpfan。
#
# 为什么不用 AUR：mbpfan-git 的 PKGBUILD 直接 git clone GitHub，
# 在部分网络/代理环境下会 SSL EOF 失败；codeload tarball 更稳。
#
# 用法：
#   sudo ./install-mbpfan.sh
#   sudo ./install-mbpfan.sh --dry-run
#   sudo ./install-mbpfan.sh --user apple
#   MBPFAN_REF=2.4.0 sudo ./install-mbpfan.sh   # 固定 tag（可选）

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER="${SUDO_USER:-}"
MBPFAN_REF="${MBPFAN_REF:-ff73ccdffdd3ee8d4e959fbe403db04b75b0578a}"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user)     TARGET_USER="${2:-}"; shift ;;
    --dry-run)  DRY_RUN=1 ;;
    -h|--help)  sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>（通常就是 SUDO_USER）"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"

WAIT_DIR="$(mktemp -d)"
trap 'rm -rf "$WAIT_DIR"' EXIT

log "安装编译依赖"
run pacman -S --needed --noconfirm base-devel git curl

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] curl https://codeload.github.com/linux-on-mac/mbpfan/tar.gz/$MBPFAN_REF"
  echo "    [dry-run] make && make install DESTDIR=..."
  echo "    [dry-run] install mbpfan / mbpfan.service / modules-load.d"
  echo "    [dry-run] systemctl enable --now mbpfan"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

TAR="$WAIT_DIR/mbpfan.tar.gz"
SRC="$WAIT_DIR/src"
log "下载 mbpfan ($MBPFAN_REF)"
curl -L --fail --retry 3 -o "$TAR" \
  "https://codeload.github.com/linux-on-mac/mbpfan/tar.gz/$MBPFAN_REF"
mkdir -p "$SRC"
tar xzf "$TAR" -C "$SRC" --strip-components=1
chown "$TARGET_USER" "$WAIT_DIR"
chown -R "$TARGET_USER" "$SRC"

log "编译"
runuser -u "$TARGET_USER" -- make -C "$SRC"

STAGE="$WAIT_DIR/pkg"
CONF_BAK="$WAIT_DIR/mbpfan.conf.bak"
[ -f /etc/mbpfan.conf ] && cp -a /etc/mbpfan.conf "$CONF_BAK"
log "暂存安装"
make -C "$SRC" install DESTDIR="$STAGE"
# 上游 make install 会直接覆盖 /etc/mbpfan.conf，恢复机型曲线
if [ -f "$CONF_BAK" ]; then
  install -Dm644 "$CONF_BAK" /etc/mbpfan.conf
fi

install -Dm755 "$STAGE/usr/sbin/mbpfan" /usr/bin/mbpfan
install -Dm644 "$SRC/mbpfan.service" /usr/lib/systemd/system/mbpfan.service
[ -f "$STAGE/lib/modules-load.d/mbpfan.depend.conf" ] && \
  install -Dm644 "$STAGE/lib/modules-load.d/mbpfan.depend.conf" /etc/modules-load.d/mbpfan.depend.conf

# 不覆盖仓库/机型已经写好的曲线
if [ ! -f /etc/mbpfan.conf ] && [ -f "$STAGE/etc/mbpfan.conf" ]; then
  install -Dm644 "$STAGE/etc/mbpfan.conf" /etc/mbpfan.conf
fi

systemctl daemon-reload
systemctl enable --now mbpfan.service
systemctl is-active --quiet mbpfan.service && ok "mbpfan 已运行" || die "mbpfan 启动失败"
