#!/usr/bin/env bash
# new-model.sh — 为一款新 Intel Mac 开一个机型目录。
#
# 用法：
#   ./scripts/new-model.sh "MacBookPro15,1" "MacBook Pro (15-inch, 2018)"
#   ./scripts/new-model.sh "MacBookAir7,2"
#
# 会创建 models/<slug>/，复制模板并填充 MODEL_ID/SLUG/NAME，
# 其余硬件字段留空，等你跑 collect.sh 后填。

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

ID="${1:-}"
NAME="${2:-$ID}"
[ -n "$ID" ] || { echo "用法: $0 <机型标识，如 MacBookPro15,1> [显示名]" >&2; exit 2; }

SLUG="$(model_slug "$ID")"
DEST="$REPO_DIR/models/$SLUG"
TPL="$REPO_DIR/models/_template"

[ -d "$TPL" ] || { echo "缺少模板目录 $TPL" >&2; exit 1; }
[ -e "$DEST" ] && { echo "已存在: $DEST" >&2; exit 1; }

mkdir -p "$DEST/config" "$DEST/firmware" "$DEST/hardware"
touch "$DEST/config/.gitkeep" "$DEST/firmware/.gitkeep" "$DEST/hardware/.gitkeep"

# T2 世代推断（2018+），避免新机型误标为可支持
T2="no"
case "$ID" in
  MacBookPro1[5-9],*|MacBookPro2[0-9],*|MacBookAir8,*|MacBookAir9,*|MacBookAir1[0-9],*|iMac19,*|iMac20,*|Macmini8,*|Macmini9,*)
    T2="yes" ;;
esac

T2_HINT=""
if [ "$T2" = "yes" ]; then
  T2_HINT='> **T2 机型**：先读 `docs/17-t2.md`。固件用 `scripts/macos/dump-all-firmware.sh`（T2 分支），
> Wi-Fi 固件必须从 macOS 取 apple 变体；`applespi` / `mbpfan` / CS8409 / facetimehd / 三个睡眠 hook 全部不适用。'
fi

render() { # render <src> <dst>，用 bash 替换，避免 sed 特殊字符问题
  local s
  s="$(<"$1")"
  s="${s//@MODEL_ID@/$ID}"
  s="${s//@MODEL_SLUG@/$SLUG}"
  s="${s//@MODEL_NAME@/$NAME}"
  s="${s//@MODEL_YEAR@/}"
  s="${s//@T2@/$T2}"
  s="${s//@CPU@/}"
  s="${s//@GPU@/}"
  s="${s//@DISPLAY@/}"
  s="${s//@KEYBOARD@/}"
  s="${s//@WIFI_PCI@/}"
  s="${s//@WIFI_FIRMWARE@/}"
  s="${s//@BT_CHIP@/}"
  s="${s//@BT_TRANSPORT@/}"
  s="${s//@AUDIO_CODEC@/}"
  s="${s//@AUDIO_DRIVER@/}"
  s="${s//@CAMERA_PCI@/}"
  printf '%s\n' "$s"
}

render "$TPL/model.conf" >"$DEST/model.conf"

cat >"$DEST/README.md" <<EOF
# $ID — $NAME

> 由 \`scripts/new-model.sh\` 生成；完成后删除本提示。

## 状态

- [ ] 硬件已采集（\`hardware/\` + \`hardware.md\`）
- [ ] 固件已排查（\`firmware/\`）
- [ ] \`model.conf\` 已填写
- [ ] 已在真机验证（\`compatibility.md\`）

## 目录

| 路径 | 内容 |
|---|---|
| \`model.conf\` | 机型元数据（bootstrap/verify 读取） |
| \`hardware.md\` | 逐部件实测 |
| \`compatibility.md\` | 兼容性与坑 |
| \`config/\` | 仅该机型的配置（映射见 models/_template/README.md） |
| \`firmware/\` | 固件结论与备份 |
| \`hardware/\` | 采集原始数据 |

## 下一步

见 \`NEXT-STEPS.md\`。
EOF

cat >"$DEST/NEXT-STEPS.md" <<EOF
# $ID 待办

$T2_HINT

1. 在目标 Mac 上采集硬件：
   \`ssh apple@<host> "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh\`
   把结果放进 \`hardware/\`，并整理成 \`hardware.md\`。
2. 排查固件：
   \`ssh apple@<host> "bash -s -- /tmp/mac-fw" < scripts/macos/extract-firmware.sh\`
   结果放进 \`firmware/\`。
3. 填 \`model.conf\`：WIFI_PCI / BT_CHIP / BT_TRANSPORT / AUDIO_CODEC / AUDIO_DRIVER / CAMERA_PCI。
4. 如有该机专属配置，放 \`config/\`（见 \`models/_template/README.md\` 的目录映射）。
5. 写 \`compatibility.md\`。
6. 自检：\`./scripts/check-model.sh $SLUG\`，必须 0 error。
   注意：\`bootstrap.sh\` 默认会把 \`/tmp\` bind 到 \`/var/tmp\`（所有机型相同），
   不要用 \`--no-tmp-disk\` 跳过；装 WPS 等 4GB+ deb 需要磁盘空间。
7. 提交：\`git add models/$SLUG && git commit -m "model: add $ID"\`
8. 删除本文件。
EOF

echo "[+] 已创建 models/$SLUG"
echo "    下一步: 填 $DEST/model.conf，再按 $DEST/NEXT-STEPS.md 操作"
