# MacBook10,1 硬件实测

> 数据来源：
> - Omarchy（Arch 系，内核 `7.3.6-11-omarchy`）实机，2026-12-05，原始输出在 `hardware/raw/`
> - macOS Mojave 10.14.6 (18G103) 实机，2026-12-06，原始输出在 `hardware/raw/mojave/`
> - 同型号第二台（i7-7Y75）macOS 12.7.6 (21H1320) 实机，2026-12-15，原始输出在 `firmware/macos-only/macos-12.7.6/info/`
> - 同型号第三台（i5-7Y54）macOS 10.15.7 (19H15) 实机，2026-12-19，原始输出在 `hardware/raw/catalina/`
>
> 序列号等已在文档中脱敏。

## 概要（第一台，m3-7Y32，macOS 10.14.6 采集基线；后续升级 Ventura）

| 项目 | 值 |
|---|---|
| 机型 | MacBook (12-inch, 2017)，`MacBook10,1` |
| 主板 | `Mac-EE2EBD4B90B839A8` |
| Boot ROM / SMC | `451.140.1.0.0` / `2.42f13` |
| CPU | Intel Core m3-7Y32（2C/4T，1.1 GHz 起；macOS 报 1.2 GHz） |
| GPU | Intel HD Graphics 615（`8086:591e`） |
| 内存 | 8 GB LPDDR3（Linux `free` 显示 7.6 GiB） |
| 屏幕 | 12" 2304×1440 Retina |
| 存储 | **APPLE SSD AP0256J** 251 GB NVMe（Apple 主控，非第三方盘） |
| Wi-Fi | Broadcom BCM4350 `14e4:43a3`（Linux `brcmfmac` / macOS AirPortBrcmNIC） |
| 蓝牙 | BCM4350，UART；芯片内置 ROM |
| 音频 | Cirrus Logic CS4208（`0x10134208`，subsystem `0x106b6600`），AppleHDA layout-id **102** |
| 摄像头 | Broadcom BCM1570 `14e4:1570`（FaceTime HD） |
| 键盘/触控板 | Apple SPI（`AppleHSSPI*` / Linux `applespi`） |
| 电池 | 设计 5550 mAh；macOS 满充 4879 mAh，429 循环，Condition Normal |
| 风扇 | **无**（fanless） |
| T2 | 无 |
| EFI 分区 | **314.6 MB**，当前空闲 **283 MiB**（`disk0s1`） |
| macOS | 10.14.6 (18G103)；SIP enabled；FileVault Off |

## 第二台（i7-7Y75，macOS 12.7.6；2026-12-15 采集）

| 项目 | 值 |
|---|---|
| 机型 | MacBook (12-inch, 2017)，`MacBook10,1`；无风扇、无 T2/Thunderbolt |
| CPU | Intel Core i7-7Y75（2C/4T；macOS 报 1.4 GHz） |
| GPU | Intel HD Graphics 615（`8086:591e`） |
| 内存 | 8 GB LPDDR3 |
| 屏幕 | 12" 2304×1440 Retina |
| 存储 | APPLE SSD AP0256J 251 GB NVMe |
| 系统固件 | EFI **529.140.2.0.0**；OS Loader `540.120.3~37`；SMC `2.42f13` |
| macOS | **12.7.6 (21H1320)**；SIP enabled |
| Wi-Fi | BCM4350 `14e4:43a3`；macOS `AirPort.BrcmNIC 1400.1.1`，固件 **7.77.111.1**；采集时连着 `Home_5G` 149 信道（5 GHz） |
| 蓝牙 | BCM4350，UART；macOS 固件 **v134 c5628** |
| 音频 | Cirrus Logic CS4208（HDA），AppleHDA layout-id 102；无独立固件 |
| 摄像头 | Broadcom BCM1570 `14e4:1570`；ISP 固件仍为 5.60.0 |
| 键盘/触控板 | Apple SPI（macOS 报告为 AppleMultitouchHIDEventDriver；Linux 预期 applespi） |
| 电池 | 202 循环；满充 4531 mAh；采集时 83%，Condition Normal |
| 磁盘 | 采集时仅 macOS APFS（250.7 GB），剩余 97 GB；尚无 Boot Camp/Linux |
| EFI 分区 | 314.6 MB（`disk0s1`）；ESP 上有 `MB101.fd`（EFI 529.140.2.0.0，8,388,608 字节） |

与第一台的差异主要是 CPU（m3-7Y32 → i7-7Y75）和 macOS/固件版本（10.14.6 → 12.7.6）；
其余部件型号相同，Linux 侧沿用本目录第一台的结论。第二台的新增固件见
`firmware/macos-only/macos-12.7.6/README.md`。

> 后续（2026-12-16）：已完成双系统安装——APFS 159G（macOS）、4G ESP（`nvme0n1p3`，`/boot`）、
> 64G btrfs（`nvme0n1p4`，CACHY_ROOT）、6.5G swap（`nvme0n1p5`）；CachyOS 7.3.8 + Pantheon 已装。


## 第三台（i5-7Y54，macOS 10.15.7；2026-12-19 采集）

| 项目 | 值 |
|---|---|
| 机型 | MacBook (12-inch, 2017)，`MacBook10,1`；无风扇、无 T1/T2、无 Thunderbolt |
| CPU | Intel Core i5-7Y54（2C/4T；macOS 报 1.2 GHz，Turbo 3.2 GHz） |
| GPU | Intel HD Graphics 615（`8086:591e`） |
| 内存 | 8 GB LPDDR3 |
| 屏幕 | 12" 2304×1440 Retina |
| 存储 | **APPLE SSD AP0512J 512 GB** NVMe（Apple 主控） |
| 系统固件 | EFI **529.140.2.0.0**；SMC `2.42f13` |
| macOS | **10.15.7 (19H15)**；SIP enabled；FileVault Off |
| Wi-Fi | BCM4350 `14e4:43a3`；`AirPort.BrcmNIC 1400.1.1`，固件 **7.77.111.1**；采集时连着 `Home_5G` 149 信道（5 GHz、802.11ac、-37 dBm） |
| 蓝牙 | BCM4350，UART；固件 **v127 c5602**；`IOBluetoothFamily 7.0.6f7` |
| 音频 | Cirrus Logic CS4208（`0x10134208`，subsystem `0x106b6600`），layout-id **102**；`AppleHDA 283.15` |
| 摄像头 | Broadcom BCM1570 `14e4:1570`；`AppleCameraInterface 7.6.0`，ISP 固件仍为 **5.60.0** |
| 键盘/触控板 | Apple SPI（预期 Linux `applespi`；尚未装 Linux 验证） |
| 电池 | SMP bq20z451；满充 **4558 mAh**、**68 循环**、Condition Normal |
| 磁盘 | `disk0s1` 314.6 MB EFI；`disk0s3` 122 GB 空 APFS 容器；`disk0s4` 249.8 GB exFAT `CACHY`；`disk0s5` 134.2 MB Apple_Boot；macOS 在 `disk0s2` |

与第一/第二台相比，主要差异是 CPU（i5-7Y54）、存储容量（512 GB）和 macOS/驱动版本（10.15.7）；
其余硬件型号相同，Linux 侧预期沿用本目录第一台的结论。当前**尚未安装 Linux**，`CACHY` 是空卷；
安装前需确认保留 macOS、是否复用 `disk0s3`/`disk0s4`，并新建独立 ESP，不要覆盖 `disk0s1` 的
Apple `Firmware.scap`。这台机器的新增/差异固件见
firmware/macos-only/macos-10.15.7/README.md（仅本机，gitignore）。

## 各部件与 Linux 状态（第一台 m3-7Y32 实测）

| 部件 | 硬件/固件 | Linux 驱动与状态 |
|---|---|---|
| Wi-Fi | BCM4350 `14e4:43a3`；macOS 驱动 AirPortBrcmNIC 1400.1.1，固件 7.77.61.2 | `brcmfmac` + linux-firmware 的 `brcmfmac4350c2-pcie.bin`；Omarchy 下正常，但当时只看到 2.4G，见 §3 |
| 蓝牙 | BCM4350，UART（`dw-apb-uart`）；macOS 固件 v127 c5602 | `hci0` 挂在 `dw-apb-uart.3`，`8250_dw` + `hci_uart`；芯片 ROM，**不需要 `.hcd`**；7.x 需 `macbook12-bluetooth-driver` 的 hci_bcm 修补，见 §2.4 |
| 音频 | CS4208（HDA `8086:9d71`）；无独立固件，AppleHDA 用 layout-id 102 | 7.x 内核原生 `snd_hda_codec_cs420x`（`hdaudio:v10134208r*a01*`）耳机/麦克风可用；**内置扬声器需 out-of-tree `macbook12-audio-driver`**；唤醒掉声见 §3 |
| 摄像头 | BCM1570；固件 5.60.0（Pro/12" 同款） | Omarchy 下 `facetimehd-dkms 0.7.2.r61` + `/dev/video0`；同包已在 Pro/7.3.7 验证，12" 待复验 |
| 键盘/触控板 | Apple SPI | 主线 `applespi`；Omarchy 下还装了 `macbook12-spi-driver-dkms 0+git.315`，但无法从旧数据判断谁在 bind，装 CachyOS 时需复测 |
| 电池 | bq20z451；macOS 满充 4879 mAh / 429 循环；Omarchy 下 `charge_full` 4731 mAh（85.2%） | `charge_control_end_threshold` 可读写 |
| 风扇 | 无 | 不需要 `mbpfan`；`verify.sh` 已按 `FAN_DRIVER` 跳过无风扇机型 |
| 存储 | APPLE SSD AP0256J 251 GB，PCIe x2 / 8 GT/s；APFS 容器 250.7 GB | Omarchy 已装在同一块盘（LUKS + btrfs），`nvme` 可用；Apple S3X 的 D3cold 睡眠修复见 §3.1 |
| EFI | 314.6 MB FAT（`disk0s1`），当前 16 MiB used / 283 MiB free | 双系统引导的容量约束见 §4 |

## 1. 与 MacBookPro14,1 的关键差异

| 项目 | MacBook10,1 | MacBookPro14,1 |
|---|---|---|
| CPU | m3-7Y32（无风扇，15 W 级） | i5-7360U |
| 音频 | CS4208，**7.x 内核原生** | CS8409，必须 DKMS |
| 摄像头固件 | 5.60.0（Pro/12" 同款） | 同款 5.60.0（Pro 侧称 1.57.00） |
| 风扇 | 无 | mbpfan 55/72/85 曲线 |
| 键盘/触控板 | applespi（可选 DKMS） | applespi（主线） |
| 屏幕 | 2304×1440 | 2560×1600 |
| 存储 | APPLE SSD AP0256J（Apple 主控） | KIOXIA KBG40ZNS256G（第三方 NVMe） |
| 雷电 | 无 | Thunderbolt 3 |

摄像头固件**已确认可共用**：本机的 5.60.0（Pro 侧称 1.57.00）与 Pro 使用同一份 hash；2026-12-06 实测 Pro 也能出图。

## 2. macOS Mojave 侧新增证据

### 2.1 Wi-Fi 支持 5 GHz，硬件不是限制

`system_profiler SPAirPortDataType`（2026-12-06）：

- Supported PHY Modes：`802.11 a/b/g/n/ac`
- Supported Channels：`1–13, 36, 40, 44, 48, 52, 56, 60, 64, 149, 153, 157, 161, 165`
- 当前连接：`Home_5G`，Channel **149**（5745 MHz），PHY 802.11ac，**867 Mbps**，信号 -41 dBm
- Country Code：CN；Locale：ETSI

所以 Omarchy 下“仅 2.4G”不是天线/硬件限制，而是 Linux 侧的监管域或 `brcmfmac` 配置问题。Pro 用同一颗 BCM4350 + linux-firmware，在 CachyOS 下已经连上 5 GHz（5745 MHz），可作为对照。

### 2.2 音频 codec 与 AppleHDA 配置

- `ioreg`：`layout-id = <66000000>`（**102**），`IOHDACodecVendorID = 269697544`（`0x10134208`），`IOHDACodecRevisionID = 0x100401`，subsystem `0x106b6600`。
- AppleHDA 的 `layout102.xml`（已解压到 `hardware/raw/mojave/applehda/`，不入 Git）里，与扬声器功放相关的关键项：
  - `CodecConfig.AnalogueSupply = 5`
  - `USDFETControl.DfetGPIO = 5`
  - `CHDFETControl.DfetGPIO = 4`
  - `IntSpeaker.AmpPreDelay = 75`、`AmpPostDelay = 12`、`MuteGPIO = 0`
  - `TDM` 第一路 `Enabled = true`、`SRMultiple = 256`
- 这些 GPIO/延时是 macOS 驱动初始化 CS4208 功放时序的一部分；Linux 的 `snd_hda_codec_cs420x` 是否完整复刻，直接关系到“唤醒后扬声器掉驱动”的问题。

### 2.3 摄像头固件可以直接从 Mojave kext 解出

- `AppleCameraInterface.kext` 版本 6.8.0，二进制 `Contents/MacOS/AppleCameraInterface`（757,280 字节）。
- Mach-O 里有 `__DATA,ISP_FIRMWARE` 段（602,903 字节），是 **gzip 压缩**的 BCM1570 固件。
- 解压后 **1,417,220 字节**，SHA256 `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`，即 **5.60.0**。
- 与仓库里原有的 `firmware/facetimehd/firmware.bin` 完全一致；现在可以用 `scripts/macos/extract-firmware.sh` 直接从本机 kext 提取，不再依赖 macOS 10.12.6 Combo 更新。

### 2.4 蓝牙

- Chipset `4350`，Transport UART，Firmware `v127 c5602`，HCI/LMP 4.2。
- macOS 10.14 没有 `/usr/share/firmware/bluetooth` 目录；`IOBluetoothFamily.kext` 里能搜到 4350 相关字符串，但没有可用的 `.hcd` 文件。
- Linux 侧继续用芯片 ROM + `8250_dw`/`hci_uart`，不要安装 C5 修订的 `.hcd`。
- 7.x 主线 `hci_bcm` 在没有 ACPI reset GPIO 时会尝试发送 `0xfc18` 改波特率；BCM4350C0 内部 ROM 固定在 115200，
  命令偶尔超时，BlueZ 就会看不到 controller。现在由 `BT_DRIVER="macbook12-bluetooth-driver"` 安装 DKMS
  `macbook12-bluetooth/0.1`（上游 wakeup 补丁 + `oper_speed=0`），并由 `BT_REBUILD_HOOK="yes"` 在内核更新后重建；
  详见 `compatibility.md` §2.10。

### 2.5 EFI 与磁盘

- Apple EFI：`nvme0n1p1` 314.6 MB；`Firmware.scap` 已备份到 `firmware/macos-only/`
  （见 `firmware/MACOS-ONLY.md`）。
- 2026-12-07 已完成双系统安装（详见 `compatibility.md` §2.8）：
  - `nvme0n1p1` 314.6 MB vfat：Apple EFI；
  - `nvme0n1p2` 125.3 GB apfs：macOS；
  - `nvme0n1p3` 8 GiB swap：安装器创建；
  - `nvme0n1p4` 4 GiB vfat `CACHY_EFI`：**`/boot` + Limine**；
  - `nvme0n1p5` 134.2 MB hfsplus：Apple_Boot；
  - `nvme0n1p6` 104.6 GiB btrfs：`/`（`@`、`@home`、`@root`、`@srv`、`@cache`、`@tmp`、`@log`）。
- macOS 的 `hibernatemode=3`（safe sleep），有 `/var/vm/sleepimage`；双系统时注意磁盘占用。

## 3. 已知 Linux 问题（CachyOS 实机 + 睡眠修复）

1. **睡眠：已修复（NVMe D3cold）**
   - 根因：Apple S3X NVMe（`01:00.0`）+ 根端口（`00:1c.0`）进入 D3cold，resume 后控制器失联，Btrfs 报 I/O failure / device missing / emergency shutdown。
   - 修复：固定 s2idle；udev + sleep hook 把两条 NVMe 路径设为 `d3cold_allowed=0`；`facetimehd` 的 suspend/shutdown 打 no-op 补丁。
   - 已验证：`PM: suspend exit`、`/var/log/macbook-sleep.log` post OK、`btrfs device stats` 全 0、scrub 无错误。不要再用 deep。

2. **合盖睡眠唤醒后扬声器掉驱动（每次）**
   - 现象：Omarchy 下唤醒后内置扬声器无声，重载音频栈可恢复。
   - 可能原因：`snd_hda_codec_cs420x` 在 resume 后没有重新执行 CS4208 的功放 GPIO 上电序列（参考 §2.2 的 GPIO 4/5 与延时）。
   - 现状：s2idle 已修复；恢复后 codec/PCM 仍在，听感待复验。若掉声，加 systemd sleep hook 在 `post` 重载 `snd_hda_intel`/`snd_hda_codec_cs420x`，或用 `hda-verb` 重放初始化动词。

3. **Wi-Fi 偶发掉驱动**
   - 现象：Omarchy 下偶发无网络，重载 `brcmfmac` 恢复。
   - 现状：CachyOS 初装尚未复现；已关闭 Wi-Fi 省电并切 s2idle。若复现，查 `dmesg | grep brcmfmac`、PCIe ASPM，必要时加 resume hook 重载 `brcmfmac`。

4. **5 GHz：`Home_5G`（149）不可见（旧“机型特性”结论已被 2026-12-20 跨机复核推翻）**
   - 不是硬件限制：CachyOS 下 5180 MHz 的 5G AP 可见，macOS 也能看到 149–165。
   - 实际原因：`brcmfmac` 报 `no clm_blob available ... limited channels available`；linux-firmware 没有 4350 的 `clm_blob`。
   - ~~2026-12-07 复测 + 决定：12 寸 `iw reg set US` 只让 `iw phy` 列出 149，scan 仍无 5745；Pro 同卡、同固件、同无 CLM、同 country CN 能连 5745，CLM 不是充分原因，也没有可直接复制的 CLM/板级文件。BSSID 固定尝试仍报 network could not be found。**作为机型特性接受，日常用 2.4G；若要 5G，AP 改 36–48。**~~（2026-12-20 已被跨机复核推翻；见下条）
   - **2026-12-20 复核：** 第二台中文键盘机同一 LiveCD 可扫 149；第一、第三台 U.S. 键盘机（第三台 Live 7.3.5、未连接、`iw reg 00`/US、无 CLM、IOMMU 关闭）仍看不到；第一台升级 Ventura 后 CachyOS 仍失败。旧“12 寸机型特性”结论作废；详见 [`wifi-149-region.md`](wifi-149-region.md)。

5. **无风扇机型的误报**
   - `verify.sh` 已按 `FAN_DRIVER` 跳过无风扇机型；睡眠检查也已改为 s2idle 优先。

## 4. 双系统 / EFI 容量结论

- 已安装完成：CachyOS root 在 `nvme0n1p6`（104.6 GiB btrfs），`/boot` 在 `nvme0n1p4`
  （4 GiB FAT32 `CACHY_EFI`），macOS 在 `nvme0n1p2`（APFS），启动项 `Boot0080` 保留。
- Limine 当前从 p4 启动（`Boot0002`）；p1 上还有一份冗余 Limine（`Boot0001`），可按需清理。
- 默认内核已切到 `linux-cachyos` 7.3.7，`deckify` 已移除，`lts` 保留作 fallback；
  启动参数含 `mem_sleep_default=s2idle`。
- 如果将来选择单系统：直接抹盘，让安装器建 4 GB ESP + btrfs + Limine，和 Pro 一致。

## 5. 复现采集

```bash
# 在 macOS 上采集（只读）
ssh <user>@<host> "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh

# 固件排查/提取（摄像头固件从 kext 的 ISP_FIRMWARE 段解出）
ssh <user>@<host> "bash -s -- /tmp/mac-fw" < scripts/macos/extract-firmware.sh
```

原始输出：`hardware/raw/`（Omarchy）与 `hardware/raw/mojave/`（macOS，均已 gitignore）。
