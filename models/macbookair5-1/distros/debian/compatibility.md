# 兼容性与装机实录 — MacBookAir5,1

> **状态：Debian 13.8 (trixie) XFCE 已安装；首轮硬件验收 + 第 1 号基线补齐完成（2026-12-16 晚）。**
> 下表 ✅=实测通过，⚠️=部分可用/待补，❌=不要用；未另注“待测”的均为本机实测。
> 本机为 2012 年 Ivy Bridge 平台，整体表现明显好于第 1 号（2 GB / GeForce 320M）。

## 0. 发行版选择：Debian 13 XFCE vs CachyOS（2026-12-16）

> **结论：推荐 Debian 13 XFCE；2026-12-16 晚已安装 Debian 13.8 XFCE。**
> CachyOS 未安装；磁盘上留有空的 CACHY_ROOT/CACHY_HOME（sda8/sda9）、
> ESP2（sda7）和 sda4（ESP）分区，但没有 CachyOS 的 EFI/GRUB 条目。
> 此前的“暂缓安装”决定已被后续安装动作取代；选型对比保留作为依据。

| 维度 | Debian 13 XFCE | CachyOS |
|---|---|---|
| 项目基线 | **现成**：`legacy-fruit-shell`、USTC 源、`model.conf`/bootstrap/verify、验收流程都按它设计 | 需要另建一套流程与验收标准 |
| CPU 优化 | 通用 x86-64 包，Ivy Bridge 完全支持 | 主要卖点是 x86-64-v3/v4 优化包；本机 i5-3317U 只有 **x86-64-v2**（有 AVX、无 AVX2/BMI2/FMA），拿不到优化包，最多退回 generic x86-64 内核/基础包 |
| 安装方式 | 可离线安装；装机后再补 `firmware-brcm80211` 等 | 官方安装器要求**在线安装**、稳定网络 |
| 内核/更新 | 6.12 LTS，更新节奏可控 | 滚动更新，较新但变量更多 |
| 适配目标 | 老机器日常使用/复活项目 | 偏向新硬件与性能/游戏优化 |
| 本机结论 | **推荐** | 不推荐作为首选；CPU 优化优势用不上，安装阶段还依赖网络 |

依据：CachyOS 官方把 **x86-64-v3 CPU** 列入推荐配置，并说明安装器是在线安装
（[System Requirements](https://wiki.cachyos.org/installation/installation_prepare/)）；
其内核仓库有 generic x86-64 构建，但完整优化包集面向 v3/v4
（[linux-cachyos](https://github.com/CachyOS/linux-cachyos)）。
本机的 `machdep.cpu.features` 只到 AVX1.0，因此按 x86-64-v2 处理。

## 1. 总表

| 部件 | 状态 | 驱动 / 包 | 关键点 |
|---|---|---|---|
| Wi-Fi | ✅ 实测 | `brcmsmac`（`bcma-pci-bridge`）+ `firmware-brcm80211` | BCM43224 `14e4:4353`；`wlp2s0b1` 已连 5GHz 信道149；省电 off；`b43` probe 失败但未绑定 |
| 蓝牙 | ✅ hci0 正常；发起人实测蓝牙通过（2026-12-17） | `btusb` + `btbcm` | BCM20702A1 `05ac:821f`；**无需 `.hcd`**；测试后当前无已配对设备 |
| 音频 | ⚠️ 扬声器/麦克风回环 ✅；发起人已测音量；耳机/HDMI 待测 | `snd_hda_codec_cirrus` | CS4206 layout 85；自动 Apple 通用 quirk；**不要 `model=mbp55`**；880Hz 回环通过 |
| 摄像头 | ✅ 实测 | `uvcvideo` | `05ac:8510`；v4l2 1280×720 MJPG 抓帧通过；不要 `facetimehd` |
| GPU / 显示 | ✅ 实测 | `i915` + `modesetting` | HD 4000；eDP 1366×768@60；3D/VA-API 未单独测 |
| 背光 | ✅ 实测 | `acpi_video0` | 15 档 0–15，实测 8↔15 可调；i915 跳过 `intel_backlight` |
| 键盘 / 触控板 | ⚠️ 设备识别；tap-to-click 已开 / 手势待测 | `hid_apple` / `bcm5974` | 复合设备 `05ac:0249`；bcm5974 绑定；tap-to-click 已启用；xbindkeys/keyd 已配 |
| 键盘背光 | ✅ 实测 | `applesmc` LED | `smc::kbd_backlight` 0–255，实测可调 |
| 睡眠 | ✅ S3 长睡眠实测 14h18m49s | S3 `deep` | 电池 98%→96%，约 1.75 Wh / 0.12 W；Wi-Fi/蓝牙/音频/触控板恢复；见 [`docs/28`](../../../../docs/debian/28-macbookair5-1-s3-long-sleep.md) |
| 风扇 / 温度 | ✅ 传感器 + mbpfan | `applesmc` + `mbpfan` | 风扇 1998–2000 RPM；CPU ~49 °C；mbpfan 2.4.0（58/74/86） |
| 电池 | ✅ 实测 | `applesmc` / `upower` | macOS 5163 mAh、53 循环；Debian `charge_full` 5.18 Ah、54 循环；Condition Normal |
| 存储 | ✅ 实测 | `ahci` / `sd` | 512 GB SATA SSD；SMART PASSED；根 64 GB ext4 + 16 GB swap；`fstrim.timer` 已启用 |
| EFI / 双系统 | ✅ 引导正常 / 固件未变 | GRUB + shim | Debian 使用 Apple ESP（sda1）；macOS 与 Recovery 保留；两个 `.scap` 哈希未变 |
| 电源管理 | ✅ 实测 | `tlp 1.8.0` | AC performance / BAT schedutil；Wi-Fi 省电关；与 PPD 二选一 |
| Thunderbolt / USB 3.0 | ⚠️ 驱动已加载 / 无外设测试 | `thunderbolt` / `xhci_hcd` | Thunderbolt 控制器 8086:1547；USB 3.0 两个口 |
| 遗留分区 | ⚠️ 空 / 已决定保留 | — | sda4/sda7 空 ESP；sda8/sda9 空 btrfs（CACHY_*）；EFI/GRUB 无 CachyOS 条目 |
| CLI | ✅ 实测 | zsh + Neovim + 30 包 + wrapper | P0–P3 完成；zsh 默认、7 个 Lazy 插件、checkhealth 通过 |
| 桌面 Shell | ✅ 实测 | legacy-fruit-shell `2bbb2af` + `fdf9e9a` | EasySur-Light / WhiteSur-light / Fruit Plank / Podium / fcitx5；截图见 `docs/25` |
| 全局菜单 | ✅ 实测（新启动应用） | `xfce4-appmenu-plugin` + Chromium wrapper | Mousepad/Thunar/新 xfce4-terminal/Chromium 完整；`XSettings /Gtk/Modules` 已删除；旧进程需重开 |

## 2. 逐项

### 2.1 Wi-Fi（BCM43224，`14e4:4353`）

**实测驱动**：`brcmsmac`（经 `bcma-pci-bridge`）；PCI ID 与 MacBookAir3,1 相同。

**Debian 13.8 实测**：接口 `wlp2s0b1` 已连接 5 GHz 信道 149（5745 MHz），
`iw` 有流量；`get power_save` = off；`rfkill` 无阻塞。`b43` 也被加载，
但 probe 失败（`allhwsupport=0`），实际绑定的是 `brcmsmac`。启动日志有一条
`DMAR: [DMA Write NO_PASID] Request device [02:00.0]` 故障，暂未复现，继续观察。

**固件**：`brcm/bcm43xx-0.fw` + `brcm/bcm43xx_hdr-0.fw`；Debian
`firmware-brcm80211` 已包含（已核对 trixie 文件列表）。**不要**把 macOS 的
`IO80211Family.kext` 里的 Broadcom 固件直接拷给 Linux；那是另一套封装格式。

**验证**：

```bash
lspci -nn | grep -i '14e4:4353'
dmesg | grep -iE 'bcma|brcmsmac|firmware'
iw dev
iw list | sed -n '/Band 2/,/Band 3/p'   # 看 5GHz
nmcli device wifi list
```

**已知风险 / 调参**：

- BCM43224 在新内核上有断流/冻结报告。先关闭 NetworkManager 的 Wi-Fi 省电
  （`iw dev <if> set power_save off` 或 NetworkManager 配置文件）。
- 5 GHz 监管域：`iw reg set CN`，持久化可加 `cfg80211.ieee80211_regdom=CN`。
- 若 `brcmsmac` 不稳定，兜底 `broadcom-sta-dkms`（闭源 `wl`）；安装后 blacklist
  `brcmsmac`、`bcma`、`b43`，不要和 `brcmsmac` 同时启用。

### 2.2 蓝牙（BCM20702A1，`05ac:821f`）

**实测驱动**：`btusb` + `btbcm`。设备在 `BRCM20702 Hub`（`0a5c:4500`）下，
USB 产品 ID `0x821f`。**Debian 13.8 实测**：`hci0` 出现并命名为
`Apple Bluetooth Device`，BlueZ active、控制器 powered、`rfkill` 无阻塞；
`btbcm_setup_apple` 路径**没有请求 `.hcd`**。10 秒扫描未发现设备，
实际配对/连接待测。

**固件**：macOS 转储包含 19 个 Broadcom `.dfu`，本机对应 `20702_821F.dfu`。
Linux 的 Broadcom patchram 使用 `.hcd`；Apple 的 `.dfu` 不应直接改名。
本机实测未请求 `.hcd`，因此**不需要从 macOS 搬蓝牙固件**。

**验证**：

```bash
lsusb | grep -i '05ac:821f'
dmesg | grep -iE 'bluetooth|btusb|firmware|BCM'
systemctl status bluetooth
bluetoothctl show
bluetoothctl scan on
```

**已知风险 / 调参**：

- 若 `hci0` 不出现，检查 `btusb` 是否加载、内核是否要求 `.hcd`；
- 连接不稳定时尝试 `btusb.enable_autosuspend=0`；
- 配对耳机/鼠标需实测；不要用 `hci_uart`/`8250_dw`（本机是 USB 总线）。

### 2.3 音频（CS4206，`1013:4206`）

**实测驱动**：`snd_hda_codec_cirrus`（内核原生，**不需要 DKMS**；旧文档里的
`cs420x` 是同一套 Cirrus 支持）。

**quirk**：codec SSID 为 `0x106b:0x5500`。Linux 6.x `patch_cirrus.c` 的
`cs420x_fixup_tbl` 没有 5500 专用条目，但有
`SND_PCI_QUIRK_VENDOR(0x106b, "Apple", CS420X_APPLE)`，因此自动走 Apple
通用修复。**不要**照抄 MacBookAir3,1 的 `model=mbp55`——那是 `10de:0d94`
的专用 quirk。

**Debian 13.8 实测**：`dmesg` 显示 CS4206 autoconfig：
line_outs=1 speaker、hp_outs=1、Mic=0xd；`aplay -l` 有 CS4206 Analog 和 3 个 HDMI。
用 `plughw:0,0` 播放 880 Hz 1 秒并同时 `arecord`，录音中检测到明显 880 Hz 能量
（RMS 202 / peak 3274），**内置扬声器 + 内置麦克风链路通过**。
耳机/外接麦克风、HDMI/DP 音频尚未测。

**验证**：

```bash
aplay -l
cat /proc/asound/card*/codec#* | grep -iE 'Codec|CS4206'
speaker-test -c2 -twav -l1
alsamixer
```

逐一测：内置扬声器、插耳机、拔耳机后扬声器、内置麦克风、耳机麦克风、HDMI/DP 音频。
若某一路无声，再考虑 `options snd-hda-intel model=apple` 或 `hda-verb` 排障；
不要直接安装 CS8409/CS4208 的 DKMS 驱动。

### 2.4 摄像头（`05ac:8510`，UVC）

**实测驱动**：`uvcvideo`；`/dev/video0` 为采集节点，另有 `/dev/video1`。

**Debian 13.8 实测**：`v4l2-ctl --list-devices` 识别 FaceTime HD；支持 YUYV/MJPG、
最高 1280×720。连续抓 10 帧，首帧黑（预热），第 10 帧为正常 JPEG。

```bash
ls -l /dev/video*
v4l2-ctl --list-devices
v4l2-ctl --list-formats-ext -d /dev/video0
guvcview            # 或 cheese
```

**不要**装 `facetimehd`（BCM1570 PCIe，2013+）。摄像头固件在设备内，磁盘上没有独立文件。

### 2.5 GPU / 显示 / 背光（Intel HD 4000，`8086:0166`）

**实测驱动**：`i915` + `modesetting`；不需要 `nouveau`，也**不需要** `nouveau.noaccel=1`
或 `AccelMethod none`。这些是第 1 号 NVIDIA 320M 的修复，不要套过来。

**Debian 13.8 实测**：`xrandr` 为 eDP-1 `1366x768@60`；桌面正常；3D/VA-API 未单独测试。

**验证**：

```bash
lspci -nnk | grep -A3 -i 'VGA\|3D'
ls /sys/class/drm/
cat /sys/class/backlight/*/brightness
glxinfo -B           # 若安装 mesa-utils
```

**背光**：实测 **只有 `acpi_video0`**（`i915` 跳过 `intel_backlight` 注册），
15 档 0–15，测试 `8 ↔ 15` 可调；`brightnessctl` 已装。
**键盘背光**：`smc::kbd_backlight` 存在，0–255，测试 `0 ↔ 128` 可调。

### 2.6 键盘 / 触控板（`05ac:0249`）

**实测驱动**：`bcm5974`（触控板，绑定 `/dev/input/event8`，105×75 mm）+
`hid_apple` / `usbhid`（键盘）。`bcm5974` 支持列表包含 WELLSPRING6A_ANSI `0x0249`。

**Debian 13.8 实测**：libinput 识别设备；two-finger edge 滚动、natural scrolling
enabled；已安装 `30-bcm5974-tapping.conf` 并在当前会话用 `xinput` 启用
**tap-to-click**；三指拖拽/手势尚未验证。`xbindkeys` 与 `keyd` 已按第 1 号配置。
`smc::kbd_backlight` 存在（见 2.5）。

**验证**：

```bash
lsusb | grep -i '05ac:0249'
dmesg | grep -iE 'bcm5974|hid-apple|apple'
libinput list-devices
```

**调参**：

- 触控板：libinput 轻点、双指滚动、三指拖拽；在 XFCE 中设置 tap-to-click。
- `hid_apple.fnmode`：默认媒体键优先；若想让 F1–F12 直接发功能键，
  `options hid_apple fnmode=2` 后 `update-initramfs -u`。
- 键盘背光、亮度键、F3/F4 等需按用户习惯另行映射。

### 2.7 睡眠 / 唤醒

**实测（2026-12-17）**：`/sys/power/mem_sleep` = `s2idle [deep]`；
电池供电、合盖 14 小时 18 分 49 秒，进入 S3 `deep`，开盖正常唤醒。
电池 98% → 96%（4.889 Ah → 4.761 Ah，约 1.75 Wh，平均约 0.12 W），
无中途唤醒、无 failed units；Wake 后 Wi-Fi、蓝牙控制器、CS4206 音频、
`bcm5974` 触控板均恢复。完整记录见
[`docs/28-macbookair5-1-s3-long-sleep.md`](../../../../docs/debian/28-macbookair5-1-s3-long-sleep.md)。

```bash
cat /sys/power/mem_sleep
sudo systemctl suspend
# 合盖后记录掉电；再唤醒看 Wi-Fi/蓝牙/触控板/音频
journalctl -k -b | grep -iE 'PM: suspend|brcmsmac|bcm5974|applesmc'
```

**配置修正**：systemd 257 已移除旧的 `SuspendMode=`；长测后项目默认已改为
`SuspendState=mem` + `MemorySleepMode=deep`（写入 `/sys/power/mem_sleep`）。
修正后短 S3 复验进入 deep、`systemd-suspend.service` 退出 0，日志不再有
`SuspendMode=` 警告；但两次短测约 6 秒后恢复，RTC alarm 未到点，自动唤醒未验证。
见 [`docs/28`](../../../../docs/debian/28-macbookair5-1-s3-long-sleep.md) §3–§4。

**已知风险**：

- Broadcom Wi-Fi 唤醒后失联：suspend 前 `modprobe -r brcmsmac`、resume 后重新加载，
  或先观察是否真的需要；
- 触控板唤醒失灵：重新绑定 `bcm5974`；
- 音频唤醒无声：重新加载 `snd_hda_intel`；
- 内核可能默认 `s2idle`；老机器先用 `deep`。验证 `mem_sleep` 后再决定是否加
  `mem_sleep_default=deep`。

### 2.8 风扇 / 电池 / 电源管理

- **Debian 13.8 实测**：`applesmc` 暴露 1 个风扇；`sensors` 约 1998–2000 RPM、
  CPU 约 49 °C；**mbpfan 2.4.0 已装并 active**（58/74/86，polling 2）。
- **TLP 1.8.0 已装并 active**（AC performance / BAT schedutil，Wi-Fi 省电关）；
  8 GB 内存不必强行激进调优；已装 zram-tools（lz4 50%）+ earlyoom（默认），
  未设置第 1 号的 swappiness/page-cluster/earlyoom 激进参数。
- 电池：macOS 侧 5163 mAh / 53 循环；Debian `charge_full` 5.18 Ah / **54 循环**；
  `upower` full 39.368 Wh / design 38 Wh（约 103%），Condition Normal。
- Mac SMC 通常不支持 Linux 充电阈值；不要期待 TLP 的充电阈值生效。
- 检查电池是否鼓包；长期插电建议偶尔放电。

### 2.9 存储 / EFI / 双系统（实际结果）

- 磁盘 **476.9 GiB**（Samsung MZNTN512HDJH-00000）；SMART **PASSED**
  （Power_On_Hours 2271、Power_Cycle_Count 4015、Reallocated_Sector 0）。
- 当前 GPT：

  ```text
  sda1  200 MB  vfat EFI         Apple ESP + Debian /boot/efi（含 debian/BOOT 与 APPLE 固件）
  sda2  29.8 GB hfsplus          macOS 10.8.5（保留）
  sda3  619.9 MB hfsplus         Recovery HD（保留）
  sda4  512 MB  vfat ESP         空
  sda5  64 GB   ext4 DEB_ROOT    Debian /（已用约 3.7 GB）
  sda6  16 GB   swap             swap
  sda7  4 GB    vfat ESP2        空
  sda8  100 GB  btrfs CACHY_ROOT 空
  sda9  261.8 GB btrfs CACHY_HOME 空
  ```

- `efibootmgr`：`Boot0000* debian`（Apple ESP 上的 `\EFI\debian\shimx64.efi`）、
  `Boot0080* Mac OS X`、`Boot0081* Recovery OS` 等；**没有 CachyOS 条目**。
  GRUB 菜单有 Debian（含 recovery）和 Mac OS X；没有 CachyOS。
- **Apple 固件未变**：`/boot/efi/EFI/APPLE/EXTENSIONS/Firmware.scap` 哈希
  `ee783355cc13…`、`/boot/efi/EFI/APPLE/FIRMWARE/MBA51.scap` 哈希 `3ac6182098f2…`，
  与安装前转储一致。安装器只是把 `EFI/debian`、`EFI/BOOT` 写进了同一个 ESP。
- 空的 sda4/sda7/sda8/sda9 共约 **366 GB**；没有 CachyOS 安装的 EFI/GRUB 证据，
  发起人已决定**先保留**，未格式化/删除。
- macOS 10.8.5 只占 29.8 GB；保留作 Recovery/固件更新/回滚。
- `fstrim.timer` 已启用。

### 2.10 Thunderbolt / USB 3.0

- **Debian 13.8 实测**：`thunderbolt` 驱动绑定 Thunderbolt 控制器
  （Intel Cactus Ridge 4C 2012，`8086:1547`）；`xhci_hcd` 绑定 USB 3.0 控制器。
- 两个 USB 3.0 口由 Intel 7 系列 xHCI 提供；采集时外接的 AX88179B 网卡能被 macOS
  识别为 USB 3.0 设备（安装后未接该外设）。
- Thunderbolt 控制器固件 `23.4`；本机未接 Thunderbolt 外设，热插拔/供电/唤醒未测。
- 11 英寸 2012 款没有 SD 卡槽和网口。

## 3. 推荐包与内核参数（2026-12-16 基线补齐后）

**已装（核心基线）**：

```text
系统/固件：firmware-brcm80211 intel-microcode bluez
监测/电源：lm-sensors upower rfkill smartmontools mbpfan tlp
输入：keyd xbindkeys xinput rofi libinput-tools
蓝牙 GUI：blueman
桌面：xfce4-appmenu-plugin appmenu-gtk3-module fcitx5 fcitx5-chinese-addons
      legacy-fruit-shell（EasySur-Light / WhiteSur-light / Fruit Plank / Podium）
CLI P0–P3：30 个包 + git/curl/zsh + zsh 插件 + Neovim 0.10.4/7 插件 + terminal wrapper
```

**已装（可选层，2026-12-17）**：

```text
Chromium 156 / 精选 GUI 应用 / 浏览器策略 / 默认浏览器
zram-tools（lz4 50%）/ earlyoom（默认）
Maple Mono NF CN 16 字重（终端字体 Maple Mono NF CN 10）
WineHQ 11.23（/opt/wine-devel）+ Debian Wine 10.0（wine64/wine32）
Windows 7 小游戏 8 款 + PvZ/愤怒的小鸟/季节版 + Embedded.msstyles；水果忍者已卸载（默认不装）
Windows 字体 151 个/398 MB
PWA 5 个（网易云音乐/元宝/豆包/小红书/爱奇艺）
macOS 壁纸 53 个/676 MB
全局 DNS 锁定（180.76.76.76 / 8.8.8.8，chattr +i）
```

**可选内容安装状态：已装齐；水果忍者按项目默认不装，目标机已卸载。**
剩余仅为硬件验收项，不是可选安装项。

**xfdesktop 桌面全局菜单**：已安装打过
`patches/vala-panel-appmenu-desktop-menu.patch` 的 `xfce4-appmenu-plugin`
（构建脚本 `scripts/debian/install-appmenu-desktop-menu.sh`，原版插件备份
`*.orig-25.04+dfsg-1.bak`）；桌面顶部已恢复中文桌面菜单（桌面/文件/文档/音乐/图片/视频），
不再是单个 `Xfdesktop`。
`apt upgrade xfce4-appmenu-plugin` 后需要重跑脚本。

**项目默认临时目录**：`/tmp` 通过 `/etc/fstab` bind 到 `/var/tmp`
（`/dev/sda5[/var/tmp]`，ext4，2026-12-17 重启后验证）；不再使用 tmpfs。

**Fruit Ninja 现状（2026-12-17）**：已卸载并删除前缀、启动器、菜单项、图标、DXVK、
缓存与 Podium 布局残留项；项目默认不再安装，只有显式
`--include-fruitninja` / `--game fruitninja` 才装。此前无法启动的原因是 HD 4000 不满足
DXVK 3.2 的 Vulkan 1.3（`Device does not support Vulkan 1.3` / `No adapters found`；
32 位 Vulkan 库已装，不是缺库）；Wine 仍固定 11.23。

> Wine 版本固定为上一机型的 WineHQ 11.23；**不要安装 WineHQ 12.x**，详见
> [`AGENTS.md`](../../../../MAINTAINING.md) 与 [`docs/18-win7-wine-games.md`](../../../../docs/debian/18-win7-wine-games.md)。

**当前 modprobe / 内核参数**：

- `/proc/cmdline` 仅 `ro quiet`；未加自定义参数。
- 音频**无需** `model=`；自动 CS420X_APPLE 生效。
- `/sys/power/mem_sleep` 默认已是 `[deep]`。
- 若以后需要，才考虑：`options snd-hda-intel model=apple`、`mem_sleep_default=deep`、
  `cfg80211.ieee80211_regdom=CN`。

**不需要**：`nouveau.noaccel=1`、`AccelMethod none`、`facetimehd`、CS8409/CS4208
DKMS、`hci_uart`/`8250_dw`。以上都是别的机型或别的硬件。

## 4. 安装实录（2026-12-16）

- 结果：**Debian 13.8 (trixie) XFCE**，kernel `6.12.117+deb13-amd64`，LightDM；
  `apple` 已登录图形会话，桌面 1366×768。
- 安装后的布局：Debian 的 `/boot/efi` 仍是 **sda1 Apple ESP**；新增 sda5 64 GB ext4 根、
  sda6 16 GB swap；sda2 macOS、sda3 Recovery 保留；sda4/sda7/sda8/sda9 是空分区
  （CachyOS 未安装）。
- Apple ESP 里的 `EFI/APPLE` 固件两个哈希与装机前一致；只增加了 `EFI/debian` 和 `EFI/BOOT`。
- 安装器最初没有可用 APT 网络源：已按仓库模板切 USTC，`/etc/apt/sources.list`
  与模板 diff 为空，`apt-get update` 通过。
- 已按第 1 号基线补齐（详情见 [`docs/25-macbookair5-1-baseline.md`](../../../../docs/debian/25-macbookair5-1-baseline.md)）：
  mbpfan/TLP/keyd/xbindkeys/tap-to-click、CLI P0–P3、legacy-fruit-shell、fcitx5、
  Plank/Podium、全局菜单、NTP、tap-to-click、`fstrim.timer` 等。
- `apple` 已加入 `sudo` 组（发起人决定）；仍用密码认证。
- 空的 sda4/sda7/sda8/sda9 按发起人决定**先保留**，未删除/格式化。

## 5. 验收清单（2026-12-16 首轮）

- [x] `lspci -nnk`：`14e4:4353` 经 `bcma-pci-bridge` + `brcmsmac`；`8086:0166` 绑定 `i915`
- [x] 桌面：1366×768 正常；无黑屏/闪屏
- [x] Wi-Fi：5GHz 信道 149 已连接；`power_save=off`；rfkill 无阻塞
- [x] Wi-Fi：休眠唤醒后正常（15:38:30 重新关联）
- [x] 蓝牙：`hci0` 出现、控制器 powered、无 rfkill 阻塞；无需 `.hcd`
- [x] 蓝牙：发起人实测蓝牙通过（2026-12-17；当前未保留已配对设备）
- [x] 音频：内置扬声器 + 内置麦克风（880 Hz 回环通过）
- [ ] 音频：耳机、耳机麦克风、HDMI/DP 音频
- [x] 摄像头：v4l2 1280×720 MJPG 抓帧通过
- [x] 触控板：tap-to-click 已启用
- [ ] 触控板：三指拖拽、手势
- [x] 键盘背光：`smc::kbd_backlight` 0–255 可调
- [x] 背光：`acpi_video0` 0–15 可调
- [x] 睡眠：S3 14h18m49s、掉电、Wi-Fi/蓝牙/触控板/音频恢复
- [x] 风扇/温度：`sensors` 有约 1998 RPM / CPU 约 49 °C
- [x] 风扇控制：mbpfan 2.4.0 active（58/74/86）
- [x] 电池：`upower` 电量/健康/循环（54 循环，约 103%）
- [x] 电源管理：TLP 1.8.0 active
- [x] 存储：`smartctl` SMART PASSED
- [x] 存储：`fstrim.timer` 启用
- [x] USTC 源：deb 行与仓库模板 diff 为空
- [ ] EFI：Option 菜单进入 macOS 与 Debian
- [ ] 重启确认 GRUB 与 macOS 双入口
- [x] CLI P0–P3：30 个包、zsh 默认、Neovim 7 插件、terminal wrapper
- [x] legacy-fruit-shell：EasySur-Light/WhiteSur-light/Fruit Plank/Podium/fcitx5
- [x] 全局菜单：Mousepad/新 xfce4-terminal/Thunar/Chromium 完整（旧进程需重开；Chromium 用专用 wrapper）
- [x] 键盘映射：keyd 解析成功、xbindkeys 运行（物理手感待用户按键确认）
- [x] 已注销重登（2026-12-16 23:37），面板由 xfce4-session 管理

## 6. 不要做

- ❌ 不要格式化 Apple ESP，不要删 Recovery HD；不要再格式化 sda1。
- ❌ 不要删除/格式化空的 sda4/sda7/sda8/sda9：发起人已决定**先保留**；
  当前没有 CachyOS 的 EFI/GRUB 条目。
- ❌ 不要照抄第 1 号的 `snd_hda_intel.model=mbp55`（本机 codec SSID 不同）。
- ❌ 不要装 `facetimehd`（本机是 USB UVC 摄像头）。
- ❌ 不要装 CS8409/CS4208 的 DKMS 音频驱动（本机是 CS4206）。
- ❌ 不要用 `hci_uart`/`8250_dw` 代替 `btusb`（本机蓝牙是 USB）。
- ❌ 不要套 `nouveau.noaccel=1`/`AccelMethod none`（本机是 Intel i915）。
- ❌ 不要把 macOS 的 `.dfu` 改名为 Linux 的 `.hcd` 使用。
- ❌ 不要把 `s2idle` 设为默认睡眠。
- ❌ 不要删除 macOS 10.8.5 或 Recovery 之前不备份固件。

## 7. 待决策 / 待办

1. **空分区**：sda4/sda7/sda8/sda9 约 366 GB，空且无启动条目；发起人已决定**先保留**。
2. **`apple` 的 sudo**：已加入 `sudo` 组，问题解决。
3. **项目基线**：mbpfan、TLP、keyd/xbindkeys、tap-to-click、CLI P0–P3、
   legacy-fruit-shell 已按第 1 号补齐；完整记录见
   [`docs/25-macbookair5-1-baseline.md`](../../../../docs/debian/25-macbookair5-1-baseline.md)。
4. **剩余验收**：耳机/外接麦克风、HDMI 音频、3D/VA-API、Thunderbolt 外设、
   Option 菜单进 macOS、重启双入口、触控板手势。
5. **观察**：启动日志的 DMAR 故障（02:00.0）与 `b43` probe 失败；目前 Wi-Fi 正常。
