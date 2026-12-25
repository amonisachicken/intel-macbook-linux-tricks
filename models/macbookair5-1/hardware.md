# MacBookAir5,1 硬件实测

> macOS 采集：2026-12-16，macOS 10.8.5 (12F45)，主机 `mb-air-11.local`（SSH，密码不入库）。
> Linux 安装/复测：2026-12-17，CachyOS **7.3.7-2-cachyos** + Pantheon Wayland，主机
> `mb-air-16.local`。
> 采集脚本：`scripts/macos/collect.sh`；全量固件快照里的 `info/` 另存于
> `firmware/macos-only/info/`。macOS 原始数据在 `hardware/raw/`（gitignore）；本文件已脱敏
> 序列号/UUID/MAC。

## 0. 机型识别

| 项目 | 值 |
|---|---|
| 机型标识 | `MacBookAir5,1` |
| 显示名（本项目登记） | MacBook Air (11-inch, Mid 2012) |
| 年份 | 2012 |
| macOS | 10.8.5 (12F45)，Mountain Lion（保留） |
| Linux | CachyOS 7.3.7-2-cachyos（LTS 6.18.66 已安装）；Pantheon Wayland + LightDM |
| 启动 | Limine（`BootCurrent=0001`）；`/boot` 在 sda7；macOS/Debian 条目保留 |
| Boot ROM / SMC | `429.0.0` / `2.4f19` |
| CPU | Intel Core i5-3317U @ 1.70 GHz，2C/4T（Ivy Bridge） |
| 内存 | 8 GB（板载） |
| GPU / 显存 | Intel HD Graphics 4000，macOS 报 512 MB |
| 屏幕 | 11.6"，1366×768 LCD |
| 存储 | `SAMSUNG MZNTN512HDJH-00000`，512.1 GB，**SATA** SSD |
| 电池 | SMP `bq20z451`，循环 53→55，满充 5,163 mAh（macOS）/ 3,933 mAh（Linux） |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353` |
| 蓝牙 | Broadcom **BCM20702A1**，USB `05ac:821f` |
| 音频 | Cirrus Logic **CS4206**，SSID `106b:5500`，layout-id 85 |
| 摄像头 | FaceTime HD，**UVC `05ac:8510`** |
| 雷电 | Thunderbolt 1（控制器固件 23.4） |
| T1 / T2 | 无 |
| 序列号 | `C02J****DRV6`（脱敏） |

## 1. 部件总表

| 部件 | macOS 采集 | Linux 实测（2026-12-17） |
|---|---|---|
| CPU | i5-3317U，2C/4T，1.7 GHz | ✅ `intel_pstate` / schedutil |
| 内存 | 8 GB | ✅ 7.7 GiB；另有 16 GB swap + 7.7 GB zram |
| GPU | Intel HD Graphics 4000 | ✅ `i915`；Pantheon Wayland 会话正常 |
| 屏幕 | 11.6"，1366×768 | ✅ i915；亮度和 Fn 键未逐项测 |
| 存储 | Samsung 512 GB **SATA** SSD | ✅ `ahci`；CachyOS 在 sda8/sda9 |
| Wi-Fi | BCM43224 `14e4:4353`，802.11 a/b/g/n | ✅ 驱动 **`wl`**；`wlan0` 已连接 Home_5G（5 GHz） |
| 蓝牙 | BCM20702A1 USB `05ac:821f` | ✅ `btusb`，`hci0`，扫描到 BLE 设备 |
| 音频 | CS4206，layout-id 85 | ✅ `snd-hda-codec-cs420x`；440 Hz 回环 |
| 键盘/触控板 | USB `05ac:0249` | ✅ USB HID + `hid_apple` / `bcm5974` |
| 摄像头 | UVC `05ac:8510` | ✅ `uvcvideo`；mmap 成功，rw 失败 |
| 电池/风扇 | SMC / `bq20z451` | ✅ `applesmc` + `mbpfan`；循环 55，容量 78.66% |
| 睡眠 | s2idle / deep S3 | ✅ s2idle 研究 4m44s；deep 长睡眠 3h32m42s；电量数据异常，未作功耗结论 |
| 雷电 1 | 控制器固件 23.4 | ❓ 未接设备、未测 |
| Vulkan | Intel HD 4000 | ⚠️ Mesa 报 Ivy Bridge 支持不完整；不装水果忍者 |
| 以太网 | 无内置；USB AX88179B | ✅ USB 网卡 `enp0s20u2c2` 联网 |
| SD 读卡器 | 无（11" 款没有 SD 槽） | — |
| T1/T2 | 无 | ✅ 标准 Linux 栈 |

## 2. 逐项证据

### 2.1 机型 / 固件版本

```text
Model Name:        MacBook Air
Model Identifier:  MacBookAir5,1
Processor Name:    Intel Core i5
Processor Speed:   1.7 GHz
Memory:            8 GB
Boot ROM Version:  429.0.0
SMC Version:       2.4f19
```

- macOS **10.8.5 (12F45)**，Darwin 12.5.0；SIP 尚未引入（10.11 才有）。
- Linux：`uname -r` = `7.3.7-2-cachyos`；`/etc/os-release` = CachyOS；当前默认启动项是
  Limine（`efibootmgr` 的 `Boot0001`），同时保留 Debian、Mac OS X、Recovery 条目。
- Boot ROM / SMC 为 Apple 2012 年固件；对应更新胶囊已备份（见
  [`firmware/README.md`](firmware/README.md)）。实际 SPI Flash 中的 Boot ROM 本体不能从用户态提取。

### 2.2 CPU / GPU / 屏幕

```text
CPU: Intel(R) Core(TM) i5-3317U CPU @ 1.70GHz
GPU: Intel HD Graphics 4000 (0x8086:0x0166)，VRAM 512 MB
Display: LCD 1366 x 768，Built-In，DisplayPort
```

- 2 核 4 线程，8 GB 板载内存；无独立显卡。
- Linux 实测：`i915` 已加载，Pantheon Wayland（gala）会话已在 tty/7 登录。
  睡眠：s2idle 研究测试后已切回 deep（`s2idle [deep]`）；deep 长睡眠已通过，Limine 已写 `mem_sleep_default=deep`。
- 2.5D/3D 加速可用；**Vulkan 支持不完整**（见 §2.12）。
- GPU VBIOS 在 EFI 固件里，没有独立文件可抄。

### 2.3 Wi-Fi（BCM43224 / `14e4:4353`）

macOS：

```text
Card Type: AirPort Extreme  (0x14E4, 0xE9)
Firmware Version: Broadcom BCM43xx 1.0 (5.106.98.100.17)
Supported PHY Modes: 802.11 a/b/g/n
IO80211 Family: 5.3 (530.5)
PCI IOName: pci14e4,4353
```

- PCI 设备是 `14e4:4353` = **Broadcom BCM43224**（芯片不是 BCM4331，也不是 BCM4360）。
- macOS 用 `AirPortBrcm4331.kext`（`com.apple.driver.AirPort.Brcm4331` 6.1.5）匹配
  `pci14e4,4353`；固件内嵌在该 kext 二进制里。`AppleAirPortBrcm43224.kext` 是匹配其它 PCI ID
  的另一个插件，本机不匹配。已随 `/System/Library/Extensions` 全量备份。

Linux 实测：

```text
02:00.0 Network controller: Broadcom BCM43224 802.11a/b/g/n [14e4:4353]
    Kernel driver in use: wl
    Kernel modules: bcma, wl
dmesg: wl: loading out-of-tree module ... module license taints kernel
       wlan0: Broadcom BCM4353 802.11 Hybrid Wireless Controller 6.30.223.271
```

- CachyOS 安装器/chwd 安装了 **`broadcom-wl-dkms 6.30.223.271-50`** 与
  `linux-firmware-broadcom`，并写入 `/etc/modprobe.d/01-chwd-net-blacklist.conf` 禁用
  `brcmsmac`/`bcma`/`b43`/`ssb`；`wl` 已在 7.3.7-2-cachyos 与 6.18.66 LTS 上通过 DKMS 编译。
- `wlan0` 已连接 **Home_5G**（5 GHz / 5745 MHz）；用户完成连接后 SSH 也走 Wi-Fi。
  扫描可看到 `Home`、`Home_5G` 等 AP。
- 不依赖 macOS 固件。主线 `bcma` + `brcmsmac` + `linux-firmware` 的
  `bcm43xx-0.fw`/`bcm43xx_hdr-0.fw` 是另一条路，但目前被黑名单禁用；没有重新验证前不要切换。
- **不要**把 macOS 的 `AirPortBrcm4331`/`AppleAirPortBrcm43224` kext 或任何 Wi-Fi blob 拷进
  `/lib/firmware`。

### 2.4 蓝牙（BCM20702A1，USB）

macOS：

```text
Chipset: 20702A1
Firmware Version: v156 c5917
Transport: USB
USB: Broadcom Corp. BRCM20702 Hub (0a5c:4500) → Apple Bluetooth USB Host Controller (05ac:821f)
```

- 这是 USB 蓝牙，不是 2016/2017 Pro 的 UART/`8250_dw` 路线。
- macOS 10.8.5 没有 `/usr/share/firmware/bluetooth/`；固件以 `.dfu` 形式在
  `IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext/Contents/Resources/`
  中（19 个 `.dfu`，含本机的 `20702_821F.dfu`）。
- Linux 实测：`btusb` 加载，`hci0` 存在，`bluetoothctl show` 显示 `Powered: yes`，
  `scan on` 能看到 BLE 设备。没有看到 `.hcd` 加载失败，**未安装** `broadcom-bt-firmware`。
- `.dfu` 不是 Linux `.hcd`，不要改名；如果以后 dmesg 明确请求
  `BCM20702A1-05ac-821f.hcd`，再补 `broadcom-bt-firmware`（AUR）。

### 2.5 音频（CS4206）

```text
IOHDACodecVendorID: 269697542 = 0x10134206      → Cirrus Logic CS4206
IOHDACodecFunctionSubsystemID: 275469568 = 0x106b5500
layout-id = 0x55 = 85
Audio ID: 85
Built-in Microphone / Built-in Output（内置），Headphone / External Microphone 组合口，HDMI 输出
```

- macOS `AppleHDA.kext` 的 10.8.5 版本带 layout 0–99 等；本机对应 `layout85.xml`
  （解压后在 `firmware/macos-only/applehda/layout85.xml`，哈希见 `firmware/README.md`）。
- Linux 实测：`/proc/asound/cards` 为 HDA Intel PCH；codec 枚举为
  **Cirrus Logic CS4206** 与 Intel PantherPoint HDMI。`snd-hda-codec-cs420x` 为主线索，
  没有安装任何第三方音频驱动。
- 回环测试：播放 440 Hz（`speaker-test -D plughw:CARD=PCH,DEV=0 -c2 -twav -l1 -t sine -f 440`）
  同时用内置麦 `arecord` 录 4 秒（48 kHz / S16_LE / mono）；录音中 440 Hz 分量约
  1014/32768、RMS 约 643/32768，`Master` 72%、`Capture` 100%——扬声器+内置麦链路可用。
- 耳机/麦克风组合口切换、外接耳机麦克风未逐项测试。

### 2.6 键盘 / 触控板（USB）

```text
Apple Internal Keyboard / Trackpad
USB 05ac:0249 (v2.19)，位于 BRCM20702 Hub / SMSC Hub 下
```

- 本机是 **USB** 键盘/触控板（USB HID + `bcm5974`），不是 2013+ 的 applespi/SPI。
- Linux 实测：`/proc/bus/input/devices` 显示 `Apple Inc. Apple Internal Keyboard / Trackpad`
  与 `bcm5974`；Pantheon 图形会话正常登录使用。不要套用 `applespi` 的
  `modules-load.d` 或睡眠 hook。
- F1–F12 行为可调 `hid_apple` 的 `fnmode`；目前未改，保留默认。

### 2.7 摄像头（UVC）

```text
FaceTime HD Camera (Built-in)
USB VendorID 0x05ac / ProductID 0x8510
Model ID: UVC Camera VendorID_1452 ProductID_34064
Unique ID: 0x1a11000005ac8510
```

- 这是 USB UVC 摄像头，**不是** BCM1570（PCI `14e4:1570`）；macOS 的
  `AppleCameraInterface.kext` 不服务本机。
- Linux 实测：`v4l2-ctl --list-devices` 显示
  `FaceTime HD Camera (Built-in): /dev/video0 /dev/video1 /dev/media0`。
- 设备支持 YUYV（最高 1280×720@10）与 MJPG（如 960×544@30）等；GStreamer
  `v4l2src io-mode=mmap` 抓帧成功（640×480 与 1280×720 都试过）；**`io-mode=rw` 失败**，
  报 `streaming stopped, reason not-negotiated (-4)`。因此 Camera 使用
  `pantheon-camera-v4l2` + `CAMERA_IO_MODE=mmap`。
- 测试帧在当前环境下偏暗（非全黑，画面底部可见光源）；成像质量/曝光需在明亮环境物理确认。
- 摄像头固件在设备内，磁盘上没有独立文件可提取；无需 facetimehd/ISP 固件。

### 2.8 存储 / 磁盘布局（Linux 安装后）

```text
Media Name: SAMSUNG MZNTN512HDJH-00000 Media
Protocol: SATA
Total Size: 512.1 GB (512,110,190,592 字节；1,000,215,216 个 512B 扇区)
```

Linux `lsblk`（2026-12-17）：

| 分区 | 大小 | 内容 |
|---|---|---|
| `sda1` | 200 MB | Apple EFI（含 `EFI/APPLE`、Debian shim 等；未挂载） |
| `sda2` | 29.8 GB | macOS 10.8.5 HFS+（保留） |
| `sda3` | 619.9 MB | macOS Recovery HD |
| `sda4` | 512 MB | 一个未挂载的 vfat ESP |
| `sda5` | 64 GB | Debian root（ext4，保留） |
| `sda6` | 16 GB | swap（`SWP`）；另有 zram0 7.7 GB |
| `sda7` | 4 GB | **ESP2 `/boot`**（vfat；Limine，当前默认启动项） |
| `sda8` | 100 GB | btrfs `CACHY_ROOT`；`/`（含 `/var/tmp` 的 `@tmp`） |
| `sda9` | 262 GB | btrfs `CACHY_HOME`；`/home` |

- 这是 **SATA** Apple SSD，Linux 用 `ahci`，不是 NVMe；没有 `t302`/ANS2 控制器。
- SSD 控制器固件在盘内，无法从 macOS 用户态提取。
- `/tmp` 已 bind 到 `/var/tmp`（sda8），重启后 `findmnt /tmp` 显示 btrfs；根分区已用约 13 GB，
  `/home` 约 1.8 GB。
- `efibootmgr` 中保留 Debian、Limine、Mac OS X、Recovery 条目；本次没有改启动顺序，
  也没有擦除 Debian/macOS 分区。macOS 未在本次启动验证。

### 2.9 电池 / 电源

```text
Device Name: bq20z451（SMP）
Firmware Version: 406
Cycle Count: 53（macOS）→ 55（Linux）
Condition: Normal
Full Charge Capacity: 5163 mAh（macOS）
```

- Linux：`upower` 显示 `energy-full: 29.8908 Wh`、`energy-full-design: 38 Wh`、
  `capacity: 78.66%`、`charge-cycles: 55`；`/sys/class/power_supply/BAT0/charge_full`
  为 3,933,000 µAh，设计 5,000,000 µAh。测试时约 50% 电量、discharging。
- SMC 管电池/温度/风扇；Linux 用 `applesmc` + `mbpfan`。电量计固件版本 406 在电池芯片内，
  不能从 macOS 提取，无独立文件。
- 电源适配器为 MagSafe 2；本次测试时未接/未记录 AC 状态。

### 2.10 雷电

```text
Thunderbolt Bus:
  Vendor Name: Apple Inc.
  Device Name: MacBook Air
  Firmware Version: 23.4
  Link Controller Firmware Version: 0.12.3
  Port Status: No device connected
```

- Thunderbolt 1 控制器；控制器固件本体在芯片里，磁盘上没有独立文件。
- Linux 侧有内核 `thunderbolt` 栈，但本次未接设备、未测热插拔/睡眠恢复。

### 2.11 风扇 / 温度

- `mbpfan` 服务 `active`；`sensors` 可见 `Core 0` 温度与
  `/sys/devices/platform/applesmc.768/hwmon/hwmon3/fan1_input` = 2281 RPM（2026-12-17 采集）。
- 温度约 51–71 °C；曲线为项目默认 55/72/85 °C。

### 2.12 Vulkan 与 Wine 游戏

- 核显 Intel HD 4000（Gen 7）的 Vulkan 支持不完整：Mesa 在 GStreamer/Wine 启动时打印
  `MESA-INTEL: warning: Ivy Bridge Vulkan support is incomplete`。用户明确要求**不安装水果忍者**。
- `model.conf` 设 `WINE_GAMES="pvz angrybirds angrybirds-seasons"`；本次实际安装了
  `~/.wine-pvz`、`~/.wine-angrybirds`、`~/.wine-angrybirds-seasons` 与
  `~/.wine-win7games`。**没有** `~/.wine-fruitninja`、`~/.local/bin/fruitninja` 或水果忍者菜单项。
- 其他 Wine 游戏只验证了前缀/启动器；未在 Pantheon 里逐个试玩。

### 2.13 睡眠（s2idle 研究与 deep S3 长睡眠）

- 2026-12-17：运行时临时设 `mem_sleep=s2idle`，RTC wakealarm +300s 后 `systemctl suspend`。
  `PM: suspend entry (s2idle)` 16:50:32 → `PM: suspend exit` 16:55:16（4m44s，单次、无重启），
  唤醒后 Wi-Fi（Home_5G，5 GHz）、LightDM/Pantheon 会话、蓝牙 `hci0`、CS4206/HDMI 音频、
  `/dev/video0`、`bcm5974`、`wl` 均恢复，`systemctl --failed` 为空。
- 测试时 AC 在线（充电中），电池 46%→50%，不能用于掉电/功率对比。
- 测试后已切回 `deep`（S3）：当前运行时 `[deep]`，`set-mem-sleep.sh deep` 已写
  `/etc/default/limine` 与 `/boot/limine.conf` 的 `mem_sleep_default=deep`；已重启验证，
  当前 `/proc/cmdline` 含 `mem_sleep_default=deep`。`model.conf` 设 `SLEEP_MODE="deep"`。
- **deep S3 长睡眠（2026-12-17，通过）**：合盖 `Lid closed` 17:04:09 → 开盖 `Lid opened` 20:36:52，
  `PM: suspend entry (deep)` 17:04:10 → `PM: suspend exit` 20:36:52，共 **3h32m42s**；
  唤醒后 LightDM/Pantheon、Wi-Fi、`hci0`、CS4206/HDMI 音频、`/dev/video0`、`bcm5974`、`wl` 恢复，
  `failed_units=0`。**电量异常**：pre/post `ADP1_online=0`，但 `charge_now`
  2,814,000→3,033,000 µAh（capacity 57→61），不能作为耗电结论。
- 原始记录：[`hardware/sleep-test-s2idle-2026-12-17.log`](hardware/sleep-test-s2idle-2026-12-17.log)、
  [`hardware/sleep-test-deep-2026-12-17.log`](hardware/sleep-test-deep-2026-12-17.log)。

### 2.14 其它

- **T1/T2**：无。`system_profiler SPiBridgeDataType` 无 Apple T1/T2；PCI 无 `106b:180[123]`。
- **以太网**：11" 款无内置以太网口；本次通过 USB ASIX AX88179B（`0b95:1790`）联网，
  接口 `enp0s20u2c2`。
- **SD 卡**：11" 款没有 SD 卡槽；PCI/IOUSB 均未发现读卡器。
- **环境光传感器/键盘背光**：由 SMC/键盘控制；未采集到独立固件。
- **屏幕亮度/背光**：由 Intel GPU/i915 控制，无独立固件。

## 3. 采集原始数据

- `hardware/summary.md`：`collect.sh` 生成的摘要（序列号已脱敏）。
- `hardware/raw/`：`system_profiler`/`ioreg`/`kextstat`/`nvram`/`pmset` 等原始输出
  （被 `.gitignore` 排除；含序列号、UUID、MAC 等，勿外传）。
- `firmware/macos-only/info/`：全量固件备份时另采的 25 个信息快照（含 10.8 系统才有的
  `ioreg` 原始树、`ifconfig`、`pmset -g therm` 等）。

## 4. 待确认

- 5 GHz/802.11n 吞吐（已连接 Home_5G / 5745 MHz，未做吞吐测量）。
- deep S3 掉电数据需受控重测（本次 pre/post AC=0 但 charge_now 升高；s2idle/deep 功能均已测）。
- 耳机/麦克风组合口、雷电 1 外设、屏幕亮度键、键盘背光、触控板手势。
- 从固件/Limine 菜单启动 macOS 10.8.5 与 Debian（本次未切换启动）。
- 其它 Wine 游戏实际启动与显示（PvZ/愤怒的小鸟/季节版）。
