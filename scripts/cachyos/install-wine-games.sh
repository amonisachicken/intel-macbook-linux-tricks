#!/usr/bin/env bash
# install-wine-games.sh — 注入 PvZ / 愤怒的小鸟 / 水果忍者（Wine 免安装包）。
#
# 每个游戏使用独立前缀，互不干扰：
#   ~/.wine-pvz         植物大战僵尸 3.23
#   ~/.wine-angrybirds  愤怒的小鸟（wine 虚拟桌面）
#   ~/.wine-angrybirds-seasons  愤怒的小鸟 季节版（首次启动在游戏内输 key）
#   ~/.wine-fruitninja  水果忍者 HD（DXVK 32 位）
#
# 用法：
#   sudo ./install-wine-games.sh
#   sudo ./install-wine-games.sh --dry-run
#   sudo ./install-wine-games.sh --game pvz
#   sudo ./install-wine-games.sh --game pvz --game angrybirds
#   sudo ./install-wine-games.sh --no-theme
#   --game 可重复；不指定则四个都装。只有选中 fruitninja 才安装 Vulkan 依赖。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE="$REPO_DIR/cache/wine-games"
TARGET_USER="${SUDO_USER:-}"
DRY_RUN=0
WITH_THEME=1
SELECTED_GAMES=()

while [ $# -gt 0 ]; do
  case "$1" in
    --user)     TARGET_USER="${2:-}"; shift ;;
    --dry-run)  DRY_RUN=1 ;;
    --no-theme) WITH_THEME=0 ;;
    --game)     SELECTED_GAMES+=("${2:-}"); shift ;;
    -h|--help)  sed -n '2,16p' "$0"; exit 0 ;;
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
[ -n "$TARGET_USER" ] || die "需要 --user <用户名>（通常就是 SUDO_USER）"
id "$TARGET_USER" >/dev/null 2>&1 || die "用户不存在：$TARGET_USER"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

# slug|tarball|解包目录|前缀
GAMES=(
  "pvz|pvz-wine-20261205-r2.tar.xz|pvz-wine|.wine-pvz"
  "angrybirds|angrybirds-wine-20261205.tar.xz|angrybirds-wine|.wine-angrybirds"
  "angrybirds-seasons|angrybirds-seasons-wine-20261206-r4.tar.xz|angrybirds-seasons-wine|.wine-angrybirds-seasons"
  "fruitninja|fruitninja-wine-20261205.tar.xz|fruitninja-wine|.wine-fruitninja"
)

# 不指定 --game 时默认四个都装；指定时只装选中的。
GAME_KEYS=(pvz angrybirds angrybirds-seasons fruitninja)
if [ "${#SELECTED_GAMES[@]}" -eq 0 ]; then
  SELECTED_GAMES=("${GAME_KEYS[@]}")
fi
for g in "${SELECTED_GAMES[@]}"; do
  case "$g" in
    pvz|angrybirds|angrybirds-seasons|fruitninja) ;;
    *) die "--game 只能是 pvz / angrybirds / angrybirds-seasons / fruitninja" ;;
  esac
done
selected() { local g; for g in "${SELECTED_GAMES[@]}"; do [ "$g" = "$1" ] && return 0; done; return 1; }

WINE_PKGS=(wine xdg-utils xorg-xrandr)
if selected fruitninja; then
  log "安装 wine 与 32 位 Vulkan（水果忍者的 DXVK 需要）"
  WINE_PKGS+=(vulkan-intel vulkan-icd-loader lib32-vulkan-intel lib32-vulkan-icd-loader)
else
  log "安装 wine（未选水果忍者，不安装 Vulkan 依赖）"
fi
run pacman -S --needed --noconfirm "${WINE_PKGS[@]}"

for entry in "${GAMES[@]}"; do
  IFS='|' read -r key tar name prefix <<<"$entry"
  selected "$key" || continue

  TAR="$CACHE/$tar"
  [ -f "$TAR" ] || die "缺少 $TAR"

  log "[$key] 安装到 $HOME_DIR/$prefix"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] tar xJf $TAR"
    echo "    [dry-run] runuser -u $TARGET_USER -- $name/install.sh --prefix $HOME_DIR/$prefix"
    [ "$WITH_THEME" -eq 1 ] && echo "    [dry-run] install-wine-theme.sh --prefix $HOME_DIR/$prefix"
    continue
  fi

  tmp="$(mktemp -d)"
  tar xJf "$TAR" -C "$tmp" --no-same-owner
  chown -R "$TARGET_USER" "$tmp"
  installer="$tmp/$name/install.sh"
  [ -f "$installer" ] || die "$tar 里没有 $name/install.sh"

  runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" USER="$TARGET_USER" LOGNAME="$TARGET_USER" \
    "$installer" --prefix "$HOME_DIR/$prefix"
  rm -rf "$tmp"

  if [ "$WITH_THEME" -eq 1 ] && [ -f "$REPO_DIR/scripts/cachyos/install-wine-theme.sh" ]; then
    "$REPO_DIR/scripts/cachyos/install-wine-theme.sh" \
      --user "$TARGET_USER" --prefix "$HOME_DIR/$prefix" || warn "[$key] 主题注入失败"
  fi
done

# 注意：不要把 Wine 生成的 .desktop（~/.local/share/applications/wine/Programs/*/）
# 复制或软链到 ~/.local/share/applications 顶层。Podium 会递归扫描 Wine 的默认位置，
# 再放一份顶层条目会让启动台出现重复图标（PvZ 已踩过）。Pantheon 自带菜单不显示
# 这些嵌套条目是可接受的——这台机器的主入口是 Podium。

# ---------------------------------------------------------------- 验收
log "验收"
if [ "$DRY_RUN" -eq 0 ]; then
  for entry in "${GAMES[@]}"; do
    IFS='|' read -r key tar name prefix <<<"$entry"
    selected "$key" || continue
    if [ -d "$HOME_DIR/$prefix/drive_c" ]; then
      ok "[$key] 前缀就绪：$HOME_DIR/$prefix"
    else
      warn "[$key] 前缀缺失"
    fi
  done
  for l in angrybirds angrybirds-seasons fruitninja; do
    selected "$l" || continue
    [ -x "$HOME_DIR/.local/bin/$l" ] && ok "启动器 $l" || warn "启动器 $l 缺失"
  done
  if selected fruitninja; then
    ok "应用菜单里应出现：植物大战僵尸 / 愤怒的小鸟 / 愤怒的小鸟 季节版 / 水果忍者"
  else
    ok "已安装选定的 Wine 游戏（水果忍者未安装）"
  fi
else
  ok "dry-run 结束，未改动系统"
fi
