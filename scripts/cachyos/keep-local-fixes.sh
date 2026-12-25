#!/usr/bin/env bash
# keep-local-fixes.sh — 把"会被系统更新覆盖"的本地修复，在本机留存一份可重放的副本。
#
# 动机：相机补丁包（pantheon-camera-v4l2）这类东西，`pacman -Syu` 会把官方包装回来，
# 预览立刻黑屏。光靠"仓库里有一份"不够——目标机器上未必有仓库、未必知道该跑哪个脚本。
# 所以本脚本在目标机器上生成一个**迷你仓库**：
#
#   /opt/macbook-revived/<slug>/
#     ├── reapply.sh              一键重放
#     ├── models/<slug>/model.conf
#     ├── scripts/lib/model.sh
#     ├── scripts/cachyos/*.sh     用到的安装脚本（原样，REPO_DIR 相对路径仍然成立）
#     ├── cache/...                 包体（补丁包/驱动包）
#     └── configs/pantheon/camera/  补丁与源码校验
#
# 同时把被替换的包写进 /etc/pacman.conf 的 IgnorePkg，避免更新直接覆盖。
# 跨机型：读 model.conf 里的 CAMERA_APP_PKG / CAMERA_DRIVER_PKG / TOUCHBAR_DRIVER 等字段，
# 新机型只要按同样字段填，脚本自动适用。
#
# 用法：
#   sudo ./keep-local-fixes.sh                 # 按 DMI 自动找机型
#   sudo ./keep-local-fixes.sh --model macbookair8-2
#   sudo ./keep-local-fixes.sh --dry-run
#   sudo ./keep-local-fixes.sh --no-ignore-pkg # 不写 IgnorePkg

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

SLUG=""
DRY_RUN=0
WRITE_IGNORE=1
QUIET=0

while [ $# -gt 0 ]; do
  case "$1" in
    --model) SLUG="${2:?}"; shift ;;
    --dry-run) DRY_RUN=1 ;;
    --no-ignore-pkg) WRITE_IGNORE=0 ;;
    --quiet) QUIET=1 ;;
    -h|--help) sed -n '2,30p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log() { [ "$QUIET" -eq 1 ] || printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()  { [ "$QUIET" -eq 1 ] || printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn(){ [ "$QUIET" -eq 1 ] || printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
run() { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }

SLUG="${SLUG:-$(model_slug "$(model_id_from_dmi)")}"
MODEL_DIR="$REPO_DIR/models/$SLUG"
CONF="$MODEL_DIR/model.conf"
[ -f "$CONF" ] || { echo "没有机型配置：$CONF" >&2; exit 1; }
. "$CONF"

DEST="/opt/macbook-revived/$SLUG"
PKGS=()          # 需要进 IgnorePkg 的包名
SCRIPTS=()       # 迷你仓库里要带的安装脚本/目录
FILES=()         # 要带的文件（相对 REPO_DIR）

# ---- 全局 DNS 锁死（全机型通用：configure-dns.sh + 配置 + dispatcher + verify）
SCRIPTS+=(scripts/cachyos/configure-dns.sh scripts/cachyos/verify.sh)
SCRIPTS+=(configs/NetworkManager configs/systemd)

# ---- 相机：只有声明了补丁包才带
if [ -n "${CAMERA_APP_PKG:-}" ] && [ -f "$REPO_DIR/$CAMERA_APP_PKG" ]; then
  FILES+=("$CAMERA_APP_PKG")
  SCRIPTS+=(scripts/cachyos/install-camera-app.sh)
  [ -d "$REPO_DIR/configs/pantheon/camera" ] && SCRIPTS+=(configs/pantheon/camera)
  PKGS+=(pantheon-camera pantheon-camera-v4l2)
fi
# ---- 摄像头 DKMS 驱动（facetimehd 机型）
if [ -n "${CAMERA_DRIVER_PKG:-}" ] && [ -f "$REPO_DIR/$CAMERA_DRIVER_PKG" ]; then
  FILES+=("$CAMERA_DRIVER_PKG")
  [ -n "${CAMERA_DATA_PKG:-}" ] && [ -f "$REPO_DIR/$CAMERA_DATA_PKG" ] && FILES+=("$CAMERA_DATA_PKG")
  [ -f "$CAMERA_FIRMWARE" ] 2>/dev/null && FILES+=("$CAMERA_FIRMWARE")
  SCRIPTS+=(scripts/cachyos/install-facetimehd.sh)
fi
# ---- Touch Bar（T1）
if [ -n "${TOUCHBAR_DRIVER:-}" ]; then
  SCRIPTS+=(scripts/cachyos/install-touchbar.sh)
fi

if [ "${#FILES[@]}" -eq 0 ] && [ "${#SCRIPTS[@]}" -eq 0 ]; then
  warn "$SLUG 没有声明需要留存的本地修复（CAMERA_APP_PKG / CAMERA_DRIVER_PKG / TOUCHBAR_DRIVER 都为空），跳过"
  exit 0
fi

log "为 $SLUG 留存本地修复 -> $DEST"
run install -d -m755 "$DEST"
run install -d -m755 "$DEST/models/$SLUG" "$DEST/scripts/lib" "$DEST/scripts/cachyos"
run install -m644 "$CONF" "$DEST/models/$SLUG/model.conf"
run install -m644 "$REPO_DIR/scripts/lib/model.sh" "$DEST/scripts/lib/model.sh"

for f in "${FILES[@]}"; do
  run install -d -m755 "$DEST/$(dirname "$f")"
  run install -m644 "$REPO_DIR/$f" "$DEST/$f"
done
for s in "${SCRIPTS[@]}"; do
  if [ -d "$REPO_DIR/$s" ]; then
    run install -d -m755 "$DEST/$(dirname "$s")"
    run cp -a "$REPO_DIR/$s" "$DEST/$(dirname "$s")/"
  elif [ -f "$REPO_DIR/$s" ]; then
    run install -Dm755 "$REPO_DIR/$s" "$DEST/$s"
  fi
done

# ---- reapply.sh：按机型声明决定重放哪些安装器
if [ "$DRY_RUN" -eq 0 ]; then
  {
    echo '#!/usr/bin/env bash'
    echo '# 由 scripts/cachyos/keep-local-fixes.sh 生成：系统更新后重放本机本地修复。'
    echo 'set -uo pipefail'
    echo 'cd "$(dirname "$0")" || exit 1'
    echo 'USER_NAME="${1:-${SUDO_USER:-}}"'
    echo 'if [ -z "$USER_NAME" ]; then echo "用法: sudo $0 <用户名>（或通过 sudo 运行以使用 SUDO_USER）" >&2; exit 2; fi'
    echo 'S="sudo"'
    echo
    [ -n "${CAMERA_APP_PKG:-}" ] && echo '"$S" bash scripts/cachyos/install-camera-app.sh --user "$USER_NAME" --no-keep'
    [ -n "${CAMERA_DRIVER_PKG:-}" ] && echo '"$S" bash scripts/cachyos/install-facetimehd.sh --user "$USER_NAME" 2>/dev/null || true'
    [ -n "${TOUCHBAR_DRIVER:-}" ] && echo '"$S" bash scripts/cachyos/install-touchbar.sh 2>/dev/null || true'
    echo '"$S" bash scripts/cachyos/configure-dns.sh'
    echo
    echo 'echo "重放完成；相机从应用菜单启动（CAMERA_IO_MODE=mmap），DNS 已锁死。"'
  } >"$DEST/reapply.sh"
  chmod 755 "$DEST/reapply.sh"
fi

# ---- IgnorePkg：避免 pacman 更新把补丁包换回官方版
if [ "$WRITE_IGNORE" -eq 1 ] && [ "${#PKGS[@]}" -gt 0 ]; then
  CUR="$(sed -n 's/^[[:space:]]*IgnorePkg[[:space:]]*=[[:space:]]*//p' /etc/pacman.conf | head -1)"
  WANT="$CUR"
  for p in "${PKGS[@]}"; do
    case " $WANT " in *" $p "*) ;; *) WANT="${WANT:+$WANT }$p" ;; esac
  done
  if [ "$WANT" != "$CUR" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "    [dry-run] IgnorePkg = $WANT"
    else
      cp -a /etc/pacman.conf "/etc/pacman.conf.bak.$(date +%Y%m%d-%H%M%S)"
      if grep -qE '^[[:space:]]*IgnorePkg[[:space:]]*=' /etc/pacman.conf; then
        sed -i "s|^[[:space:]]*IgnorePkg[[:space:]]*=.*|IgnorePkg = $WANT|" /etc/pacman.conf
      else
        sed -i "/^\[options\]/a IgnorePkg = $WANT" /etc/pacman.conf
      fi
      ok "IgnorePkg = $WANT（更新不会再覆盖补丁包）"
    fi
  else
    ok "IgnorePkg 已包含：${PKGS[*]}"
  fi
fi

# ---- FIXES.md
if [ "$DRY_RUN" -eq 0 ]; then
  {
    echo "# $SLUG 本地修复（本机留存）"
    echo
    echo "> 生成：$(date '+%Y-%m-%d %H:%M:%S %Z')　来源仓库：$REPO_DIR"
    echo
    echo "## 目录"
    echo
    echo '| 路径 | 说明 |'
    echo '|---|---|'
    echo '| `reapply.sh` | 一键重放（`sudo ./reapply.sh <用户名>`） |'
    echo '| `models/<slug>/model.conf` | 机型声明（决定重放哪些） |'
    echo '| `scripts/cachyos/` | 安装脚本（相对路径可用） |'
    echo '| `cache/` | 补丁包本体（已校验 sha256） |'
    echo
    echo "## 相机（pantheon-camera-v4l2）"
    echo
    echo '现象：更新后相机黑屏卡死、LED 不亮 → 官方 `pantheon-camera` 把补丁包换回去了。'
    echo
    echo '```bash'
    echo 'sudo /opt/macbook-revived/'"$SLUG"'/reapply.sh'
    echo '（以 SUDO_USER 为目标用户；如需指定用户，追加用户名）'
    echo '# 或最小动作：'
    echo 'sudo pacman -U /opt/macbook-revived/'"$SLUG"'/cache/pantheon-camera/pantheon-camera-v4l2-*.pkg.tar.zst'
    echo '```'
    echo
    echo "关键参数（写在 /etc/environment.d/90-macbook-camera.conf，全局生效）："
    echo
    echo '- `CAMERA_DEVICE=/dev/video0`'
    echo '- `CAMERA_IO_MODE=mmap`（对应 v4l2 io-mode=2；不设会退回 rw=1，本机 rw 会 `not-negotiated`）'
    echo '- 包版本 9.0.0-3 为 x86-64-v2 构建；旧 9.0.0-2 在 Sandy/Ivy（v2）上会报 CPU ISA level is lower than required'
    echo
    echo "## 全局 DNS 锁死"
    echo
    echo 'NetworkManager dns=none 只阻止写 resolv.conf，不禁用 per-link DHCP DNS；'
    echo '本机已对每个以太网/Wi-Fi 连接设置 ipv4/ipv6.ignore-auto-dns，并安装 dispatcher。'
    echo
    echo '```bash'
    echo 'sudo /opt/macbook-revived/'"$SLUG"'/scripts/cachyos/configure-dns.sh'
    echo 'sudo /opt/macbook-revived/'"$SLUG"'/scripts/cachyos/verify.sh'
    echo '```'
    echo
    echo '- 目标：`resolvectl dns` 只有 Global `180.76.76.76 8.8.8.8`，链路项为空。'
    echo '- dispatcher：`/etc/NetworkManager/dispatcher.d/90-macbook-dns-lock`。'
    echo
    echo "## 防覆盖"
    echo
    printf '已把以下包写入 `%s` 的 `IgnorePkg`：%s\n' '/etc/pacman.conf' "${PKGS[*]:-（无）}"
    printf '升级时会保留这些包；若要临时覆盖，先从 IgnorePkg 删掉再升级，升级后跑 reapply.sh。\n'
  } >"$DEST/FIXES.md"
  chmod 644 "$DEST/FIXES.md"
fi

ok "已留存：$DEST"
echo "  重放：sudo $DEST/reapply.sh <用户名>"
echo "  说明：$DEST/FIXES.md"
