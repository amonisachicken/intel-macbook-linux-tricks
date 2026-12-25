#!/usr/bin/env bash
# 按 cache/MANIFEST.md 重建「自由缓存层」。
#
# 本仓库只发布清单与校验和，不发布归档本体（见 NON-FREE.md）。
# 跑这个脚本会把可自由再分发的上游产物拉回 cache/ 下对应目录，
# 与 cache/checksums.sha256 逐条比对；non-free 内容（Apple 固件、
# Windows 字体、macOS 壁纸、游戏、msstyles、星火商店二进制）**不会下载**，
# 只提示你从自有介质放到哪里。
#
# 用法：
#   ./scripts/fetch-cache.sh                 # 拉全部自由组件
#   ./scripts/fetch-cache.sh --only podium   # 只拉一个（名字见 --list）
#   ./scripts/fetch-cache.sh --list          # 列出组件、目标路径、许可类别
#   ./scripts/fetch-cache.sh --check         # 只校验已有缓存
#   ./scripts/fetch-cache.sh --non-free      # 打印 non-free 载荷的自取位置
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHE="$REPO_DIR/cache"
CURL="${CURL:-curl}"

# 版本与 cache/MANIFEST.md 保持一致；升级时两边同步改
VER_EASYSUR_GTK="1.1.0"
VER_EASYSUR_QT="0.8.0"
VER_WHITESUR="2026-09-10"
VER_PODIUM="0.1.3"
VER_PODIUM_X11="0.1.2"
VER_SALAYATANA="0.2.0"
VER_TWEAKS="2.6.0"
VER_CAMERA="9.0.0"

FREE_ITEMS=(
  "easysur-gtk|$CACHE/easysur-gtk-theme/EasySur-v$VER_EASYSUR_GTK-themes.tar.xz|https://github.com/amonisachicken/easysur-gtk-theme/releases/download/v$VER_EASYSUR_GTK/EasySur-v$VER_EASYSUR_GTK-themes.tar.xz"
  "easysur-qt|$CACHE/easysur-qt-theme/easysur-qt-theme-v$VER_EASYSUR_QT.tar.gz|https://github.com/amonisachicken/easysur-qt-theme/archive/refs/tags/v$VER_EASYSUR_QT.tar.gz"
  "whitesur-icons|$CACHE/whitesur-icon-theme/WhiteSur-icon-theme-$VER_WHITESUR.tar.gz|https://codeload.github.com/vinceliuice/WhiteSur-icon-theme/tar.gz/refs/tags/$VER_WHITESUR"
  "podium|$CACHE/podium/podium-launcher-x86_64-linux.tar.gz|https://github.com/amonisachicken/podium/releases/download/v$VER_PODIUM/podium-launcher-x86_64-linux.tar.gz"
  "podium-x11|$CACHE/podium-x11/podium-x11-x86_64-linux.tar.gz|https://github.com/amonisachicken/podium-x11/releases/download/v$VER_PODIUM_X11/podium-x11-x86_64-linux.tar.gz"
  "salayatana|$CACHE/sayatana-indicator/wingpanel-indicator-salayatana-v$VER_SALAYATANA.tar.gz|https://github.com/amonisachicken/wingpanel-indicator-salayatana/archive/refs/tags/v$VER_SALAYATANA.tar.gz"
  "pantheon-tweaks|$CACHE/pantheon-tweaks/pantheon-tweaks-$VER_TWEAKS.tar.gz|https://github.com/pantheon-tweaks/pantheon-tweaks/archive/refs/tags/$VER_TWEAKS.tar.gz"
  "pantheon-camera|$CACHE/pantheon-camera/pantheon-camera-$VER_CAMERA.tar.gz|https://github.com/elementary/camera/archive/refs/tags/$VER_CAMERA.tar.gz"
)

# 只能自建、且需要本机工具链的组件：给出指引而不是瞎拉
BUILD_HINTS=(
  "pantheon-tweaks(pkg)|cd cache/pantheon-tweaks && ./build.sh            # 产出 Arch 包并自动更新校验和"
  "pantheon-bluetooth|clone https://github.com/elementary/panel-bluetooth @ main，应用 cache/pantheon-bluetooth/README.md 里两处改动后 make"
  "wingpanel-network|按 configs/pantheon 与 cache/wingpanel-network/README.md 打补丁后自建（补丁已随仓库）"
  "nvim-lazy|首次运行 nvim 由 lazy.nvim 自行拉取；离线场景按 cache/nvim-lazy/README.md 处理"
  "facetimehd-dkms|驱动源码 https://github.com/patjak/facetimehd ；Arch 包按 AUR facetimehd-dkms 0.7.2 本机构建"
)

NONFREE_HINTS=(
  "Apple 全量固件|在目标机 macOS 上跑 scripts/macos/dump-all-firmware.sh（≤10.11 用 dump-all-firmware-legacy.sh --all-kexts），解到 models/<slug>/firmware/macos-only/"
  "FaceTime HD 固件|scripts/fetch-facetimehd-firmware.sh，或用 apps/macos-collector 采集包；校验 models/<slug>/model.conf 的 CAMERA_FIRMWARE_SHA256"
  "T2 Wi-Fi/BT 固件|整棵 /usr/share/firmware 与 /usr/standalone/firmware，见 docs/17-t2.md"
  "Windows 字体|自有 Windows：scripts/capture-windows-fonts.sh -> cache/windows-fonts/fonts/"
  "macOS 壁纸|自有 macOS：scripts/capture-wallpapers.sh -> cache/wallpapers/images/"
  "Win7 / Wine 游戏|自有安装介质 -> cache/win7games/、cache/wine-games/；做法见 docs/09、docs/14"
  "Wine Embedded 主题|自有 Windows 的 Embedded.msstyles -> cache/wine-theme/"
  "星火商店二进制|按 cache/spark-store/BUILD-NOTES.md 从上游 deb 重新打包"
  "Maple Mono NF CN|SIL OFL，可自由下载：上游 GitHub release -> cache/fonts/maple-mono/（校验 cache/fonts/maple-mono/SHA256SUMS）"
)

list() {
  echo "自由组件（可自动拉取）："
  for it in "${FREE_ITEMS[@]}"; do
    IFS='|' read -r name path url <<<"$it"
    printf "  %-16s %s\n" "$name" "${path#$CACHE/}"
    printf "  %-16s %s\n" "" "$url"
  done
  echo
  echo "需本机构建（脚本给指引）："
  for it in "${BUILD_HINTS[@]}"; do echo "  ${it%%|*}"; done
  echo
  echo "non-free 载荷（本仓库不发布，需自有介质）："
  for it in "${NONFREE_HINTS[@]}"; do echo "  ${it%%|*}"; done
}

fetch_one() {
  local name="$1"
  local item path url
  for item in "${FREE_ITEMS[@]}"; do
    IFS='|' read -r name_ path url <<<"$item"
    [ "$name_" = "$name" ] || continue
    if [ -s "$path" ] && [ "$FORCE" -ne 1 ]; then
      echo "已有：${path#$CACHE/}（跳过；--force 覆盖）"
      return 0
    fi
    mkdir -p "$(dirname "$path")"
    echo "下载 $name -> ${path#$CACHE/}"
    "$CURL" -fL --retry 3 -o "$path" "$url"
    return 0
  done
  echo "未知组件：$name（见 --list）" >&2
  return 1
}

check() {
  [ -f "$CACHE/checksums.sha256" ] || { echo "缺少 cache/checksums.sha256" >&2; return 1; }
  ( cd "$CACHE" && sha256sum -c checksums.sha256 2>&1 | grep -v ': OK$' | head -20 )
  echo "（上面若为空则全部通过；缺失文件会报 NO_FILE，属于尚未取回缓存）"
}

FORCE=0
ONLY=""
ACTION="fetch"
while [ $# -gt 0 ]; do
  case "$1" in
    --list) ACTION="list" ;;
    --check) ACTION="check" ;;
    --non-free) ACTION="nonfree" ;;
    --only) ONLY="${2:?}"; shift ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done

case "$ACTION" in
  list) list ;;
  check) check ;;
  nonfree)
    for it in "${NONFREE_HINTS[@]}"; do
      printf '· %s\n    %s\n' "${it%%|*}" "${it#*|}"
    done ;;
  fetch)
    mkdir -p "$CACHE"
    if [ -n "$ONLY" ]; then
      fetch_one "$ONLY"
    else
      for it in "${FREE_ITEMS[@]}"; do fetch_one "${it%%|*}"; done
      echo
      echo "下一步：./scripts/fetch-cache.sh --check"
      echo "仍需自建/自取的组件：./scripts/fetch-cache.sh --list"
    fi ;;
esac
