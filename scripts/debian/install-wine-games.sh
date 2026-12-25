#!/usr/bin/env bash
# install-wine-games.sh — Debian: PvZ / Angry Birds / Seasons / Fruit Ninja。
# Wine 栈固定为 WineHQ 11.23 + Debian Wine 10.0（见 AGENTS.md / docs/26）。
# 水果忍者（fruitninja）全机型默认不装；显式 --include-fruitninja 或
# --game fruitninja 时才安装。机型仍可用 --exclude 额外排除。
# 用法：sudo ./scripts/debian/install-wine-games.sh --cache /path/wine-games --user apple
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CACHE=""
TARGET_USER="${SUDO_USER:-}"
EXCLUDE=""
ONLY_GAME=""
DRY_RUN=0
INCLUDE_FRUITNINJA=0
while [ $# -gt 0 ]; do
  case "$1" in
    --cache) CACHE="${2:-}"; shift ;;
    --user) TARGET_USER="${2:-}"; shift ;;
    --exclude) EXCLUDE="${2:-}"; shift ;;
    --game) ONLY_GAME="${2:-}"; shift ;;
    --include-fruitninja) INCLUDE_FRUITNINJA=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
log(){ printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok(){ printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
run(){ if [ "$DRY_RUN" -eq 1 ]; then printf '    [dry-run] %s\n' "$*"; else "$@"; fi; }
[ "$(id -u)" -eq 0 ] || die "请用 sudo 运行"
[ -n "$TARGET_USER" ] && id "$TARGET_USER" >/dev/null 2>&1 || die "需要 --user <用户>"
[ -n "$CACHE" ] && [ -d "$CACHE" ] || die "需要 --cache <wine-games缓存目录>"
command -v wine >/dev/null || die "未安装 wine"
HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
DESKTOP_DIR="$(runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" xdg-user-dir DESKTOP 2>/dev/null || true)"
if [ -z "$DESKTOP_DIR" ]; then
  if [ -d "$HOME_DIR/桌面" ]; then DESKTOP_DIR="$HOME_DIR/桌面"; else DESKTOP_DIR="$HOME_DIR/Desktop"; fi
fi
GAMES=(
  "pvz|pvz-wine-20261205-r2.tar.xz|pvz-wine|.wine-pvz"
  "angrybirds|angrybirds-wine-20261205.tar.xz|angrybirds-wine|.wine-angrybirds"
  "angrybirds-seasons|angrybirds-seasons-wine-20261206-r4.tar.xz|angrybirds-seasons-wine|.wine-angrybirds-seasons"
  "fruitninja|fruitninja-wine-20261205.tar.xz|fruitninja-wine|.wine-fruitninja"
)
is_excluded() {
  local key=$1
  [ -n "$EXCLUDE" ] && [ -f "$EXCLUDE" ] && grep -Eq "^[[:space:]]*$key[[:space:]]*$" "$EXCLUDE"
}
for entry in "${GAMES[@]}"; do
  IFS='|' read -r key tar name prefix <<<"$entry"
  [ -n "$ONLY_GAME" ] && [ "$ONLY_GAME" != "$key" ] && continue
  if is_excluded "$key"; then ok "跳过 $key（本机型排除）"; continue; fi
  if [ "$key" = "fruitninja" ] && [ "$INCLUDE_FRUITNINJA" -eq 0 ] && [ "$ONLY_GAME" != "fruitninja" ]; then
    ok "默认跳过 $key（水果忍者默认不装；需显式 --include-fruitninja 或 --game fruitninja）"
    continue
  fi
  TAR="$CACHE/$tar"; [ -f "$TAR" ] || die "缺少 $TAR"
  log "[$key] 安装到 $HOME_DIR/$prefix"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "    [dry-run] tar xJf $TAR"; continue
  fi
  tmp=$(mktemp -d)
  tar -xJf "$TAR" -C "$tmp" --no-same-owner
  chown -R "$TARGET_USER" "$tmp"
  installer="$tmp/$name/install.sh"
  [ -f "$installer" ] || die "$tar 缺 $name/install.sh"
  runuser -u "$TARGET_USER" -- env HOME="$HOME_DIR" USER="$TARGET_USER" LOGNAME="$TARGET_USER" DISPLAY=:0 XAUTHORITY="$HOME_DIR/.Xauthority" "$installer" --prefix "$HOME_DIR/$prefix"
  # 桌面项已显式传 WINEPREFIX；直接运行 ~/.local/bin/<key> 时也默认到该游戏前缀，
  # 与上一机型一致（旧版 tarball 默认落到 ~/.wine，容易开错前缀）。
  launcher="$HOME_DIR/.local/bin/$key"
  if [ -f "$launcher" ]; then
    sed -i "s|WINEPREFIX:-\$HOME/.wine}|WINEPREFIX:-$HOME_DIR/$prefix}|" "$launcher"
  fi
  # 桌面游戏快捷方式统一进 ~/Games；应用菜单项保留，Podium 仍从应用菜单扫描。
  runuser -u "$TARGET_USER" -- mkdir -p "$HOME_DIR/Games"
  for f in "$DESKTOP_DIR"/*.desktop; do
    [ -f "$f" ] || continue
    if grep -qF "$HOME_DIR/$prefix" "$f" 2>/dev/null; then
      runuser -u "$TARGET_USER" -- mv -f "$f" "$HOME_DIR/Games/"
    fi
  done
  rm -rf "$tmp"
done
ok "Wine 游戏安装完成（已应用本机型排除清单 + 水果忍者默认排除）"
