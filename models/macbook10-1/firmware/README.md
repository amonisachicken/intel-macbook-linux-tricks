# MacBook10,1 固件结论

| 部件 | 结论 |
|---|---|
| Wi-Fi | 用 linux-firmware 的 `brcmfmac4350c2-pcie.bin`（发行版以 `.zst` 提供），无需额外提取；macOS 侧 AirPortBrcmNIC 固件第一台（10.14.6）是 7.77.61.2，第二台（12.7.6）与第三台（10.15.7）是 7.77.111.1，与 Linux 的 7.35.180.133 不同，**不要互相替换** |
| 蓝牙 | BCM4350 走芯片内置 ROM，不需要 `.hcd`；第一台 macOS 10.14 没有 `/usr/share/firmware/bluetooth`；第二台 12.7.6 的 `BCM4350-*.hex` 仓库已有同哈希，仍不是 Linux `.hcd`；第三台 10.15.7 的蓝牙固件是 v127 c5602（kext 为 7.0.6f7） |
| 摄像头 | **已从 Mojave kext 直接解出**：`AppleCameraInterface.kext` 的 `__DATA,ISP_FIRMWARE` 段是 gzip 压缩的固件，解压后 5.60.0（1,417,220 字节）；第二台 macOS 12.7.6 与第三台 10.15.7 的 kext 内含同一固件 |
| 音频 | CS4208 无固件；7.x 内核用原生 `snd_hda_codec_cs420x`，不需要 DKMS；AppleHDA `layout-id 102` 仅作 GPIO/功放时序参考 |
| 风扇 | 无风扇，无固件/配置 |

> 同型号三个变体：第一台 m3-7Y32（macOS 10.14.6，Wi-Fi 7.77.61.2 / 蓝牙 v127 c5602），第二台 i7-7Y75（macOS 12.7.6，Wi-Fi 7.77.111.1 / 蓝牙 v134 c5628），第三台 i5-7Y54（macOS 10.15.7，Wi-Fi 7.77.111.1 / 蓝牙 v127 c5602）。
> Linux 侧三台的结论相同；第二台、第三台新增的 macOS 专用固件分别见 `macos-only/macos-12.7.6/README.md` 与 `macos-only/macos-10.15.7/README.md`。

## 摄像头固件

- 文件：`firmware/facetimehd/firmware.bin`
- 大小：1,417,220 字节
- SHA256：`240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`
- 版本：5.60.0（Pro 侧称 1.57.00，同一份 hash）；Pro 与 12" 通用，2026-12-06 实测
- 来源（2026-12-06 复核）：macOS 10.14.6 (18G103) 的
  `/System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface`，
  其 Mach-O 段 `__DATA,ISP_FIRMWARE`（602,903 字节）为 gzip 流，解压即得上面的固件。
- 提取方式：`scripts/macos/extract-firmware.sh` 已支持自动解段；不再需要 macOS 10.12.6 Combo 更新。
- 版权：Apple，禁止再分发；本仓库已 `.gitignore`，仅本机缓存。

> 该固件已在 MacBookPro14,1 与 MacBook10,1 上共用（同一 hash）；此前“机型专用”的结论已修正。

## 其他说明

- Wi-Fi/蓝牙的 macOS 固件**不要**搬到 Linux：BCM4350 的 Linux 驱动走 linux-firmware，蓝牙用 ROM；装 C5 修订的 `.hcd` 会让蓝牙失联。
- 音频没有可提取的固件；如果唤醒后扬声器掉驱动，优先按 `compatibility.md` §2.2 复验，而不是找 DKMS 音频包。
- macOS 专用的 EFI/SMC、Wi-Fi/BT、AppleHDA 备份见 [MACOS-ONLY.md](MACOS-ONLY.md)（仅本机、已 gitignore；**不要**装进 Linux）。
- 与机型无关的完整通用固件树（含其他芯片、T1/T2 等）在仓库根 [`firmware/unassigned/macos-12.7.6/`](../../../firmware/unassigned/README.md)。
