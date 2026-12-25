# MacBookPro13,2 硬件实测

> 数据来源：macOS Mojave 10.14.6 (18G103) 实机，2026-12-09；原始输出在 `hardware/raw/`。
> 本机**尚未安装 Linux**，所以"Linux 状态"一列来自社区资料 + 同代机型推断，标 ⏳ 的必须装机后复测。
> 序列号、UUID 等已在文档中脱敏。

## 概要

| 项目 | 值 |
|---|---|
| 机型 | MacBook Pro (13-inch, 2016, Four Thunderbolt 3 ports)，`MacBookPro13,2`（A1706） |
| 主板 | `Mac-66E35819EE2D0D05` |
| Boot ROM / SMC | `529.120.1.0.0` / `2.37f25` |
| T1 / iBridge | Apple T1 安全芯片，固件 `14Y910` |
| CPU | Intel Core i5-6267U（2C/4T，2.9 GHz，Turbo 3.3 GHz，4 MB L3，28 W） |
| GPU | Intel Iris Graphics 550（`8086:1927`，64 MB eDRAM） |
| 内存 | 8 GB LPDDR3-2133（4 GB × 2，**板载不可升级**） |
| 屏幕 | 13.3" 2560×1600 Retina（227 ppi，P3，500 nit——Apple 规格） |
| 存储 | **APPLE SSD AP0256J** 251 GB NVMe，PCIe 3.0 x4 / 8 GT/s（Apple 主控） |
| Wi-Fi | Broadcom BCM43602 `14e4:43ba`，3×3 802.11ac；macOS 固件 7.77.61.2 |
| 蓝牙 | BCM20703A2，UART；macOS 固件 v76 c4289；HCI/LMP 4.2 |
| 音频 | Cirrus Logic CS8409（`0x10138409`，subsystem `0x106b3600`），AppleHDA layout-id **54** |
| 摄像头 | FaceTime HD 720p，**iBridge UVC `05ac:8600`**（不是 BCM1570 PCIe） |
| 键盘/触控板 | Apple SPI（`AppleHSSPI*` / Linux `applespi`）；蝴蝶键盘 2 代；Force Touch |
| Touch Bar / Touch ID | 有 Touch Bar；Touch ID 在电源键上 |
| 电池 | 设计 4370 mAh / 49.2 Wh；满充 4223 mAh（96.6%），**13 循环**，Condition Normal |
| 风扇 | **2 个**（Touch Bar 28 W 机型；无 Touch Bar 的 13,1 才是单风扇） |
| T2 | 无；但有 **T1**（iBridge） |
| EFI 分区 | **314.6 MB**（`disk0s1`），当前含 `EFI/APPLE` 与一个未启用的 `EFI/OC` |
| macOS | 10.14.6 (18G103)；SIP enabled（Custom，Kext Signing 关闭）；FileVault Off |
| 端口 | 4× Thunderbolt 3（USB-C）、3.5 mm 耳机；**无 USB-A / HDMI / SD** |

## 各部件与 Linux 状态

| 部件 | 硬件/固件 | Linux 驱动与状态 |
|---|---|---|
| CPU / 调度 | i5-6267U，28 W | `intel_pstate` / `schedutil`；双核 28 W，注意散热 |
| 核显 | Iris 550 `8086:1927` | `i915` + Mesa；2560×1600 正常；闪屏时 `i915.enable_psr=0` ⏳ |
| 屏幕/亮度 | 2560×1600，无 dGPU | `i915` backlight 可用；13,2 没有 13,3 的 AMD 亮度问题 |
| NVMe | Apple S3X `106b:2003` | `nvme` 可用；**睡眠必须禁 D3cold**（见 §2.5） |
| Wi-Fi | BCM43602 `14e4:43ba` | `brcmfmac` + `brcmfmac43602-pcie.bin`；**还必须装板级 NVRAM**，否则只有 2.4G/弱信号（见 §2.1） |
| 蓝牙 | BCM20703A2，UART | `8250_dw` + `hci_uart`；芯片内置 ROM，**不需要 `.hcd`**；Touch Bar 机型开箱可用 |
| 音频 | CS8409，layout 54 | 需 out-of-tree `snd_hda_macbookpro`（AUR `snd-hda-macbookpro-dkms-git`）；主线 codec 不完整（见 §2.4） |
| 摄像头 | iBridge UVC `05ac:8600` | `uvcvideo` 开箱可用；**不要装 facetimehd**；`/dev/video0` 720p |
| 键盘 | SPI 蝴蝶键盘 2 代 | `applespi`；F1–F12 与 Esc 在 Touch Bar 上，见 §2.2 |
| 触控板 | Force Touch，SPI | `applespi` + `libinput`；无 Force Touch 压感；唤醒失灵时用 `applespi-reset` hook |
| Touch Bar | T1/iBridge | 需 `apple-ib-tb`（out-of-tree DKMS）；只能基础功能，无 macOS 自定义图形；Touch ID 不可用 |
| 电池/温度 | bq20z451 | `applesmc`；容量/温度/循环可读；充电阈值不可设 |
| 风扇 | 2 个 | `applesmc` + `mbpfan`（本机型 `config/mbpfan.conf` 55/72/85） |
| 睡眠 | s2idle | **只能 s2idle**；deep S3 唤醒后 5G Wi-Fi 坏、NVMe 需 D3cold=0、Thunderbolt 双子树要处理（见 §2.5） |
| 雷电 3 | 双 Alpine Ridge（JHL6540） | `thunderbolt` + `bolt`；热插拔可用；睡眠 hook 见 §2.5 |
| 键盘背光 | SMC | `applesmc` 可用 |
| 环境光传感器 | 挂在 iBridge 上 | 需 `apple-ib-als`；不装就只能手动亮度 |
| Touch ID | T1 | ❌ 不支持 |

## 1. 与另外两台已登记机型的差异

| 项目 | MacBookPro13,2 | MacBookPro14,1 | MacBook10,1 |
|---|---|---|---|
| CPU | i5-6267U（28 W） | i5-7360U（15 W） | m3-7Y32（无风扇） |
| 屏幕 | 2560×1600 13.3" | 2560×1600 13.3" | 2304×1440 12" |
| Wi-Fi | **BCM43602** `43ba` | BCM4350 `43a3` | BCM4350 `43a3` |
| 蓝牙 | **BCM20703A2** | BCM4350C0 | BCM4350 |
| 音频 | CS8409，DKMS | CS8409，DKMS | CS4208，7.x 原生 |
| 摄像头 | **iBridge UVC** `05ac:8600` | BCM1570 PCIe | BCM1570 PCIe |
| T1/T2 | **T1** | 无 | 无 |
| Touch Bar | **有**（Esc/Fn 在条上） | 无 | 无 |
| 风扇 | **2** | 1 | 0 |
| 雷电 | 4× TB3（双控制器） | 2× TB3 | 无 |
| EFI | 314.6 MB | 209.7 MB | 314.6 MB |
| 现状 | 仅 macOS，待装 | 已装 CachyOS 单系统 | 已装 CachyOS + macOS 双系统 |

**关键结论：13,2 不是"14,1 换个 CPU"。** Wi-Fi 芯片、摄像头通路、Touch Bar/T1、雷电拓扑、风扇数量都不同；14,1 的"开箱可用"经验不能直接套。

## 2. macOS 侧证据

### 2.1 Wi-Fi：硬件支持 5 GHz，但 Linux 缺板级校准

`system_profiler SPAirPortDataType`（2026-12-09）：

- Card Type：`AirPort Extreme (0x14E4, 0x157)`，PCI `14e4:43ba`
- Supported PHY Modes：`802.11 a/b/g/n/ac`
- Supported Channels：`1–13, 36, 40, 44, 48, 52, 56, 60, 64, 100, 104, 108, 112, 116, 120, 124, 128, 132, 136, 140, 144, 149, 153, 157, 161, 165`
- 当前连接：2.4 GHz，Channel 11，802.11n，104 Mbps，-52 dBm
- macOS 固件：`Broadcom BCM43xx 1.0 (7.77.61.2 AirPortDriverBrcmNIC-1305.8)`

`ioreg` 的 `AirPort_BrcmNIC` 还给出板级标识：`boardid 0x157`、`boardvendor 0x106b`、`boardrev 0x1108`。
社区常用的 13,3 NVRAM（kernel bug 193121 attachment 285753）是 `boardrev 0x1101`；两者接近但不完全一致，
所以 NVRAM 最好从本机提取/核对，退而求其次也要装机后验证 5 GHz 与 WPA 握手。

硬件/天线不是限制：macOS 能看到并使用 5 GHz。Linux 侧 `brcmfmac` 也能加载 `brcmfmac43602-pcie.bin`，但**没有板级 NVRAM 校准文件**时，5 GHz 表项是占位值，表现为：

- 只能看到 2.4 GHz AP，或 5 GHz 信号极弱（-90 dBm 级）；
- 2.4 GHz 下 WPA 四次握手超时，NetworkManager 反复提示密码错误；
- 同一颗芯片在 13,3/14,2/14,3 上也有同样问题。

修复不是"换固件"，而是装一份**针对该板型的 NVRAM**（`brcmfmac43602-pcie.txt`），并用本机真实 Wi-Fi MAC；细节与风险见 `compatibility.md` §2.1。

### 2.2 蓝牙

- `Chipset: 20703A2`，`Transport: UART`，`Firmware Version: v76 c4289`，HCI/LMP 4.2。
- macOS 10.14 没有 `/usr/share/firmware/bluetooth` 目录；`IOBluetoothFamily.kext` 里没有可直接给 Linux 用的 `.hcd`。
- Linux 侧 `8250_dw` + `hci_uart` 即可；**不要**安装 BCM4350 C5 的 `.hcd`（芯片不同，打了会失联）。
- Touch Bar 机型（13,2/13,3/14,2/14,3）的蓝牙在 Linux 上是开箱可用的；无 Touch Bar 的 13,1 反而需要额外补丁。

### 2.3 音频 codec 与 AppleHDA 配置

- `ioreg`：`layout-id = <36000000>`（**54**），`IOHDACodecVendorID = 0x10138409`，`IOHDACodecRevisionID = 0x100100`，subsystem `0x106b3600`。
- `IOAudioEngineDeviceDescription` 显示 `num-internal-mics = 3`。
- AppleHDA 的 `layout54.xml`（已解压到 `firmware/macos-only/applehda/layout54.xml`）和 `Platforms.xml` 是 macOS 的 CS8409 配置；Linux 的 `snd_hda_codec_cs8409` 不完整，需要 `snd_hda_macbookpro` DKMS 来执行功放 GPIO/时序。
- 该驱动支持 SSM3515/MAX98706/TAS5764L 等功放；13,2 的扬声器组合与 14,1 接近，但**必须装机后实测**（社区在 13,2 上有成功案例，也有"只有耳机有声"的报告）。

### 2.4 摄像头：走 iBridge，不是 BCM1570

- `system_profiler SPCameraDataType`：`UVC Camera VendorID_1452 ProductID_34304`，Unique ID `0x1410000005ac8600`。
- `system_profiler SPUSBDataType` / `ioreg`：USB 设备 `05ac:8600 Apple iBridge`，位于 `0x14100000`。
- 这与 14,1/10,1 的 `14e4:1570` BCM1570 PCIe 摄像头完全不同。Touch Bar 机型把摄像头挂在 T1 上，以标准 UVC 接口暴露；Linux `uvcvideo` 直接可用。
- 但 Mojave 的 `AppleCameraInterface.kext` 里仍然带着 BCM1570 的 `ISP_FIRMWARE` 段（5.60.0 / 1,417,220 字节 / SHA256 `240ef2e9…4330`），与 14,1/10,1 同款；已一并备份到 `firmware/facetimehd/firmware.bin`，**本机不需要**。
- 如果 Linux 下 `lsusb` 看到的是 `05ac:1281`（Apple Mobile Device Recovery Mode）而不是 `05ac:8600`，说明 T1 没被正常初始化：回 macOS 进桌面再正常关机，然后重试。

### 2.5 T1 / iBridge 与 ESP 固件

- `system_profiler SPiBridgeDataType`：`Apple T1 安全芯片`，`14Y910`。
- T1 通过 USB 暴露 4 个接口：2 个 UVC（摄像头/Touch Bar 显示）、2 个 HID（Touch Bar/ALS/Touch ID）。
- **iBridge 工作依赖 macOS 放在 Apple ESP 上的固件**。装 Linux 时如果抹掉 `disk0s1` 或 `EFI/APPLE`，T1 可能回落到 Recovery Mode，摄像头/Touch Bar 消失。因此：
  - 双系统：保留 `disk0s1` 原样，另建 4 GB ESP 给 Limine；
  - 单系统：至少先把 `EFI/APPLE` 备份出来，并接受"T1 可能失效"的风险；
  - 本机 `firmware/macos-only/efi/Firmware.scap` 和 `ibridge/iBridge1_1Customer.bundle` 已做全量备份。
- `EFI/OC` 是 OpenCore 残留（29 MB），但 ESP 里**没有 `EFI/BOOT/BOOTx64.efi`**，NVRAM 的 `efi-boot-device` 指向 macOS Preboot 的 `boot.efi`，所以当前默认并不是 OC 启动；OC 只是躺在那里。装 Linux 前仍建议把整个 EFI 备份一份。

### 2.6 EFI / 磁盘

- `diskutil list`：`disk0s1` EFI 314.6 MB；`disk0s2` APFS 容器 250.7 GB。
- APFS 卷：`Hackintosh HD` 13.5 GB used、Preboot 45.6 MB、Recovery 510.4 MB、VM 1.1 GB；根卷可用 **235.46 GB**。
- 本机是 macOS 10.14.6，卷名 "Hackintosh HD"、SIP Custom、`boot-args` 含 `keepsyms=1 debug=0x100 ...`，EFI 里还有 OpenCore 与 Hackintosh kext；这些是上一任使用痕迹，不影响硬件判断，但装 Linux 前要当作"非标准 macOS 安装"对待：
  - 不要假设 `csrutil disable` 后的状态能代表原厂；
  - 不要依赖 OC 的 kext 注入；
  - 先备份 EFI 与 macOS 数据。

### 2.7 电池、风扇、端口

- 电池：设计 4370 mAh，满充 4223 mAh（96.6%），**13 循环**，Condition Normal；`hibernatemode=3`，有 `/var/vm/sleepimage`。
- 风扇：**2 个**（Touch Bar 28 W 机型；无 Touch Bar 的 13,1 是单风扇）。`mbpfan` 配置按双风扇写，守护进程会自动枚举 F0/F1。
- 端口：4× Thunderbolt 3（USB-C），左侧 2、右侧 2；3.5 mm 耳机。**没有 USB-A、HDMI、SD**，装系统需要 USB-C U 盘/转接器。
- 键盘：蝴蝶 2 代，键程短；2016–2019 有免费维修计划（已过期），二手购买前逐键测试。

## 3. Linux 实机（CachyOS linux-cachyos 7.3.8，2026-12-09）

| 项目 | 实测 |
|---|---|
| 系统 | CachyOS，`linux-cachyos 7.3.8`（deckify 已移除），Pantheon + LightDM |
| 分区 | p1 314.6 MB Apple EFI；p2 APFS（macOS）；p3 8 GB swap；p4 hfsplus Boot OS X；p5 4 GB FAT32 `/boot`；p6 109 GB btrfs `/` |
| 启动 | Limine；EFI `Boot0000 CachyOS`，BootOrder `0000,0080`（macOS 保留） |
| Wi-Fi | BCM43602 + `brcmfmac43602-pcie.txt`；5G 5745 MHz，-38 dBm，400/300 Mbit/s |
| 蓝牙 | `hci0` 存在；`8250_dw` + `hci_uart` |
| 音频 | `snd-hda-macbookpro/0.1` DKMS；`CS8409/CS42L83 Analog`；`speaker-test` 已执行 |
| 摄像头 | `uvcvideo` → `/dev/video0` `/dev/video1`；`pantheon-camera-v4l2` + mmap；用户确认画面/LED 正常 |
| Touch Bar | `apple_ibridge` / `apple_ib_tb` / `apple_ib_als`；虚拟 HID 已创建 |
| 睡眠 | `[s2idle]`；NVMe `d3cold_allowed=0`；sleep hooks 已装；resume 待实测 |
| 风扇 | mbpfan 运行；双风扇 |
| 桌面 | LightDM + Pantheon（gala Wayland），fcitx5，EasySur/WhiteSur |

## 4. 采集方法（复现）

```bash
# 在 macOS 上采集（只读，普通用户即可）
ssh apple@mb-pro-06.local "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh

# 选择性固件结论（Linux 需不需要）
ssh apple@mb-pro-06.local "bash -s -- /tmp/mac-fw" < scripts/macos/extract-firmware.sh

# 全量固件备份（EFI/SMC、T1/iBridge、Wi-Fi/BT kext、AppleHDA、NFC；需要 root）
scp scripts/macos/dump-all-firmware.sh apple@mb-pro-06.local:/tmp/
ssh -t apple@mb-pro-06.local "sudo bash /tmp/dump-all-firmware.sh /tmp/mac-all-fw"
```

原始输出：`hardware/raw/`（已 gitignore，含序列号等）。全量固件：`firmware/macos-only/`（已 gitignore，约 152 MB）。
