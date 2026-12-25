# 未指派机型的通用固件（研究材料）

本目录存放不归属某一台机器、也不准备装进 Linux 的完整 macOS 固件树，按系统版本归档。
这些材料用于研究、跨机型比对和留底，**不保证 Linux 可用**。

> 数据目录 `macos-*/` 为 Apple 版权，已被 `.gitignore` 中的 `firmware/unassigned/*/` 排除，仅本机保留；
> 本 README 与 `manifest.tsv` 随仓库，记录来源、数量与结论；逐文件哈希（`SHA256SUMS`）与符号链接表（`symlinks.tsv`）体量大且只对应 Apple 载荷，**不发布**——你自己转储后在同一目录生成即可，见 [../../NON-FREE.md](../../NON-FREE.md)。

## 索引

| 本地目录 | 来源 | 采集日期 | 普通文件 / 符号链接 | 有效字节 | 说明 |
|---|---|---|---:|---:|---|
| [`macos-11.6/`](../../NON-FREE.md) | MacBookPro11,5（2015 Mid 15" Retina），macOS 11.6 (20G165) | 2026-12-18 | 534 / 1020 | 152,347,141 | 四棵通用树全量；项目首个 Big Sur 版本树 |
| [`macos-12.7.6/`](../../NON-FREE.md) | MacBook10,1 第二台（i7-7Y75），macOS 12.7.6 (21H1320) | 2026-12-15 | 669 / 1382 | 158,137,772 | 四棵通用树全量 |
| [`macos-13.6.5/`](../../NON-FREE.md) | MacBookPro14,1 第二台，macOS 13.6.5 (22G610) | 2026-12-15 | 891 / 2291 | 190,753,780 | 四棵通用树全量；额外的 T2/T1、其它 Wi-Fi/BT 芯片固件都在 |
| [`macos-10.15.7/`](../../NON-FREE.md) | MacBook10,1 第三台（i5-7Y54），macOS 10.15.7 (19H15) | 2026-12-19 | 551 / 496 | 111,569,412 | 四棵通用树全量（本机 `/usr/share/firmware` 仅 wifi，`/usr/standalone/firmware` 仅 FUD/iBridge/nfrestore） |
| [`macos-10.10.5/`](../../NON-FREE.md) | MacBook8,1（2015 Early 12" Retina），macOS 10.10.5 (14F2511) | 2026-12-24 | 3970 / 0 | 514,522,599 | 老布局：全量 `kexts-all` + `standalone-i386` + AppleHDA；含 1,575 个新哈希 |
| [`macos-10.11.6/`](../../NON-FREE.md) | MacBookPro12,1 第二台，macOS 10.11.6 (15G22010) | 2026-12-21 | 3802 / 0 | 647,733,033 | 老布局：全量 `kexts-all` + `standalone-i386` + AppleHDA；含 1,986 个新哈希 |
| [`macos-10.8.5/`](../../NON-FREE.md) | MacBookAir5,1（2012 年 11" Air），macOS 10.8.5 (12F45) | 2026-12-16 | 4347 / 0 | 348,300,443 | 老系统没有 share-firmware/standalone；全量 `kexts-all` + `standalone-i386` + AppleHDA（含无关/不可用材料） |

`macos-11.6/`、`macos-12.7.6/`、`macos-13.6.5/` 与 `macos-10.15.7/` 的来源机器不同，但目录结构一致：
`share-firmware/` = `/usr/share/firmware`，`standalone/` = `/usr/standalone/firmware`，
`standalone-i386/` = `/usr/standalone/i386`，`applehda-resources/` = AppleHDA 的 `Resources/`。
`macos-10.8.5/`、`macos-10.10.5/` 与 `macos-10.11.6/` 是 10.x 老系统，没有上述两棵树；对应目录为 `kexts-all/`（全量 Extensions）、
`standalone-i386/`、`applehda-resources/` 与 `applehda/`（解压 XML）。
转储完成后在本目录运行 `sha256sum -c SHA256SUMS`，可校验七份归档的全部 14,764 个普通文件（清单需自己生成，不随仓库）。

## macos-11.6（MacBookPro11,5，2026-12-18）

来源是 2015 款 15" Retina MacBook Pro（`MacBookPro11,5`，i7-4870HQ，非 T2），
macOS 11.6 (20G165)，System Firmware 427.140.8.0.0 / SMC 2.30f2；经 `mb-pro-03.local`
通过 SSH 只读取回。这是项目此前没有的 **Big Sur** 版本树：

| 本地路径 | 来源 | 文件 / 符号链接 | 字节 | 内容 |
|---|---|---:|---:|---|
| `macos-11.6/share-firmware/` | `/usr/share/firmware` | 349 / 914 | 31,622,293 | `wifi/`（5 个芯片目录：C-4355__s-C1、C-4364__s-B2/B3、C-4377__s-B3、C-4378__s-B1）、`multitouch/`（104 项）、`hidfw/`（3 项）、`isp/`（空）；无 `bluetooth/` 目录 |
| `macos-11.6/standalone/` | `/usr/standalone/firmware` | 77 / 106 | 91,492,055 | 全量；含 T2 专用 `S4E/`、`SLAM/`、`t302/`（含 hynix TLC 512 GB 的 T302 镜像）、`iBridge1_1Customer.bundle/`、`nfrestore/`、`MCDP29XX/`、`FUD/`（含 AMD GPU payload）、`USB-C_HPM,11.bin` |
| `macos-11.6/standalone-i386/` | `/usr/standalone/i386` | 17 / 0 | 28,776,643 | 全量 EFI 启动链：`Firmware.scap`、`apfs.efi`/`apfs_aligned.efi`、`boot.efi`、`EfiLoginUI/`、`preboot.plist` |
| `macos-11.6/applehda-resources/` | AppleHDA `Resources/` | 91 / 0 | 456,150 | AppleHDA 283.15 的全部 layout/Platforms 与本地化资源 |

合计 **534 个普通文件、1,020 个符号链接**。与既有 10.8.5/12.7.6/13.6.5 归档相比，
**161 个文件是此前仓库没有的 SHA256**（share-firmware 136、standalone 19、
standalone-i386 3、applehda-resources 3），其余 373 个与既有版本同哈希；
为保持 11.6 版本树完整，整棵复制而不是只留差量。
本机的 BCM43602 Wi-Fi 固件不在 `share-firmware/`，而在 `BootKernelExtensions.kc` /
`AirPortBrcmNIC` 里；本机的 OS 级容器（两枚 KC、完整 Extensions、DriverExtensions 等）
作为机器专属材料保存在 `models/macbookpro11-5/firmware/macos-only/macos-11.6/`。

## macos-13.6.5（MacBookPro14,1 第二台）

来源机是 2017 款 13" MacBook Pro（`MacBookPro14,1`，非 T2）。四棵目录全部镜像：

| 本地路径 | 来源 | 文件 / 符号链接 | 字节 | 内容 |
|---|---|---:|---:|---|
| `macos-13.6.5/share-firmware/` | `/usr/share/firmware` | 739 / 2149 | 64,825,964 | `wifi/`（53 个芯片目录）、`bluetooth/`、`multitouch/`、`isp/`、`hidfw/`；含大量与本机 BCM4350 无关的 C-4355/C-4364/C-4377/C-4378/C-4387 等固件 |
| `macos-13.6.5/standalone/` | `/usr/standalone/firmware` | 82 / 142 | 96,786,950 | 全量；含 T2 专用 `S4E/`、`t302/`、`SLAM/`、`PFX/`、`MCDP29XX/`，还有 `nfrestore/`、`iBridge1_1Customer.bundle/`、`FUD/` 等本机不用的固件 |
| `macos-13.6.5/standalone-i386/` | `/usr/standalone/i386` | 17 / 0 | 28,725,507 | 全量 EFI 启动链：`Firmware.scap`、`apfs.efi`、`boot.efi`、`EfiLoginUI/`、`preboot.plist` 等 |
| `macos-13.6.5/applehda-resources/` | `/System/Library/Extensions/AppleHDA.kext/Contents/Resources` | 53 / 0 | 415,359 | AppleHDA 440.2 的全部 layout/Platforms 与本地化资源 |

合计 **891 个普通文件、2,291 个符号链接**（0 个断链）。
`manifest.tsv` 记录各树的字节数；`SHA256SUMS` 为逐文件哈希、`symlinks.tsv` 为逐链接（二者不随仓库，生成方式同）的
“路径 → 目标”。

注意：这台 `MacBookPro14,1` 的 BCM4350 Wi-Fi 驱动固件（macOS 7.77.111.1，`AirPortBrcmNIC 1400.1.1`）
**不在** `share-firmware/` 里，而是在 `BootKernelExtensions.kc` 内嵌的 `AirPortBrcmNIC` 二进制里。
它是本机驱动相关材料，随机器专属备份保存，见
[`models/macbookpro14-1/firmware/MACOS-ONLY.md`](../../models/macbookpro14-1/firmware/MACOS-ONLY.md)。
这份通用树中的 T1/T2、NFC、其它 Wi-Fi/BT 芯片固件则是为了“与本机硬件无关也要留底”而保存的。

## macos-12.7.6（MacBook10,1 第二台）

来源是 2017 款 12" MacBook 的第二台（i7-7Y75），macOS 12.7.6 (21H1320)，
EFI 529.140.2.0.0 / SMC 2.42f13；采集时经有线 `192.0.2.100` 取回。

| 本地路径 | 来源 | 文件 / 符号链接 | 字节 | 内容 |
|---|---|---:|---:|---|
| `macos-12.7.6/share-firmware/` | `/usr/share/firmware` | 484 / 1254 | 36,559,572 | Wi-Fi、蓝牙、multitouch `.mtprops`、`hidfw`、`isp` 全量；包含 C-4355/C-4364/C-4377/C-4378/C-4387 等与本机 BCM4350 无关的固件 |
| `macos-12.7.6/standalone/` | `/usr/standalone/firmware` | 77 / 128 | 92,405,775 | 含 T2 专用 `S4E/`、`t302/`、`SLAM/`；还有 `nfrestore/`、`iBridge1_1Customer.bundle/`、`MCDP29XX/`、`FUD/` 等 |
| `macos-12.7.6/standalone-i386/` | `/usr/standalone/i386` | 17 / 0 | 28,716,291 | 全量 EFI 启动链：`Firmware.scap`、`apfs.efi`、`boot.efi`、`im4m`、`EfiLoginUI/`、`preboot.plist` 等 |
| `macos-12.7.6/applehda-resources/` | `/System/Library/Extensions/AppleHDA.kext/Contents/Resources` | 91 / 0 | 456,134 | AppleHDA 340.2 的全部 layout/Platforms 与本地化资源 |

合计 **669 个普通文件、1,382 个符号链接**。本机 BCM4350 的 Wi-Fi 固件同样不在
`share-firmware/`，而在 `BootKernelExtensions.kc` 里；机器专属增量见
[`models/macbook10-1/firmware/MACOS-ONLY.md`](../../models/macbook10-1/firmware/MACOS-ONLY.md)。

## macos-10.10.5（MacBook8,1，2026-12-24）

来源是 2015 款 12" Retina MacBook（`MacBook8,1`，Core M-5Y31，8 GB），macOS 10.10.5 (14F2511)，
Boot ROM `MB81.0174.B00` / SMC `2.25f87`；经 `owner@mb-12-01.local` 只读取回。目标机时钟为
NZDT，采集记录显示 2026-12-25 01:39（UTC 2026-12-24）。10.10.5 同样属于老布局：**没有**
`/usr/share/firmware` 与 `/usr/standalone/firmware`；Wi-Fi/蓝牙/摄像头固件内嵌在
`/System/Library/Extensions` 的 kext 中，EFI/SMC 胶囊在 `/usr/standalone/i386` 与 ESP。
使用 `dump-all-firmware-legacy.sh --all-kexts` 采集。

| 本地路径 | 来源 | 文件 / 符号链接 | 字节 | 内容 |
|---|---|---:|---:|---|
| `macos-10.10.5/kexts-all/` | `/System/Library/Extensions` | 3738 / 0 | 481,706,421 | 全量 241 个顶层条目（194 kext + 25 bundle + plugin/ppp）：`IO80211Family 7.3`（`AirPortBrcm4360 930.37.3` 内嵌 Broadcom `7.15.166.24.3`）、`IOBluetoothFamily 4.3.6f4`（20 个 Broadcom `.dfu`）、`AppleHDA 272.18.3`、`AppleCameraInterface 5.36.0` 等；含与本机无关、Linux 不可用的驱动 |
| `macos-10.10.5/standalone-i386/` | `/usr/standalone/i386` | 14 / 0 | 25,336,136 | `Firmware.scap`、`boot.efi`、`EfiLoginUI/` 等 EFI 启动链 |
| `macos-10.10.5/applehda-resources/` | AppleHDA `Resources/` | 126 / 0 | 562,555 | AppleHDA 272.18.3 的 layout/Platforms `.xml.zlib` 与本地化资源 |
| `macos-10.10.5/applehda/` | 上述 `.xml.zlib` 解压 | 92 / 0 | 6,917,487 | 92 个 `layout*/Platforms` XML（CS4208 参考 `layout100`） |

合计 **3,970 个普通文件、0 个符号链接**。与既有六份归档相比，本树贡献 **1,575 个新 SHA256**
（3,970 个文件中有 2,007 个文件的哈希未在既有归档出现；`kexts-all` 1,990、`standalone-i386` 1、
`applehda` 5、`applehda-resources` 11）。版本特征：**IO80211Family 7.3**（`AirPortBrcm4360
930.37.3` 内嵌 BCM4350 的 `7.15.166.24.3`）、**IOBluetoothFamily 4.3.6f4**（本机 BCM4350C1
UART，`v82 c5384`）、**AppleHDA 272.18.3**（CS4208，layout 100）、**AppleCameraInterface 5.36.0**。
从该 kext 的 `__DATA,ISP_FIRMWARE` 段解出的摄像头 ISP 固件是 **S2ISP-01.40.00**
（1,421,316 字节，SHA256 `504fcf1565bf10d61b31a12511226ae51991fb55d480f82de202a2f7ee9c966e`），
比项目在用的 5.60.0（S2ISP-01.57.00，`240ef2e9…4330`）旧，只作研究/对照，
**不要把 Linux 的 `facetimehd` 固件换成这个旧版**。

本机 EFI（ESP 上只有通用 `Firmware.scap`，NVRAM 引用的 `MB81_0174_B00_LOCKED.fd` 不在磁盘）、
`info/`、选定的 `kexts/`、`found/`、`kexts-local/`（含第三方 `SoftRAID.kext`）与摄像头旧固件留在
../../models/macbook8-1/firmware/macos-only/macos-10.10.5/，
不要当通用材料使用；说明见
[`models/macbook8-1/firmware/README.md`](../../models/macbook8-1/firmware/README.md)。

## macos-10.11.6（MacBookPro12,1 第二台，2026-12-21）

来源是同型号第二台（2015 Early 13" Retina，i5-5257U，8 GB），macOS 10.11.6 (15G22010)，
Boot ROM `489.0.0` / SMC `2.28f7`；经 `owner@192.0.2.118` 只读取回（密码不入库）。
10.11.6 与 10.8.5 一样属于老布局：**没有** `/usr/share/firmware`，也**没有** `/usr/standalone/firmware`
（不是采集缺失）；Wi-Fi/蓝牙/摄像头固件内嵌在 `/System/Library/Extensions` 的 kext 中，
EFI/SMC 胶囊在 `/usr/standalone/i386` 与 ESP。使用 `dump-all-firmware-legacy.sh --all-kexts` 采集。

| 本地路径 | 来源 | 文件 / 符号链接 | 字节 | 内容 |
|---|---|---:|---:|---|
| `macos-10.11.6/kexts-all/` | `/System/Library/Extensions` | 3558 / 0 | 614,016,348 | 全量 275 个顶层条目（216 kext + 37 bundle + 12 plugin + 10 ppp）：多芯片 Wi-Fi 内嵌固件（本机 BCM43602 在 `AirPortBrcm4360`，7.21.95.178）、22 个 Broadcom 蓝牙 `.dfu`（含 `20703_8290/8291/8294`，其中 13 个为新哈希）、AMD/NVIDIA GPU、AppleHDA 274.12 等；含与本机无关、Linux 不可用的驱动 |
| `macos-10.11.6/standalone-i386/` | `/usr/standalone/i386` | 14 / 0 | 25,357,128 | `Firmware.scap`、`boot.efi`、`EfiLoginUI/` 等 EFI 启动链 |
| `macos-10.11.6/applehda-resources/` | AppleHDA `Resources/` | 132 / 0 | 604,056 | AppleHDA 274.12 的 layout/Platforms `.xml.zlib` 与本地化资源 |
| `macos-10.11.6/applehda/` | 上述 `.xml.zlib` 解压 | 98 / 0 | 7,755,501 | 98 个 `layout*/Platforms` XML（CS4208 参考 `layout123`） |

合计 **3,802 个普通文件、0 个符号链接**。与既有五份归档相比，本树贡献 **1,986 个新 SHA256**
（3,802 个文件中有 2,523 个文件的哈希未在既有归档出现；`kexts-all` 2,449、`standalone-i386` 9、
`applehda` 31、`applehda-resources` 34）。版本特征：**IO80211Family 11.1**（`AirPortBrcm4360`
内嵌 BCM43602 固件 `7.21.95.178.1a2`）、**IOBluetoothFamily 4.4.6**（本机 BCM20703A1 USB，
`v119 c4633`）、**AppleHDA 274.12**（CS4208，layout 123）、**AppleCameraInterface 5.46.0**。
从该 kext 的 `__DATA,ISP_FIRMWARE` 段解出的摄像头 ISP 固件是 **S2ISP-01.43.00**
（1,425,412 字节，SHA256 `e3e6034a67dfdaa27672dd547698bbc5b33f47f1fc7f5572a2fb68ea09d32d3d`），
比项目在用的 5.60.0（S2ISP-01.57.00，`240ef2e9…4330`）旧，只作研究/对照，
**不要把 Linux 的 `facetimehd` 固件换成这个旧版**。

本机 EFI（`MBP121.fd` 与通用 `Firmware.scap` 均与 12.7.6 第一台同哈希）、`info/`、选定的 `kexts/`、
`found/`、`kexts-local/` 与摄像头固件留在
../../models/macbookpro12-1/firmware/macos-only/macos-10.11.6/，
不要当通用材料使用；说明见
[`models/macbookpro12-1/firmware/MACOS-ONLY.md`](../../models/macbookpro12-1/firmware/MACOS-ONLY.md)。

## macos-10.8.5（MacBookAir5,1，2012 年 11" Air）

来源是 2012 年 11 英寸 MacBook Air（`MacBookAir5,1`），macOS 10.8.5 (12F45)，
Boot ROM `429.0.0` / SMC `2.4f19`。它早于现代固件布局：**没有** `/usr/share/firmware`，
也**没有** `/usr/standalone/firmware`（不是采集缺失）。Wi-Fi/蓝牙/摄像头固件内嵌在
`/System/Library/Extensions` 的 kext 中，EFI/SMC 胶囊在 `/usr/standalone/i386` 与 ESP。

| 本地路径 | 来源 | 文件 / 符号链接 | 字节 | 内容 |
|---|---|---:|---:|---|
| `macos-10.8.5/kexts-all/` | `/System/Library/Extensions` | 4148 / 0 | 317,582,447 | 全量 225 个顶层条目（185 kext + 20 bundle + 20 plugin/ppp）；含多芯片 Wi-Fi 驱动内嵌固件（本机用 AirPortBrcm4331；AirPortBrcm4360/Atheros 等与本机无关）、19 个 Broadcom 蓝牙 `.dfu`、AMD/NVIDIA GPU、AppleHDA 等 |
| `macos-10.8.5/standalone-i386/` | `/usr/standalone/i386` | 13 / 0 | 25,014,838 | `Firmware.scap`、`boot.efi`、`EfiLoginUI/`、`tmbootpicker.efi` 等 EFI 启动链 |
| `macos-10.8.5/applehda-resources/` | AppleHDA `Resources/` | 108 / 0 | 431,131 | 原始 `layout*/Platforms .xml.zlib` 与本地化资源 |
| `macos-10.8.5/applehda/` | 上述 `.xml.zlib` 解压 | 78 / 0 | 5,272,027 | 78 个 `layout*/Platforms` XML（CS4206 参考 `layout85`） |

合计 **4,347 个普通文件、0 个符号链接**。2026-12-19 又用同版本 `MacBookAir4,2`（13" Mid 2011，
OS X 10.8.5）复核：其 `kexts-all`/`standalone-i386`/`applehda` 与本目录逐文件同哈希，
未产生新固件哈希，因此本目录内容不变；该机全量备份（含只有通用 `Firmware.scap` 的 EFI）见
[`models/macbookair4-2/firmware/`](../../models/macbookair4-2/firmware/README.md)。
2026-12-23 的 `MacBookAir5,2`（13" Mid 2012，同为 OS X 10.8.5 / 12F45）复核结果相同：
全量 425 MB / 5,016 文件，所有非 `info/` 文件与 Air4,2 逐哈希相同，仍无新固件哈希，本目录不变；
见 [`models/macbookair5-2/firmware/`](../../models/macbookair5-2/firmware/README.md)。

本机 EFI（含 `MBA51.scap`）、`info/`、选定的
`kexts/` 与 `found/` 留在
../../models/macbookair5-1/firmware/macos-only/，
不要当通用材料使用；说明和完整哈希见
[`models/macbookair5-1/firmware/MACOS-ONLY.md`](../../models/macbookair5-1/firmware/MACOS-ONLY.md)。

## macos-10.15.7（MacBook10,1 第三台，2026-12-19）

来源是 2017 款 12" MacBook 的第三台（i5-7Y54），macOS 10.15.7 (19H15)，
EFI 529.140.2.0.0 / SMC 2.42f13；经 `owner@mb-12-03.local`（192.0.2.100）只读取回。
`/usr/share/firmware` 在本机只有 `wifi/`，`/usr/standalone/firmware` 只有 `FUD/`、
`iBridge1_1Customer.bundle/` 与 `nfrestore/`；四棵通用树按本机实际存在的完整内容镜像：

| 本地路径 | 来源 | 文件 / 符号链接 | 字节 | 内容 |
|---|---|---:|---:|---|
| `macos-10.15.7/share-firmware/` | `/usr/share/firmware` | 353 / 496 | 6,081,782 | 仅 `wifi/`（C-4355__s-C1、C-4364__s-B2/B3、C-4377__s-B3、C-4378__s-B1 等），含与本机 BCM4350 无关的芯片固件 |
| `macos-10.15.7/standalone/` | `/usr/standalone/firmware` | 64 / 0 | 75,705,422 | `FUD/MultiUpdater`、`iBridge1_1Customer.bundle`、`nfrestore`；本机无 T2，没有 `S4E`/`t302` 等 |
| `macos-10.15.7/standalone-i386/` | `/usr/standalone/i386` | 43 / 0 | 29,326,424 | 19H15 EFI 启动链：`Firmware.scap`、`apfs.efi`/`apfs_aligned.efi`、`boot.efi`、`im4m`、`EfiLoginUI`、`SecureBoot.bundle` |
| `macos-10.15.7/applehda-resources/` | AppleHDA `Resources/` | 91 / 0 | 455,784 | AppleHDA 283.15 的全部 layout/Platforms 与本地化资源 |

合计 **551 个普通文件、496 个符号链接**。与既有四份归档相比，本树贡献的新哈希集中在
`standalone-i386`（`apfs.efi`、`apfs_aligned.efi`、19 个 `im4m`、SecureBoot 的 CodeSignature 与
`BuildManifest.plist`）与 `standalone/FUD/MultiUpdater` 的 19 个 `im4m`；其余 Wi-Fi、iBridge、
nfrestore、AppleHDA Resources 与既有版本同哈希。
同版本 10.15.7 此前只有 MacBookAir7,2 的 19H2（保存在 `models/macbookair7-2/firmware/macos-only/`），
本机是 19H15，EFI/kext 是独立哈希。机器专属的 EFI、kext、摄像头 ISP 与 HDA XML 在
../../models/macbook10-1/firmware/macos-only/macos-10.15.7/（仅本机，已 gitignore）。

## 为什么单独放

这是“研究材料”层：它不服务某一台机器的 Linux 驱动，也不意味着要把 macOS 固件拷进
`/lib/firmware`。把它们与机器专属目录分开，避免：

- 把其他芯片的固件误认为本机需要（例如 C-4355/C-4364/C-4377 的 Wi-Fi 固件）；
- 把 T1/T2 的 `iBridge`、`S4E`、`t302`、`nfrestore` 混进普通机型的部署；
- 以后换机时把“某台机器采到的 OS 版本固件目录”误写成“某机型的 Linux 所需固件”；
- 10.8/10.11 这类老系统把固件内嵌在 kext 里，保留整棵 Extensions 才能覆盖其它 Wi-Fi/GPU 固件。

机器专属材料——EFI、KernelCollections、kext、本机 BCM4350 Wi-Fi 驱动、本机更新载荷等——仍在
`models/<slug>/firmware/macos-only/`，不要与这里的通用材料混放。

## 采集与校验

- **macos-11.6**：在 macOS 上以 `COPYFILE_DISABLE=1 tar -czf` 经 SSH 流式传回，本地 GNU tar 解包；
  逐项对比 534 个普通文件的 SHA256 与 1,020 个符号链接的名字/目标，0 缺失、0 多余、0 不一致。
  逐文件哈希在 `SHA256SUMS`，符号链接在 `symlinks.tsv`（均由你自己的转储生成）。
- **macos-13.6.5**：逐棵在 macOS 上用 `COPYFILE_DISABLE=1 tar --format pax` 通过 SSH 流式传回，
  本地以 GNU tar 解包；再逐棵比较源机与本地：
  - **891 个普通文件的 SHA256：0 缺失、0 多余、0 不一致**；
  - **2,291 个符号链接的名字与目标：0 缺失、0 多余、0 不一致**；
  - 0 个断链。
- **macos-12.7.6**：以 root 用 macOS 自带 bsdtar 3.5.1 流式传回；逐项对比 669 个文件的
  SHA256 与 1,382 个符号链接，0 缺失、0 多余、0 不一致。
- **macos-10.8.5**：目标机上以 `scripts/macos/dump-all-firmware-legacy.sh --all-kexts`
  生成完整 dump（5,019 文件），目标机与本地各校验一次 5,017 / 5,017；再抽取
  `kexts-all`、`standalone-i386`、`applehda-resources`、`applehda` 回传，4,347 个文件
  全部 SHA256 通过，0 个符号链接。
- **macos-10.10.5**：MacBook8,1，按老系统流程用 `dump-all-firmware-legacy.sh --all-kexts`
  生成完整 dump（4,639 文件），目标机与本地各校验 `SHA256SUMS` 4,638 / 4,638；抽取四棵通用树
  回传，3,970 个文件全部 SHA256 通过，0 个符号链接。采集时修正了 legacy 脚本对 BCM1570 摄像头
  的 UVC 误判，见 [`models/macbook8-1/firmware/README.md`](../../models/macbook8-1/firmware/README.md)。
- **macos-10.11.6**：同型号第二台，按老系统流程用 `dump-all-firmware-legacy.sh --all-kexts`；
  目标机与本地各校验 `SHA256SUMS` 4,480 / 4,480；抽取四棵通用树回传，3,802 个文件
  全部 SHA256 通过，0 个符号链接。
- 本地解包用户是 `amon`，没有保留目标机的 `root:wheel` 属主（`macos-13.6.5` 也未保留
  `SCHILY.fflags` 等扩展头）；文件内容、路径、符号链接与 `SHA256SUMS` 已校验。
- `macos-10.15.7`：由 `models/macbook10-1/firmware/macos-only/macos-10.15.7/` 的全量 dump 抽出四棵通用树，
  551 个文件与 496 个符号链接全部校验通过；相对既有四份归档，本树新增 `standalone-i386` 与 FUD 的
  EFI/`im4m` 哈希（机器专属部分见模型目录）。
- `SHA256SUMS` 覆盖七份归档的 14,764 个普通文件；`symlinks.tsv` 覆盖 5,189 个符号链接
  （10.8.5、10.10.5 与 10.11.6 没有符号链接）。
  目录大小会因 APFS 克隆/硬链接与 Linux 实际占用不同，字节数以 `manifest.tsv` 的普通文件总和为准。

## 使用限制

- 这些是 Apple 版权固件/驱动；仅为本机备份，不要再分发。
- 它们不能替代 macOS 安装盘；回滚仍应依赖 Time Machine / Internet Recovery。
- 研究时优先在副本上操作；不要用这些 blob 覆盖 Linux 的 `linux-firmware`，也不要把蓝牙
  `.hex`/`.dfu` 当成 `.hcd` 使用。
