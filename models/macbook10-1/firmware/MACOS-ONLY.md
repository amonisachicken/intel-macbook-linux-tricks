# macOS 专用固件备份（不适用于 Linux）

> 采集时间：2026-12-06，MacBook10,1，macOS 10.14.6 (18G103)（第一台，m3-7Y32）
> 存放：`firmware/macos-only/`（已 gitignore；约 26 MB，仅本机）
>
> **同型号第二台（i7-7Y75，macOS 12.7.6）**的增量固件另存于
> `firmware/macos-only/macos-12.7.6/`，见该目录的 `README.md`；
> **同型号第三台（i5-7Y54，macOS 10.15.7）**的全量固件另存于
> `firmware/macos-only/macos-10.15.7/`，见该目录的 `README.md`；
> 本文件以下内容仍对应第一台的 10.14.6。
>
> 这些文件给 macOS 回滚/排查留底，**不要**装进 Linux。Linux 实际使用的固件见
> `firmware/manifest.tsv` 与 `firmware/README.md`。

## 文件与哈希

| 文件 | 大小 | SHA256 | 来源 | 为什么 Linux 不用 |
|---|---|---|---|---|
| `efi/Firmware.scap` | 15 MB | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` | EFI 分区 `EFI/APPLE/EXTENSIONS/Firmware.scap` | Apple EFI/SMC 固件更新胶囊；Linux 不加载 |
| `kexts/AirPortBrcmNIC` | 8.4 MB | `0cb382381e13f83a3d0503b77457d70005f747b4af3984099180bb6af56d5ceb` | `IO80211Family.kext/.../AirPortBrcmNIC` | macOS Wi-Fi 驱动（固件 7.77.61.2）；Linux 用 linux-firmware 的 `brcmfmac4350c2-pcie.bin` |
| `kexts/IOBluetoothFamily` | 1.2 MB | `0693278a5d733ae913d05ab088603547ae5c8c3810352627b34bba2a198fcdd6` | `IOBluetoothFamily.kext/Contents/MacOS` | macOS 蓝牙栈（v127 c5602）；Linux 用 `8250_dw` + `hci_uart` + 芯片 ROM |
| `kexts/AppleCameraInterface` | 740 KB | `7584ba814b459308756538f33dc56418a94753946add3f364be33b102bc39904` | `AppleCameraInterface.kext/Contents/MacOS` | kext 本身仅 macOS；里面的 `ISP_FIRMWARE` 已解出为 Linux 可用的 `firmware/facetimehd/firmware.bin` |
| `applehda/layout102.xml` | 48 KB | `b1c635982a738870502f5997cb28f94a6700eae9901c2eb68e2ab7a6e94a05d7` | `AppleHDA.kext/Resources/layout102.xml.zlib` 解压 | macOS 的 CS4208 codec/GPIO 配置；Linux 用 `snd_hda_codec_cs420x`，此文件仅作排障参考 |
| `applehda/Platforms.xml` | 458 KB | `a1f788cb4f5cbd56ac70b8f356e2a349136c5392377a17dad8b2cecda83ed965` | `AppleHDA.kext/Resources/Platforms.xml.zlib` 解压 | 同上，macOS 专用 |

## 没有备份的

- `/usr/standalone/firmware/iBridge1_1Customer.bundle`（61 MB）：T1/T2 iBridge 用，本机无 T1/T2，不备份。
- `/usr/standalone/firmware/nfrestore`（11 MB）：与本机硬件无关，不备份。
- `EFI/APPLE/LOG/BOOT-1.LOG`：启动日志，不是固件。
- `Firmware.scap` 里可能包含 `MB101.fd` / SMC `5.92.0` 等更新载荷；第一台当前 Boot ROM 为
  `451.140.1.0.0`、SMC `2.42f13`，以系统实际版本为准。第二台当前 EFI 529.140.2.0.0 的
  `MB101.fd` 已单独取回。

## 第二台（i7-7Y75，macOS 12.7.6）

第二台采集于 2026-12-15。当前系统固件和驱动都比第一台的 10.14.6 新，增量已取回至
`macos-only/macos-12.7.6/`：

- 当前 EFI 完整镜像 `MB101.fd`（EFI 529.140.2.0.0，原在 ESP `EFI/APPLE/FIRMWARE/`）；
- EFI 更新载荷 `Mac-EE2EBD4B90B839A8-5.92.0.bin`，以及 `MultiUpdater.efi` / `HPMUtil.efi`；
- BCM4350 Wi-Fi 固件 **7.77.111.1**（`AirPort.BrcmNIC 1400.1.1`，目前只在 `BootKernelExtensions.kc` 内，尚未拆出独立 kext）；
- 新版 `AppleCameraInterface 7.9.1`、`IOBluetoothFamily 9.0.0`（蓝牙固件 v134 c5628）、`AppleHDA 340.2`、`IO80211Family 12.0`；
- 仍与第一台相同的：`Firmware.scap`（同一 hash）、摄像头 ISP 5.60.0、AppleHDA layout102/Platforms。

逐文件哈希见 `macos-only/macos-12.7.6/README.md` 与同目录 `SHA256SUMS`。
与机型无关的完整通用固件树（`/usr/share/firmware`、`/usr/standalone/firmware`、`/usr/standalone/i386`、
AppleHDA Resources）另存于仓库根 [`firmware/unassigned/macos-12.7.6/`](../../../firmware/unassigned/README.md)。


## 第三台（i5-7Y54，macOS 10.15.7）

第三台采集于 2026-12-19，macOS 10.15.7 (19H15)、EFI 529.140.2.0.0、SMC 2.42f13，
全量 dump 保存在 `macos-only/macos-10.15.7/`（原始 dump 646 个普通文件 / 496 个符号链接，含 `info/` 快照；本地补解与说明后归档 651 个普通文件）。
与仓库既有固件逐文件哈希比较，新增 50 个唯一哈希（17 个 info 快照 + 33 个固件/驱动）：

- Wi-Fi：`AirPortBrcmNIC 1400.1.1`，固件 **7.77.111.1**（`AirPortDriverBrcmNIC-1615.2`）——
  版本号与第二台 12.7.6 相同，但 Catalina 的独立 kext 二进制哈希与第二台 KC 内那枚不同；
- 蓝牙：`IOBluetoothFamily 7.0.6f7`，固件 **v127 c5602**（第二台是 v134 c5628）；
- 摄像头：`AppleCameraInterface 7.6.0`，`ISP_FIRMWARE` 解出后仍为 **5.60.0**，哈希与仓库相同；
- 音频：`AppleHDA 283.15`，`layout-id 102`；`layout102.xml` / `Platforms.xml` 解压后哈希与现有相同；
- EFI：`Firmware.scap` 仍是通用胶囊 `ee783355…88bc039`；19H15 的 `apfs.efi`、`apfs_aligned.efi`、
  19 个 `im4m`、SecureBoot 的 CodeSignature 与 `BuildManifest.plist` 是新哈希；
- `fud/MultiUpdater` 的 19 个 `MultiUpdater.efi.*.im4m` 与上述 `boot.efi.*.im4m` 同哈希；
- 已存在相同哈希而未另存强调：iBridge 恢复包、nfrestore、`/usr/share/firmware/wifi` 全树、
  AppleHDA Resources、蓝牙 DFU 镜像。

采集时 `dump-all-firmware.sh` 因本机没有 python3，摄像头分支的 `CAM_DIR` 未初始化而退出；
已修复脚本（见 `scripts/macos/dump-all-firmware.sh`），并在 Linux 侧补解出 `applehda/layout102.xml`、
`applehda/Platforms.xml` 与 `camera/ISP-firmware.bin`。目录内 `SHA256SUMS` 已重新生成，`NEW-HASHES.txt`
列出相对仓库的新固件/驱动哈希。

## 使用限制

- 这些是 Apple 版权固件/驱动；仅为本机备份，不要再分发。
- 它们不能替代 macOS 安装盘；回滚仍应依赖 Time Machine / Internet Recovery。
- Linux 侧不要用 macOS 的 Wi-Fi/BT blob 覆盖 `linux-firmware`，也不要把蓝牙 `.hcd` 塞给 BCM4350。
