# 固件结论 — MacBookAir4,2

> 采集：2026-12-19 22:14 CST；macOS 10.8.5 (12F45)；Boot ROM `135.0.0`；
> SMC `1.73f66`；脚本
> [`scripts/macos/dump-all-firmware-legacy.sh`](../../../../../scripts/macos/debian/dump-all-firmware-legacy.sh)
> 加 `--all-kexts`（所有驱动/固件容器，包括本机无关、Linux 不可用的）。
> 全量转储在 `macos-only/`（**425 MB / 5,016 个文件**，tar.gz 204,854,043 B，
> SHA256 `c096f5f89925c38df34fb17d4e09c33ecb69debdfe4d3a6df75930e2bf3aac93`）。
> `SHA256SUMS` 已逐文件校验：**5,014/5,014 通过**（`README.md` 在生成清单后追加，
> 不在清单内）。
> **Apple 版权，仅个人设备备份，不要再分发。** `macos-only/` 已在 `.gitignore` 中。

## 1. 结论先看

| 部件 | macOS 证据 | Linux 是否需要这份转储 | 结论 |
|---|---|---|---|
| Wi-Fi BCM43224 | PCI `14e4:4353`；`AirPort_Brcm4331`；固件 `5.106.98.100.17` | **不需要** | Linux 用 `brcmsmac` + Debian `firmware-brcm80211` 的 `bcm43xx-0.fw`/`bcm43xx_hdr-0.fw` |
| 蓝牙 BCM20702A1 | USB `05ac:821f`；`20702_821F.dfu` | **不需要**（与 5,1 同芯片，5,1 已实测） | `btusb`+`btbcm`；5,1 实测 `hci0` 正常且未请求 `.hcd`；4,2 待实测 |
| 音频 CS4206 | layout 91；SSID `0x106b:0x5b00` | 不需要固件 | 内核 `snd_hda_codec_cirrus`；专用 `CS420X_MBA42` quirk，**不要 `model=mbp55`** |
| 摄像头 05ac:850a | UVC；`AppleCameraInterface` | 不需要 | `uvcvideo`；固件在设备内 |
| GPU HD 3000 | `8086:0116`；`AppleIntelHD3000Graphics` | 不需要 | `i915`；VBIOS 在 EFI/GPU ROM，文件系统无独立文件 |
| EFI / SMC | Boot ROM 135.0.0；SMC 1.73f66；EFI 仅 `Firmware.scap` | 不需要（Linux 不刷写） | 保留作回滚/比对；本机没有 `MBA41*.scap` |
| SSD / 电池 | APPLE SSD SM256C / bq20z451 | 不可提取 | 控制器/电量计固件在芯片内 |

一句话：**这台机器没有“必须从 macOS 搬”的 Wi-Fi/蓝牙固件；
本次转储主要是备份、型号证据和与 3,1/5,1 的逐字节比对材料。**

> `manifest.tsv` 是转储时的快照；其中 `linux_target` 字段是脚本的通用提示。
> **本机结论以本文件为准。**

## 2. 本次“所有固件”包含什么

发起人要求把**与本机硬件无关的、以及在 Linux 上用不了的**容器也取回，
因此使用 `--all-kexts`：

- **整个 `/System/Library/Extensions`**：185 个 kext / 约 315 MB，包含
  NVIDIA/AMD/Intel 多代 GPU、FireWire、RAID、WWAN、Thunderbolt、各类存储/
  网络控制器驱动等；大部分与本机无关。
- **所有 Broadcom 蓝牙 `.dfu`**：19 个（在已选 `kexts/IOBluetoothFamily.kext`
  内；`kexts-all` 与 `found/` 中另有重复副本）。
- **IO80211Family 全量**：`AirPortBrcm4331`、`AppleAirPortBrcm43224`、
  `AirPortBrcm4360`、`AirPortAtheros40` 等插件全部保留。
- **AppleHDA 全部 78 个 `.xml`** 已解压到 `applehda/`（含 `Platforms.xml`），
  不只是本机的 `layout91.xml`。
- **整个 `/usr/standalone/i386`**（24 MB：`boot.efi`、`EfiLoginUI`、
  `tmbootpicker`、`Firmware.scap` 等）。
- **EFI 分区**：仅 `EFI/APPLE/EXTENSIONS/Firmware.scap`；另有 root 卷
  `/usr/standalone/i386/Firmware.scap`。
- **兜底搜索**：`found/` 里按 `.scap/.hcd/.dfu/.fw/.bin` 等搜到的文件。
- **信息快照**：`info/` 下 25 个 `system_profiler`/`ioreg`/`kextstat`/
  `nvram`/`pmset` 等输出。

### 额外检查过的位置

- `/System/Library/CoreServices/Firmware Updates`：空。
- `/Library/Updates`：空。
- Recovery HD（`disk0s3`）：没有 `.scap/.dfu/.hcd/.fw/.bin`。
- 空的 exFAT `Linux` 卷（`disk0s4`）：没有固件文件。
- EFI 中没有 OpenCore/Clover 或其它第三方引导；`EFI/APPLE/FIRMWARE` 不存在。

## 3. 与第 2 号（MacBookAir5,1）的逐文件比对

4,2 的全量转储与 5,1 的 macOS 10.8.5 转储高度重合：

- 4,2 的 **5,014 个受 SHA256 保护文件**在 5,1 中都有**同路径**文件；
- 其中 **4,989 个文件逐字节一致**（固件、kext、HDA XML、standalone、
  `found/` 等）；
- 只有 **24 个 `info/` 快照**和 `manifest.tsv` 的哈希不同（都是机器/时间
  相关信息）；
- 5,1 比 4,2 多 3 个文件：`MBA51.scap` 和 EFI 下两个 `.cbl` 缓存；
- **4,2 没有 `MBA41*.scap`，也没有任何自己的机型专用 `.scap`。**

因此：

- **本轮没有新增项目尚未收录的二进制固件载荷**；4,2 的新信息主要是
  Boot ROM/SMC 版本、硬件快照、分区和 USB/音频差异。
- 4,2 的 `Firmware.scap` 与 3,1、5,1 同哈希，说明这份胶囊在多个 10.8.5
  机型上相同；5,1 的 `MBA51.scap` 才是它自己的机型专用胶囊。
- 4,2 的 Boot ROM 已是 `135.0.0`、SMC 已是 `1.73f66`；本机无需因此刷写任何
  固件。若将来要做“4,2 专用 EFI 更新包”的完整归档，只能另行从 Apple
  提供的更新中补齐，**不能从这台机器的 EFI 里找到**。

## 4. 目录与内容

```text
firmware/
├── manifest.tsv          # 逐组件结论（从全量转储复制）
├── README.md             # 本文件
└── macos-only/           # 全量转储（.gitignore）
    ├── efi/              # 只有 APPLE/EXTENSIONS/Firmware.scap + root 卷副本
    ├── standalone-i386/  # 13 个文件，约 24 MB
    ├── kexts-all/        # 185 个 kext / 4,148 个文件 / 约 315 MB
    ├── kexts/            # 727 个已知容器文件（19 个 .dfu）
    ├── kexts-local/      # /Library/Extensions（本机为空）
    ├── applehda/         # 78 个解压后的 HDA XML
    ├── found/            # 20 个兜底搜索结果
    ├── info/             # 25 个信息快照
    ├── manifest.tsv
    ├── README.md         # 脚本生成的转储说明
    └── SHA256SUMS        # 5,014 个文件哈希
```

`kexts-all/` 的 4,148 个文件与 5,1 完全一致。`found/` 与 `kexts/`、`kexts-all/`
有部分重复是预期；`SHA256SUMS` 覆盖重复文件但不会重复计数去重。

## 5. 关键文件与哈希

| 文件 | 大小 | SHA256（前 12 位） | 说明 |
|---|---|---|---|
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | 15,729,264 | `ee783355cc13` | EFI/SMC 等固件更新胶囊；与 3,1、5,1 同哈希 |
| `efi/Firmware-standalone-i386.scap` | 15,729,264 | `ee783355cc13` | root 卷上的同一 `Firmware.scap` |
| `efi/EFI/APPLE/CACHES` | — | — | 本机不存在；5,1 有两个 `.cbl` |
| `efi/EFI/APPLE/FIRMWARE/MBA41.scap` | — | — | **本机不存在** |
| `kexts/.../20702_821F.dfu` | 41,394 | `2231c1b44812` | 本机蓝牙 DFU；不是 Linux `.hcd` |
| `applehda/layout91.xml` | 解压后 | `c83be40ce652` | 本机 CS4206 layout；Linux quirk 对照 |
| `applehda/Platforms.xml` | 解压后 | `5da6a65a73b4` | HDA 平台配置 |
| 转储 tar.gz | 204,854,043 | `c096f5f89925` | 本地归档（不作为长期交付物） |

**观察**：`Firmware.scap` 与 MacBookAir3,1、MacBookAir5,1 的全量转储 SHA256
完全相同；4,2 没有像 5,1 那样留下 `MBA51.scap` 一类的机型专用胶囊。
这不影响当前可启动性，也不代表 Linux 需要该文件。

## 6. 不可提取 / 没有独立文件的

- **SMC 等 EFI 载荷**：封装在 EFI capsule（本机只有 `Firmware.scap`）中，
  没有独立 SMC 固件文件。
- **GPU VBIOS**：在 GPU ROM/EFI 中；HD 3000 在文件系统没有独立文件。
- **SSD 控制器固件**：APPLE SSD SM256C 的固件不可从 macOS 用户态提取。
- **电池电量计固件**：bq20z451 的固件不可从用户态提取。
- **摄像头固件**：`05ac:850a` 是 USB UVC 设备，固件在设备内，磁盘上没有。
- **蓝牙固件**：本机只有 Apple 的 `.dfu`；Linux 的 `.hcd` 一般不在 macOS 中。
  与 5,1 同芯片的既有 Debian 实测表明 `btusb`/`btbcm` 不需要 `.hcd`，
  但 4,2 装完仍要实测确认。

## 7. 怎么复现

```bash
# 在 macOS 上（需要 root）
sudo bash scripts/macos/dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw

# 从部署主机取回
ssh ... owner@mb-air-13.local \
  'cat /tmp/mac-all-fw.tar.gz' > /tmp/mac-all-fw.tar.gz
mkdir -p models/macbookair4-2/firmware/macos-only
tar -xzf /tmp/mac-all-fw.tar.gz \
  -C models/macbookair4-2/firmware/macos-only --strip-components=1
cd models/macbookair4-2/firmware/macos-only && shasum -a 256 -c SHA256SUMS
```

> `macos-only/README.md` 是脚本生成的转储说明；本文件是这台机器的权威结论。
> `manifest.tsv` 的 `status` 含义：`ref` = 已备份、`missing` = 源路径不存在、
> `none` = 没有可提取文件、`info` = 信息快照。
