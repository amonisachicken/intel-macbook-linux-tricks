# 固件结论 — MacBookAir5,1

> 采集：2026-12-16 20:15 CST；macOS 10.8.5；脚本
> [`scripts/macos/dump-all-firmware-legacy.sh`](../../../../../scripts/macos/debian/dump-all-firmware-legacy.sh)
> 加 `--all-kexts`（把所有驱动/固件容器都取回，包括本机无关、Linux 不可用的）。
> 全量转储在 `macos-only/`（**433 MB / 5017 个文件**，tar.gz 约 200 MB，SHA256
> `a1e54ef5a37bf38cb52ec2d411e15bd9ea90fb53e5add8ae43249d24cba1ada7`），
> `SHA256SUMS` 已逐文件校验通过（5017/5017）。
> **Apple 版权，仅个人设备备份，不要再分发。** `macos-only/` 已在 `.gitignore` 中。

## 1. 结论先看

| 部件 | macOS 证据 | Linux 是否需要这份转储 | 结论 |
|---|---|---|---|
| Wi-Fi BCM43224 | `AirPort_Brcm4331` 驱动；`14e4:4353` | **不需要** | Linux 用 `brcmsmac` + Debian `firmware-brcm80211` 的 `bcm43xx-0.fw`/`bcm43xx_hdr-0.fw` |
| 蓝牙 BCM20702A1 | USB `05ac:821f`；19 个 Broadcom `.dfu`，本机 `20702_821F.dfu` | **不需要**（Debian 实测） | `btusb`+`btbcm`；`hci0` 正常，未请求 `.hcd`；`.dfu` 仅备份；配对待测 |
| 音频 CS4206 | layout 85；`AppleHDAFunctionGroupCS4206` | 不需要固件 | 内核 `snd_hda_codec_cirrus`；Debian 实测自动 Apple 通用 quirk；保留 layout 作参考 |
| 摄像头 05ac:8510 | UVC；`/dev/video0` | 不需要 | `uvcvideo`；固件在设备内 |
| GPU HD 4000 | `AppleIntelHD4000Graphics`；`8086:0166` | 不需要 | `i915`；VBIOS 在 EFI/GPU ROM，文件系统无独立文件 |
| EFI / SMC | `Firmware.scap` + `MBA51.scap` | 不需要（Linux 不刷写） | 保留作回滚/比对 |
| SSD / 电池 | Samsung MZNTN512HDJH / bq20z451 | 不可提取 | 控制器/电量计固件在芯片内 |

一句话：**这台机器的 Linux 侧同样没有“必须从 macOS 搬”的 Wi-Fi 固件；
Debian 13 实测蓝牙也不需要 `.hcd`。** 全量转储的价值是备份、比对、提取和
以后排障，不是装机前置条件。

> `manifest.tsv` 是转储时的快照；其中 `linux_target` 字段是脚本的通用提示。
> **本机结论以本文件为准。**

## 2. 本次“所有固件”包含什么

发起人要求把**与本机硬件无关的、以及在 Linux 上用不了的**容器也取回。
因此本次使用 `--all-kexts`，不是只挑本机需要的几个 kext：

- **整个 `/System/Library/Extensions`**：185 个 kext，约 315 MB；包含
  NVIDIA/AMD/Intel 多代 GPU、FireWire、RAID、WWAN、Thunderbolt、各类存储/
  网络控制器驱动等。其中大部分与本机无关，仅作研究比对。
- **所有 Broadcom 蓝牙 DFU**：19 个（2046_820F/8210/…、2070_8218/821A/821B、
  20702_821D/821F/8281/8286/…/828F），不只本机的 `20702_821F.dfu`。
- **IO80211Family 全量**：`AirPortBrcm4331`、`AppleAirPortBrcm43224`、
  `AirPortBrcm4360`、`AirPortAtheros40` 插件全部保留（含本机不用的芯片）。
- **AppleHDA 全部 77 个 `.zlib`**（76 个 `layout*.xml` + `Platforms.xml`）已解压到
  `applehda/`，不只本机的 `layout85`。
- **整个 `/usr/standalone/i386`**（24 MB：`boot.efi`、`EfiLoginUI`、`tmbootpicker`、
  `Firmware.scap` 等）全部复制。
- **EFI 分区**：`efi/EFI/` 下全部内容；另有 root 卷 `Firmware.scap`。
- **兜底搜索**：`found/` 里是按 `.scap/.hcd/.dfu/.fw/.bin/...` 搜到的文件
  （与 `kexts/`、`standalone-i386/` 有部分重复是预期）。
- **其他位置已检查**：`Recovery HD`（disk0s3）里只有 `com.apple.recovery.boot`，
  无 `.scap/.dfu/.hcd/.fw/...`；`/System/Library/CoreServices/Firmware Updates` 为空；
  `/Library/Updates` 为空。整个 root 卷的固件类文件搜索没有发现 kext 之外的额外容器。

## 3. 目录与内容

```text
firmware/
├── manifest.tsv          # 逐组件结论（从全量转储复制）
├── README.md             # 本文件
└── macos-only/           # 全量转储（.gitignore）
    ├── efi/EFI/          # EFI 分区 EFI/ 全部内容
    │   ├── APPLE/EXTENSIONS/Firmware.scap     # 15.7 MB
    │   ├── APPLE/FIRMWARE/MBA51.scap          # 8.45 MB，机型专用
    │   ├── APPLE/CACHES/…                     # EFI 缓存（非固件）
    │   └── BOOTLOG*
    ├── efi/Firmware-standalone-i386.scap      # root 卷 /usr/standalone/i386/Firmware.scap
    ├── standalone-i386/                       # 整个 /usr/standalone/i386
    ├── kexts-all/                             # 整个 /System/Library/Extensions（315 MB）
    ├── kexts/                                 # 已知固件容器（按用途挑出的快照）
    ├── kexts-local/                           # /Library/Extensions（本机为空）
    ├── applehda/                              # 77 个解压后的 HDA XML
    ├── found/                                 # 固件类文件兜底搜索
    ├── info/                                  # system_profiler/ioreg/kextstat/nvram/pmset 快照
    ├── manifest.tsv
    ├── README.md                              # 脚本生成的本机转储说明
    └── SHA256SUMS                             # 5017 个文件哈希
```

## 4. 关键文件与哈希

| 文件 | 大小 | SHA256（前 12 位） | 说明 |
|---|---|---|---|
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | 15,729,264 | `ee783355cc13` | EFI/SMC 等固件更新胶囊；与 3,1 机型转储同哈希 |
| `efi/EFI/APPLE/FIRMWARE/MBA51.scap` | 8,454,768 | `3ac6182098f2` | 机型专用胶囊；`strings` 可见 `Model: MBA51` |
| `efi/Firmware-standalone-i386.scap` | 15,729,264 | `ee783355cc13` | root 卷上的同一 `Firmware.scap` |
| `kexts/IOBluetoothFamily.kext/…/20702_821F.dfu` | 41,394 | `2231c1b44812` | 本机蓝牙 DFU；不是 Linux `.hcd`；Debian 实测未用到 |
| `kexts/IO80211Family.kext/…/AirPortBrcm4331` | 2.3 MB | 见 `SHA256SUMS` | macOS 实际加载的 Wi-Fi kext 二进制（含内嵌固件） |
| `kexts/IO80211Family.kext/…/AppleAirPortBrcm43224` | 3.3 MB | 见 `SHA256SUMS` | 另一份 Broadcom Wi-Fi 驱动（本机未加载） |
| `applehda/layout85.xml` | 解压后 | `9c2133861de7` | 本机 CS4206 layout |
| `applehda/Platforms.xml` | 解压后 | `5da6a65a73b4` | HDA 平台配置 |

**观察**：`Firmware.scap` 与 MacBookAir3,1 的全量转储 SHA256 完全相同
（`ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`）；
新机多出的 `MBA51.scap` 是机型专用文件。前者更像是多机型共用的更新胶囊/
通用载荷，具体内部组件尚未解析；两者都保留。

## 5. 不可提取 / 没有独立文件的

- **SMC 等 EFI 载荷**：封装在 EFI capsule（`Firmware.scap` / `MBA51.scap`）中，
  没有独立 SMC 固件文件。
- **GPU VBIOS**：在 GPU ROM/EFI 中；文件系统没有独立文件（Intel HD 4000）。
- **SSD 控制器固件**：Samsung MZNTN512HDJH-00000 的固件不可从 macOS 用户态提取。
- **电池电量计固件**：bq20z451 的固件不可从用户态提取。
- **摄像头固件**：`05ac:8510` 是 USB UVC 设备，固件在设备内，磁盘上没有。
- **蓝牙固件**：本机只有 Apple 的 `.dfu`；Linux 的 `.hcd` 一般不在 macOS 中。

## 6. 怎么复现

```bash
# 在 macOS 上（需要 root）
sudo bash scripts/macos/dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw

# 从 Linux 取回
/tmp/macssh 'cat /tmp/mac-all-fw.tar.gz' > /tmp/mac-all-fw.tar.gz
mkdir -p models/macbookair5-1/firmware/macos-only
tar -xzf /tmp/mac-all-fw.tar.gz -C models/macbookair5-1/firmware/macos-only --strip-components=1
cd models/macbookair5-1/firmware/macos-only && sha256sum -c SHA256SUMS
```

> `macos-only/README.md` 是脚本生成的转储说明；本文件是这台机器的权威结论。
> `manifest.tsv` 的 `status` 含义：`ref` = 已备份、`missing` = 源路径不存在、
> `none` = 没有可提取文件、`info` = 信息快照。
