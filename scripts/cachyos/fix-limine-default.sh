#!/usr/bin/env bash
# fix-limine-default.sh — 让 Limine 默认直接启动 linux-cachyos 内核，而不是停在 CachyOS 子菜单。
#
# 背景：limine-entry-tool 把内核放在 `/+CachyOS` 子菜单里；default_entry 只能指到子菜单，
# 所以启动时会停在子菜单要求手选。本脚本在顶层复制一份 linux-cachyos 条目并设为默认，
# 原子菜单（含快照）保留。
#
# 用法：
#   sudo ./fix-limine-default.sh
#   sudo ./fix-limine-default.sh /boot/limine.conf
#
# 注意：内核升级后 limine-entry-tool 会重写 limine.conf；可重跑本脚本，
# 或由 pacman hook 调用（见 configs/pacman/hooks/99-limine-default.hook）。
# 重要：limine-mkinitcpio 在非内核包事务（例如 facetimehd-dkms 重装）重建
# initramfs 后也会更新子菜单的 BLAKE2b 哈希；仅内核包的 99 hook 不会触发。
# 必须同时安装 configs/boot/hooks/post.d/80-limine-default，在每次 initramfs
# 重建后、enroll-config 前刷新 direct，否则 direct 的 initramfs 哈希过期会导致
# Limine 校验失败/启动 panic。

set -euo pipefail

CONF="${1:-/boot/limine.conf}"
[ "$(id -u)" -eq 0 ] || { echo "请用 sudo 运行" >&2; exit 1; }
[ -f "$CONF" ] || { echo "缺少 $CONF" >&2; exit 1; }

python3 - "$CONF" <<'PY'
import os, shutil, sys, time

conf = sys.argv[1]
lines = open(conf, encoding="utf-8").read().splitlines()

def is_top(line):
    return line.startswith("/") and not line.startswith("//")

# 先删掉旧的顶层默认条目
out = []
i = 0
while i < len(lines):
    if lines[i].startswith("/CachyOS Linux"):
        i += 1
        while i < len(lines) and not is_top(lines[i]):
            i += 1
        continue
    out.append(lines[i])
    i += 1
lines = out

# 顶层默认项与“记住上次”关掉
for idx, line in enumerate(lines):
    if line.startswith("default_entry:"):
        lines[idx] = "default_entry: 1"
    elif line.startswith("remember_last_entry:"):
        lines[idx] = "remember_last_entry: no"

try:
    ci = lines.index("/+CachyOS")
except ValueError:
    sys.exit("limine.conf 里没有 /+CachyOS 子菜单，先检查 limine-entry-tool 输出")

ks = None
for j in range(ci + 1, len(lines)):
    if lines[j].strip() == "//linux-cachyos":
        ks = j
        break
if ks is None:
    sys.exit("没有找到 //linux-cachyos 条目")

ke = ks + 1
while ke < len(lines) and not lines[ke].startswith("  //"):
    ke += 1

props = lines[ks + 1:ke]  # 去掉 //linux-cachyos 标题，保留 protocol/path/cmdline
entry = ["/CachyOS Linux (direct)", "  comment: macbook-revived-default"] + props
lines[ci:ci] = entry

backup = f"{conf}.bak.{time.strftime('%Y%m%d-%H%M%S')}"
shutil.copy2(conf, backup)
with open(conf, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print(f"已写入 {conf}（备份 {backup}）")
PY
