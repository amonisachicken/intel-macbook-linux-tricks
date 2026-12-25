#!/usr/bin/env bash
# model.sh — 机型识别与模型目录定位（被 scripts/* 下脚本 source）

# 从 DMI 读机型标识；非 Apple 机器返回 "unknown"。
model_id_from_dmi() {
  cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown
}

# MacBookPro14,1 -> macbookpro14-1
model_slug() {
  printf '%s' "${1:-unknown}" \
    | tr 'A-Z,' 'a-z-' \
    | sed -e 's/[^a-z0-9-]/-/g' -e 's/--*/-/g' -e 's/^-//' -e 's/-$//'
}

# 仓库根目录（调用方传入自身路径更稳；这里按 BASH_SOURCE 推算）
model_repo_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd
}

# 找到当前机型的模型目录；找不到返回 1
find_model_dir() {
  local root="${1:?需要仓库根目录}"
  local slug
  slug="$(model_slug "$(model_id_from_dmi)")"
  [ -d "$root/models/$slug" ] && printf '%s\n' "$root/models/$slug"
}

# 已注册的机型列表（目录名，排除 _template）
list_models() {
  local root="${1:?需要仓库根目录}"
  find "$root/models" -mindepth 1 -maxdepth 1 -type d 2>/dev/null \
    | sed 's#.*/##' | grep -v '^_template$' | sort
}
