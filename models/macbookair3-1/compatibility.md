# 兼容性与装机实录 — MacBookAir3,1

> **状态：Debian 13 已安装，桌面已点亮（2026-12-11）。** 下表 ✅=实测通过，
> ⚠️=部分可用/待测，❌=不要用。

## 1. 总表

| 部件 | 状态 | 驱动 / 包 | 关键点 |
|---|---|---|---|
| Wi-Fi | ✅ 5G 当前 / ⚠️ 5G 历史断连 | `brcmsmac` + `bcma`；`firmware-brcm80211` | 当前 `Home_5G`；2.4G 也可见；两者 priority 0、无强制频段；5G 历史上有 reason=7 deauth |
| 蓝牙 | ⚠️ Blueman 已装/待配对 | `btusb` | `hci0` 已出现；Blueman 2.4.4 + applet/manager；尚未配对 |
| 音频 | ✅ 用户确认 | `snd_hda_codec_cs420x` | CS4206 + `model=mbp55`；扬声器/耳机/麦克风正常 |
| 摄像头 | ✅ 实测 | `uvcvideo` + guvcview 2.2.1 | `05ac:850a` UVC；v4l2 抓帧 + guvcview 预览 PASS；**不要** facetimehd |
| GPU / 显示 | ⚠️ 2D 可用（软件） | `nouveau.noaccel=1` + `AccelMethod none` | 320M/NVAC；开 3D 会黑屏；WebGL/DXVK 不要期待 |
| 背光 | ✅ 实测 | `nv_backlight`（nouveau） | 0–100 可调；`apple_bl` 不需要 |
| 键盘 / 触控板 | ✅ 已配置 | `hid_apple` / `bcm5974` | tap-to-click 已开；F3/F4、CapsLock、F9-F11、左 Command 已映射 |
| 键盘背光 | ❌ WONTFIX | `applesmc` LED | `kbd=0`，无 `smc::kbd_backlight` |
| 睡眠 | ⚠️ 待测 | S3 `deep` | 不要用 s2idle；brcmsmac/bcm5974 唤醒 hook |
| 风扇 / 温度 | ✅ 实测 | `applesmc` + `mbpfan 2.4.0` | 曲线 58/74/86；轻载 1994 RPM，Core 65/66 °C |
| 电池 | ✅ 实测 | `applesmc` / `upower` | 93%，健康 95.76%，1 循环；无充电阈值 |
| 存储 | ✅ 实测 | `ahci` / `sd` | p5 ext4 68.4 GB；SATA SSD；`fstrim.timer` 待启用 |
| EFI / 双系统 | ✅ 可启动 | GRUB + shim | Apple ESP 209.7 MB 保留；Debian ESP 512 MB（sda4）；实测可进系统 |
| 电源 | ✅ 实测 | `tlp 1.8.0` | AC performance / BAT schedutil；Wi-Fi 省电关 |
| 内存调优 | ✅ 实测 | `zram-tools` + `earlyoom` | zram 1.3 GB lz4；swappiness 100；earlyoom 5%/2.5% |
| 软件源 | ✅ | USTC | trixie + updates + security + backports；全仓默认 |
| 2 GB 内存 | ⚠️ 最大瓶颈 | zram + earlyoom | 少开标签页、避免 Electron |

### 首次装机实测（2026-12-11）

| 项 | 结果 |
|---|---|
| 系统 | Debian 13 (trixie)，kernel 6.12.117+deb13-amd64，XFCE 4.20 |
| 桌面 | 1366×768，XFCE 面板可见；`nv_backlight` 100/100 |
| GPU | `nouveau.noaccel=1`；`glamor disabled`；启动后 `PGRAPH/VRAM_LIMIT` trap 数 0 |
| Wi-Fi | `brcmsmac`，`wlp1s0b1` 已连 5GHz（信道 149） |
| 音频 | `aplay -l` 已枚举 CS4206 Analog/Digital；quirk 已写入 modprobe |
| 电池 | 93%，健康 95.76%，1 循环 |
| 温度 | Core 0/1 约 55/56 °C（轻载） |
| 待测 | 扬声器/耳机/麦克风、蓝牙配对、摄像头、触控板手势、风扇、S3 睡眠 |

> **黑屏复盘**：首次启动背光亮、屏幕黑。X 实际在渲染锁屏（`xwd` 可见），但 Xorg 用
> `modesetting` + glamor；`gst-plugin-scan` 在 MCP89 上因缺 `nouveau/nvaf_fuc084`
> 固件触发 `PGRAPH` trap / `VRAM_LIMIT`，扫描输出全黑。关 3D（`nouveau.noaccel=1`）
> 和 glamor（`AccelMethod none`）后恢复。代价是 3D/WebGL/VA-API 不可用。

## 2. 逐项

### 2.1 Wi-Fi（BCM43224，`14e4:4353`）

> 2026-12-12：本轮曾设置 2.4GHz `Home` 优先（10）、5G 优先级 0；随后 5G 一度搜不到。
> 现已撤销：两者 priority 恢复 0，无 band/channel 强制；重新扫描后 5G `Home_5G` 可见，
> 当前连接已回到 5G。5G 历史上有周期性 `reason=7` deauth，需单独观察。

**预期驱动**：`brcmsmac`（PCIe/AXI）。`14e4:4353` 在 `modules.alias` 中匹配 `bcma`，
`bcma` 枚举后由 `brcmsmac` 绑定；`brcmsmac` 官方支持列表包含 BCM43224 `0x4353`。

**固件**：`brcm/bcm43xx-0.fw` + `brcm/bcm43xx_hdr-0.fw`。
Debian trixie 的 `firmware-brcm80211` 已包含这两个文件（已核对包文件列表），
**不需要从 macOS 搬 Wi-Fi 固件**。macOS 的 `AirPortBrcm4331` 转储只是备份/比对。

**Debian 实测**：接口 `wlp1s0b1`，已连 `Home_5G`（信道 149），`brcmsmac` 正常。

**验证**：

```bash
lspci -nn | grep -i '14e4:4353'
dmesg | grep -iE 'bcma|brcmsmac|firmware'
iw dev
iw list | sed -n '/Band 2/,/Band 3/p'   # 看 5GHz
nmcli device wifi list
```

**已知风险 / 调参**：

- 部分 BCM43224 在新内核上有冻结/断流报告。先关 Wi-Fi 省电：
  `/etc/NetworkManager/conf.d/99-macbook-wifi-powersave.conf`（后续作为跨机型配置）或
  `iw dev wlan0 set power_save off`。
- 5GHz：`iw reg set CN`；需要持久化可在内核参数加 `cfg80211.ieee80211_regdom=CN`。
- 若 `brcmsmac` 不可用/不稳定，兜底 `broadcom-sta-dkms`（闭源 `wl`）：
  安装后需 blacklist `b43`、`brcmsmac`、`bcma`（`wl` 与它们冲突）。
- 不要装 `broadcom-wl` 和 `brcmsmac` 同时启用；二选一。

### 2.2 蓝牙（BCM2070，`05ac:821b`）

**预期驱动**：`btusb`。`modules.alias` 已包含 `usb:v05ACp821B...`。

**固件**：无。BCM2070 使用芯片 ROM；macOS 侧没有 `.hcd`，Linux 也不需要。
**不要**套 2016–2017 的 `8250_dw` + `hci_uart` 方案（那是 UART 蓝牙）。

**验证**：

```bash
systemctl status bluetooth
bluetoothctl show
bluetoothctl scan on
```

若连接不稳定，尝试 `btusb.enable_autosuspend=0`（`/etc/modprobe.d/`）。

### 2.3 音频（CS4206，`1013:4206`）

**预期驱动**：`snd_hda_codec_cs420x`（内核原生，**不需要 DKMS**）。

**关键 quirk**：内核 `cs420x` quirk 表：

```text
SND_PCI_QUIRK(0x10de, 0x0d94, "MacBookAir 3,1(2)", CS420X_MBP55)
```

即 `snd_hda_intel.model=mbp55`。已写入
[`config/modprobe.d/50-macbookair3-1-audio.conf`](distros/debian/config/modprobe.d/50-macbookair3-1-audio.conf)。

**验证**：

```bash
aplay -l
cat /proc/asound/card*/codec#* | grep -i 'Codec\|CS4206'
speaker-test -c2 -twav -l1
alsamixer
```

**Debian 实测**：`aplay -l` 已列出 `CS4206 Analog` / `CS4206 Digital`；
`model=mbp55` 已写入 `/etc/modprobe.d/50-macbookair3-1-audio.conf` 并
`update-initramfs -u`，待重启后测扬声器/耳机/麦克风。

要点：

- 内置扬声器、耳机、内置麦克风分别测试；插耳机应自动切换。
- 若只有耳机有声、扬声器无声，先确认 `model=mbp55` 生效（`snd_hda_intel` 参数），
  再看 codec 的 GPIO/Mute 项（`hda-verb` 仅作排障，不要写死）。
- 不要装 `snd-hda-macbookpro-dkms`（CS8409）或 `macbook12-audio-driver`（CS4208）。

### 2.4 摄像头（`05ac:850a`，UVC）

**预期驱动**：`uvcvideo`；预期 `/dev/video0`。

**验证**：

```bash
ls -l /dev/video*
v4l2-ctl --list-devices
v4l2-ctl --list-formats-ext -d /dev/video0
cheese            # 或 guvcview
```

**不要**装 `facetimehd`（BCM1570 PCIe，2013+）。摄像头固件在设备内，
macOS 磁盘上没有可提取的独立文件。

### 2.5 GPU / 显示 / 背光（GeForce 320M，`10de:08a2`）

**驱动**：`nouveau` + `modesetting`。MCP89（NVAC）支持基础 modesetting；
但 **glamor/3D 必须关闭**，否则会黑屏。

**Debian 实测（已修复）**：

- 首次启动：背光亮、屏幕全黑；X 实际在渲染锁屏，但扫描输出黑。
- 原因：Xorg `modesetting` 默认开 glamor（3D）；`gst-plugin-scan` 在 MCP89 上
  因缺 `nouveau/nvaf_fuc084` 固件触发 `PGRAPH` trap / `VRAM_LIMIT`。
- 修复：
  1. `/etc/default/grub` 的 `GRUB_CMDLINE_LINUX_DEFAULT` 加 `nouveau.noaccel=1`；
     `sudo update-grub`；重启；
  2. `/etc/X11/xorg.conf.d/20-nouveau-noaccel.conf`：
     ```ini
     Section "Device"
         Identifier "NVIDIA MCP89 (software rendering)"
         Driver "modesetting"
         Option "AccelMethod" "none"
     EndSection
     ```
- 结果：1366×768 正常；`glamor disabled`；启动后无 GR trap；`nv_backlight` 可调。
- 代价：**3D/WebGL/VA-API 不可用，2D 走软件渲染**。320M 本来也没有 Vulkan；
  DXVK、3D 游戏、硬件视频解码都不要期待。
- 不要为了 3D 重新打开 glamor；除非你愿意承担再次黑屏并准备 SSH 救援。

**背光**：

- macOS 用 `AppleBacklight`（ACPI `backlight`），NVRAM `backlight-level`。
- Linux 实测用 **`nv_backlight`**（nouveau）：
  `/sys/class/backlight/nv_backlight/brightness`，0–100 可调；当前 100。
- 亮度键由 `hid_apple`/`applesmc` + XFCE 电源管理处理；必要时用 `brightnessctl`。
- `apple_bl` / `acpi_backlight=vendor` 不需要；不要再折腾。
- 键盘背光：查 `/sys/class/leds/smc::kbd_backlight/`；`applesmc` 应提供 LED（待测）。

### 2.6 键盘 / 触控板（`05ac:0242`）

**预期驱动**：`bcm5974`（触控板）+ `hid_apple`/`usbhid`（键盘）。
`bcm5974` 的 `modules.alias` 明确包含 `05AC:0242`。

**调参**：

- 触控板：libinput 轻点、双指滚动、三指拖拽；`xfce4-mouse-settings`。
- `hid_apple.fnmode`：默认媒体键优先；若想 F1–F12 直接发功能键，
  `options hid_apple fnmode=2`（写进 `/etc/modprobe.d/` 后 `update-initramfs -u`）。
- `keyd`（可选）：左 ⌘→Ctrl、Caps→Ctrl+Space、右 ⌘→Super；
  参考源项目的 keyd 配置（后续搬进本仓库 `configs/keyd/`），但 F3/F4 的 Wayland 动作要删掉/改绑。

### 2.7 睡眠 / 唤醒

**预期**：S3（`deep`）；macOS 侧 `hibernatemode 3`。

**验证**：

```bash
cat /sys/power/mem_sleep
sudo systemctl suspend
# 合盖 30 分钟，记录掉电；再唤醒看 Wi-Fi/触控板/音频
journalctl -k -b | grep -iE 'PM: suspend|brcmsmac|bcm5974|applesmc'
```

**已知风险**：

- Broadcom Wi-Fi 唤醒后失联：加 hook 在 suspend 前 `modprobe -r brcmsmac`，
  resume 后 `modprobe brcmsmac`；或先测是否真的需要。
- 触控板唤醒后失灵：`bcm5974` 重新绑定/reset。
- 音频唤醒后无声：`snd_hda_intel` 重新加载或 codec 重新初始化。
- 不要默认 `s2idle`；老机器用 `deep`。

### 2.8 风扇 / 温度（已调优）

- 已装 **mbpfan 2.4.0**；`/etc/mbpfan.conf` 曲线 **58/74/86 °C**，
  风扇范围 2000–6500 RPM（applesmc 读取）。
- 实测：轻载 Core 0/1 **65/66 °C**、TC0P 57.5 °C、Exhaust **~1994 RPM**；
  之前未调优时 74–82 °C / 4204 RPM。
- **TLP 1.8.0**：AC `performance`、BAT `schedutil`；Core 2 Duo 不需要 `thermald`。
- `sensors` 可看 `coretemp` / `applesmc` / `nouveau`；风扇转速在 `applesmc-isa-0300`。

### 2.9 电池

- 4788 mAh 满充 / 5000 mAh 设计，1 循环；`upower -i` 查看。
- Mac SMC 通常不支持 Linux 的充电阈值；不要期待 TLP 的
  `START_CHARGE_THRESH_BAT*` 生效。
- 电池为 2022 年更换件；仍建议检查是否鼓包、长期插电时偶尔放电。

### 2.10 存储

- SATA SSD，`ahci`；`smartctl -a /dev/sda` 看 SMART。
- `systemctl enable --now fstrim.timer`（仅 SSD）。
- 128 GB：macOS 40 GB + 80 GB 空闲；Linux 建议 60–70 GB 根分区，剩余留作数据/快照。

### 2.11 EFI / 双系统（实际结果）

- **64-bit EFI**；Apple ESP `sda1` **209.7 MB**，Debian ESP `sda4` **512 MB**。
- Calamares 的硬限制是 **ESP ≥300 MB**，209.7 MB 的 Apple ESP 过不了；
  实际在空闲区新建了 **512 MB FAT32 ESP（sda4）**，Apple ESP 保持原样。
- 实际分区：

  ```text
  sda1  200 MB   Apple ESP（保留，EFI/APPLE/EXTENSIONS/Firmware.scap 未动）
  sda2   37.6 GB macOS 10.8.5（HFS+，保留）
  sda3  620 MB   Recovery HD（保留）
  sda4  512 MB   Debian ESP（/boot/efi；EFI/BOOT + EFI/Debian）
  sda5   68.4 GB ext4 /（已用 9.0 GB）
  sda6    5.7 GB swap
  ```

- `efibootmgr -v` 实测：
  - `Boot0000 Debian` → `\EFI\Debian\shimx64.efi`（sda4）
  - `BootFFFF` fallback → `\EFI\BOOT\BOOTX64.efi`（sda4）
  - `Boot0080 Mac OS X` → macOS 分区
- **这台 2010 Air 的固件能识别并启动 sda4**：装完直接进 Debian，Option 菜单也正常。
  所以“第二个 ESP”在本机是可行的；之前担心的“2010 固件不认”没有发生。
- Apple ESP 只读复核：`sda1` 上 `EFI/APPLE/EXTENSIONS/Firmware.scap` 仍在，
  15,729,264 字节，SHA256 `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`
  （与装机前转储一致）。**没有被格式化或改写。**
- 下次装机的建议：
  - 用 Calamares → 只能新建 ≥300 MB ESP（本机 512 MB 合适）；
  - 用 partman/netinst → 209.7 MB Apple ESP 通常够用，可共用，Option 菜单更干净；
  - **无论哪种，都不要格式化 Apple ESP，不要删 Recovery。**
- 保留 macOS 与 Recovery，便于固件更新/回滚；开机按 **Option** 选系统。
- 不要删 `Boot0000` / sda4 上的 `EFI/Debian` 与 `EFI/BOOT`。

### 2.12 2 GB 内存（已调优）

- **zram-tools 0.3.7**：`/etc/default/zramswap` → `ALGO=lz4`、`PERCENT=75`、
  `PRIORITY=100`；实际 zram **1.3 GB**，lz4，优先于 5.7 GB 磁盘 swap。
- **sysctl**：`vm.swappiness=100`、`vm.page-cluster=0`、`vm.watermark_boost_factor=0`
  （`/etc/sysctl.d/99-macbookair3-1-memory.conf`）。
- **earlyoom 1.8.2**：`-r 60 -m 5 -s 5 --avoid '(^|/)(init|systemd|Xorg|xfce4-session|sshd|systemd-logind)$'`；
  SIGTERM 5% / SIGKILL 2.5%。
- **TLP 1.8.0** 已启用；Wi-Fi 省电关闭（`iw ... get power_save` = off）；
  `brightnessctl` 已装。
- 仍然：Firefox ESR 限制内容进程（`dom.ipc.processCount=2`），避免 Chromium 多标签、
  Electron 应用（VS Code、Discord、Spotify、Scratch 3 桌面版）。
- XFCE 关合成器/动画；不要 5K 壁纸；用 1366×768 原生分辨率。
- 办公：LibreOffice 只装 Writer/Calc；更轻可用 AbiWord/Gnumeric。
- 儿童/经典游戏：GCompris、Tux Paint、Aisleriot、DOSBox、ScummVM；
  不要 3D 大作/Wine DXVK。

## 3. 推荐包与内核参数

**Debian 13（trixie）XFCE，启用 `non-free-firmware`**：

```text
firmware-brcm80211          # BCM43224 的 bcm43xx-0.fw / bcm43xx_hdr-0.fw
mbpfan                      # 风扇曲线
tlp                         # 电源（与 power-profiles-daemon 二选一）
lm-sensors                  # 温度/风扇
brightnessctl               # 亮度键
alsa-utils                  # aplay/speaker-test/alsamixer
v4l-utils                   # 摄像头排障
cheese 或 guvcview          # 摄像头预览
zram-tools                  # 2 GB 内存
earlyoom                    # OOM 兜底
smartmontools               # SSD SMART
keyd                        # 可选：Mac 键位
```

**本机已装（2026-12-11）**：`mbpfan 2.4.0`、`tlp 1.8.0`、`zram-tools 0.3.7`、
`earlyoom 1.8.2`、`lm-sensors`、`brightnessctl`、`rfkill`、`usbutils`、`hdparm`。

**APT 源**：全仓默认 USTC。模板 [`configs/apt/sources.list.in`](../../configs/debian/apt/sources.list.in)，
脚本 [`scripts/debian/use-ustc-mirrors.sh`](../../scripts/debian/use-ustc-mirrors.sh)。
本机 `deb` 行与模板 diff 为空；需要 `b43`/`wl` 兜底时再启用 `contrib non-free`。

**内核参数 / modprobe**：

```text
nouveau.noaccel=1                  # 必须：MCP89/320M 开 3D 会黑屏
snd_hda_intel.model=mbp55          # 已放 config/modprobe.d/；重启生效
mem_sleep_default=deep             # 可选，确保 S3
cfg80211.ieee80211_regdom=CN       # 可选，5GHz 监管域
```

Xorg（必须）：

```ini
# /etc/X11/xorg.conf.d/20-nouveau-noaccel.conf
Section "Device"
    Identifier "NVIDIA MCP89 (software rendering)"
    Driver "modesetting"
    Option "AccelMethod" "none"
EndSection
```

不需要 `acpi_backlight=vendor`；背光走 `nv_backlight`。

## 4. 装机步骤（实际路径）

1. macOS 侧备份；确认 80 GB 空闲；记下 Wi-Fi 密码。
2. 制作 Debian 13.8 XFCE live U 盘（本机用 `dd`；SHA256 与官方一致）。
3. 关机 → 按 **Option** → 选 EFI Boot 进 live。
4. Calamares 手动分区：
   - 在 Recovery 后空闲区建 **512 MB FAT32 ESP**（`/boot/efi`）；
   - `/` ext4 60–70 GB；swap 5.7 GB（本机实际）；
   - **Apple ESP 不挂载、不格式化**。
5. 装完重启 → Option → Debian；Wi-Fi 自动连 5GHz（`brcmsmac`）。
6. 黑屏修复：
   - `GRUB_CMDLINE_LINUX_DEFAULT` 加 `nouveau.noaccel=1`；`update-grub`；
   - 写 `/etc/X11/xorg.conf.d/20-nouveau-noaccel.conf`（`AccelMethod none`）；
   - 重启；确认 `glamor disabled`、无 GR trap。
7. 应用音频 quirk：`config/modprobe.d/50-macbookair3-1-audio.conf` → `/etc/modprobe.d/`；
   `update-initramfs -u`；重启。
8. 按第 5 节逐项验收；把结果回填本文件。

## 5. 验收清单

- [x] `lspci -nnk`：`14e4:4353` 绑定 `brcmsmac`；`10de:08a2` 绑定 `nouveau`
- [x] 桌面：1366×768 可见；`glamor disabled`；启动后无 GR trap
- [x] Wi-Fi：5G `Home_5G` 当前已连；2.4G 可见；两者 priority 0；本轮 2.4G 优先设置已撤销
- [x] 背光：`nv_backlight` 0–100 可调
- [x] 电池：`upower` 93% / 健康 95.76% / 1 循环
- [x] 音频：`aplay -l` 有 CS4206；用户确认扬声器/耳机/麦克风正常
- [ ] 蓝牙：Blueman 已装、扫描正常；实际配对待设备
- [x] 摄像头：`/dev/video0`；v4l2 抓帧 + guvcview 预览 PASS
- [x] 触控板：tap-to-click 已开；双指滚动可用；键盘 F3/F4/CapsLock/F9-F11/左 Command 已映射
- [x] 键盘背光：WONTFIX LED（若有）
- [x] 风扇：`sensors` 有转速；mbpfan 58/74/86；轻载 1994 RPM / 65–66 °C
- [ ] 睡眠：合盖 30 分钟，掉电 < 5%；唤醒后 Wi-Fi/触控板/音频正常
- [ ] 存储：`fstrim.timer` 启用；SMART Verified
- [x] 2 GB：zram 1.3 GB、swappiness 100、earlyoom 5%/2.5% 已启用；Firefox 压力测试待做
- [x] 重启确认 GRUB + Apple 双入口；`efibootmgr` 有 Debian/Mac 条目
- [x] USTC 源：`trixie`/updates/security/backports；与仓库模板 `deb` 行 diff 为空

## 6. 不要做

- ❌ 不要重新打开 glamor/3D（`nouveau.noaccel=0` 或删 Xorg 配置）——会再次黑屏。
- ❌ 不要删 `sda4` 上的 `EFI/Debian` / `EFI/BOOT`，也不要格式化 Apple ESP。
- ❌ 不要装 `facetimehd`（本机是 UVC 摄像头）。
- ❌ 不要装 CS8409/CS4208 的 DKMS 音频驱动（本机是 CS4206）。
- ❌ 不要用 `8250_dw`/`hci_uart`（本机蓝牙是 USB）。
- ❌ 不要格式化 Apple ESP，不要删 Recovery HD。
- ❌ 不要把 `s2idle` 设为默认睡眠。
- ❌ 不要期待 DXVK/Vulkan/WebGL 性能；不要在 2 GB 机器上跑 Electron。
- ❌ 不要把 2016–2017 的 T2/Touch Bar/Thunderbolt/NVMe 修复套过来。
