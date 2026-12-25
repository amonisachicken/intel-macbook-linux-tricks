# 硬件实测 — MacBookAir5,1

> macOS 采集：2026-12-16 20:12 CST；方式：SSH 到 `apple@mb-air-11.local`，
> macOS 10.8.5，`scripts/macos/collect.sh` + 补充 `ioreg`/`system_profiler`/`pmset`/`nvram`。
> **Debian 安装后复核：2026-12-16 晚**，SSH 到 `apple@mb-air-15.local`。
> 原始 macOS 数据在 `hardware/raw/`（含序列号/UUID/无线地址，已 `.gitignore`）；
> 补充有 `memory.txt`、`cpu-features.txt`、`gpt-show.txt`、`recovery-firmware-scan.txt`。
> Linux 对应项凡标“实测”的均已在本机验证；未标者仍是预期。

## 1. 整机

| 项 | 实测值 | 备注 |
|---|---|---|
| 型号 | MacBook Air（11-inch, Mid 2012） | `MacBookAir5,1` |
| CPU | Intel Core **i5-3317U** @ 1.70 GHz | 2 核 / 4 线程 / 3 MB L3；Ivy Bridge；VT-x / AES / AVX |
| 内存 | **8 GB**（2×4 GB DDR3 1600） | 板载，最大 8 GB，不可升级 |
| 固件 | Boot ROM `429.0.0`，SMC `2.4f19` | 与 macOS 10.8.5 配套；Linux 未刷写 |
| 预装系统 | OS X **10.8.5**（12F45） | 该机型最高 10.15（Catalina），目前保留 |
| 现系统 | **Debian 13.8 (trixie)**，kernel `6.12.117+deb13-amd64`，XFCE 4.20.1 | 2026-12-16 安装；LightDM；Firefox ESR |
| 引导 | 64-bit EFI | Debian 通过 Apple ESP（sda1）上的 shim/GRUB；macOS/Recovery 条目仍在 |
| 序列号 | 已脱敏，完整值只在 `raw/` 与本地转储里 | 不写入仓库 |

### macOS 现状（仍保留）

- 系统盘为 **32 GB** HFS+ 分区（卷内可用约 16 GB）；SSD 总容量 512.1 GB。
- 单用户 `apple`（admin），SSH 已启用；采集时 Wi-Fi 已连接 5 GHz。
- 采集时接有一个外部 USB 3.0 千兆网卡（ASIX **AX88179B**，`0b95:1790`），
  属于外设，不是机身接口；机身本身无 RJ45。
- `/Library/Extensions` 为空；EFI 中无 OpenCore/Clover 等第三方引导。

### Debian 现状（2026-12-16 晚）

- 桌面：XFCE 4.20.1，LightDM，分辨率 1366×768；`apple` 已登录图形会话。
- APT：安装器最初没有留下可用网络源；已用仓库脚本切到 **USTC**（`main` +
  `non-free-firmware`），`/etc/apt/sources.list` 与模板一致，`apt-get update` 通过。
- 已补验证工具：`v4l-utils`、`guvcview`、`brightnessctl`、`rfkill`、`upower`、
  `libinput-tools`、`smartmontools`。
- `apple` 已加入 `sudo` 组（仍使用密码登录）；项目脚本可按 `sudo` 运行。
- 已按第 1 号基线补齐：mbpfan、TLP、keyd/xbindkeys、tap-to-click、CLI P0–P3、
  legacy-fruit-shell（EasySur/WhiteSur/Fruit Plank/Podium/fcitx5/全局菜单）；详见
  [`docs/25-macbookair5-1-baseline.md`](../../../../docs/debian/25-macbookair5-1-baseline.md)。
- 根文件系统：sda5 ext4 **64 GB**（已用约 3.7 GB），sda6 **16 GB swap**。

## 2. 显示与 GPU

| 项 | 值 |
|---|---|
| GPU | Intel **HD Graphics 4000**（Ivy Bridge），`8086:0166`，Revision `0x0009` |
| 显存 | 512 MB（共享系统内存） |
| 屏幕 | 11.6" LCD，**1366×768**，32-bit，内置 DisplayPort 输出 |
| macOS 驱动 | `AppleIntelHD4000Graphics`、`AppleIntelFramebufferCapri`、`IOAcceleratorFamily` |
| macOS 平台 ID | `AAPL,ig-platform-id` = `0x01660008` |
| Linux 驱动 | **`i915` + `modesetting`**（实测绑定） |
| Linux 背光 | **`acpi_video0`**（实测；`i915` 跳过 `intel_backlight` 注册） |

**Debian 实测**：`xrandr` 为 eDP-1 `1366x768@60`；桌面正常显示，无黑屏。
`/sys/class/backlight/acpi_video0` 有 15 档，测试 `15 → 8 → 15`，
`brightness` 与 `actual_brightness` 同步变化。

- 与第 1 号的 GeForce 320M 不同：没有已知的“开 glamor 就黑屏”问题；
  但 3D/WebGL/VA-API 尚未单独用 `glxinfo`/`vainfo` 验收。
- 刷新率/色彩、外接 Mini DisplayPort/Thunderbolt 显示输出尚未实测。

## 3. 存储与分区（Debian 安装后实际）

| 分区 | 大小 | 文件系统 / 标签 | 当前用途 |
|---|---|---|---|
| `sda1` | 200 MB | vfat `EFI` | **Apple ESP**，Debian 的 `/boot/efi`；含 `EFI/APPLE` 固件 + `EFI/debian` + `EFI/BOOT` |
| `sda2` | 29.8 GB | hfsplus `disk0s2` | macOS 10.8.5（保留，未挂载） |
| `sda3` | 619.9 MB | hfsplus `Recovery HD` | macOS Recovery（保留） |
| `sda4` | 512 MB | vfat `ESP` | **空**（未挂载） |
| `sda5` | 64 GB | ext4 `DEB_ROOT` | Debian `/`（已用约 3.7 GB） |
| `sda6` | 16 GB | swap `SWP` | swap |
| `sda7` | 4 GB | vfat `ESP2` | **空**（未挂载） |
| `sda8` | 100 GB | btrfs `CACHY_ROOT` | **空**（无数据、无挂载、无 EFI/GRUB 条目） |
| `sda9` | 261.8 GB | btrfs `CACHY_HOME` | **空**（同上） |

- SSD：Samsung **MZNTN512HDJH-00000**，SMART **PASSED**；Power_On_Hours 2271，
  Power_Cycle_Count 4015；Reallocated_Sector 0，UDMA_CRC_Error 0。
- **Apple 固件未变**：`/boot/efi/EFI/APPLE/EXTENSIONS/Firmware.scap`
  SHA256 `ee783355cc13…`、`/boot/efi/EFI/APPLE/FIRMWARE/MBA51.scap`
  SHA256 `3ac6182098f2…`，与安装前转储一致。Debian 安装器只是把
  `EFI/debian`、`EFI/BOOT` 写进了同一个 Apple ESP。
- **sda4/sda7 两个 ESP 和 sda8/sda9 两个 btrfs 都是空的**，没有证据表明 CachyOS
  已安装；`efibootmgr` 没有 CachyOS 条目，GRUB 也没有 CachyOS 菜单。
  看起来像一次未完成安装的遗留分区，处理前需确认（见 `compatibility.md`）。

## 4. Wi-Fi

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM43224**（macOS 报 `0x14E4, 0xE9`；PCI `14e4:4353`） |
| macOS 驱动 | `AirPort_Brcm4331`（`IO80211Family.kext` 的 `AirPortBrcm4331.kext`） |
| macOS 固件 | `Broadcom BCM43xx 1.0 (5.106.98.100.17)`，内嵌在 AirPort kext 二进制中 |
| 频段 | 802.11 a/b/g/n；2.4G + 5G；macOS 采集时已连 5 GHz、信道 149 |
| 国家码 | CN |
| Linux 驱动 | **`brcmsmac`**（经 `bcma-pci-bridge`）；不是 `brcmfmac`，也不是 `b43` |
| Linux 固件 | `brcm/bcm43xx-0.fw` + `brcm/bcm43xx_hdr-0.fw`，Debian `firmware-brcm80211` 已含 |

**Debian 实测**：接口 `wlp2s0b1`，`brcmsmac` 加载，连接 5 GHz 信道 149；
`iw dev wlp2s0b1 get power_save` = **off**；`rfkill` 无软/硬阻塞。
`b43` 模块也被加载，但 probe 失败（`allhwsupport=0`），实际绑定的是 `brcmsmac`。

**启动日志 / 风险**：
- 启动时有一条 `DMAR: [DMA Write NO_PASID] Request device [02:00.0]` 故障
  （IOMMU）；Wi-Fi 目前正常，暂未复现，继续观察。
- BCM43224 的 `brcmsmac` 在部分内核有断流/冻结报告（第 1 号曾见 5G
  `reason=7` deauth）；必要时 blacklist `b43`，失败再换 `broadcom-sta-dkms`（`wl`）。

## 5. 蓝牙

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM20702A1**（`Chipset: 20702A1`，macOS 固件 `v156 c5917`） |
| 总线 | USB：`BRCM20702 Hub`（`0a5c:4500`）下的 `Bluetooth USB Host Controller`（`05ac:821f`） |
| macOS 软件 | Apple Bluetooth Software `4.1.7f4`；驱动 `BroadcomBluetoothHostControllerUSBTransport` |
| Linux 驱动 | `btusb` + `btbcm`（实测），`hci0` 正常 |
| Linux 固件 | **不需要 `.hcd`**；macOS 的 `20702_821F.dfu` 只是备份 |
| 实测 | `hci0` 名 `Apple Bluetooth Device`；BlueZ active；控制器 powered；`rfkill` 无阻塞；10 秒扫描未发现设备，配对未测 |

> `.dfu` 是 Apple 的 USB DFU 升级包，不是 Linux 的 `.hcd` patchram 格式，
> **不要直接改名使用**。本机 `btbcm_setup_apple` 路径未请求 `.hcd`。
> 第 1 号“BCM2070 走芯片 ROM、无需 .hcd”的结论不适用于本机的 BCM20702A1，
> 但“本机不需要搬 macOS 蓝牙固件”这一点在 Debian 13 上实测成立。

## 6. 音频

| 项 | 值 |
|---|---|
| Codec | Cirrus Logic **CS4206**（HDA vendor `0x1013` device `0x4206`，`0x10134206`） |
| Codec revision | `0x100302` |
| codec SSID | **`0x106b:0x5500`** |
| HDA 控制器 | Intel PCH `8086:1e20` |
| layout-id | **85**（`AppleHDA.kext` 的 `layout85.xml`） |
| macOS 驱动 | `AppleHDA` + `AppleHDAFunctionGroupCS4206` |
| Linux 驱动 | `snd_hda_codec_cirrus`（CS4206 自动 quirk，无需 DKMS） |
| Linux quirk | **自动落到 CS420X_APPLE**；未设 `model=`；**不要**照抄 `model=mbp55` |
| 接口 | 内置扬声器、组合耳机/外接麦克风、内置麦克风、HDMI/DP 音频 |

**quirk 依据**：Linux 6.x `patch_cirrus.c` 的 `cs420x_fixup_tbl` 没有
`(0x106b, 0x5500)` 专用条目，但有
`SND_PCI_QUIRK_VENDOR(0x106b, "Apple", CS420X_APPLE)`。

**Debian 实测（2026-12-16）**：
- `dmesg`：`autoconfig for CS4206: line_outs=1 ... type:speaker`、
  `hp_outs=1 (0x9)`、`inputs: Mic=0xd`；`aplay -l` 有 CS4206 Analog 和 3 个 HDMI。
- 混音器有 `Master`、`Speaker`、`Headphone`、`Capture`、`Mic Boost`、`IEC958`。
- 用 `plughw:0,0` 播放 880 Hz 1 秒并同时 `arecord -D plughw:0,0`；
  录音中有明显 880 Hz 能量（RMS 202 / peak 3274），扬声器 + 内置麦克风链路通过。
- 耳机/外接麦克风尚未插拔测试；HDMI/DP 音频未测。

## 7. 摄像头

| 项 | 值 |
|---|---|
| 设备 | FaceTime HD Camera (Built-in)，USB `05ac:8510` |
| 类别 | UVC（`UVC Camera VendorID_1452 ProductID_34064`） |
| macOS 驱动 | `AppleCameraInterface`（本机走 UVC 标准类） |
| Linux 驱动 | `uvcvideo`（实测），`/dev/video0` + `/dev/video1` |
| 实测 | `v4l2-ctl` 列出 YUYV/MJPG，最高 1280×720；连续抓 10 帧，首帧黑（预热），第 10 帧为正常 JPEG 画面 |
| 固件 | 在摄像头设备内，磁盘上没有独立固件文件 |
| 注意 | **不要装 `facetimehd`**（BCM1570 PCIe，2013+ 机型） |

## 8. 键盘 / 触控板

| 项 | 值 |
|---|---|
| 设备 | Apple Internal Keyboard / Trackpad，USB `05ac:0249` |
| Linux 触控板 | `bcm5974`（实测绑定，/dev/input/event8，105×75 mm） |
| Linux 键盘 | `hid_apple` / `usbhid`；`fnmode` 控制 F1–F12 与媒体键 |
| 键盘背光 | **`smc::kbd_backlight`**（实测存在，0–255；测试 0↔128 可调） |
| 触控板手势 | libinput：two-finger edge 滚动、clickfinger；tap-to-click 已启用 |
| 触控板设置 | 已安装 `30-bcm5974-tapping.conf`；tap-to-click 已启用；NaturalScrolling enabled |

## 9. 电源 / 电池 / 风扇 / 睡眠

| 项 | 值 |
|---|---|
| 电池 | SMP **bq20z451**，设计 **5000 mAh** / macOS 满充 **5163 mAh**、53 循环；Debian `charge_full` 5.18 Ah、**54 循环** |
| 电池健康 | `upower`：full 39.368 Wh / design 38 Wh（约 103%），capacity 100%；Condition Normal |
| 电池温度 | 采集时约 29.9 °C；Debian 实测约 26.1 °C |
| 采集时电量 | macOS 77%（采集时）；Debian 58–64%（放电中） |
| 充电器 | MagSafe 2；采集/复核时未接 AC |
| macOS 睡眠 | `hibernatemode 3`、`standby 1`、`standbydelay 4200` |
| Linux 睡眠 | `/sys/power/mem_sleep` = `s2idle [deep]`；logind 合盖 suspend 已配置；**尚未实际挂起唤醒测试** |
| 风扇 | `applesmc` 暴露 1 个风扇；`sensors` 约 **1998–2000 RPM**，CPU 约 49 °C；**mbpfan 2.4.0 已装并 active**（58/74/86） |
| 电源管理 | **TLP 1.8.0 已装并 active**（AC performance / BAT schedutil）；8 GB 内存下 zram/earlyoom 不是必需 |
| 亮度 | **`acpi_video0`** 15 档（0–15），实测可调；`brightnessctl` 已装 |

## 10. 端口与扩展

- 2 × USB 3.0（Intel 7 系列 xHCI，`8086:1e31`，实测 `xhci_hcd` 绑定）
- 1 × Thunderbolt / Mini DisplayPort：Thunderbolt 控制器
  `8086:1547`（Cactus Ridge 4C 2012），`thunderbolt` 驱动已加载；采集时未接外设
- MagSafe 2、3.5 mm 耳机/麦克风组合口
- Wi-Fi + Bluetooth 4.0
- 无 SD 卡槽（11 英寸 2012 款）、无 RJ45、无 FireWire

## 11. 约束与风险（装机后复核）

1. **Apple ESP 现在被 Debian 共用**：`sda1` 上有 `EFI/APPLE` 固件 + `EFI/debian`
   + `EFI/BOOT`；`APPLE` 下两个 `.scap` 哈希与安装前一致。不要再格式化它；
   两个空 ESP（sda4/sda7）目前未使用。
2. **CachyOS 遗留分区**：sda8/sda9（btrfs）和 sda4/sda7（ESP）都是空的，
   EFI/GRUB 中都没有 CachyOS；发起人已决定**先保留**，未动手回收。
3. **sudo**：`apple` 已加入 `sudo` 组；项目脚本可按正常 `sudo` 使用。
4. **BCM43224**：当前 5GHz 正常；启动日志有 02:00.0 的 DMAR 故障，继续观察。
5. **蓝牙**：`hci0` 正常、无需 `.hcd`；实际配对/连接尚未测试。
6. **触控板 tap-to-click** 已启用（Xorg 配置 + 当前会话 `xinput`）；三指手势仍待用户手感确认。
7. **音频**：扬声器/内置麦克风回环通过；耳机、耳机麦克风、HDMI/DP 待测。
8. **老机器**：检查电池是否鼓包；长期插电建议偶尔放电；保留 Recovery 作回滚。
9. **macOS 10.8.5 很老**：该机型最高可到 10.15；当前保留 macOS 10.8.5。
