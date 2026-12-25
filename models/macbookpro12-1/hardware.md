# MacBookPro12,1 硬件实测

> macOS 采集：2026-12-17（macOS 12.7.6，21H1320）；原始输出在 `hardware/raw/`，摘要见 `hardware/summary.md`。
> Linux：2026-12-18 已安装 **CachyOS 7.3.9-1-cachyos + Pantheon**，完成 `bootstrap.sh --desktop pantheon --audio --power ppd --keyd`
> 与 `verify.sh`；下文标“实测”的 Linux 结论均为本次真机验证。序列号/UUID 已脱敏。
> **同型号第二台**（macOS 10.11.6）的采集摘要见
> [`hardware/summary-macos-10.11.6.md`](hardware/summary-macos-10.11.6.md)；2026-12-21 实装 CachyOS +
> Pantheon 的记录见 [`hardware/summary-linux-2026-12-21.md`](hardware/summary-linux-2026-12-21.md)。
> 本文件正文仍以第一台 Linux 实测为准。

## 概要

| 项目 | 值 |
|---|---|
| 机型 | MacBook Pro (Retina, 13-inch, Early 2015)，`MacBookPro12,1`（A1502） |
| 主板板号 | `Mac-E43C1C25D4880AD6` |
| System Firmware / SMC | `489.0.0.0.0` / `2.28f7` |
| T1 / T2 | 无 T1、无 T2（`SPiBridgeDataType` 为空；无 Touch Bar） |
| CPU | Intel Core i5-5257U（2C/4T，2.7 GHz，Broadwell，15 W） |
| GPU | Intel Iris Graphics 6100（`8086:162b`，1536 MB，无 dGPU） |
| 内存 | 8 GB LPDDR3（**板载不可升级**） |
| 屏幕 | 13.3" Retina 2560×1600（Color LCD）；`intel_backlight` max 1388 |
| 存储 | **APPLE SSD SM0128G** 128 GB，PCIe AHCI（`144d:a801`，**不是 NVMe**） |
| Wi-Fi | Broadcom BCM43602 `14e4:43ba`，3×3 802.11ac；macOS 固件 `7.77.111.1`；Linux 实测免板级 NVRAM 已连 5 GHz |
| Bluetooth | BCM20703A1，**USB**（`05ac:8290`）；macOS 固件 `v169 c4825`；Linux `btusb` + `apple-bt-recover` |
| 音频 | Cirrus Logic CS4208（`0x10134208`，SSID `0x106b7b00`），AppleHDA layout-id **123**（`0x7b`） |
| 摄像头 | FaceTime HD 720p，**BCM1570 PCIe**（`14e4:1570`）；`facetimehd 0.7.2` + 5.60.0 |
| 键盘/触控板 | **USB** `05ac:0273`：`bcm5974` + `hid_apple`（Linux 实测；**不是** `applespi`/SPI） |
| 电池 | Linux upower 健康度约 **82.3%**（`charge_full` 5,397,000 / 设计 6,559,000 µAh）；**98 循环**；测试时 Discharging/AC Off |
| 风扇 | **1 个**（applesmc + mbpfan；空闲约 1287 RPM） |
| Thunderbolt | 2× Thunderbolt 2（Thunderbolt Bus 固件 `27.1`；未接设备验证） |
| 读卡器 | 内置 SDXC（`05ac:8406`） |
| 磁盘/引导 | `sda1` 200M Apple EFI（保留）；`sda2` 29G APFS/macOS；`sda3` 8G swap；`sda4` **4G ESP `/boot`**；`sda5` 71.8G btrfs/CachyOS；Limine |
| macOS | 12.7.6 (21H1320)，卷名"未命名"，Boot Mode Normal；已保留 |
| Linux | CachyOS 7.3.9-1-cachyos，LightDM + Pantheon；`verify.sh` 0 FAIL |
| 安全状态 | FileVault **Off**；macOS SIP `Custom Configuration`（`csr-active-config=0x14`） |
| 端口（机身规格） | 2× Thunderbolt 2、2× USB 3.0、HDMI、SDXC、3.5 mm、MagSafe 2；**无 USB-C** |

## 2026-12-18 Linux 安装现状

- 双系统已建立：macOS 保留在 `sda2`；在 macOS 中缩小 APFS 后新建 **4 GB ESP `sda4`**（挂 `/boot`），
  Limine 为默认启动项，Limine 菜单中 macOS 仍可启动；原 Apple ESP `sda1`（200 MB）未动。
- CachyOS 根文件系统 btrfs（`@` 子卷），`/tmp` 已由 `redirect-tmp.sh` 重定向到 btrfs 的 `/@tmp`
  （`/var/tmp` 同一文件系统）；根分区当前约 15G 已用 / **57G 可用**，`/boot` 303M 已用。
- 内核：`linux-cachyos 7.3.9-1-cachyos`（运行中）；`linux-cachyos-lts 6.18.68-1-cachyos-lts` 作为回退。
- 桌面/服务：`lightdm` active，默认 target `graphical.target`；Pantheon、fcitx5、keyd、PPD、mbpfan、
  BlueZ、NetworkManager、systemd-resolved/timesyncd、thermald 均已安装并启用
  （thermald 于 2026-12-18 补启用；PPD + mbpfan + thermald 并行）。
- 项目栈：`bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 返回 **RC=0**；
  Spark Store、Wine 游戏（4 个前缀）、Windows 字体、macOS 壁纸、PWA 均已安装。
- `verify.sh --model macbookpro12-1`：**0 FAIL、0 WARN**（NTP/DNS、Wi-Fi、蓝牙、音频 codec、
  bcm5974、风扇、deep sleep、摄像头、固件加载逐一 PASS；NTP 刚开机时可能短暂显示“尚未同步”，约 1 分钟后通过）。
  完整输出（已脱敏 MAC）：[`hardware/verify-2026-12-18.log`](hardware/verify-2026-12-18.log)。
- `systemctl --failed`：0 个 failed unit。

## 各部件与 Linux 状态

| 部件 | 硬件/固件证据 | Linux 驱动与实测状态 |
|---|---|---|
| CPU / 调度 | i5-5257U，2C/4T | `intel_pstate`；PPD active + thermald active；⏳ TLP 未装 |
| 核显 | Iris 6100 `8086:162b` | `i915` 已加载；LightDM/Pantheon 可用；2560×1600 桌面体验/背光待人工确认；Vulkan 未测 |
| 屏幕/亮度 | 2560×1600，无 dGPU | `intel_backlight` 存在；⏳ |
| 存储 | Apple SSD SM0128G，PCIe AHCI `144d:a801` | `ahci`；btrfs；**不走 NVMe**，无需 NVMe D3cold 规则 |
| Wi-Fi | BCM43602 `14e4:43ba`；boardid **0x133**，boardrev **0x1315** | `brcmfmac`，**无板级 NVRAM 文件也可用**；实测 5 GHz 400/243 Mbit/s，signal -48 dBm；见 §1 |
| 蓝牙 | BCM20703A1，USB `05ac:8290` | 控制器可用；温重启曾遇 `BCM: Reset failed (-110)`，已用 `apple-bt-recover` 修复；见 §2 |
| 音频 | CS4208，SSID `106b:7b00`，layout-id 123 | 主线 `snd-hda-codec-cs420x`；440 Hz 回环通过；**100 Hz 低音回环弱/异常，woofer 未解决**；见 §3 |
| 摄像头 | BCM1570 `14e4:1570` | `facetimehd 0.7.2`；`/dev/video0`，1280×720 YUYV，v4l2 抓帧 1,843,200 B；见 §4 |
| 键盘 | USB `Apple Internal Keyboard / Trackpad`（ISO） | `bcm5974` + `hid_apple`；`applespi` 会加载但不绑定；**不要按 SPI 配**；见 §5 |
| 触控板 | Force Touch，USB | `bcm5974`；Force 压感不完整；触摸/点击可用；⏳ 多点手势 |
| 电池/温度 | SMC/bq20z45，98 循环 | `applesmc` + upower；温度/容量可读；AC 未接时 Discharging；⏳ 充电阈值 |
| 风扇 | 1 个 | `applesmc` + `mbpfan` active；空闲约 1287 RPM；待调曲线 |
| 睡眠 | deep S3 | **已选定 deep**；必须关 LID0 唤醒（否则入睡 8s 即醒）；RTC 2m6s 测试通过；见 §6 |
| 雷电 2 | 2 口，控制器固件 27.1 | `thunderbolt` 已加载；**未接设备/未测睡眠**；⏳ |
| 读卡器 | 05ac:8406 SDXC | 驱动支持；⏳ 插卡验证 |
| T2/T1 | 无 | 标准 Linux 栈 |

## 1. Wi-Fi（BCM43602）：本机不需要板级 NVRAM

- Linux `lspci -nnk`：`03:00.0 BCM43602 [14e4:43ba]`，`Kernel driver in use: brcmfmac`。
- 板级标识（macOS `ioreg`）：`boardid 0x133` / `boardrev 0x1315`。
- **实测**：`linux-firmware` 只有 `brcmfmac43602-pcie.bin` / `.ap.bin`，没有
  `brcmfmac43602-pcie.txt`；本机仍直接连上 **Home_5G（5745 MHz，802.11ac，40 MHz）**，
  `iw` 显示 400 Mbit/s rx / 162–270 Mbit/s tx，信号约 -48 dBm。`dmesg` 有
  `no clm_blob available` / `no txcap_blob available`，但 5 GHz 不受影响。
- 本机 Linux 固件版本：`BCM43602/1 wl0: Nov 10 2015 ... 7.35.177.61`；
  macOS 侧是 `7.77.111.1`（仅留档参考）。
- 项目 `MacBookPro13,2` 同芯片但 `boardid 0x157/boardrev 0x1108`，当时需要 kernel bug 193121 的
  NVRAM；**不要把这套 NVRAM 当成 12,1 的必需步骤**。本机没有 `brcmfmac43602-pcie.txt` 也工作。
- `iw reg get`：global `country CN`；未设置 `cfg80211.ieee80211_regdom` 参数。
- 仍应遵守：不要装 `broadcom-wl`。若以后 5 GHz/握手异常，再按旧文档的 NVRAM 路径排查。
- 睡眠后 5 GHz 仍连接（见 §6），不需要 s2idle reload hook。

## 2. 蓝牙（BCM20703A1，USB）：温重启 reset 超时

- 启动日志（2026-12-18 冷启动）：`Bluetooth: hci0: BCM: chip id 102 build 0729`、
  `product 05ac:8290`、`BCM20703A1 Generic USB UHE Apple 20Mhz fcbga_X87`，控制器正常。
- 一次温重启后出现：
  `Bluetooth: hci0: command 0x0c03 tx timeout` / `Bluetooth: hci0: BCM: Reset failed (-110)`，
  `bluetoothctl show` 报 `No default controller available`；`modprobe -r btusb` 不能恢复。
- **修复**：给该 USB 控制器所在 xHCI 端口断电再上电（`usb1-port3/disable` 1→0）；
  手工验证后 `hci0` 恢复，`bluetoothctl show` 出现控制器。项目新增：
  - `scripts/cachyos/install-apple-bt-recover.sh`
  - `/usr/local/lib/macbook-revived/apple-bt-recover`
  - `apple-bt-recover.service`（开机一次性检查）
  - `/usr/lib/systemd/system-sleep/apple-bt-recover`（resume 后重跑）
  对 `05ac:8290` / `05ac:8294` 生效，其它设备自动 no-op。
- 安装后经历温重启，控制器正常时服务自动 no-op；失败路径（端口断电）已手工验证。
- 无 `.hcd`：`linux-firmware` 没有 05ac:8290 的固件文件；macOS 的 `20703_8290.dfu` 不是 Linux 格式。
- 蓝牙配对/音频设备连接尚未做，待人工确认。

## 3. 音频（CS4208）：440 Hz 链路可用，低音单元仍待确认

- `dmesg`：`CS4208: picked fixup for codec SSID 106b:7b00`；
  `autoconfig ... line_outs=2 (0x12/0x13) type:speaker`，`hp_outs=1 (0x10)`；
  `snd_hda_codec_cs420x` 已加载，无第三方音频驱动。
- 控件：`Master`（当前约 63%）、`Speaker` 100%、`Bass Speaker` 100%、`Headphone` off、
  `Auto-Mute Mode` disabled、`Capture`/`Internal Mic Boost` 100%。
- **440 Hz 回环**（`Speaker`+`Bass Speaker` 都开，Master 80%，`speaker-test`/`aplay` →
  内置麦 `arecord`）：录音 RMS ≈ 1986/32768，440 Hz 分量显著，扬声器→麦克风链路通过。
- **100 Hz 低音测试**：录音 RMS 很高但频谱主要落在亚声频/低频噪声，100 Hz 分量弱且不稳定；
  不能证明 woofer 正常。与社区 `omacom/omarchy#12217` 的“woofer 静音”一致，**问题仍开放**。
  - `AUDIO_DRIVER` 保持空；**不要**安装 `macbook12-audio-driver`（只支持 MacBook9,1/10,1）。
- 耳机插拔/麦克风/外放物理听感待人工确认；当前只能证明 codec、混音和 440 Hz 链路。

## 4. 摄像头（BCM1570）

- `facetimehd-dkms 0.7.2` + `facetimehd-data 5.1.5769-2` 已安装；模块 `facetimehd` 加载。
- `/dev/video0`：`YUYV/YVYU 1280x720 @ 30fps`；`v4l2-ctl --stream-mmap --stream-count=1`
  抓帧 1,843,200 字节，Y 均值 62.9、标准差 37.1（非黑帧）。
- 模型 = `pantheon-camera-v4l2`，`CAMERA_IO_MODE="rw"`（与项目既有 BCM1570 组合一致）。
- 深度睡眠恢复后再次抓帧仍成功（2026-12-18）。

## 5. 键盘 / 触控板（USB，不是 applespi）

- Linux `lsusb`：`05ac:0273 Apple, Inc. Internal Keyboard/Trackpad (ISO)`；
  接口由 `usbhid` + `bcm5974` 驱动。
- `/proc/bus/input/devices`：`Apple Inc. Apple Internal Keyboard / Trackpad` 与 `bcm5974`；
  `applespi` 模块会自动加载但只打印 `spi-APP000D:00: USB interface already enabled`，不绑定设备。
- 因此本机不是 SPI/applespi 机型（**不要**照 13,2/14,1 的 applespi 配置或睡眠 hook）。
- 键盘 Fn 模式由 `hid_apple` 控制；当前保留默认（媒体键优先）。触控板用 `bcm5974` + libinput。

## 6. 睡眠：deep 可用，但必须关闭 LID0 唤醒

- 当前：`mem_sleep = s2idle [deep]`；cmdline 含 `mem_sleep_default=deep`（`set-mem-sleep.sh deep`）；
  `model.conf` 的 `SLEEP_MODE="deep"`、`SLEEP_HOOKS="0"`。
- **第一次（LID0 enabled）**：`PM: suspend entry (deep)` 14:36:35 → exit 14:36:43，仅 8 秒即醒，
  当时 RTC wakealarm 仍在未来；这是 12,1 已知的开盖立刻唤醒问题。
- **2026-12-18 15:01 复测（用户确认不操作）**：临时把 LID0 恢复为 enabled 后再次
  RTC +120s（设定 15:03:17），实际 `PM: suspend entry (deep)` 15:01:18 → exit 15:01:29，
  11 秒即醒；随后已恢复 LID0 disabled。复测仍支持“LID0 启用会立即唤醒”的判断。
- **关闭 LID0 后**（`lid0-wakeoff.service`；`LID0 S4 *disabled`）：
  RTC wakealarm +120s，`systemctl suspend`；
  `PM: suspend entry (deep)` 14:40:54 → `PM: suspend exit` 14:43:00（2m6s，单次、无重启）。
  - 唤醒后：Wi-Fi 5GHz 重连；蓝牙控制器 present；LightDM active；`/dev/video0`；`bcm5974`；
    `failed_units=0`；`apple-bt-recover` 的 resume hook 执行。
  - 电池读数异常：pre/post `ADP1_online=0`，`charge_now` 4,210,000→4,335,000 µAh、
    capacity 65→67；**不能用于耗电结论**（与其它机型 s2idle 记录类似的瞬态）。
- 代价：LID0 关闭后**开盖不会唤醒**，需要按电源键；USB 键鼠/网络等其余唤醒源未变。
- 未安装 brcmfmac/thunderbolt/applespi 睡眠 hook（`SLEEP_HOOKS=0`）；
  蓝牙恢复 hook 属于 `apple-bt-recover`。
- 合盖长睡眠、开盖唤醒、s2idle 对比未做。原始记录：
  [`hardware/sleep-test-deep-2026-12-18.log`](hardware/sleep-test-deep-2026-12-18.log)。

## 7. macOS 侧证据（采集时）

- **Wi-Fi**：`Card Type 0x14E4, 0x133`；固件 `7.77.111.1`；
  `ioreg` boardid `0x133` / boardrev `0x1315`；5 GHz 正常。
- **蓝牙**：`BCM_20703A1`，USB，`v169 c4825`；`BroadcomBluetooth20703USBTransport 9.0.0`。
- **音频**：layout-id 123，codec vendor `0x10134208`（CS4208），subsystem `0x106b7b00`；
  AppleHDA 340.2。
- **摄像头**：`14e4:1570`；`AppleCameraInterface 7.9.1` 仍有 `__DATA,ISP_FIRMWARE`，
  解出 5.60.0 / `240ef2e9…4330`。
- **键盘/触控板**：macOS `ioreg` 曾出现 `apple-spi-topcase`/AppleHSSPI 设备，但 Linux 侧
  `lsusb` 明确是 USB `05ac:0273` + `bcm5974`；本项目以 Linux 路径为准，不要把 macOS 的
  HSSPI 条目当作 applespi 证据。
- **电池**：macOS 97 循环（Linux 98）；Condition Normal；满充约 5.3–5.6 Ah。
- **磁盘/EFI**：macOS 原 ESP 209.7 MB（可用 ~174 MiB，只有 `EFI/APPLE`：`MBP121.fd`、
  `Firmware.scap`、无 OpenCore）；Linux 安装时另建 4 GB ESP，未格式化原 ESP。
- **安全**：SIP `Custom Configuration`；FileVault Off；NVRAM 有 Boot Camp 痕迹但盘上无 Windows 分区。

## 采集来源与验证

- macOS：`scripts/macos/collect.sh`（`hardware/summary.md`、`hardware/raw/`）；
  固件：`scripts/macos/extract-firmware.sh`（本次 camera 结论有误，已人工复核）+ 全量只读提取。
- Linux：2026-12-18 在 `mac@mb-pro-09.local` 执行 bootstrap/verify；详见
  [compatibility.md](compatibility.md) 与 [README.md](README.md)。
- 全量固件：`firmware/README.md`、`firmware/MACOS-ONLY.md`。
