# macOS 专用固件全量备份 — MacBookPro12,1（macOS 12.7.6 / 10.11.6）

> 采集：2026-12-17，`mb-pro-07.local`；`MacBookPro12,1`（2015 Early 13"，A1502），
> macOS 12.7.6 (21H1320)，System Firmware 489.0.0.0.0，SMC 2.28f7。
> 存放：`firmware/macos-only/macos-12.7.6/`（已 gitignore，仅本机；1.6 GB）。
> 本文件是**差量说明**；逐文件哈希见该目录的 `SHA256SUMS`，完整说明见其 `README.md`。
> **第二台（macOS 10.11.6，2026-12-21）**的备份说明见文末「第二台」一节；本文件前文仍以
> 第一台 12.7.6 为准。

## 这次为什么超出普通差量

项目已经有一份 macOS 12.7.6 的通用树（来自 `MacBook10,1` 第二台）。本机的
`/usr/share/firmware`、`/usr/standalone/firmware`、`/usr/standalone/i386`、AppleHDA
Resources 与它 **669 个普通文件 + 1,382 个符号链接逐项相同**，所以这些没有重复取。

但"本机携带、项目未采集"的还包括 **KernelCollections、独立的 kext、DriverExtensions 和
预装外设固件资产**。macOS 12 上这些仍是固件/驱动的实体容器：

| 本次新增 | 规模 | 为什么不能漏 |
|---|---:|---|
| `kernelcollections/SystemKernelExtensions.kc` | 426 MB | 项目 12.7.6 此前只有 `MacBook10,1` 的 BootKC；本机 SystemKC 含 `AppleCameraInterface 7.9.1`（ISP 固件）、`AppleHDA 340.2`、`BroadcomBluetooth20703USBTransport 9.0.0` 等 |
| `extensions/`（`/System/Library/Extensions` 全量） | 1.1 GB / 5,676 文件 | 本机不用/不加载的 kext 不进入 KC，却仍带固件：`AGXFirmwareKextG11/G13/G13XRT/G14/RTBuddy64.kext`（AMD GPU 固件）、AppleAfterburner FPGA 固件资源、Aquantia 网卡固件、`BCMWLANFirmware4355/4364/4377/4378/4387_Hashstore.kext` 等 |
| `driverextensions/` | 3.3 MB / 48 文件 | `/System/Library/DriverExtensions` 全量（DriverKit dext） |
| `library-extensions/` | 2.4 MB / 27 文件 | `/Library/Extensions` 第三方 kext（Epson、AppleMobileDevice、SoftRAID、HighPoint） |
| `mobile-accessory-firmware/` | 1.5 MB / 60 文件 | 7 组 `com_apple_MobileAsset_MobileAccessoryUpdate_*` 资产，含 18 个键盘/鼠标/触控板 `.afu`/`.bin` 固件；与本机硬件无关的也一并取回 |
| `efi/APPLE/FIRMWARE/MBP121.fd` | 8.0 MB | 本机当前 EFI 完整镜像（EFI 489.0.0.0.0）；旧脚本不取这个文件 |
| `kexts/BroadcomBluetooth20703USBTransport` | 184 KB | 本机 BCM20703A1 USB 传输驱动 9.0.0（SHA256 `542b39…`） |

另外为完整性保存了 `efi/APPLE/EXTENSIONS/Firmware.scap`、`efi/BOOTLOG` 和
`kernelcollections/BootKernelExtensions.kc`；它们与仓库已有文件同哈希（见下表），
不是新增内容，但让本目录可以独立回滚。

## 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/APPLE/FIRMWARE/MBP121.fd` | `1f03fb717d832d7b3d18141cd14cc767629009d88c721d323a8bbf9378ad3890` |
| `efi/APPLE/EXTENSIONS/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`（同既有 MacBook10,1） |
| `kernelcollections/BootKernelExtensions.kc` | `df05bb028db35ea9ba87d3276c03501796a7e311e85c4d2587a575de665fe8ba`（同 MacBook10,1 12.7.6） |
| `kernelcollections/SystemKernelExtensions.kc` | `bacc29706d6bbe84b0631b52d1ba025b9f0a5a2d349407180d421b8f566b1619` |
| `camera/ISP-firmware.bin` | `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`（同既有仓库） |
| `applehda/layout123.xml` | `007d3cc768e85c4dde02c62acc53b5e9ee44c6793f922d50cb65df2fe8ce3973` |
| `applehda/Platforms.xml` | `a1f788cb4f5cbd56ac70b8f356e2a349136c5392377a17dad8b2cecda83ed965` |
| `kexts/BroadcomBluetooth20703USBTransport` | `542b3912f17b5a2412edb93a00e82160a02c14c3fb8cb57755e915b3fb73504d` |

本机既有、本仓也已有同哈希的：`AppleCameraInterface` 7.9.1（`a9099d3b…`）、
`AppleHDA` 340.2（`58dcfdf6…`）、`IOBluetoothFamily` 9.0.0（`4b20a20f…`）、
`IO80211Family` 12.0（`febf1f46…`）均在 `models/macbook10-1/firmware/macos-only/macos-12.7.6/kexts/`。

## 没有作为文件取出的

- SMC 固件本体、Thunderbolt 控制器固件（27.1）、SSD 固件（APPLE SSD SM0128G，PCIe AHCI）、
  BCM43602 板级 NVRAM（`brcmfmac43602-pcie.txt`）——均不在 macOS 磁盘上以独立文件存在或不可导出。
  **注意：本机 Linux 实测不需要 NVRAM**（CachyOS 7.3.9 无该文件也连 5GHz；详见 [README.md](README.md) §1）。
- T2 bridgeOS：本机无 T2。
- Recovery/Preboot 内的启动用 kernelcache、BaseSystem：属启动/恢复系统，不是固件。

## 校验

- 通用树：669 / 669 文件哈希一致，1,382 / 1,382 符号链接名字与目标一致。
- 全量 Extensions：5,676 / 5,676、DriverExtensions 48 / 48、Library Extensions 27 / 27，
  与源机逐文件 SHA256 一致；MobileAccessory 60 / 60 一致；两枚 KC、ESP 镜像、kext 二进制均核对。
- 本目录 5,843 个数据文件 + 3 个说明/清单文件；`sha256sum -c SHA256SUMS` 可复核。
  `root:wheel` 属主与 macOS xattr/SCHILY.fflags 未保留，内容与路径已核对。
- ESP 用只读挂载，取完立即卸载；全程未写 NVRAM、未改系统文件。

## 采集脚本暴露的缺口（建议下一步修）

1. `dump-all-firmware.sh` 用 `/usr/standalone/firmware/t302` 判 T2；macOS 12.7.6 的非 T2 机器
   （本机和 MacBook10,1）也有这个目录，会误走 T2 分支。应以 `T2_MODEL`（或真实芯片检测）为准。
2. `dump-all-firmware.sh` 不取 `KernelCollections`，也不取完整 `/System/Library/Extensions`；
   而 macOS 12 的 SystemKC 与未加载 kext 里都有固件容器。
3. 非 T2 分支不取 ESP 的 `EFI/APPLE/FIRMWARE/<model>.fd` 和整个 `EFI/APPLE`；本机有 `MBP121.fd`。
4. 不取 `/System/Library/DriverExtensions`、`/Library/Extensions` 和
   `AssetsV2/.../com_apple_MobileAsset_MobileAccessoryUpdate_*`。
5. `extract-firmware.sh` 在 macOS 12.7.6 上把相机判成 "none"；但 `AppleCameraInterface 7.9.1`
   的 `__DATA,ISP_FIRMWARE` 仍在，能解出 `240ef2e9…`。脚本的相机分支需要补 Mach-O 段解析。
6. `dump-all-firmware.sh` 只解压 `layout54`；本机是 `layout123`，应改为按本机 layout-id 或全量解压。

## 使用限制

- Apple 版权，仅个人设备备份，不提交 Git、不再分发。
- 不要把 `MBP121.fd`、`Firmware.scap`、kext、`.afu/.dfu` 刷进或装进 Linux。
- Linux 实际结论见 [README.md](README.md)、[manifest.tsv](manifest.tsv) 与
  [`../compatibility.md`](../compatibility.md)。

## 第二台：macOS 10.11.6（2026-12-21）

来源是项目 `MacBookPro12,1` 的第二台（2015 Early 13"，A1502；序列号 `C17R****FVH3`），
系统 **macOS 10.11.6 (15G22010)**，Boot ROM `489.0.0` / SMC `2.28f7`；经
`owner@192.0.2.118` 只读取回（密码不入库）。采集时这台只有 macOS；2026-12-21 晚已安装
CachyOS 7.3.9 + Pantheon（见 [`../README.md`](../README.md) 与
[`../hardware/summary-linux-2026-12-21.md`](../hardware/summary-linux-2026-12-21.md)）。
安装前的 macOS 硬件摘要见 [`../hardware/summary-macos-10.11.6.md`](../hardware/summary-macos-10.11.6.md)。

### 为什么走 legacy 脚本

10.11.6 和 10.8.5 一样没有 `/usr/share/firmware`、`/usr/standalone/firmware`（不是采集缺失）；
Wi-Fi/蓝牙/摄像头固件内嵌在 `/System/Library/Extensions` 的 kext 中，EFI/SMC 胶囊在
`/usr/standalone/i386` 与 ESP。因此用
`scripts/macos/dump-all-firmware-legacy.sh --all-kexts`（root，只读复制；ESP 只读挂载后卸载）。
与 12.7.6 不同，本机没有 KernelCollections/DriverExtensions/MobileAccessoryUpdate 资产。

### 目录与规模

`firmware/macos-only/macos-10.11.6/` 共 **4,483 个文件 / 742,984,759 字节**（含 3 个说明/清单文件
和 1 个后来解出的摄像头固件）；`SHA256SUMS` 覆盖 4,480 个文件（含 `manifest.tsv`，不含 `README.md`、
`SHA256SUMS` 自身与 `camera/ISP-firmware-01.43.00.bin`）。

| 目录 | 来源 | 文件 | 字节 | 说明 |
|---|---|---:|---:|---|
| `kexts-all/` | `/System/Library/Extensions` | 3,558 | 614,016,348 | 全量 275 个顶层条目（216 kext + 37 bundle + 12 plugin + 10 ppp） |
| `kexts/` | 选定的固件容器 | 713 | 29,709,877 | IO80211Family、IOBluetoothFamily、AppleHDA、AppleCameraInterface、AppleSMC、触控板/键盘、GPU 等 12 个 |
| `kexts-local/` | `/Library/Extensions` | 45 | 3,824,454 | ATTO/HighPoint/Promise/SoftRAID 等 |
| `standalone-i386/` | `/usr/standalone/i386` | 14 | 25,357,128 | `Firmware.scap`、`boot.efi`、`EfiLoginUI/` |
| `efi/` | ESP + root `/usr/standalone/i386/Firmware.scap` | 3 | 39,847,136 | `MBP121.fd`、`Firmware.scap`（两处） |
| `applehda/` | 解压后的 `layout*/Platforms` | 98 | 7,755,501 | 含 `layout123.xml`（CS4208） |
| `found/` | 兜底搜索 | 23 | 18,037,293 | 22 个蓝牙 `.dfu`、`Firmware.scap`（与 kexts-all 重复） |
| `info/` | system_profiler/ioreg 等 | 25 | 2,283,117 | 硬件/驱动信息快照 |

### 导入了通用研究副本

`firmware/unassigned/macos-10.11.6/` 从本备份抽出四棵通用树（3,802 文件 / 0 链接 / 647,733,033 字节）：

- `kexts-all/`：3,558 文件（2,449 个新哈希）；
- `standalone-i386/`：14 文件（9 个新哈希）；
- `applehda-resources/`：132 文件（34 个新哈希；legacy 脚本本身不复制原始 Resources，从 `kexts-all` 的 AppleHDA 取出）；
- `applehda/`：98 文件（31 个新哈希，解压后 XML）。

相对既有五份归档，本树共有 **1,986 个新 SHA256**（2,523 个文件的哈希在既有归档中未出现）。
新增/版本变化主要来自：IO80211Family 11.1（AirPortBrcm4360 7.21.95.178）、IOBluetoothFamily 4.4.6、
AppleHDA 274.12、以及多芯片 Wi-Fi/AMD/NVIDIA GPU 固件；22 个 `.dfu` 中有 13 个为新哈希，
其中 `20703_8290/8291/8294` 为新增/更新。

### 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/EFI/APPLE/FIRMWARE/MBP121.fd` | `1f03fb717d832d7b3d18141cd14cc767629009d88c721d323a8bbf9378ad3890`（与第一台 12.7.6 相同） |
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`（与既有 12.7.6/10.8.5 相同） |
| `camera/ISP-firmware-01.43.00.bin` | `e3e6034a67dfdaa27672dd547698bbc5b33f47f1fc7f5572a2fb68ea09d32d3d`（S2ISP-01.43.00，1,425,412 字节） |
| `kexts-all/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4360.kext/Contents/MacOS/AirPortBrcm4360` | `3b8b574377f577d751b9362f2fc185265573350565ca5251c6bad53a4df19e75` |

摄像头 ISP 是从 `kexts-all/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface`（5.46.0）的
`__DATA,ISP_FIRMWARE` 段解出的；**它比项目在用的 5.60.0（S2ISP-01.57.00，`240ef2e9…4330`）旧，
只作研究/对照，不要替换 Linux 的 facetimehd 固件**。

### 校验与来源

- 目标机 `shasum -a 256 -c SHA256SUMS`：4,480 / 4,480 通过；本地 `shasum -a 256 -c SHA256SUMS`：
  4,480 / 4,480 通过。
- 通用副本 `firmware/unassigned/SHA256SUMS` 中 10.11.6 的 3,802 行本地全部通过，0 个符号链接。
- ESP 只读挂载、取完卸载；没有写 NVRAM、没有修改系统文件。
- 本机没有 `/usr/share/firmware`、`/usr/standalone/firmware`；EFI 里也没有 `APPLE/UPDATERS`。
- SMC 固件本体、Thunderbolt 控制器固件、SSD 固件、BCM43602 板级 NVRAM 仍无独立文件；
  这台没有 T2/T1。SMC 2.28f7 与 Boot ROM 489.0.0 与第一台相同。
