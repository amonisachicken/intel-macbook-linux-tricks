#!/usr/bin/env bash
# set-terminal-font.sh — 只改 xfce4-terminal 的 FontName，保留颜色/几何设置。
# 用法：./scripts/debian/set-terminal-font.sh [--font "Maple Mono NF CN 10"]
set -euo pipefail
FONT="Maple Mono NF CN 10"
while [ $# -gt 0 ]; do
  case "$1" in
    --font) FONT="${2:-}"; shift ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
  shift
done
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/xfce4/terminal/terminalrc"
mkdir -p "$(dirname "$CFG")"
touch "$CFG"
python3 - "$CFG" "$FONT" <<'PY'
import sys
from pathlib import Path
p=Path(sys.argv[1]); font=sys.argv[2]
lines=p.read_text().splitlines()
out=[]; replaced=False; in_section=False
for line in lines:
    if line.strip() == '[Configuration]':
        in_section=True
    if in_section and line.startswith('FontName='):
        out.append(f'FontName={font}'); replaced=True; continue
    out.append(line)
if not in_section:
    out = ['[Configuration]', f'FontName={font}'] + out
elif not replaced:
    idx=next(i for i,l in enumerate(out) if l.strip()=='[Configuration]')
    out.insert(idx+1, f'FontName={font}')
p.write_text('\n'.join(out)+'\n')
print(f'FontName={font}')
PY
