#!/usr/bin/env bash
# install-audio-macbook.sh — 为 MacBookPro14,1（CS8409/CS42L83）安装
# snd-hda-macbookpro DKMS，并打上 7.x 内核的 jacktbl API 补丁。
#
# 为什么不用 AUR 包：PKGBUILD 直接 git clone GitHub，网络不稳时会 SSL EOF。
# 本脚本改用 codeload tarball，直接把源码装进 /usr/src，再交给 DKMS。
#
# 7.x 补丁内容：
#   - hda_codec.jacktbl 从内嵌结构体变成指针
#   - jacktbl.list / jacktbl.used -> jacktbl / jacktbl_used
#   - snd_array_new(&codec->jacktbl) -> kzalloc + 链表
# 另外让 DKMS pre_build 优先使用本地内核 tarball，避免 cdn.kernel.org 慢速下载。
#
# 用法：
#   sudo ./install-audio-macbook.sh
#   sudo ./install-audio-macbook.sh --dry-run
#   sudo ./install-audio-macbook.sh --user apple
#
# 装完重启后验证：
#   dkms status
#   aplay -l | grep CS8409
#   speaker-test -D plughw:0,0 -c2 -twav -l1

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET_USER="${SUDO_USER:-}"
UPSTREAM_REF="${UPSTREAM_REF:-1931615d723899f64b352e9e7ed2368c21c49728}"
DRY_RUN=0

while [ $# -gt 0 ]; do
  case "$1" in
    --user)     TARGET_USER="${2:-}"; shift ;;
    --dry-run)  DRY_RUN=1 ;;
    -h|--help)  sed -n '2,28p' "$0"; exit 0 ;;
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

KVER="$(uname -r)"
KVER_BASE="${KVER%%-*}"
MAJOR="${KVER_BASE%%.*}"
case "$KVER" in
  *-lts) HDR_PKG="linux-cachyos-lts-headers" ;;
  *)     HDR_PKG="linux-cachyos-headers" ;;
esac
CACHE_DIR="/var/cache/macbook-revived"
KSRC="$CACHE_DIR/linux-${KVER_BASE}.tar.xz"
SRCDIR="/usr/src/snd-hda-macbookpro-0.1"
URL="https://codeload.github.com/davidjo/snd_hda_macbookpro/tar.gz/$UPSTREAM_REF"
WORK=""

cleanup() { [ -n "$WORK" ] && rm -rf "$WORK"; }
trap cleanup EXIT

log "目标内核 $KVER（源码 $KVER_BASE）"
log "安装 dkms / headers / 编译工具"
run pacman -S --needed --noconfirm \
  dkms "$HDR_PKG" base-devel curl wget clang llvm lld

if [ "$DRY_RUN" -eq 1 ]; then
  echo "    [dry-run] curl $URL"
  echo "    [dry-run] 安装源码到 $SRCDIR"
  echo "    [dry-run] 打 jacktbl API 补丁 + 本地内核源码补丁"
  echo "    [dry-run] 从 USTC 下载 $KSRC"
  echo "    [dry-run] dkms install snd-hda-macbookpro/0.1 -k $KVER --force"
  ok "dry-run 结束，未改动系统"
  exit 0
fi

WORK="$(mktemp -d)"
log "下载上游源码（codeload $UPSTREAM_REF）"
curl -L --fail --retry 3 -o "$WORK/src.tar.gz" "$URL"
mkdir -p "$WORK/src"
tar xzf "$WORK/src.tar.gz" -C "$WORK/src" --strip-components=1

log "安装源码到 $SRCDIR"
rm -rf "$SRCDIR"
mkdir -p "$SRCDIR"
cp -a "$WORK/src/." "$SRCDIR/"
chmod 755 "$SRCDIR/install.cirrus.driver.sh"

log "打 7.x jacktbl API 补丁"
python3 - "$SRCDIR" <<'PY'
import pathlib, sys

src = pathlib.Path(sys.argv[1])
old_alloc = """        jack = snd_array_new(&codec->jacktbl);
        if (!jack)
                return NULL;
        jack->nid = nid;
#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 8, 0)
        jack->dev_id = dev_id;
#endif
        jack->jack_dirty = 1;"""
new_alloc = """        jack = kzalloc(sizeof(*jack), GFP_KERNEL);
        if (!jack)
                return NULL;
        jack->nid = nid;
#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 8, 0)
        jack->dev_id = dev_id;
#endif
        jack->jack_dirty = 1;
        if (!codec->jacktbl)
                codec->jacktbl = jack;
        else
                codec->jacktbl_last->next = jack;
        codec->jacktbl_last = jack;
        codec->jacktbl_used++;"""

patched = 0
for rel in ("patch_cirrus/cirrus_apple.h", "patch_cirrus/patch_cirrus_apple.h"):
    p = src / rel
    if not p.exists():
        continue
    s = p.read_text()
    s = s.replace("codec->jacktbl.list", "codec->jacktbl")
    s = s.replace("codec->jacktbl.used", "codec->jacktbl_used")
    if old_alloc in s:
        s = s.replace(old_alloc, new_alloc)
        patched += 1
    p.write_text(s)

if patched == 0:
    raise SystemExit("未找到可打的 jacktbl 分配代码，上游源码可能已更新，请人工检查")

sh = src / "install.cirrus.driver.sh"
s = sh.read_text()
needle = ('wget -c https://cdn.kernel.org/pub/linux/kernel/v$major_version.x/'
          'linux-$kernel_version.tar.xz -P $build_dir')
wrapped = 'if [ ! -s "$build_dir/linux-$kernel_version.tar.xz" ]; then\n\t' + needle + '\nfi'
if needle in s:
    s = s.replace(needle, wrapped)
    first = 'if [ ! -s "$build_dir/linux-$kernel_version.tar.xz" ]; then\n\t' + needle
    copy = ('if [ ! -s "$build_dir/linux-$kernel_version.tar.xz" ] && '
            '[ -f "$cur_dir/linux-$kernel_version.tar.xz" ]; then\n'
            '\tcp "$cur_dir/linux-$kernel_version.tar.xz" "$build_dir/"\n'
            'fi\n')
    s = s.replace(first, copy + first, 1)
    sh.write_text(s)

print("patched files OK")
PY
grep -q 'jacktbl_used' "$SRCDIR/patch_cirrus/cirrus_apple.h" || die "补丁未生效"

log "准备内核源码（USTC 镜像）"
mkdir -p "$CACHE_DIR"
if [ ! -s "$KSRC" ]; then
  run curl -L --fail --retry 3 -o "$KSRC" \
    "https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/v${MAJOR}.x/linux-${KVER_BASE}.tar.xz"
else
  ok "已缓存 $KSRC"
fi

log "把内核源码放进 DKMS 源目录"
run install -m644 "$KSRC" "$SRCDIR/"

log "DKMS 编译并安装"
run dkms install snd-hda-macbookpro/0.1 -k "$KVER" --force

if dkms status | grep "$KVER.*installed" >/dev/null; then
  ok "音频 DKMS 已安装；重启后生效"
else
  die "DKMS 状态异常，请查看 /var/lib/dkms/snd-hda-macbookpro/0.1/build/make.log"
fi
