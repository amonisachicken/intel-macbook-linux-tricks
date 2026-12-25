#!/usr/bin/env bash
# verify.sh — CachyOS 装好后逐项体检，输出 PASS/WARN/FAIL 清单。
# 用法: sudo ./verify.sh [--model <slug>]
# 退出码: 0 = 没有 FAIL；1 = 有 FAIL。

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
. "$REPO_DIR/scripts/lib/model.sh"

MODEL_OVERRIDE=""
while [ $# -gt 0 ]; do
  case "$1" in
    --model) MODEL_OVERRIDE="${2:-}"; shift ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 2 ;;
  esac
  shift
done

MODEL_ID="${MODEL_OVERRIDE:-$(model_id_from_dmi)}"
MODEL_SLUG="$(model_slug "$MODEL_ID")"
MODEL_DIR="$REPO_DIR/models/$MODEL_SLUG"
[ -f "$MODEL_DIR/model.conf" ] && . "$MODEL_DIR/model.conf"

FAIL=0
say()  { printf '%s\n' "$*"; }
pass() { printf '  \033[1;32mPASS\033[0m  %s\n' "$*"; }
warn() { printf '  \033[1;33mWARN\033[0m  %s\n' "$*"; }
fail() { printf '  \033[1;31mFAIL\033[0m  %s\n' "$*"; FAIL=1; }
sec()  { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }

[ "$(id -u)" -eq 0 ] || say "提示: 非 root 运行时部分检查（libinput/sensors）可能缺失"

sec "系统"
say "  机型:   ${MODEL_NAME:-$MODEL_ID}（$MODEL_SLUG）"
say "  内核:   $(uname -r)"
say "  发行版: $(. /etc/os-release; echo "${PRETTY_NAME:-unknown}")"
say "  启动项: $(cat /proc/cmdline)"
[ -d "$MODEL_DIR" ] && pass "模型目录存在" || warn "没有 models/$MODEL_SLUG，配置可能未按机型应用"

sec "Limine 直启项"
if [ ! -f /boot/limine.conf ]; then
  warn "未找到 /boot/limine.conf（非 Limine 启动，跳过直启项检查）"
elif ! command -v python3 >/dev/null 2>&1; then
  warn "没有 python3，跳过 Limine direct 条目一致性检查"
elif LIMINE_CHECK="$(python3 - <<'PY'
import hashlib, re, sys
conf = "/boot/limine.conf"
lines = open(conf, encoding="utf-8").read().splitlines()
errors = []
direct = []
sub = []
try:
    i = next(i for i, l in enumerate(lines) if l == "/CachyOS Linux (direct)")
    j = next((k for k in range(i + 1, len(lines)) if lines[k].startswith("/") and not lines[k].startswith("//")), len(lines))
    direct = lines[i:j]
except StopIteration:
    errors.append("缺少顶层 /CachyOS Linux (direct) 条目")
try:
    i = next(i for i, l in enumerate(lines) if l == "  //linux-cachyos")
    j = next((k for k in range(i + 1, len(lines)) if lines[k].startswith("  //") or (lines[k].startswith("/") and not lines[k].startswith("//"))), len(lines))
    sub = lines[i:j]
except StopIteration:
    errors.append("缺少 /+CachyOS/linux-cachyos 子菜单条目")

def prop(block, key):
    pat = re.compile(r"^\s*" + re.escape(key) + r":\s*(.*)$")
    for line in block:
        m = pat.match(line)
        if m:
            return m.group(1).strip()
    return None

direct_default = None
for line in lines:
    if line.startswith("default_entry:"):
        direct_default = line.split(":", 1)[1].strip()
    if line.startswith("remember_last_entry:"):
        if line.split(":", 1)[1].strip() != "no":
            errors.append("remember_last_entry 不是 no")
if direct_default != "1":
    errors.append(f"default_entry 不是 1（当前 {direct_default!r}）")

if direct and sub:
    for key in ("module_path", "path", "cmdline"):
        a = prop(direct, key)
        b = prop(sub, key)
        if not a or not b:
            errors.append(f"direct 或子菜单缺少 {key}")
        elif a != b:
            errors.append(f"direct 与 //linux-cachyos 的 {key} 不一致")
    for key in ("module_path", "path"):
        value = prop(direct, key) or ""
        if "#" not in value:
            continue
        path, want = value.rsplit("#", 1)
        if not path.startswith("boot():/"):
            errors.append(f"{key} 路径不是 boot():/...：{path}")
            continue
        fs = "/boot" + path[len("boot():"):]
        try:
            with open(fs, "rb") as f:
                got = hashlib.blake2b(f.read(), digest_size=64).hexdigest()
        except OSError as e:
            errors.append(f"{key} 文件不可读：{fs}: {e}")
            continue
        if got != want:
            errors.append(f"direct 的 {key} BLAKE2b 哈希过期（文件 {got[:12]}…，条目 {want[:12]}…）；启动会因校验失败 panic")

if errors:
    print("\n".join(errors))
    sys.exit(1)
PY
)"; then
  pass "顶层 direct 条目存在，default_entry=1，path/module_path/cmdline 与 //linux-cachyos 一致且哈希有效"
else
  fail "Limine direct 条目已过期或缺失；运行 install-limine-default.sh 后重启"
  printf '%s\n' "$LIMINE_CHECK" | sed 's/^/    /'
fi

sec "时间同步"
if systemctl is-active --quiet systemd-timesyncd; then
  pass "systemd-timesyncd 运行中"
else
  warn "systemd-timesyncd 未运行（NTP 未启用）"
fi
NTP_SERVERS="$(timedatectl show-timesync --property=SystemNTPServers --value 2>/dev/null || true)"
if printf '%s' "$NTP_SERVERS" | grep -qE 'ntp\.aliyun\.com|ntp\.ntsc\.ac\.cn'; then
  pass "NTP 国内服务器: $NTP_SERVERS"
else
  warn "未加载国内 NTP（当前: ${NTP_SERVERS:-未配置}）"
fi
timedatectl show -p NTPSynchronized --value 2>/dev/null | grep -qx yes   && pass "系统时间已同步" || warn "系统时间尚未同步（离线/刚开机）"

sec "临时目录"
TMP_FSTYPE="$(findmnt -no FSTYPE /tmp 2>/dev/null || true)"
if [ "$TMP_FSTYPE" = "tmpfs" ]; then
  warn "/tmp 仍是 tmpfs（$(df -h /tmp 2>/dev/null | awk 'NR==2 {print $2" 总 / "$4" 可用"}')）；装 WPS 等 4GB+ deb 前先 sudo ./scripts/cachyos/redirect-tmp.sh && reboot"
else
  pass "/tmp 在磁盘（${TMP_FSTYPE:-unknown}）: $(findmnt -no SOURCE,SIZE,AVAIL /tmp 2>/dev/null)"
fi

sec "DNS"
if systemctl is-active --quiet systemd-resolved; then
  pass "systemd-resolved 运行中"
else
  fail "systemd-resolved 未运行（全局 DNS 锁定不会生效）"
fi
if [ -f /etc/systemd/resolved.conf.d/90-global-dns.conf ] &&    grep -q '180\.76\.76\.76' /etc/systemd/resolved.conf.d/90-global-dns.conf; then
  pass "resolved 固定 DNS 配置存在（180.76.76.76 / 8.8.8.8）"
else
  warn "缺少 resolved 固定 DNS 配置"
fi
if [ -f /etc/NetworkManager/conf.d/90-global-dns.conf ] &&    grep -q 'dns=none' /etc/NetworkManager/conf.d/90-global-dns.conf; then
  pass "NetworkManager 已设为 dns=none（不覆盖固定 DNS）"
else
  warn "NetworkManager 未设为 dns=none，DHCP DNS 可能覆盖"
fi
resolvectl status 2>/dev/null | grep -qE 'DNS Servers:.*(180\.76\.76\.76|8\.8\.8\.8)'   && pass "systemd-resolved 已加载固定 DNS"   || warn "resolvectl 未显示固定 DNS（可能尚未重启/重连）"
LINK_DNS="$(resolvectl dns 2>/dev/null | grep -E '^Link [0-9]+.*: .+' || true)"
if [ -n "$LINK_DNS" ]; then
  fail "仍有链路级 DNS（DHCP/RA 未锁死）：$LINK_DNS"
else
  pass "无链路级 DNS，查询只走全局固定 DNS"
fi

sec "Wi-Fi"
WIFI_PCI="${WIFI_PCI:-}"
if [ -n "$WIFI_PCI" ]; then
  DEV="$(lspci -nn 2>/dev/null | grep -i "$WIFI_PCI" | head -1)"
  if [ -n "$DEV" ]; then
    say "  设备: $DEV"
    SLOT="$(printf '%s' "$DEV" | cut -d' ' -f1)"
    DRV="$(lspci -nnk 2>/dev/null | grep -A3 "^$SLOT" | awk -F': ' '/Kernel driver in use/ {print $2}')"
    [ -n "$DRV" ] && pass "驱动: $DRV" || fail "没有驱动绑定（看 dmesg | grep -iE 'wl|brcm'）"
    if iw dev 2>/dev/null | grep -q Interface; then
      pass "无线接口: $(iw dev 2>/dev/null | awk '/Interface/ {print $2}' | head -1)"
    else
      warn "未见无线接口（可能 rfkill 关闭）"
    fi
    rfkill list 2>/dev/null | grep -qi "Soft blocked: yes" && warn "rfkill 软阻塞"
  else
    warn "未发现 $WIFI_PCI 设备"
  fi
else
  warn "model.conf 未提供 WIFI_PCI，跳过"
fi

sec "蓝牙"
if ! systemctl is-active --quiet bluetooth.service; then
  fail "bluetooth.service 未运行"
else
  pass "bluetooth.service 运行中"
fi
if [ -e /sys/class/bluetooth/hci0 ]; then
  HCI_ADDR="$(cat /sys/class/bluetooth/hci0/address 2>/dev/null || true)"
  pass "hci0 存在${HCI_ADDR:+（$HCI_ADDR）}"
else
  fail "没有 hci0：确认 8250_dw、hci_uart 已加载，且未被 blacklist"
fi
if bluetoothctl list 2>/dev/null | grep -q '^Controller '; then
  pass "BlueZ 控制器: $(bluetoothctl list 2>/dev/null | head -1)"
else
  fail "BlueZ 没有可用控制器（hci0 存在但可能初始化失败）"
fi
if [ "${BT_TRANSPORT:-}" = "usb" ]; then
  case "${BT_CHIP:-}" in
    BCM20703*)
      if systemctl is-enabled apple-bt-recover.service >/dev/null 2>&1; then
        pass "Apple USB 蓝牙温重启恢复服务已安装"
      else
        warn "未安装 apple-bt-recover.service（温重启后可能没有控制器）"
      fi
      ;;
  esac
fi
if [ "${BT_DRIVER:-}" = "macbook12-bluetooth-driver" ]; then
  HCI_SRC="$(modinfo -F srcversion hci_uart 2>/dev/null || true)"
  HCI_LOADED_SRC="$(cat /sys/module/hci_uart/srcversion 2>/dev/null || true)"
  if modinfo -n hci_uart 2>/dev/null | grep -q '/updates/' \
     && [ -n "$HCI_SRC" ] && [ "$HCI_SRC" = "$HCI_LOADED_SRC" ]; then
    pass "hci_uart 为 out-of-tree 模块且已加载"
  else
    warn "hci_uart out-of-tree 模块未加载（DKMS 未装/未重启）"
  fi
  if [ "${BT_REBUILD_HOOK:-yes}" != "no" ] \
     && [ -f /etc/pacman.d/hooks/76-macbook12-bluetooth-rebuild.hook ] \
     && [ -x /usr/local/bin/macbook12-bluetooth-rebuild ] \
     && [ -f "/opt/macbook-revived/$MODEL_SLUG/bluetooth/macbook12-bluetooth-driver/prepare-kernel.sh" ]; then
    pass "蓝牙内核更新自动重建 hook 已安装"
  else
    warn "蓝牙自动重建 hook 未安装（运行 install-macbook12-bluetooth.sh）"
  fi
fi
if [ "${BT_FIX:-}" = "macbook81-bluetooth" ]; then
  HCI_SRC="$(modinfo -F srcversion hci_uart 2>/dev/null || true)"
  HCI_LOADED_SRC="$(cat /sys/module/hci_uart/srcversion 2>/dev/null || true)"
  LP_SRC="$(modinfo -F srcversion 8250_lpss 2>/dev/null || true)"
  LP_LOADED_SRC="$(cat /sys/module/8250_lpss/srcversion 2>/dev/null || true)"
  if modinfo -n hci_uart 2>/dev/null | grep -q '/updates/' \
     && modinfo -n 8250_lpss 2>/dev/null | grep -q '/updates/' \
     && [ "$HCI_SRC" = "$HCI_LOADED_SRC" ] && [ "$LP_SRC" = "$LP_LOADED_SRC" ]; then
    pass "macbook81-bt DKMS 模块已加载（hci_uart / 8250_lpss）"
  else
    fail "macbook81-bt DKMS 模块未加载（运行 install-macbook81-bluetooth.sh 并重启）"
  fi
  if systemctl is-enabled macbook81-bt-poweron.service >/dev/null 2>&1 \
     && systemctl is-active macbook81-bt-poweron.service >/dev/null 2>&1; then
    pass "蓝牙冷启动服务 macbook81-bt-poweron 已启用并执行"
  else
    fail "macbook81-bt-poweron.service 未启用/未执行（hci_uart 会在 5 s 时被 udev 提前加载）"
  fi
  if grep -qE '^blacklist hci_uart' /etc/modprobe.d/macbook81-bt.conf 2>/dev/null; then
    pass "hci_uart udev 自动加载已黑名单"
  else
    fail "缺少 /etc/modprobe.d/macbook81-bt.conf 的 hci_uart 黑名单"
  fi
  if [ -f /etc/pacman.d/hooks/77-macbook81-bluetooth-rebuild.hook ] \
     && [ -x /usr/local/bin/macbook81-bluetooth-rebuild ] \
     && [ -f "/opt/macbook-revived/$MODEL_SLUG/bluetooth/patches/hci_bcm.patch" ]; then
    pass "蓝牙内核更新自动重建 hook 已安装"
  else
    warn "蓝牙自动重建 hook 未安装（运行 install-macbook81-bluetooth.sh）"
  fi
  if journalctl -b -k --no-pager 2>/dev/null | grep -q 'Table Upgrade: override \[DSDT'; then
    pass "DSDT 覆盖已生效（SSDC 关闭，BLTH 独占 serdev）"
  else
    fail "DSDT 覆盖未生效（SSDC 会抢占 serdev 槽位）"
  fi
  [ -x /usr/lib/udev/macbook81-bt-uart-mux ] && pass "UART mux 保险（GPIO36）已安装" || warn "未安装 UART mux 规则（install-macbook81-bt-uart-mux.sh）"
fi
if [ "${T2:-no}" = "yes" ]; then
  # T2 机型的蓝牙挂在 T2 侧，不走 8250_dw
  lsmod | grep '^hci_uart' >/dev/null && pass "hci_uart 已加载（T2：不需要 8250_dw）" || warn "hci_uart 未加载"
elif [ "${BT_TRANSPORT:-}" = "uart" ]; then
  modprobe -n 8250_dw >/dev/null 2>&1 && pass "8250_dw 可用" || fail "8250_dw 不可用（被 blacklist？）"
  lsmod | grep '^hci_uart' >/dev/null && pass "hci_uart 已加载" || warn "hci_uart 未加载（重启后自动）"
fi
[ -e /lib/firmware/brcm/BCM.hcd ] && warn "存在 BCM.hcd：${BT_CHIP:-BCM4350C0} 不需要，若蓝牙异常请删除"

sec "音频"
if aplay -l 2>/dev/null | grep -qi "card"; then
  pass "ALSA 声卡: $(aplay -l 2>/dev/null | awk '/^card/ {print $3; exit}')"
else
  fail "没有 ALSA 声卡"
fi
if [ "${T2:-no}" = "yes" ]; then
  # T2 没有 CS8409/CS4208 那种 HDA codec，音频经 BCE 暴露成 AppleT2xN 声卡
  if grep -qi "AppleT2" /proc/asound/cards 2>/dev/null; then
    pass "T2 声卡: $(grep -oi 'AppleT2x[0-9]*' /proc/asound/cards | head -1)"
    lsmod | grep '^t2bce_audio' >/dev/null && pass "t2bce_audio 已加载" || warn "t2bce_audio 未加载（t2linux 音频栈）"
    say "  试听: speaker-test -c2 -twav -l1"
  else
    warn "未见 AppleT2 声卡（t2bce 音频栈没起来）"
  fi
elif [ -n "${AUDIO_CODEC:-}" ] && grep -qs "${AUDIO_CODEC}" /proc/asound/card*/codec#* 2>/dev/null; then
  pass "${AUDIO_CODEC} codec 已枚举"
  if [ "${AUDIO_DRIVER:-}" = "macbook12-audio-driver" ]; then
    if lsmod | grep '^snd_hda_codec_cs420x' >/dev/null && modinfo -n snd_hda_codec_cs420x 2>/dev/null | grep '/updates/' >/dev/null; then
      pass "CS4208 out-of-tree 模块已加载"
    else
      warn "CS4208 out-of-tree 模块未加载（DKMS 未装/未重启）"
    fi
    if [ "${AUDIO_REBUILD_HOOK:-yes}" != "no" ]; then
      if [ -f /etc/pacman.d/hooks/75-macbook12-audio-rebuild.hook ] \
         && [ -x /usr/local/bin/macbook12-audio-rebuild ] \
         && [ -f "/opt/macbook-revived/$MODEL_SLUG/speaker/macbook12-audio-driver/prepare.cirrus.driver.sh" ]; then
        pass "CS4208 内核更新自动重建 hook 已安装"
        grep -q 'mirrors.ustc.edu.cn/kernel.org' \
          "/opt/macbook-revived/$MODEL_SLUG/speaker/macbook12-audio-driver/prepare.cirrus.driver.sh" \
          && pass "音频内核源码使用 USTC 镜像" \
          || warn "音频内核源码镜像不是 USTC"
      else
        warn "CS4208 自动重建 hook 未安装（运行 install-audio-rebuild-hook.sh）"
      fi
    fi
  elif [ -n "${AUDIO_DRIVER:-}" ]; then
    lsmod | grep -i "macbookpro\|cs8409" >/dev/null && pass "音频驱动模块已加载" || warn "音频 DKMS 模块未加载"
  else
    pass "该机型音频由内核原生支持"
  fi
  say "  试听: speaker-test -c2 -twav -l1"
else
  [ -n "${AUDIO_CODEC:-}" ] && warn "未见 ${AUDIO_CODEC} codec（可能未加载 snd_hda_intel）"
fi

sec "键盘/触控板"
if [ "${T2:-no}" = "yes" ]; then
  if lsmod | grep -q '^t2bce_vhci'; then
    if grep -qi "Apple Internal Keyboard" /proc/bus/input/devices 2>/dev/null; then
      pass "T2 内置键盘/触控板已识别（t2bce_vhci）"
    else
      warn "t2bce_vhci 已加载，但没看到 Apple Internal Keyboard"
    fi
  else
    fail "t2bce_vhci 未加载：内置键鼠不可用"
  fi
elif grep -qi "bcm5974" /proc/bus/input/devices 2>/dev/null; then
  pass "Apple USB 键盘/触控板已识别（bcm5974）"
elif grep -qi "Apple SPI\|applespi" /proc/bus/input/devices 2>/dev/null; then
  pass "Apple SPI 键盘/触控板已识别（applespi）"
else
  warn "未见内置 Apple 键盘/触控板（外接键鼠时正常）"
fi
command -v libinput >/dev/null 2>&1 && {
  PAD="$(libinput list-devices 2>/dev/null | awk '/Device:/ {d=$0} /Capabilities:.*pointer/ {print d}' | head -1)"
  [ -n "$PAD" ] && say "  指针设备: ${PAD#*: }"
}

sec "风扇/温度"
if command -v sensors >/dev/null 2>&1; then
  sensors 2>/dev/null | grep -iE "fan|Core 0" | head -4 | sed 's/^/  /'
  if [ "${T2:-no}" = "yes" ] && ls /sys/class/hwmon/*/fan1_input >/dev/null 2>&1; then
    pass "风扇可见（macsmc）"
    say "  T2 风扇由 SMC 自管：t2fanrd 不认 macsmc 布局，fan1_target 写入 EOPNOTSUPP"
  elif [ -n "$(find /sys/devices/platform/applesmc*/hwmon/hwmon*/fan1_input -print -quit 2>/dev/null)" ]; then
    pass "风扇可见"
  elif sensors 2>/dev/null | grep -i "fan" >/dev/null; then
    pass "风扇可见"
  elif [ -z "${FAN_DRIVER:-}" ]; then
    say "  该机型无风扇（FAN_DRIVER 为空），只报告温度"
  else
    warn "未见风扇（applesmc 未加载？）"
  fi
else
  warn "未安装 lm_sensors: sudo pacman -S lm_sensors && sudo sensors-detect --auto"
fi

sec "电源/睡眠"
say "  mem_sleep: $(cat /sys/power/mem_sleep 2>/dev/null)"
if grep -q '\[s2idle\]' /sys/power/mem_sleep 2>/dev/null; then
  pass "当前使用 s2idle（推荐）"
elif grep -q '\[deep\]' /sys/power/mem_sleep 2>/dev/null; then
  if [ "${SLEEP_MODE:-}" = "s2idle" ]; then
    warn "当前是 deep，但机型默认 s2idle；Pro 上 deep 会让雷电 resume 约 40s"
  else
    pass "当前使用 S3 (deep)"
  fi
else
  warn "未识别 mem_sleep，检查内核参数"
fi
if [ "${SLEEP_LID_WAKE:-}" = "off" ]; then
  if grep -qE '^LID0[[:space:]].*[*]disabled' /proc/acpi/wakeup 2>/dev/null && systemctl is-enabled lid0-wakeoff.service >/dev/null 2>&1; then
    pass "LID0 唤醒已关闭（lid0-wakeoff.service）"
  else
    warn "SLEEP_LID_WAKE=off，但 LID0 仍启用或 lid0-wakeoff.service 未启用"
  fi
fi
if command -v upower >/dev/null 2>&1; then
  B="$(upower -e 2>/dev/null | grep -i bat | head -1)"
  [ -n "$B" ] && upower -i "$B" 2>/dev/null | grep -E "state|percentage|capacity" | sed 's/^ */  /'
fi

sec "摄像头"
if [ "${CAMERA_PCI:-}" = "none" ]; then
  # 非 PCI 摄像头（如 Touch Bar 机型的 iBridge UVC）：直接看 /dev/video*。
  if ls /dev/video* >/dev/null 2>&1; then
    pass "非 PCI 摄像头已出视频设备: $(ls /dev/video* | tr '\n' ' ')"
  elif command -v lsusb >/dev/null 2>&1 && lsusb 2>/dev/null | grep -qi "05ac:8600"; then
    warn "iBridge 05ac:8600 存在但无 /dev/video*；检查 uvcvideo（${CAMERA_NOTE:-}）"
  else
    warn "CAMERA_PCI=none：未检测到 /dev/video*（${CAMERA_NOTE:-无摄像头或非 UVC}）"
  fi
elif [ -n "${CAMERA_PCI:-}" ] && lspci -nn 2>/dev/null | grep -qi "$CAMERA_PCI"; then
  if ls /dev/video* >/dev/null 2>&1; then
    pass "检测到视频设备: $(ls /dev/video* | tr '\n' ' ')"
  else
    warn "${CAMERA_PCI} 存在但无 /dev/video*（${CAMERA_NOTE:-主线可能无驱动}）"
  fi
else
  warn "未检测到 ${CAMERA_PCI:-摄像头}（或 model.conf 未提供）"
fi

# 相机应用的 ISA 兼容性（预编译包若按 -march=native/v3 构建，会在 v2 机器上直接报错）
if [ -x /usr/bin/io.elementary.camera ] && command -v readelf >/dev/null 2>&1; then
  if readelf -n /usr/bin/io.elementary.camera 2>/dev/null | grep -q 'x86-64-v3'; then
    if grep -qw avx2 /proc/cpuinfo; then
      pass "相机应用 ISA 要求 x86-64-v3，CPU 支持"
    else
      fail "相机应用 io.elementary.camera 需要 x86-64-v3，但本机 CPU 不支持（重建 -march=x86-64-v2）"
    fi
  else
    pass "相机应用 ISA 与 CPU 兼容"
  fi
fi

sec "固件加载错误"
if dmesg 2>/dev/null | grep -iE "firmware.*(failed|error)|Direct firmware load.*failed" | head -5 | grep -q .; then
  warn "dmesg 中有固件加载失败（见下）"
  dmesg 2>/dev/null | grep -iE "firmware.*(failed|error)|Direct firmware load.*failed" | head -5 | sed 's/^/    /'
else
  pass "未见固件加载失败"
fi

printf '\n'
[ "$FAIL" -eq 0 ] && printf '\033[1;32m总体: 没有致命项\033[0m\n' || printf '\033[1;31m总体: 存在 FAIL，见上\033[0m\n'
exit "$FAIL"
