# MacBookAir4,2 硬件实测

> macOS 采集：2026-12-19，OS X 10.8.5 (12F45)，经 SSH 只读采集（主机名与密码不入库）。
> **2026-12-21 已实装 CachyOS 7.3.9**；Linux 实测见 §4，§2 中标注“预期”的段落是安装前推断/排障笔记。
> 采集脚本：`scripts/macos/collect.sh`；全量固件 dump 的 `info/` 另存于
> `firmware/macos-only/info/`。macOS 原始数据在 `hardware/raw/`（gitignore）；本文件已脱敏
> 序列号/UUID/MAC。

## 0. 机型识别

| 项目 | 值 |
|---|---|
| 机型标识 | `MacBookAir4,2` |
| 显示名（本项目登记） | MacBook Air (13-inch, Mid 2011) |
| 年份 | 2011 |
| macOS | 10.8.5 (12F45)，Mountain Lion |
| Linux | **CachyOS 7.3.9（2026-12-21 实装）** |
| Boot ROM / SMC | `135.0.0` / `1.73f66` |
| CPU | Intel Core i5-2557M @ 1.70 GHz，2C/4T（Sandy Bridge） |
| 内存 | 4 GB（板载） |
| GPU / 显存 | Intel HD Graphics 3000（`8086:0116`），macOS 报 384 MB |
| 屏幕 | 13.3"，1440×900 LCD |
| 存储 | `APPLE SSD SM256C`，256 GB，**SATA** SSD |
| 电池 | SMP `bq20z451`，设计 6700 mAh / 满充 4816 mAh，循环 473，Service Battery |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353` |
| 蓝牙 | Broadcom **BCM20702A1**，USB `05ac:821f` |
| 音频 | Cirrus Logic **CS4206**，SSID `106b:5b00`，layout-id 91 |
| 摄像头 | FaceTime HD，**UVC `05ac:850a`** |
| 键盘 / 触控板 | USB `05ac:024c` |
| 雷电 | Thunderbolt 1，控制器固件 8.1 |
| SD 读卡器 | 内置，USB `05ac:8404` |
| 以太网 | 无内置 |
| T1 / T2 | 无 |
| 启动卷 | `Hackintosh HD`（HFS+）；EFI 只有通用 `Firmware.scap` |

## 1. 部件总表

| 部件 | macOS 采集 | Linux 实测（2026-12-21） |
|---|---|---|
| CPU | i5-2557M，2C/4T，1.7 GHz | CachyOS 7.3.9；ppd；未单独调 `intel_pstate` |
| 内存 | 4 GB | 4 GB + 12.8 GB swap；`/tmp` bind 到 `/var/tmp` |
| GPU | Intel HD Graphics 3000 | `i915` + Pantheon Wayland；无完整 Vulkan |
| 屏幕 | 13.3"，1440×900 | `i915`；亮度/Fn 未单独确认 |
| 存储 | Apple 256 GB **SATA** SSD | `ahci`/SATA |
| Wi-Fi | BCM43224 `14e4:4353` | `broadcom-wl-dkms 6.30.223.271-50` + `01-chwd-net-blacklist.conf`；`wl` 已加载；用户连接 `Home_5G`（凭据不记录）；长睡眠期间 `wlan0` unmanaged；per-link DNS 已锁 |
| 蓝牙 | BCM20702A1 USB `05ac:821f` | `btusb`，`hci0`，`bluetooth.service` active；未配对 |
| 音频 | CS4206，SSID `106b:5b00`，layout 91 | CS4206 + HDMI codec 已枚举；`speaker-test` 已跑；物理听感未确认 |
| 键盘/触控板 | USB `05ac:024c` | `hid_apple` + `bcm5974`（verify PASS） |
| 摄像头 | UVC `05ac:850a` | `uvcvideo`；`pantheon-camera-v4l2 9.0.0-3`（x86-64-v2）；用户确认画面正常 |
| 电池/风扇 | SMC / `bq20z451` | `applesmc` + `mbpfan` active；电池容量约 74%，循环 473 |
| 睡眠 | s2idle / deep S3 | deep S3 三次通过（含 13h17m 长睡眠）并持久化；s2idle 未测 |
| 雷电 1 | 控制器固件 8.1 | 未接外设、未测 |
| SD 读卡器 | USB `05ac:8404` | 未测 |
| 以太网 | 无内置 | 无内置；USB AX88179 有线用于安装/管理 |
| Vulkan | Intel HD 3000 | 无完整 Vulkan；`WINE_GAMES` 排除水果忍者 |
| T1/T2 | 无 | 标准 Linux 栈 |

## 2. 逐项证据

### 2.1 机型 / 固件版本

```text
Model Name:        MacBook Air
Model Identifier:  MacBookAir4,2
Processor Name:    Intel Core i5
Processor Speed:   1.7 GHz
Memory:            4 GB
Boot ROM Version:  135.0.0
SMC Version:       1.73f66
```

- OS X **10.8.5 (12F45)**，Darwin 12.5.0。10.8.5 没有 SIP、也没有现代
  `/usr/share/firmware` / `/usr/standalone/firmware` 布局。
- 启动卷名 `Hackintosh HD`，HFS+；EFI 分区只有一个 `EFI/APPLE/EXTENSIONS/Firmware.scap`，
  没有 `EFI/APPLE/FIRMWARE/` 下的机型专属载荷，也没有 `CACHES/`。这台机器的 macOS 安装
  可能经过重装/改写，但不影响已确认的机型与硬件识别。
- 13 英寸 Mid 2011 的官方标识确实是 `MacBookAir4,2`（11 英寸是 `4,1`）；本机电池设计容量
  6700 mAh、面板 13.3" 1440×900 均与 13 英寸一致。

### 2.2 CPU / GPU / 屏幕

```text
CPU: Intel(R) Core(TM) i5-2557M CPU @ 1.70GHz，2 核 4 线程，3 MB L3
GPU: Intel HD Graphics 3000 (0x8086:0x0116)，VRAM 384 MB
Display: Color LCD，1440 x 900，Built-In，DisplayPort
EDID Product: LP133WP1-TJA3
```

- 4 GB 板载内存，无独立显卡。
- 无完整 Vulkan：`WINE_GAMES` 只用 `pvz angrybirds angrybirds-seasons`，不装水果忍者。
- GPU VBIOS 在 EFI 固件内，无独立文件可抄。

### 2.3 Wi-Fi（BCM43224 / `14e4:4353`）

macOS：

```text
Card Type: AirPort Extreme  (0x14E4, 0xE9)
Firmware Version: Broadcom BCM43xx 1.0 (5.106.98.100.17)
Supported PHY Modes: 802.11 a/b/g/n
Kext: com.apple.driver.AirPort.Brcm4331 (615.20.17)
PCI IOName: pci14e4,4353
```

- 与 Air5,1 相同的 BCM43224；当前连接 Home_5G（5 GHz / 149 信道，802.11n，243 Mbit/s）。
- macOS 用 `AirPortBrcm4331` 驱动，本机 Wi-Fi 固件内嵌在该 kext 二进制中；已随全量备份保存。
- Linux 侧预期由 CachyOS 安装器/chwd 选择 `broadcom-wl-dkms`（`wl`）。Air5,1 的实测是
  `wl` + `/etc/modprobe.d/01-chwd-net-blacklist.conf` 禁用 `brcmsmac`/`bcma`/`b43`/`ssb`；
  本机**尚未验证**，不要把 Air5,1 的结果直接当成本机结果。
- **不要**把 macOS 的 `AirPortBrcm4331`/`AppleAirPortBrcm43224` kext 或任何 Wi-Fi blob
  拷进 Linux `/lib/firmware`。

### 2.4 蓝牙（BCM20702A1，USB）

```text
Chipset: 20702A1
Firmware Version: v156 c5917
USB: Broadcom BRCM20702 Hub (0a5c:4500) → Apple Bluetooth USB Host Controller (05ac:821f)
Kext: IOBluetoothFamily 4.1.7f4 / BroadcomBluetoothHostControllerUSBTransport
```

- 这是 USB 蓝牙，不是 2016/2017 Pro 的 UART/`8250_dw` 路线。
- macOS 10.8.5 固件以 `.dfu` 形式在 `IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext`
  内（含 `20702_821F.dfu`）；`.dfu` 不是 Linux `.hcd`，不要改名使用。
- Linux 预期 `btusb` + `hci0`；若 dmesg 明确请求
  `BCM20702A1-05ac-821f.hcd`，再补 `broadcom-bt-firmware`。

### 2.5 音频（CS4206，layout 91）

```text
IOHDACodecVendorID: 269697542 = 0x10134206           → Cirrus Logic CS4206
IOHDACodecFunctionSubsystemID: 275471104 = 0x106b5b00
layout-id = 0x5b = 91
AppleHDA 2.4.7fc4；Audio ID 91
内置麦克风 / 内置扬声器；耳机+麦克风组合口；HDMI 输出
```

- 本机 layout-id 是 **91**，与 Air5,1 的 85 不同；`applehda/layout91.xml` 已随备份保存。
- Linux 预期主线 `snd-hda-codec-cs420x`，不需要 out-of-tree 音频驱动；**尚未验证**。
- `layout91.xml` / `Platforms.xml` 仅作排障参考，不要放进 `/lib/firmware`。

### 2.6 键盘 / 触控板

- USB `05ac:024c`（Apple Internal Keyboard / Trackpad，版本 2.09）；macOS 用
  `AppleUSBMultitouch`。
- Linux 预期 `hid_apple` + `bcm5974`；**不是** applespi/SPI，不要照搬 Pro14,1 或 T2 配置。
- F1–F12 若需切功能键，按 `hid_apple` 的 `fnmode` 配置，不要写 `options applespi`。

### 2.7 摄像头

```text
FaceTime Camera (Built-in):
  Model ID: UVC Camera VendorID_1452 ProductID_34058
  USB: 05ac:850a，Version 6.46
```

- USB UVC，`uvcvideo` 开箱；没有 BCM1570，不要装 `facetimehd`。
- Camera 应用预期用 `pantheon-camera-v4l2`；`CAMERA_IO_MODE` 暂按同代 UVC 预置 `mmap`，
  Linux 安装后需实测确认，若支持也可改回 `rw`。

### 2.8 存储与分区（最终）

- 盘型号 `APPLE SSD SM256C`，256 GB，**SATA**；没有 NVMe/t302 控制器。
- 最终分区：

```text
sda1   200 MB   EFI (Debian shim，保留)
sda2   27.5 GB  macOS 10.8.5 (Hackintosh HD，保留)
sda3   620 MB   macOS Recovery (保留)
sda4   512 MB   vfat 空分区 (未动)
sda5   32 GB    Debian 13 (保留)
sda6   4 GB     vfat /boot (Limine, ESP2)
sda7   156.3 GB btrfs @/@root/@srv/@cache/@tmp/@log/@home
sda8   12.8 GB  swap
```

- macOS 与 Debian 均在；`sda4` 未动。`/boot/limine.conf` 顶层 `/CachyOS Linux (direct)`
  默认，`mem_sleep_default=deep`。
- 本机 EFI 原仅 209.7 MB；保留 macOS 通用 `Firmware.scap`；没有往 `sda1` 塞 Limine。

### 2.9 电池 / 风扇 / 雷电 / SD

```text
Battery: SMP bq20z451，DesignCapacity 6700 mAh，MaxCapacity 4816 mAh
CycleCount: 473；macOS Condition: Service Battery
Firmware Version: 406
Thunderbolt Bus: Firmware 8.1；Port Micro Firmware 2.1.3；无设备连接
SD card reader: USB 05ac:8404
```

- 电池健康差（约 72% 设计容量、473 循环、Service Battery）；运行 Linux 后建议记录
  `charge_full` / `charge_full_design` 并考虑更换。
- 风扇由 SMC 管理，预期 `mbpfan`；无独立固件。
- Thunderbolt 1 控制器固件只在系统里报版本，磁盘上没有独立文件。

## 3. 原始数据

- `hardware/raw/`（gitignore）：`collect.sh` 的 33 个原始文件。
- `firmware/macos-only/info/`（gitignore）：全量 dump 附带的 25 个 `system_profiler` /
  `ioreg` / `kextstat` / `nvram` / `pmset` 快照。


## 4. Linux 实装实测（2026-12-21）

- CachyOS 7.3.9-1-cachyos / 6.18.68-1-cachyos-lts；Limine direct；SSH key + UFW 仅 LAN/管理。
- 硬件：`wl`/BCM43224、`btusb`/hci0、CS4206+HDMI、`bcm5974`、UVC 摄像头、`mbpfan`、
  `i915` + Pantheon Wayland。`verify.sh` 重启后无 FAIL（相机 ISA、deep、DNS 均通过）。
  WorkBuddy 5.11.8、AI 桌面、Win7/Wine 3 款、PWA、相机 v4l2 9.0.0-3。
- 睡眠：deep S3 三次（AC 8m17s；电池 4m22s；长睡眠 13h17m34s，电池 71%→57%）通过；
  电池 pre/post 正常下降，无 Air5,1 式倒增；`mem_sleep_default=deep` 已写入并重启验证。
- DNS：`resolvectl dns` 仅 Global `180.76.76.76 8.8.8.8`；NetworkManager 连接
  `ignore-auto-dns=yes`；dispatcher 处理新连接；verify 检查无链路 DNS。
- Wi-Fi 已由用户连接 `Home_5G`（凭据不记录）；未测：蓝牙配对、音频物理听感、SD/雷电、
  s2idle、Wi-Fi 睡眠后恢复。
