# macOS 专用固件全量备份（不全部适用于 Linux）

> 采集时间：2026-12-14，MacBookAir7,2，macOS 10.15.7 (19H2)，Boot ROM `182.0.0.0.0`，SMC `2.27f2`。
> 存放：`firmware/macos-only/`（已 gitignore；148 MB / 644 个文件，仅本机）。
>
> 这些文件给 macOS 回滚/排障/逆向留底，**不要**装进 Linux。
> Linux 真正需要的固件结论见 [`README.md`](README.md) 与 [`manifest.tsv`](manifest.tsv)。

## 这次怎么取的

1. `scripts/macos/dump-all-firmware.sh` 在 Mac 上以 root 运行，只读复制；
2. 该脚本对 2015/2017 代有两个缺口，本次手工补齐：
   - 老机型的 **EFI/SMC 胶囊在 `/usr/standalone/i386/Firmware.scap`**，不在 ESP；
     脚本原来只找 ESP，导致此项记为 missing；
   - **蓝牙 DFU 固件**在 `IOBluetoothUSBDFU.kext`，不在 `/usr/share/firmware/bluetooth`
     （本机 macOS 10.15 没有这个目录）；
3. 本机没有可用 python3（未装 Command Line Tools），所以 AppleCameraInterface 的 ISP 段和
   AppleHDA 的 zlib 是在 Linux 侧本地解出的；
4. 没有改任何固件/分区/NVRAM；只读复制，最后卸载 EFI 分区。

## 目录与内容

| 路径 | 大小 | 内容 | Linux 为什么不用 |
|---|---|---|---|
| `efi/Firmware.scap` | 15.7 MB | Apple EFI/SMC 固件更新胶囊（路径 `/usr/standalone/i386/Firmware.scap`；`MacName` = `ROMEXT1.88Z.0002.B00.0710231738`） | 不加载、不能刷 |
| `efi/APPLE/CACHES/CAFEBEEF/` | 0 | 原 ESP 的 `EFI/APPLE` 仅此空缓存目录；本机 ESP **没有** Firmware.scap / boot.efi | — |
| `standalone-i386/` | 29 MB，43 个文件 | `/usr/standalone/i386` 整棵：**Firmware.scap**、`apfs.efi`、`apfs_aligned.efi`、`boot.efi`、各机型 `.im4m`、`EfiLoginUI/`、`SecureBoot.bundle/`、`preboot.plist` | 是 macOS 的 EFI 启动链，不是 Linux 固件；留作回滚/排障 |
| `ibridge/iBridge1_1Customer.bundle/` | 61 MB | T1 (x619) 全量恢复包：LLB/iBoot/iBSS/iBEC/SEP/DeviceTree/restore dmg/kernelcache | 本机**没有 T1**；系统仍自带，全量留档 |
| `fud/MultiUpdater/` | 160 KB | EFI 固件更新器 + 各机型 `.im4m` | 否 |
| `nfrestore/` | 12 MB | NFC 控制器固件（JCOP/PN5xx/SN100） | 本机无 NFC 用途 |
| `wifi/` | 6.8 MB，353 个文件 | `/usr/share/firmware/wifi`：`C-4355__s-C1`、`C-4364__s-B2/B3`、`C-4377__s-B3` 的 `trx/clmb/txcb/txt` | **不含 BCM4360**；本机 BCM4360 的固件在 `AirPortBrcmNIC` kext 里，Linux 用 broadcom-wl |
| `kexts/AirPortBrcmNIC` | 8.9 MB | macOS 的 Broadcom Wi-Fi 驱动（Catalina 上实际绑定本机 BCM4360，固件内嵌） | Linux 用 `broadcom-wl`，不要搬 |
| `kexts/AirPortBrcm4360` | 6.4 MB | 旧 Broadcom 驱动（本机未加载） | 否 |
| `kexts/IOBluetoothFamily` | 1.2 MB | macOS 蓝牙栈 | Linux 用 `btusb` |
| `kexts/IOBluetoothUSBDFU.kext/` | 2.5 MB | 蓝牙 DFU 升级镜像（含本机 `20702_828F.dfu`、2046/20702/20703 等多芯片镜像） | Linux 要的是 `.hcd`，不是 `.dfu` |
| `kexts/AppleCameraInterface` | 795 KB | macOS 摄像头驱动；内含 `__DATA,ISP_FIRMWARE` | 已解出固件供 Linux 用 |
| `kexts/AppleHDA-Resources/` | 620 KB | macOS HDA 的 `layout*.xml.zlib` / `Platforms.xml.zlib`（53 项） | 仅排障参考 |
| `applehda/layout126.xml` | 44.5 KB | 从 `layout126.xml.zlib` 解压；本机 layout-id = 126 | CS4208 的 GPIO/功放排障参考 |
| `applehda/Platforms.xml` | 468 KB | 从 `Platforms.xml.zlib` 解压 | 同上 |
| `camera/ISP-firmware.bin` | 1.4 MB | 从 `AppleCameraInterface` 的 `ISP_FIRMWARE` 段解出（gzip）的 BCM1570 5.60.0 固件 | **是**：`facetimehd` 使用 |
| `info/` | 1.8 MB，19 个文件 | system_profiler / ioreg / kextstat / pmset / diskutil 快照 | — |
| `manifest.tsv` | — | 本目录的逐组件清单 | — |
| `SHA256SUMS` | — | 全部文件哈希 | — |

> 注意：`standalone-i386/Firmware.scap` 和 `efi/Firmware.scap` 是同一份（故意保留两份，
> 后者沿用项目其它机型 `efi/Firmware.scap` 的路径习惯）。

## 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `camera/ISP-firmware.bin` | `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330` |
| `applehda/layout126.xml` | `ff954ef2c481a1275ca59de521b1be70fe0735a365be81a7f3395ef7b4a1367a` |
| `applehda/Platforms.xml` | `a1f788cb4f5cbd56ac70b8f356e2a349136c5392377a17dad8b2cecda83ed965` |
| `kexts/AppleCameraInterface` | `5b41e706bfa2de22fabd684fa83d2234e52efde0f9d47815a61910ed00912765` |
| `kexts/IOBluetoothFamily` | `df25f1d1f985b1b3be2199803ccc6e1013588864175ad710e2158a3853ddad34` |
| `kexts/AirPortBrcmNIC` | `d6e4f559f94bcea608c761c4d22d61c9f9e67736b5d40f8f7f2bfdf6a14a6186` |
| `kexts/AirPortBrcm4360` | `d70be8792fbb0f2cabc74070710c4d57881058325d280bf8ccf6116060c7441c` |
| `kexts/IOBluetoothUSBDFU.kext/.../20702_828F.dfu` | `085e3b05612fcf3e95d04e837a7e0277a2d13b5f8f53bb8447b3a204de0d5145` |

- `Firmware.scap` 与 MacBookPro13,2/10,1/Air8,2 的备份**哈希相同**（通用更新胶囊）。
- `20702_828F.dfu` 与 MacBookAir8,2 的 `/usr/share/firmware/bluetooth/20702_828F.dfu`
  **哈希相同**（同一份 Apple DFU 镜像）。
- 摄像头固件 / `cache/facetimehd/firmware-1.57.00.bin` / MacBookPro14,1、MacBook10,1 的
  `facetimehd/firmware.bin` 全部同为 `240ef2e9…4330`。
- `Platforms.xml` 解压结果与 MacBook10,1/Pro14,1 的 `Platforms.xml` 哈希相同（通用表）；
  `layout126.xml` 是本机 layout-id 126 对应的表，不要与它们的 layout102/layout54 混用。

## ESP 现状（装机相关）

- `disk0s1` 209.7 MB FAT32，几乎为空：只有 `.Trashes/`、`.fseventsd/`、`BOOTLOG`、
  `EFI/APPLE/CACHES/CAFEBEEF/`；**没有 `EFI/BOOT`、没有 Apple Firmware.scap**。
- macOS 由 APFS Preboot 里的 `boot.efi` 启动（NVRAM `efi-boot-device`），不是靠 ESP。
- 按项目当前安装文档，Linux 需要新建 ≥ 4 GB 的 FAT32 `/boot`（Limine）或 ≥ 512 MiB 的
  ESP（GRUB）；**不要格式化或扩大 `disk0s1`**，在空闲空间新建第二个 ESP。
- 本机没有 T1/T2，所以 `EFI/APPLE` 里没有必须保留的 iBridge 固件；但保留原分区仍是最低风险做法。

## 没有备份 / 不可得的

- **SMC 独立固件**：无；只在 `Firmware.scap` 的更新载荷里。
- **Boot ROM 本体**：在 SPI Flash 内；备份是更新胶囊，不是当前运行固件的完整读出。
- **Thunderbolt 2 控制器固件 27.2**：磁盘上无文件；只能通过 macOS 固件更新。
- **BCM4360 Wi-Fi 固件独立文件**：嵌在 `AirPortBrcmNIC` kext 内（kext 已留）。
- **WD Blue SN570 固件**：第三方 NVMe，固件在盘内，macOS 不可提取；原装 Apple SSD 已被换掉。
- **T1/iBridge**：本机无 T1；`iBridge1_1Customer.bundle` 只是系统自带包。
- **T2 bridgeOS / SEP**：本机无 T2。
- **NVRAM/SMC 键值**：不是固件，未纳入；硬件采集里有部分快照。
- **KernelCollections**：macOS 14+ 才会把 kext 收进去；本机是 Catalina，kext 仍以实体文件在
  `/System/Library/Extensions`；没有额外收集 425 MB 级别的系统缓存。
- **`.Spotlight-V100` / `.Trashes` 等**：不是固件。
- **NFC 控制器硬件**：本机没有 NFC 使用场景，只有 nfrestore 更新文件。

## 使用限制

- 这些是 Apple 版权固件/驱动；仅为本机备份，不要再分发。
- 不能替代 macOS 安装盘；回滚仍应依赖 Time Machine / Internet Recovery。
- Linux 侧不要用 macOS 的 Wi-Fi/BT/音频 blob 覆盖正确驱动；BCM4360 用 `broadcom-wl`。
