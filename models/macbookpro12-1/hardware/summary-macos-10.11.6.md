# MacBookPro12,1 第二台 — macOS 10.11.6 硬件摘要

> 采集：2026-12-21，经 `owner@192.0.2.118` SSH 只读取回（密码不入库）。
> 机器：MacBookPro12,1（MacBook Pro Retina 13" Early 2015，A1502），序列号 `C17R****FVH3`（已脱敏）。
> 系统：OS X 10.11.6 (15G22010)，Boot Mode Normal；SIP enabled；FileVault Off。
> 采集时这台尚未安装 Linux；2026-12-21 晚已装 CachyOS 7.3.9 + Pantheon，实装记录见
> [`summary-linux-2026-12-21.md`](summary-linux-2026-12-21.md)。本文的磁盘/固件表是**安装前**的
> macOS 快照。
> **采集时未改动机器**：没有写 NVRAM、没有改系统文件；EFI 只读挂载并在取完后卸载。

## 概要

| 项目 | 值 |
|---|---|
| 机型 | `MacBookPro12,1`（A1502），与项目第一台同型号 |
| CPU | Intel Core i5-5257U @ 2.70 GHz（2 核 4 线程） |
| 内存 | 8 GB（板载） |
| GPU / 屏幕 | Intel Iris Graphics 6100，VRAM 1536 MB；Retina LCD 2560×1600 |
| 存储 | APPLE SSD SM0128G，120 GB 级；内部盘共 121.3 GB |
| Wi-Fi | AirPort Extreme `(0x14E4, 0x133)` = BCM43602；固件 `7.21.95.178.1a2`；采集时未关联 Wi-Fi |
| 蓝牙 | BCM20703A1，USB；固件 `v119 c4633`；Vendor ID `0x05AC` |
| 音频 | codec vendor `0x10134208`（CS4208），layout-id **123** |
| 摄像头 | `Apple Camera VendorID_0x106B ProductID_0x1570`（BCM1570） |
| 有线网络 | USB 网卡 `AX88179B`（ASIX，`en5`），当前地址 `192.0.2.118` |
| System Firmware / SMC | Boot ROM `489.0.0` / SMC `2.28f7` |
| 电池 | 设计 6,559 mAh，满充 **2,843 mAh**（约 43%），**298 循环**，系统状态 **Service Battery** |
| 安全状态 | SIP enabled；FileVault Off |

## 磁盘与系统现状

`diskutil list`（2026-12-21）：

| 分区 | 大小 | 类型 / 状态 |
|---|---:|---|
| `disk0s1` | 209.7 MB | EFI EFI |
| `disk0s2` | 70.4 GB | Apple_CoreStorage "Macintosh HD"（逻辑卷 70.0 GB，已用 54 GB、可用 10 GB） |
| `disk0s3` | 650.0 MB | Apple_Boot Recovery HD |
| `disk0s4` | 50.1 GB | GUID `7C3457EF-0000-11AA-AA11-00306543ECAC`（APFS 容器类型）；10.11.6 报告无文件系统、不可挂载 |

注意：

- `disk0s4` 是 10.11.6 无法读取的 APFS 容器，**用途未确认**；`/Applications/Install macOS Monterey.app`
  只有 17 MB 存根（`SharedSupport` 未下载），`/Library/Updates` 只有 `ProductMetadata.plist` 与 `index.plist`。
  这看起来像一次未完成的 Monterey 升级/安装，不能据此判断 50 GB 分区里是否有数据。
  **安装 Linux 时实际复用了这块空间**新建 sda4/sda5，见 Linux 摘要。
- 采集时（安装前）没有 Linux 分区/引导器；ESP 只有 `EFI/APPLE/EXTENSIONS/Firmware.scap` 与
  `EFI/APPLE/FIRMWARE/MBP121.fd`。安装后新建了 sda4 4 GB ESP 与 sda5 btrfs 根，sda1/sda2/sda3 保留。

## 固件与 kext 版本（10.11.6）

10.11.6 属于老布局：没有 `/usr/share/firmware`，也没有 `/usr/standalone/firmware`；
Wi-Fi/蓝牙/摄像头固件内嵌在 `/System/Library/Extensions` 的 kext 中。

| 组件 | 版本 | 备注 |
|---|---|---|
| `IO80211Family` / `AirPortBrcm4360` | 11.1 / BCM43xx `7.21.95.178.1a2` | BCM43602 固件内嵌在 kext 二进制；安装后 `brcmfmac` 已连 Home_5G 5 GHz，系统无 `brcmfmac43602-pcie.txt`（见 Linux 摘要） |
| `IOBluetoothFamily` | 4.4.6 | BCM20703A1 USB；`IOBluetoothUSBDFU.kext` 含 22 个 `.dfu`（含 `20703_8290/8291/8294`） |
| `AppleHDA` | 274.12 | CS4208；layout-id 123（`layout123.xml`） |
| `AppleCameraInterface` | 5.46.0 | 从 `__DATA,ISP_FIRMWARE` 解出 ISP `S2ISP-01.43.00`（1,425,412 B，SHA256 `e3e6034a…2d3d`） |
| `AppleSMC` | 3.1.9 | — |

- 旧版摄像头 ISP `01.43.00` **只作研究**；Linux 继续用项目验证过的 5.60.0
  （`firmware/facetimehd/firmware.bin`，`240ef2e9…4330`），不要替换。
- 全量固件与逐项清单见
  [`../firmware/MACOS-ONLY.md`](../firmware/MACOS-ONLY.md) 的「第二台」一节；通用副本在
  [`../../../firmware/unassigned/macos-10.11.6/`](../../../firmware/unassigned/README.md)。

## 与第一台/其它机型的差异

- 硬件 ID 与同型号第一台一致：Wi-Fi `14e4:43ba`、摄像头 `14e4:1570`、蓝牙 USB `05ac:8290`、
  USB 键鼠、PCIe AHCI SSD、单风扇。
- 本台系统更老（10.11.6，El Capitan）：kext/固件版本整体较旧（见上表），且没有现代通用固件树。
- 本台电池已明显老化（系统报 Service Battery，满充约设计 43%），这是与第一台最实质的硬件差异；
  装 Linux 前需评估供电/续航，必要时更换电池。
- 本台没有 `/usr/share/firmware`、`/usr/standalone/firmware`；EFI 只有通用 `Firmware.scap`
  与 `MBP121.fd`，两者哈希都与第一台 12.7.6 相同。
