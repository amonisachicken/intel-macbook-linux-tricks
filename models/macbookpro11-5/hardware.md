# MacBookPro11,5 硬件实测

> 数据来源：macOS 11.6 (20G165) 实机，2026-12-18；原始输出在 `hardware/raw/`，
> 摘要见 `hardware/summary.md`。序列号/UUID 已脱敏。
> **2026-12-18 已安装 CachyOS 7.3.9-1-cachyos + Pantheon**，完成 bootstrap 与 `verify.sh`；
> Linux 侧数据为真机实测，标 ⏳ 的仍需人工/物理验收。

## 概要

| 项目 | 值 |
|---|---|
| 机型 | MacBook Pro (Retina, 15-inch, Mid 2015)，`MacBookPro11,5`（A1398） |
| 主板板号 | `Mac-06F11F11946D27C5` |
| System Firmware / SMC | `427.140.8.0.0` / `2.30f2` |
| T1 / T2 | 无 T1、无 T2（`SPiBridgeDataType` 为空；无 Touch Bar） |
| CPU | Intel Core i7-4870HQ（4C/8T，2.5 GHz，Crystal Well / Haswell，47 W） |
| GPU | Intel Iris Pro 5200（`8086:0d26`，1536 MB）+ AMD Radeon R9 M370X（`1002:6821`，2 GB，Venus XT）；gmux 4.0.20 |
| 内存 | 16 GB DDR3-1600（2× 8 GB，板载不可升级） |
| 屏幕 | 15.4" Retina 2880×1800（Color LCD）；Linux 背光 `gmux_backlight` |
| 存储 | **APPLE SSD SM0512G** 500 GB，PCIe AHCI（`144d:a801`，**不是 NVMe**） |
| Wi-Fi | Broadcom BCM43602 `14e4:43ba`，3×3 802.11ac；macOS 固件 `7.77.111.1` |
| Bluetooth | BCM20703A1，**USB**（`05ac:8290`）；macOS 固件 `v169 c4825` |
| 音频 | Cirrus Logic CS4208（`0x10134208`，SSID `0x106b8000`），AppleHDA layout-id **128**（`0x80`）；另有 AMD HDMI 音频 `1002:aa01` |
| 摄像头 | FaceTime HD 720p，**BCM1570 PCIe**（`14e4:1570`）；`AppleCameraInterface 7.6.0`，ISP 固件 5.60.0 |
| 键盘/触控板 | **USB TopCase**（`05ac:0274`，Apple Internal Keyboard / Trackpad）；Linux `hid_apple` + `bcm5974` |
| 电池 | 设计容量 8,755 mAh；macOS 满充 6,859–6,931 mAh（约 78–79%）；**256 循环**；`bq20z451` |
| 风扇 | **2 个**（SMC；15" 双风扇） |
| Thunderbolt | 2× Thunderbolt 2（Thunderbolt Bus 固件 `27.1`；NHI `8086:156c`，`thunderbolt` 驱动已加载） |
| 读卡器 | 内置 SDXC |
| EFI 分区 | **209.7 MB**（原 Apple EFI，保留）；Linux 另建 4 GB ESP `/boot` |
| macOS | 11.6 (20G165)，APFS 保留；FileVault **Off**；SIP **enabled** |
| Linux | CachyOS `7.3.9-1-cachyos`（+ LTS 6.18.68）；Pantheon + LightDM；kernel 7.3.9 |
| 端口（机身规格） | 2× Thunderbolt 2、2× USB 3.0、HDMI、SDXC、3.5 mm、MagSafe 2；**无 USB-C** |

## 各部件与 Linux 状态（2026-12-18 实测）

| 部件 | 硬件/固件证据 | Linux 驱动与状态 |
|---|---|---|
| CPU / 调度 | i7-4870HQ，4C/8T，2.5 GHz（max 3.7 GHz） | `intel_pstate`；PPD `balanced`；`thermald` 已装未启用 ⏳ |
| 核显 | Iris Pro 5200 `8086:0d26` | **当前未暴露**：Linux `lspci` 只有 dGPU，`i915` 未加载；可能需要 `apple_set_os`/固件开关 ⏳ |
| 独显 | Radeon R9 M370X `1002:6821`（Venus XT，2 GB） | `amdgpu` 已加载并驱动显示（`/dev/dri/card1`）；LightDM/Gala Wayland 正常；UVD/VCE 初始化成功；Vulkan/PRIME 未测 ⏳ |
| 屏幕/亮度 | 2880×1800 | 背光 `gmux_backlight`（max 1023，测试时 166）；`brightnessctl` 可列出设备 |
| 存储 | Apple SSD SM0512G，PCIe AHCI `144d:a801` | `ahci`；**不走 NVMe**，不要套 NVMe D3cold 规则 |
| Wi-Fi | BCM43602 `14e4:43ba`；boardid **0x152**，boardrev **0x1315** | `brcmfmac`；**无 NVRAM 文件**，实测连 Home_5G 5 GHz（-44 dBm，400 Mbit/s）；不可用 broadcom-wl |
| 蓝牙 | BCM20703A1，USB `05ac:8290` | `btusb`；冷启动 `hci0` 与 BlueZ 正常；温重启后 reset 超时，`apple-bt-recover` 用端口断电 + `usbreset` 恢复（已实测）；配对未测 ⏳ |
| 音频 | CS4208，SSID `106b:8000`，layout-id 128 | 主线 `snd-hda-codec-cs420x`；440 Hz 扬声器→麦回环通过；100 Hz 低音弱/异常，woofer 未解决；⏳ 物理听感 |
| 摄像头 | BCM1570 `14e4:1570` | `facetimehd-dkms 0.7.2` + 5.60.0 固件；`/dev/video0` 1280×720 YUYV 抓帧成功（Y 均值 105.6，std 40.8） |
| 键盘 | USB TopCase `05ac:0274` | `hid_apple`；已识别；⏳ Fn/快捷键人工确认 |
| 触控板 | Force Touch，USB `05ac:0274` | `bcm5974` + `libinput`；已识别；Force 压感不完整；手势未测 ⏳ |
| 电池/温度 | SMC/bq20z451，256 循环 | `applesmc` + upower；capacity 78.48%；`thermald` 未启用；⏳ 长期 |
| 风扇 | 2 个 | `applesmc` + `mbpfan` active；空闲约 2210/2028 RPM |
| 睡眠 | deep S3 | RTC +120 s 实测：entry 16:57:04 → exit 16:59:03；LID0 enabled 不立即唤醒；Wi-Fi/BT/摄像头/LightDM/键鼠/amdgpu 恢复；无 hook |
| 雷电 2 | 2 口，控制器固件 27.1 | `thunderbolt` 驱动与 NHI 已加载；未接设备 ⏳ |
| 读卡器 | SDXC | 驱动存在；未插卡 ⏳ |
| T2/T1 | 无 | 标准 Linux 栈 |

## Linux 实测环境

- **系统**：CachyOS `7.3.9-1-cachyos`（运行中）+ `linux-cachyos-lts 6.18.68`；用户 `owner`；
  zsh 默认 shell；NTP 使用国内服务器并已同步；DNS 固定为 180.76.76.76 / 8.8.8.8；
  `/tmp` 已 bind 到磁盘（btrfs `/@tmp`）。
- **桌面**：Pantheon + LightDM；`/usr/share/wayland-sessions/pantheon-wayland`；greeter 会话已启动；
- **GPU**：仅 AMD R9 M370X（`01:00.0`）可见；`amdgpu` 初始化 VERDE、UVD/VCE、Display Core；
  `apple_gmux` 找到 gmux 4.0.20。**Iris Pro 5200 未出现在 Linux PCI 列表**。
- **Xorg 冲突**：CachyOS 安装器/chwd 在 AMD 独显上装过 `xf86-video-amdgpu`，与 Pantheon
  依赖的 CachyOS `xorg-server` ABI 冲突；已移除该可选 DDX，使用 `amdgpu` + modesetting。
  详见 `compatibility.md` §2.9。
- **服务**：`lightdm`、`apple-bt-recover`、`mbpfan`、`keyd`、`power-profiles-daemon`、
  `bluetooth`、`NetworkManager`、`systemd-timesyncd`、`systemd-resolved` 均为 active；
  `systemctl --failed` 为空。
- **磁盘**：`sda1` 200M Apple EFI（未动）；`sda2` 28G APFS/macOS；`sda3` 8G swap；
  `sda4` 4G ESP `/boot`（Limine）；`sda5` 100G btrfs 根（含 `/var/tmp` 子卷）；
  `sda6` 325.7G btrfs `/home`。根/家目录空间充足。

## macOS 侧证据

### Wi-Fi（BCM43602）

- `system_profiler SPAirPortDataType`：`Card Type: AirPort Extreme (0x14E4, 0x152)`，
  `Firmware Version: Broadcom BCM43xx 1.0 (7.77.111.1 AirPortDriverBrcmNIC-1680.8)`；
  当前连接 `Home_5G`，802.11ac，信道 149，速率 585 Mbit/s。
- `ioreg`：`IO80211HardwareVersion` 为
  `vendorid 0x14e4 / deviceid 0x43ba / radiorev 0x72069 / chipnum 0xaa52 / chiprev 0x1 / corerev 0x31 / boardid 0x152 / boardvendor 0x106b / boardrev 0x1315`。
- Linux 侧 `boardid 0x152 / boardrev 0x1315`，与 11,4 共用子系统 `106b:0152`；
  没有 `brcmfmac43602-pcie.txt`，仍连接 5 GHz（-44 dBm，400 Mbit/s）。见 `compatibility.md` §2.1。

### 蓝牙

- `system_profiler SPBluetoothDataType`：`Chipset: BCM_20703A1`，`Transport: USB`，
  `Firmware Version: v169 c4825`，`Vendor ID: 0x05AC`，`Product ID: 0x8290`，Bluetooth Core Spec 4.2。
- Linux：冷启动时 `hci0` 与 BlueZ 控制器存在；linux-firmware 没有 05ac:8290 的 `.hcd`，
  macOS 的 `20703_8290.dfu` 是 DFU 镜像，不能直接当 `.hcd`。
- Apple USB 蓝牙温重启会出现 `BCM: Reset failed (-110)`；11,5 实测端口断电后还需
  `usbreset 05ac:8290`（USBDEVFS_RESET）才能恢复。`apple-bt-recover` 已实现
  “端口断电 + usbreset 回退”，温重启后自动恢复；详见
  [`hardware/bluetooth-recover-2026-12-18.log`](hardware/bluetooth-recover-2026-12-18.log)。

### 音频

- `ioreg`：`layout-id = <80000000>`（128）；CS4208 `IOHDACodecVendorID = 0x10134208`；
  `IOHDACodecFunctionSubsystemID = 0x106b8000`；`num-internal-mics = 2`。
- 另有 AMD HDMI 音频 codec `0x1002aa01`（子系统 `0xaa0100`），可能被选为默认输出。
- macOS 使用 `AppleHDA 283.15`；本机 AppleHDA layout128/Platforms 已解出到
  `firmware/macos-only/macos-11.6/applehda/`，仅作 HDA 排障参考。
- 上游 `cs4208_mac_fixup_tbl`（Linux 6.17 / 2026-12 树）没有 `106b:8000`；会走
  `CS4208_MAC_AUTO` → 默认 `CS4208_GPIO0`。Linux 实测 440 Hz 回环通过，100 Hz 低音弱；
  未安装第三方驱动。详见 `hardware/audio-loopback-2026-12-18.log`。

### 摄像头

- `system_profiler SPCameraDataType`：`Model ID: Apple Camera VendorID_0x106B ProductID_0x1570`。
- `AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface` 为实体二进制 `7.6.0`
  （782,672 字节，SHA256 `24d27270…dce2`），含 `__DATA,ISP_FIRMWARE` 段；
  解出 1,417,220 字节、SHA256 `240ef2e9…4330`（5.60.0），与仓库既有固件一致。
- Linux：`facetimehd-dkms 0.7.2` + 5.60.0 固件；`/dev/video0` 1280×720 YUYV 抓帧成功。
  详见 `hardware/camera-test-2026-12-18.log`。

### 键盘/触控板

- macOS `ioreg`/`system_profiler SPUSBDataType`：USB `Apple Internal Keyboard / Trackpad`，
  `05ac:0274`，Version 6.24；`AppleUSBTopCaseDriver 4050.1` 已加载；没有 `AppleHSSPI`。
- Linux：`hid_apple` + `bcm5974`；`/proc/bus/input/devices` 同时出现
  `Apple Inc. Apple Internal Keyboard / Trackpad` 与 `bcm5974`。不是 applespi/SPI 路径；
  12,1 在 Linux 下同样是 USB bcm5974。
- Fn 模式在 `hid_apple`（默认媒体键优先）；如要 F1–F12，写
  `/etc/modprobe.d/hid_apple.conf` 的 `options hid_apple fnmode=2` 并重建 initramfs。

### GPU、显示与电源

- macOS 双显卡：`Intel Iris Pro 5200`（`8086:0d26`）+ `AMD Radeon R9 M370X`（`1002:6821`，2 GB），
  `Automatic Graphics Switching: Supported`，`gMux 4.0.20 [3.2.8]`。
- dGPU ROM：`113-C5670E-945`；VBIOS `113-C567A1-006`；EFI Driver `01.00.945`。
- Linux 当前只暴露 dGPU，`amdgpu` 驱动并点亮显示；iGPU 未出现。Arch Wiki 11,4+ 条目提到
  `apple_set_os`/PRIME；后续若启用 iGPU 可研究，但当前显示/GPU 栈可用。
- 背光由 `gmux_backlight` 提供（不是 `intel_backlight`）。

### 电池、风扇、雷电

- 电池：`bq20z451`，设计容量 8,755 mAh，macOS 满充 6,859–6,931 mAh（约 78–79%），256 循环；
  Linux upower capacity 为 78.48%。
- 风扇：2 个；Linux `sensors` 显示 Left side / Right side，`mbpfan` active。
- 雷电：Thunderbolt Bus 固件 27.1，两个端口 20 Gb/s x1；Linux `thunderbolt` 驱动、
  NHI `8086:156c` 已加载；未接设备验证。ESP 没有 `UPDATERS` 目录。

## 磁盘 / EFI / 安全状态

- macOS `diskutil list`：`disk0` 500.3 GB；`disk0s1` EFI 209.7 MB；`disk0s2` APFS 容器 500.1 GB。
- Linux `lsblk`：`sda1` 200M Apple EFI；`sda2` 28G APFS/macOS；`sda3` 8G swap；
  `sda4` 4G vfat ESP `/boot`；`sda5` 100G btrfs CACHY_ROOT；`sda6` 325.7G btrfs CACHY_HOME。
- Limine 在 `sda4`；macOS 仍可从 Option 启动（保留 `sda2`）。原 `sda1` 的 `EFI/APPLE` 未改动。
- `MBP114.fd` 是本机当前 EFI 完整镜像（8.4 MB）；原 ESP 只有 `EFI/APPLE/EXTENSIONS/Firmware.scap`
  与 `EFI/APPLE/FIRMWARE/MBP114.fd`，没有 `EFI/BOOT`/OpenCore。
- FileVault Off；macOS SIP enabled；Linux 未启用 Secure Boot（Mac 不支持）。

## 采集与验证来源

- macOS 硬件：`scripts/macos/collect.sh` 输出（`hardware/summary.md`、`hardware/raw/`），2026-12-18。
- macOS 固件：`scripts/macos/extract-firmware.sh`（camera 判 none，已人工从 kext 解段复核）
  + 全量只读提取；详见 [firmware/README.md](firmware/README.md) 与
  [firmware/MACOS-ONLY.md](firmware/MACOS-ONLY.md)。
- Linux 验收：`scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd`；
  `verify.sh --model macbookpro11-5`（0 FAIL / 0 WARN）；结果见
  [`hardware/verify-2026-12-18.log`](hardware/verify-2026-12-18.log)、
  [`hardware/sleep-test-deep-2026-12-18.log`](hardware/sleep-test-deep-2026-12-18.log)、
  [`hardware/audio-loopback-2026-12-18.log`](hardware/audio-loopback-2026-12-18.log)、
  [`hardware/camera-test-2026-12-18.log`](hardware/camera-test-2026-12-18.log)、
  [`hardware/bluetooth-recover-2026-12-18.log`](hardware/bluetooth-recover-2026-12-18.log)。
- 其余需人工/物理验收的项目见 [compatibility.md](compatibility.md) §2.10。
