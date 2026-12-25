# 固件结论 — MacBookPro5,1

> 采集：2026-12-22 21:22 HKT；macOS **10.5.8（9L31a）**；脚本
> [`scripts/macos/dump-all-firmware-legacy.sh`](../../../scripts/macos/debian/dump-all-firmware-legacy.sh)
> 加 `--all-kexts`（全量研究模式，包含无关/不可用驱动与固件容器）。
> 全量转储在 `macos-only/`（**342 MB / 5,224 个常规文件 + 1,665 个符号链接**；
> tar.gz **149,286,956 B**，SHA256 `02543874200aa27c72c85161cd3e636f6abb5a34dbcc321b7e96ceddff981243`）。
> `SHA256SUMS` **5,222/5,222 通过**（README 未列入；脚本生成时 README 尚未写入）。
> **Apple 版权，仅个人设备备份，不要再分发。** `macos-only/` 已在 `.gitignore` 中。

## 1. 结论先看

| 部件 | macOS 证据 | Linux 是否需要 | 结论 |
|---|---|---|---|
| Wi-Fi BCM4322 | `AppleAirPortBrcm4311` 3.6.7；BCM43xx 5.10.91.22；`14e4:432b` | **不能直接用这份驱动** | `brcmsmac` 不支持；Linux 候选 `wl` 或 `b43`。`b43-fwcutter` 021 无法从本机 10.5 驱动切出固件（unknown MD5），若要 `b43` 需另备 `b43/ucode16_mimo.fw` 等 |
| 蓝牙 BCM2046B1 | USB `05ac:8213`，BRCM2046 Hub 下；固件 v180 | 不需要从 macOS 搬 | 10.5 转储**没有** `IOBluetoothUSBDFU.kext` / `.dfu` / `.hcd`；Linux 预计由 `btusb`（含 reset quirk）工作，待实测 |
| 音频 ALC885 | codec `0x10ec0885`；layout-id 64；SSID `0x106b:4000` | 不需要固件 | Linux `snd_hda_codec_realtek`，`ALC885_MB5`（`model=mb5`）；10.5 的 layout 内嵌在 AppleHDA Info.plist，`applehda/` 为空 |
| 摄像头 05ac:8507 | Built-in iSight；UVC 复合设备 | 不需要 | `uvcvideo`；05ac:8507 无需旧 iSight 固件（0x8300 才需），待实测 |
| GPU 9400M + 9600M GT | NVIDIA NV50 系列；gMux 1.7.3 | 不需要 | Linux `nouveau`；VBIOS 在 GPU ROM/EFI，无独立文件；双 GPU 行为待实测 |
| EFI / SMC | `Firmware.scap` + 机型专用 `MBP51_007E_06B_LOCKED.scap` | 不需要（Linux 不刷写） | 保留作回滚/比对；更新包与 EFI 中的 capsule 同哈希 |
| HDD / 电池 | Hitachi HTS543225L9SA02 / bq20z951 | 不可提取 | 控制器/电量计固件在芯片内 |
| 更新目录 | `/System/Library/CoreServices/Firmware Updates/MacBookProEFIUpdateTwo-2.8/` | 不需要 | 内含与 EFI 相同的 MBP51 capsule；已一并取回 |

一句话：**本机 Linux 侧没有“必须从 macOS 搬”的 Wi-Fi/BT/摄像头固件；
BCM4322 的 Linux 驱动需要另行解决（`wl` 或外部 b43 固件）。**
本次新增的模型专属固件是 **`MBP51_007E_06B_LOCKED.scap`**（EFI 更新胶囊）。

## 2. 关键文件与哈希

| 文件 | 大小 | SHA256（前 12 位） | 说明 |
|---|---:|---|---|
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | 15,729,264 B | `ee783355cc13` | 通用 EFI/SMC 更新胶囊；与 3,1、4,2、5,1 的转储同哈希 |
| `efi/EFI/APPLE/FIRMWARE/MBP51_007E_06B_LOCKED.scap` | 4,260,464 B | `b244ba909b82` | **本机型专属** EFI 固件更新胶囊（Boot ROM B06）；旧机型转储中没有 |
| `firmware-updates/MacBookProEFIUpdateTwo-2.8/MBP51_007E_06B_LOCKED.scap` | 4,260,464 B | `b244ba909b82` | 与 EFI 中的 capsule 逐字节相同；macOS 更新包留存 |
| `kexts/IO80211Family.kext/.../AppleAirPortBrcm4311` | 3,712,860 B | `b07b07078a01` | 本机 `14e4:432b` 实际使用的 Wi-Fi 驱动；固件内嵌，不能直接给 Linux |
| `kexts/AppleHDA.kext/Contents/Info.plist` | 2,312 B | `c00d6d296bf2` | 10.5 格式；layout/Platforms 数据内嵌，不在独立 `.xml.zlib` |
| `kexts/IOBluetoothFamily.kext/.../BroadcomUSBBluetoothFirmwareDownload` | 306,328 B | `f077a2eb62dc` | 通用 Broadcom 2033/2039 下载器；不是 BCM2046 的 Linux `.hcd` |

目录摘要：

- `kexts-all/`：整个 `/System/Library/Extensions`（235 个顶层 kext / 246 MB；含 10.5 的
  大量旧驱动与无关硬件容器）。
- `kexts/`：已知固件容器（`IO80211Family`、`IOBluetoothFamily`、`AppleHDA`、摄像头、
  触控板、NVIDIA/GeForce、电源管理等）。
- `efi/`：EFI 分区全部内容 + root 卷 `Firmware.scap`；EFI 中**没有** `EFI/BOOT`、
  `EFI/debian`、OpenCore/Clover。
- `firmware-updates/`：macOS 系统固件更新包目录（本次发现 `MacBookProEFIUpdateTwo-2.8`）。
- `standalone-i386/`：整个 `/usr/standalone/i386`（15 MB）。
- `found/`：兜底搜索只命中两项（`Firmware.scap` 与上面的 Broadcom 下载器）。
- `info/`：`system_profiler` / `ioreg` / `kextstat` / `nvram` / `pmset` / `diskutil` 快照。
- `applehda/`：**空**。10.5 的 AppleHDA 1.7.1 没有 `layout*.xml.zlib`；layout 数据在
  `AppleHDAPlatformDriver.kext/Contents/Info.plist`，不是提取失败。
- **`.dfu` 0 个、`.hcd` 0 个**。

## 3. 与已有机型转储的比较

对比对象：MacBookAir3,1（10.8.5）、MacBookAir4,2（10.8.5）、MacBookAir5,1（10.8.5）；
排除 README/SHA256SUMS 后按常规文件比较。

- 路径不在任何旧转储中：**2,624 个**；SHA256 未在旧转储中出现：**4,732 个**；
  路径与哈希都未出现过：**2,365 个**。
- 与 5,1 相比：同路径 2,598 个，其中 2,576 个哈希不同；仅新机有 2,624 个，
  仅旧机有 2,419 个。差异主要来自 **10.5 vs 10.8 的旧版 kext/驱动/资源**，
  不代表全部都是固件载荷。
- **新增/关键的机上载荷**：
  - `MBP51_007E_06B_LOCKED.scap`（本机专属；EFI 与 Firmware Updates 各一份，同哈希）；
  - `AppleAirPortBrcm4311`（BCM4322，旧转储没有）与 `AirPortAtheros`；
  - 10.5 版 AppleHDA/ALC885 资源与旧 IOBluetoothFamily 组件（旧转储没有）。
- `Firmware.scap`（`ee783355…`）与 3,1/4,2/5,1 **逐字节相同**。
- 旧转储（3,1/4,2/5,1）包含 **19 种** Broadcom 蓝牙 `.dfu`（含 `2046_8213.dfu`；4,2/5,1
  因 `found/` 与 `kexts-all/` 重复，文件数为 57）。本机 10.5 **没有** `.dfu`。
  这些 DFU 不是 Linux 所需的 `.hcd`。
- 5,1 的 `MBA51.scap`、EFI CACHES `.cbl` 在本机不存在；本机只有通用 `Firmware.scap`
  与机型专属 `MBP51_...scap`。

## 4. 额外检查（全量脚本外）

- `/Library/Updates`：只有 `index.plist`，没有 `.scap/.dfu/.hcd`。
- `/System/Library/CoreServices/Firmware Updates/`：有 `MacBookProEFIUpdateTwo-2.8/`
  与 `MBP51_007E_06B_LOCKED.scap`；该 capsule 与 EFI 中的同哈希，已加入转储。
- `/Volumes/BOOTCAMP`（Windows XP Home，NTFS）：搜索 `.scap/.dfu/.hcd/.fw/.hex`
  未发现固件文件。
- 不存在 Recovery HD 分区；未在 EFI 中发现第三方引导。

## 5. 不可提取 / 没有独立文件

- **SMC 固件**：在 EFI capsule（`Firmware.scap`）内，没有独立文件。
- **GPU VBIOS**：在 GPU ROM/EFI 中，用户态无文件；本机有两块 GPU。
- **HDD 控制器固件**：Hitachi HTS543225L9SA02 的固件不可从用户态提取。
- **电池电量计固件**：SMP bq20z951 的固件不可从用户态提取。
- **摄像头固件**：05ac:8507 是 UVC 设备，固件在设备内；本机不需要 `AppleUSBVideoSupport`。
- **蓝牙固件**：本机 10.5 无 `.hcd/.dfu`；旧 BCM 芯片由 ROM/复位工作，Linux 是否需要额外
  固件以实机为准。

## 6. 复现

```bash
# 在 macOS 上（需要 root）
sudo bash dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-owner

# 从部署主机取回
ssh -oHostKeyAlgorithms=+ssh-rsa \
    -oPubkeyAcceptedAlgorithms=+ssh-rsa \
    owner@192.0.2.113 'cat /tmp/mac-all-fw-owner.tar.gz' \
    > /tmp/mac-all-fw-owner.tar.gz
mkdir -p models/macbookpro5-1/firmware/macos-only
tar -xzf /tmp/mac-all-fw-owner.tar.gz \
    -C models/macbookpro5-1/firmware/macos-only --strip-components=1
cd models/macbookpro5-1/firmware/macos-only
sha256sum -c SHA256SUMS --quiet
```

> 2026-12-22 为支持本机 macOS 10.5.8，脚本补了 SHA-256 回退（`shasum` 不存在时用
> Python 2.5 `hashlib`）、大小写不敏感的电池字段解析、机型专属 capsule 行、
> IOBluetooth DFU 行判断，以及 `/System/Library/CoreServices/Firmware Updates` 复制。
> 重跑后 `SHA256SUMS` 才可生成；旧版本脚本在 10.5 上会留下空 `SHA256SUMS`。

## 7. Linux 到底要什么

- **Wi-Fi**：不搬 macOS 驱动。先在有线网（MCP79 `forcedeth`）下安装；装完在
  `wl`（`broadcom-sta-dkms`）与 `b43` 之间实测。`b43` 固件需要额外准备。
- **蓝牙**：先直接用内核 `btusb`；`05ac:8213` 的 reset quirk 已在现代内核中。
- **音频**：内核 `snd_hda_codec_realtek`，`ALC885_MB5`（必要时 `model=mb5`）；不要用 CS4206 的配置。
- **摄像头**：`uvcvideo`；不要 `facetimehd`。
- **GPU**：`nouveau`；先验证 9400M，双 GPU/背光另测。
- **EFI/SMC/GPU VBIOS/HDD/电池**：Linux 不需要，也**不要刷写**。
