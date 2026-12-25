#!/usr/bin/env bash
# check-model.sh — 校验机型目录与 model.conf 是否完整、自洽。
#
# 用法：
#   ./scripts/check-model.sh                      # 校验当前机器的机型
#   ./scripts/check-model.sh macbookpro14-1       # 按 slug 校验
#   ./scripts/check-model.sh --path models/xxx    # 按目录校验（CI/模板用）
#   ./scripts/check-model.sh --all                # 校验所有已登记机型
#   ./scripts/check-model.sh --all --json         # 机器可读输出
#   ./scripts/check-model.sh --strict             # 把 warning 也视为失败
#
# 退出码：0 通过；1 有 error（或 --strict 下有 warning）；2 用法/目标错误。

set -uo pipefail

[ "${BASH_VERSINFO[0]:-0}" -ge 4 ] || { echo "需要 bash 4+（当前 $BASH_VERSION）" >&2; exit 2; }

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

JSON=0
QUIET=0
STRICT=0
ALL=0
TARGET=""

while [ $# -gt 0 ]; do
  case "$1" in
    --json)   JSON=1 ;;
    --quiet)  QUIET=1 ;;
    --strict) STRICT=1 ;;
    --all)    ALL=1 ;;
    --path)   TARGET="${2:-}"; shift ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    -*) echo "未知参数: $1" >&2; exit 2 ;;
    *)  TARGET="$1" ;;
  esac
  shift
done

# ---------------------------------------------------------------- 目标解析
DIRS=()
if [ "$ALL" -eq 1 ]; then
  for s in $(list_models "$REPO_DIR"); do DIRS+=("$REPO_DIR/models/$s"); done
elif [ -n "$TARGET" ]; then
  if [ -d "$TARGET" ]; then
    DIRS+=("$TARGET")
  elif [ -d "$REPO_DIR/models/$TARGET" ]; then
    DIRS+=("$REPO_DIR/models/$TARGET")
  else
    echo "找不到机型目录: $TARGET" >&2; exit 2
  fi
else
  if d="$(find_model_dir "$REPO_DIR")"; then
    DIRS+=("$d")
  else
    echo "当前机器（$(model_id_from_dmi)）没有对应机型目录；用 --all 或指定 slug" >&2
    exit 2
  fi
fi
[ "${#DIRS[@]}" -gt 0 ] || { echo "没有可校验的机型目录" >&2; exit 2; }

# ---------------------------------------------------------------- 工具
conf_get() { sed -n "s/^[[:space:]]*$2=\"\(.*\)\"[[:space:]]*$/\1/p" "$1" | head -n1; }
conf_has() { grep -qE "^[[:space:]]*$2=" "$1"; }

json_escape() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'; }

json_array() { # json_array "a" "b" -> ["a","b"]；无参数输出 []
  local out="" x first=1
  for x in "$@"; do
    [ "$first" -eq 1 ] || out+=","
    out+="\"$(json_escape "$x")\""
    first=0
  done
  printf '[%s]' "$out"
}

t2_expected() {
  case "$1" in
    MacBookPro1[5-9],*|MacBookPro2[0-9],*|MacBookAir8,*|MacBookAir9,*|MacBookAir1[0-9],*|\
    iMac19,*|iMac20,*|Macmini8,*|Macmini9,*|MacPro7,*) echo yes ;;
    MacBookPro[1-9],*|MacBookPro1[0-4],*|MacBookAir[1-7],*|\
    MacBook8,*|MacBook9,*|MacBook10,*|iMac1[0-8],*|Macmini[67],*|MacPro6,*) echo no ;;
    *) echo unknown ;;
  esac
}

# ---------------------------------------------------------------- 单机型校验
check_one() {
  local dir="$1"
  local name conf slug val
  name="$(basename "$dir")"
  conf="$dir/model.conf"

  ERRS=()
  WARNS=()
  CHECKS=0

  add_err()  { ERRS+=("$1");  }
  add_warn() { WARNS+=("$1"); }

  if [ ! -f "$conf" ]; then
    add_err "缺少 model.conf"
  fi

  # --- 必填字段
  local -a REQUIRED=(MODEL_ID MODEL_SLUG MODEL_NAME T2 WIFI_PCI BT_CHIP AUDIO_CODEC CAMERA_PCI)
  local k
  if [ -f "$conf" ]; then
    for k in "${REQUIRED[@]}"; do
      val="$(conf_get "$conf" "$k")"
      CHECKS=$((CHECKS + 1))
      if [ -z "$val" ]; then
        add_err "$k 为空或缺失（必填）"
      else
        if [ "$QUIET" -eq 0 ] && [ "$JSON" -eq 0 ]; then
          printf '  \033[1;32mOK\033[0m    %-18s %s\n' "$k" "$val"
        fi
      fi
    done

    # --- 可选字段：缺失只提示，显式留空视为"不需要"
    local -a OPTIONAL=(MODEL_YEAR CPU GPU DISPLAY KEYBOARD WIFI_DRIVER WIFI_FIRMWARE \
                       BT_TRANSPORT AUDIO_DRIVER CAMERA_DRIVER FAN_DRIVER)
    for k in "${OPTIONAL[@]}"; do
      if ! conf_has "$conf" "$k"; then
        add_warn "未声明 $k（可留空，但建议补齐）"
      fi
    done
    # 这些字段留空通常意味着没填，而不是"不需要"
    for k in MODEL_YEAR CPU GPU DISPLAY KEYBOARD WIFI_DRIVER WIFI_FIRMWARE BT_TRANSPORT; do
      if conf_has "$conf" "$k" && [ -z "$(conf_get "$conf" "$k")" ]; then
        add_warn "$k 为空（建议补齐）"
      fi
    done
  fi

  # --- 占位符残留
  if [ -f "$conf" ]; then
    while IFS= read -r line; do
      case "$line" in
        *"@"*"@"*) add_err "仍有模板占位符: $line" ;;
      esac
    done < <(grep -E '^[[:space:]]*[A-Z_]+="' "$conf")
  fi

  # --- 格式与自洽
  if [ -f "$conf" ]; then
    local id model_slug_v t2 wifi cam year transport
    id="$(conf_get "$conf" MODEL_ID)"
    model_slug_v="$(conf_get "$conf" MODEL_SLUG)"
    t2="$(conf_get "$conf" T2)"
    wifi="$(conf_get "$conf" WIFI_PCI)"
    cam="$(conf_get "$conf" CAMERA_PCI)"
    year="$(conf_get "$conf" MODEL_YEAR)"
    transport="$(conf_get "$conf" BT_TRANSPORT)"

    if [ -n "$id" ]; then
      [[ "$id" =~ ^[A-Za-z]+[0-9]+,[0-9]+$ ]] || add_err "MODEL_ID 格式异常: $id"
      if [ -n "$model_slug_v" ] && [ "$(model_slug "$id")" != "$model_slug_v" ]; then
        add_err "MODEL_SLUG（$model_slug_v）与 MODEL_ID 推导值（$(model_slug "$id")）不一致"
      fi
      local exp
      exp="$(t2_expected "$id")"
      if [ "$exp" = "unknown" ]; then
        add_warn "未识别的世代（$id），请确认 T2=$t2 是否正确"
      elif [ -n "$t2" ] && [ "$t2" != "$exp" ]; then
        add_err "T2=$t2 与机型世代不符（应为 $exp）"
      fi
    fi

    if [ -n "$model_slug_v" ]; then
      [[ "$model_slug_v" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || add_err "MODEL_SLUG 格式异常: $model_slug_v"
      [ "$model_slug_v" = "$name" ] || add_err "MODEL_SLUG（$model_slug_v）与目录名（$name）不一致"
    fi

    [ -z "$t2" ] || { [ "$t2" = "yes" ] || [ "$t2" = "no" ] || add_err "T2 只能是 yes/no，当前: $t2"; }
    if [ "$t2" = "yes" ]; then
      add_warn "T2=yes：走 t2linux/CachyOS 的 T2 路径（docs/17-t2.md）；通用层可用，机型层多数不适用"
      # T2 的 Wi-Fi 固件必须是 macOS 的 apple 变体（linux-firmware 里没有）
      t2_wifi_fw="$(conf_get "$conf" WIFI_FIRMWARE)"
      if [ -n "$t2_wifi_fw" ] && ! printf '%s' "$t2_wifi_fw" | grep -q '\.apple,'; then
        add_warn "T2=yes 但 WIFI_FIRMWARE（$t2_wifi_fw）不像 apple 变体；应为 brcmfmac<chip><rev>-pcie.apple,<board>…"
      fi
      t2_audio="$(conf_get "$conf" AUDIO_DRIVER)"
      case "$t2_audio" in
        *cs8409*|*macbookpro*|*macbook12*|*cs4208*)
          add_warn "T2=yes 但 AUDIO_DRIVER=$t2_audio 是非 T2 机型的音频驱动（T2 走 t2bce 音频栈）" ;;
      esac
      [ "$(conf_get "$conf" FAN_DRIVER)" = "mbpfan" ] && add_warn "T2=yes 但 FAN_DRIVER=mbpfan；T2 用 t2fanrd"
    fi
    [ -z "$year" ] || { [[ "$year" =~ ^20[0-2][0-9]$ ]] || add_err "MODEL_YEAR 异常: $year"; }
    [ -z "$wifi" ] || { [ "$wifi" = "none" ] || [[ "$wifi" =~ ^[0-9a-fA-F]{4}:[0-9a-fA-F]{4}$ ]] || add_err "WIFI_PCI 格式异常: $wifi"; }
    [ -z "$cam" ]  || { [ "$cam" = "none" ]  || [[ "$cam"  =~ ^[0-9a-fA-F]{4}:[0-9a-fA-F]{4}$ ]] || add_err "CAMERA_PCI 格式异常: $cam"; }
    [ -z "$transport" ] || case "$transport" in uart|usb|none) ;; *) add_err "BT_TRANSPORT 只能是 uart/usb/none，当前: $transport" ;; esac

    # 已知坑提示
    [ "$wifi" = "14e4:43a0" ] && add_warn "WIFI_PCI=14e4:43a0（BCM4360）在 brcmfmac 下支持有限，常需 broadcom-wl-dkms"
    if [ "$transport" = "uart" ] && [ -d "$dir/config/modules-load.d" ]; then
      grep -rqs '8250_dw' "$dir/config/modules-load.d" || add_warn "UART 蓝牙但 config/modules-load.d 未声明 8250_dw"
    fi

    # 敏感信息
    if grep -qiE '^[[:space:]]*(SERIAL|UUID|PASSWORD|PASSWD|PSK)[[:space:]]*=' "$conf"; then
      add_err "model.conf 含敏感字段（SERIAL/UUID/PASSWORD/PSK）"
    fi
  fi

  # --- 目录与产物
  if [ -f "$conf" ]; then
    [ -f "$dir/README.md" ]        || add_err "缺少 README.md"
    [ -f "$dir/hardware.md" ]      || add_warn "缺少 hardware.md（硬件实测）"
    [ -f "$dir/compatibility.md" ] || add_warn "缺少 compatibility.md（兼容性结论）"
    local cfg_dirs=() d
    [ -d "$dir/config" ] && cfg_dirs+=("$dir/config")
    for d in "$dir"/distros/*/config; do
      [ -d "$d" ] && cfg_dirs+=("$d")
    done
    [ "${#cfg_dirs[@]}" -gt 0 ]    || add_err "缺少 config/ 目录"
    [ -d "$dir/firmware" ]         || add_warn "缺少 firmware/ 目录"
    [ -d "$dir/hardware" ]         || add_warn "缺少 hardware/ 目录"

    if [ -d "$dir/firmware" ]; then
      if [ ! -f "$dir/firmware/manifest.tsv" ] && [ ! -f "$dir/firmware/README.md" ]; then
        add_warn "firmware/ 没有 manifest.tsv 或 README.md（固件结论缺失）"
      fi
    fi
    if [ -d "$dir/hardware" ] && [ ! -f "$dir/hardware/summary.md" ] && [ ! -d "$dir/hardware/raw" ]; then
      add_warn "hardware/ 没有采集结果（summary.md / raw/）"
    fi

    # config/ 子目录白名单（主路径与发行版子目录都查）
    local cf sub base
    for cf in "${cfg_dirs[@]:-}"; do
      [ -d "$cf" ] || continue
      for sub in "$cf"/*; do
        [ -e "$sub" ] || continue
        base="$(basename "$sub")"
        [ -f "$sub" ] && { [ "$base" = "mbpfan.conf" ] || add_warn "config/ 根级文件未定义映射: $base"; continue; }
        case "$base" in
          modules-load.d|modprobe.d|sysctl.d|keyd|NetworkManager|tlp.d|udev.rules) ;;
          X11|systemd|lightdm|logind|autostart|appmenu|chromium|gtk-3.0|xbindkeys|games|wine-games|journald.conf.d|tumbler|security|fstab.d|fonts|terminal|pwas|cli|apps) ;;
          *) add_warn "config/ 未知子目录（bootstrap 不会安装）: $base" ;;
        esac
      done
    done
  fi

  # --- 汇总
  local ok=1
  [ "${#ERRS[@]}" -gt 0 ] && ok=0
  [ "$STRICT" -eq 1 ] && [ "${#WARNS[@]}" -gt 0 ] && ok=0

  if [ "$JSON" -eq 1 ]; then
    printf '{"dir":"%s","slug":"%s","ok":%s,"checks":%d,"errors":%s,"warnings":%s}' \
      "$(json_escape "$name")" "$(json_escape "$(conf_get "$conf" MODEL_SLUG)")" \
      "$([ "$ok" -eq 1 ] && echo true || echo false)" "$CHECKS" \
      "$(json_array "${ERRS[@]}")" "$(json_array "${WARNS[@]}")"
  else
    local e
    for e in "${ERRS[@]}";  do printf '  \033[1;31mFAIL\033[0m  %s\n' "$e"; done
    for e in "${WARNS[@]}"; do printf '  \033[1;33mWARN\033[0m  %s\n' "$e"; done
    if [ "$ok" -eq 1 ]; then
      printf '  \033[1;32mPASS\033[0m  %s（%d 项检查，%d warning）\n' "$name" "$CHECKS" "${#WARNS[@]}"
    else
      printf '  \033[1;31mFAIL\033[0m  %s（%d error，%d warning）\n' "$name" "${#ERRS[@]}" "${#WARNS[@]}"
    fi
  fi
  [ "$ok" -eq 1 ]
}

# ---------------------------------------------------------------- 主流程
RC=0
JSON_ITEMS=()
for d in "${DIRS[@]}"; do
  if [ "$QUIET" -eq 0 ] && [ "$JSON" -eq 0 ]; then
    case "$d" in
      "$REPO_DIR"/*) label="${d#"$REPO_DIR"/}" ;;
      *) label="$d" ;;
    esac
    printf '\n\033[1;34m== %s ==\033[0m\n' "$label"
  fi
  if [ "$JSON" -eq 1 ]; then
    item="$(check_one "$d")" || RC=1
    JSON_ITEMS+=("$item")
  else
    check_one "$d" || RC=1
  fi
done

if [ "$JSON" -eq 1 ]; then
  if [ "$ALL" -eq 1 ]; then
    printf '['
    first=1
    for item in "${JSON_ITEMS[@]}"; do
      [ "$first" -eq 1 ] || printf ','
      printf '%s' "$item"
      first=0
    done
    printf ']\n'
  else
    printf '%s\n' "${JSON_ITEMS[0]}"
  fi
fi

if [ "$QUIET" -eq 0 ] && [ "$JSON" -eq 0 ]; then
  printf '\n'
  if [ "$RC" -eq 0 ]; then
    printf '\033[1;32m总体: 通过\033[0m\n'
  else
    printf '\033[1;31m总体: 未通过（见上）\033[0m\n'
  fi
fi

exit "$RC"
