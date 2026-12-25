#!/usr/bin/env bash
# install-spark-store.sh — 安装星火商店（本地缓存，含 AUR 依赖 amber-package-manager）。
#
# 缓存来自 ~/spark-store-fix（AUR 5.3.6 源码地址损坏，已修正并用真实 deb 重新打包）。
# 详见 cache/spark-store/BUILD-NOTES.md。
#
# 用法：
#   sudo ./install-spark-store.sh
#   sudo ./install-spark-store.sh --dry-run
#   sudo ./install-spark-store.sh --no-auto-update   # 装完停用每日更新服务

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DIR="$REPO_DIR/cache/spark-store"
SPARK_PKG="$DIR/spark-store-5.3.6-1-x86_64.pkg.tar.zst"
AMBER_PKG="$DIR/amber-package-manager-2.0.5-1-x86_64.pkg.tar.zst"

DRY_RUN=0
AUTO_UPDATE=1

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run)        DRY_RUN=1 ;;
    --no-auto-update) AUTO_UPDATE=0 ;;
    -h|--help)        sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -f "$SPARK_PKG" ] || die "缺少 $SPARK_PKG（从 ~/spark-store-fix 复制，或用其 PKGBUILD 重建）"

# ---------------------------------------------------------------- 依赖
# amber-package-manager 是 AUR 包，先装本地缓存
if [ -f "$AMBER_PKG" ]; then
  log "安装 amber-package-manager（spark-store 依赖）"
  run pacman -U --needed --noconfirm "$AMBER_PKG"
else
  warn "缺少 amber-package-manager 缓存；若系统未安装，spark-store 会因依赖失败"
fi

# 检查 spark-store 的其余依赖
deps="$(bsdtar xOf "$SPARK_PKG" .PKGINFO | sed -n 's/^depend = //p')"
missing="$(pacman -T $deps 2>/dev/null | sed 's/[<>=].*//' | sort -u || true)"
if [ -n "$missing" ]; then
  warn "缺少依赖：$(echo "$missing" | tr '\n' ' ')"
  log "从仓库安装缺失依赖"
  run pacman -S --needed --noconfirm $missing
fi

# ---------------------------------------------------------------- 安装
log "安装 spark-store 5.3.6（本地包，约 337 MB 展开）"
run pacman -U --needed --noconfirm "$SPARK_PKG"

if [ "$AUTO_UPDATE" -eq 0 ]; then
  warn "按 --no-auto-update 停用每日更新服务"
  run systemctl disable --now spark-update-notifier.service 2>/dev/null || true
  run systemctl disable --now apm-daily-update.service 2>/dev/null || true
fi

# ---------------------------------------------------------------- 验收
log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  pacman -Q spark-store >/dev/null 2>&1 && ok "spark-store 已安装" || warn "spark-store 未安装"
  [ -x /opt/durapps/spark-store/bin/spark-store ] && ok "主程序在 /opt/durapps/spark-store" || warn "主程序缺失"
  command -v spark-store >/dev/null 2>&1 && ok "命令 spark-store 可用" || warn "命令不在 PATH"
  [ -f /usr/share/applications/spark-store.desktop ] && ok "桌面项已注册" || warn "桌面项缺失"
  if [ -d /run/systemd/system ]; then
    for u in spark-update-notifier apm-daily-update; do
      if systemctl is-enabled "$u" >/dev/null 2>&1; then
        ok "$u 已启用"
      else
        warn "$u 未启用（可稍后 systemctl enable $u）"
      fi
    done
  else
    warn "当前不是 systemd 运行环境，服务未启用"
  fi
fi

if [ "$DRY_RUN" -eq 1 ]; then
  ok "dry-run 结束，未改动系统"
else
  ok "完成。应用菜单里可找到「星火商店」；首次打开需联网获取应用列表"
fi
