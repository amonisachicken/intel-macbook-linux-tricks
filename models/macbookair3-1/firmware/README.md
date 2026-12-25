# 固件结论 — MacBookAir3,1

> 采集：2026-12-11 21:31 CST；macOS 10.8.5；脚本
> [`scripts/macos/dump-all-firmware-legacy.sh`](../../../scripts/macos/debian/dump-all-firmware-legacy.sh)。
> 全量转储在 `macos-only/`（约 79 MB，tar.gz 约 53 MB，SHA256 `bae38398970127023e699c75701bf95b4ded7721607b3156f03dc293219898b7`），
> `SHA256SUMS` 已逐文件校验通过。
> **Apple 版权，仅个人设备备份，不要再分发。** `macos-only/` 已在 `.gitignore` 中。

## 1. 结论先看

| 部件 | macOS 证据 | Linux 是否需要这份转储 | 结论 |
|---|---|---|---|
| Wi-Fi BCM43224 | `AirPort_Brcm4331` 驱动，固件内嵌；`14e4:4353` | **不需要** | Linux 用 `brcmsmac` + Debian `firmware-brcm80211` 的 `bcm43xx-0.fw`/`bcm43xx_hdr-0.fw` |
| 蓝牙 BCM2070 | USB `05ac:821b`；芯片 ROM，无 `.hcd` | 不需要 | `btusb` 直接驱动 |
| 音频 CS4206 | layout 99；`AppleHDAWidgetCS4206` | 不需要固件 | 内核 `snd_hda_codec_cs420x` + `model=mbp55` |
| 摄像头 05ac:850a | UVC；`/dev/video0` | 不需要 | `uvcvideo`；固件在设备内 |
| GPU 320M | NVDANV50HAL/GeForce；ROM 3571 | 不需要 | `nouveau`；VBIOS 不在文件系统 |
| EFI / SMC | `Firmware.scap`（16 MB） | 不需要 | Linux 不刷写；保留作回滚/比对 |
| SSD / 电池 | SM128C / bq20z451 | 不可提取 | 控制器/电量计固件在芯片内 |

一句话：**这台机器的 Linux 侧没有“必须从 macOS 搬”的固件**；转储的价值是备份、
比对和以后排障，不是装机前置条件。真正需要的是 Debian 的 `firmware-brcm80211`。

> `manifest.tsv` 是转储时的快照；其中 `linux_target` 字段是脚本的通用提示
> （例如 `IO80211Family.kext` 可能写成 `brcmfmac / b43`）。**本机结论以本文件为准：`brcmsmac`。**

## 2. 目录与内容

```text
firmware/
├── manifest.tsv          # 逐组件结论（从全量转储复制）
├── README.md             # 本文件
└── macos-only/           # 全量转储（.gitignore）
    ├── efi/EFI/          # ESP 全部内容（本机只有 APPLE/EXTENSIONS/Firmware.scap）
    ├── efi/Firmware-standalone-i386.scap
    ├── kexts/IO80211Family.kext/          # Wi-Fi 固件容器：AirPortBrcm4331、Brcm43224、Brcm4360、Atheros
    ├── kexts/IOBluetoothFamily.kext/      # 蓝牙栈 + Broadcom USB transport
    ├── kexts/AppleHDA.kext/               # CS4206 的 layout99/Platforms
    ├── kexts/AppleCameraInterface.kext/   # BCM1570 驱动壳（本机不用）
    ├── kexts/AppleUSBMultitouch.kext/     # 触控板参考
    ├── kexts/AppleUSBTopCase.kext/        # 键盘/触控板参考
    ├── kexts/AppleSMC.kext/               # SMC 驱动（固件不在其中）
    ├── kexts/NVDA*/GeForce.kext/          # NVIDIA 驱动（VBIOS 不在其中）
    ├── kexts/IOPlatformPluginFamily.kext/ # 电源管理参考
    ├── applehda/layout99.xml              # 解压后的 CS4206 配置
    ├── applehda/Platforms.xml
    ├── found/                             # 兜底搜索到的固件类文件
    ├── info/                              # system_profiler/ioreg/kextstat/nvram/pmset 快照
    ├── manifest.tsv
    └── SHA256SUMS
```

## 3. 关键文件与哈希

| 文件 | 大小 | SHA256（前 12 位） | 说明 |
|---|---|---|---|
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | 16 MB | `ee783355cc13` | EFI/SMC 固件更新胶囊；与 root 卷 `/usr/standalone/i386/Firmware.scap` 同哈希 |
| `kexts/IO80211Family.kext/.../AirPortBrcm4331` | 2.3 MB | 见 `SHA256SUMS` | macOS 对本机 `14e4:4353` 实际加载的 Wi-Fi 驱动，固件内嵌 |
| `kexts/IO80211Family.kext/.../AppleAirPortBrcm43224` | 3.2 MB | 见 `SHA256SUMS` | 另一份 BCM43224 驱动（本机未加载） |
| `kexts/IOBluetoothFamily.kext/Contents/MacOS/IOBluetoothFamily` | 4.6 MB | 见 `SHA256SUMS` | 蓝牙栈；BCM2070 不需要 `.hcd` |
| `kexts/AppleHDA.kext/Contents/Resources/layout99.xml.zlib` | 3.1 KB | 见 `SHA256SUMS` | CS4206 layout 99 |
| `applehda/layout99.xml` | 解压后 | `ed299355312b` | 含 MuteGPIO/AmpPreDelay 等排障信息 |
| `applehda/Platforms.xml` | 解压后 | `5da6a65a73b4` | HDA 平台配置 |

## 4. 不可提取 / 没有独立文件的

- **SMC 固件**：封装在 `Firmware.scap`（EFI capsule）里，没有独立 SMC 文件。
- **NVIDIA 320M VBIOS**：在 GPU ROM/EFI 中（ROM Revision 3571），用户态无文件。
- **SSD 固件**：APPLE SSD SM128C 控制器固件不可从用户态提取。
- **电池固件**：bq20z451 电量计固件不可提取。
- **摄像头固件**：`05ac:850a` 是 UVC 设备，固件在设备内。
- **蓝牙固件**：BCM2070 使用芯片 ROM；macOS 没有 `.hcd`。

## 5. 怎么复现

```bash
# 在 macOS 上（需要 root）
sudo bash scripts/macos/dump-all-firmware-legacy.sh /tmp/mac-all-fw

# 从 Linux 取回
/tmp/macssh 'cat /tmp/mac-all-fw.tar.gz' > /tmp/mac-all-fw.tar.gz
mkdir -p models/macbookair3-1/firmware/macos-only
tar -xzf /tmp/mac-all-fw.tar.gz -C models/macbookair3-1/firmware/macos-only --strip-components=1
cd models/macbookair3-1/firmware/macos-only && sha256sum -c SHA256SUMS
```

> `macos-only/README.md` 是脚本生成的转储说明；本文件是这台机器的权威结论。`manifest.tsv` 的 `status` 含义：
> `ref` = 已备份、`missing` = 源路径不存在、`none` = 没有可提取文件。
