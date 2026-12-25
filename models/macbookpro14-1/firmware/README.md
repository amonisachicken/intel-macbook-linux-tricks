# 固件 — MacBookPro14,1

> 生成方式见 [docs/03-firmware.md](../../../docs/03-firmware.md)；
> `manifest.tsv` 是 `scripts/macos/extract-firmware.sh` 的原始结论。

## 结论

| 组件 | 结论 | 处理 |
|---|---|---|
| Wi-Fi BCM4350（`14e4:43a3`） | **不需要** | `linux-firmware` 已含 `brcmfmac4350c2-pcie.bin` |
| 蓝牙 BCM4350C0（UART） | **不需要** | 芯片内置 ROM；装 C5 的 `.hcd` 反而会让蓝牙失联 |
| 摄像头 BCM1570（`14e4:1570`） | **可用** | `facetimehd-dkms 0.7.2`，见下 |
| 键盘/触控板/风扇/电池 | 不需要 | SMC/SPI，无固件文件 |

## 目录

```
firmware/
├── manifest.tsv                提取脚本的逐组件结论（含 sha256）
├── bt-hex/                     从 macOS /usr/share/firmware/bluetooth 复制的参考文件
│   ├── BCM4350-MiniDriver-uart.hex
│   └── BCM4350-Updater.hex
├── facetimehd/
│   ├── firmware.bin            BCM1570 固件（1.57.00；与 10.14.6 及 13.6.5 KC 同哈希）
│   └── README.md               来源、哈希、使用方法
├── MACOS-ONLY.md               全量 macOS 专用固件备份说明（本机型第二台，macOS 13.6.5）
└── macos-only/                 全量备份（gitignore；EFI、KernelCollections、kexts）
    └── macos-13.6.5/
```

## 全量 macOS 专用备份（第二台，2026-12-15）

第二台（原装 Apple SSD，macOS 13.6.5，FileVault On）已做全量备份，约 472 MB、122 个数据文件：

- ESP `EFI/APPLE`：当前 EFI 镜像 `MBP141.fd`（EFI 526.0.0.0.0）、`Firmware.scap`、
  Thunderbolt/EFI/SMC 更新载荷和更新器；
- `BootKernelExtensions.kc` 与 `SystemKernelExtensions.kc`：macOS 13 的 Wi-Fi、蓝牙、摄像头、
  音频驱动二进制只在 KC 里，kext 目录只剩壳；
- 五个相关 kext 壳、AppleHDA 资源与解压后的 CS8409 layout 54 / Platforms；
- `kmutil`、kextstat、nvram 等研究快照。

完整说明、哈希和不可提取项见 [MACOS-ONLY.md](MACOS-ONLY.md)；
与机型无关的通用树（含 T2、其它 Wi-Fi/BT 芯片固件）另存于
[`firmware/unassigned/macos-13.6.5/`](../../../firmware/unassigned/README.md)，
共 891 个文件、2291 个符号链接。

本机 `AirPortBrcmNIC`（BCM4350 Wi-Fi 7.77.111.1）的实际二进制在上述 KC 中，尚未单独拆出；
Linux 侧仍沿用 `linux-firmware` 的 `brcmfmac4350c2-pcie.bin`。摄像头固件则已从
`SystemKernelExtensions.kc` 的 `AppleCameraInterface 7.13.0` 中解出，见下。

## 摄像头固件

macOS 13 的 `AppleCameraInterface.kext` 已是壳，但固件并未消失：本机固件仍在
`SystemKernelExtensions.kc` 的内嵌驱动二进制里。2026-12-15 从 macOS 13.6.5 的
`AppleCameraInterface 7.13.0` 的 `__DATA,ISP_FIRMWARE` 段（gzip）解出，并与已有的
macOS 10.14.6 固件比对：

| 对象 | SHA256 / 版本 |
|---|---|
| `firmware.bin`（解压后，1,417,220 字节） | `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`；`S2ISP-01.57.00`（Linux 侧常称 5.60.0） |

两者字节完全相同。Linux 侧请使用这个 **1.57.00** 固件：1.43.00 会报
`Sensor is null after hNVStorage Validate` 并黑屏。
**不要运行** `scripts/fetch-facetimehd-firmware.sh`：它是旧脚本，提取的是 10.11.5 的 1.43.00，
会覆盖当前正确固件（脚本开头也标了 LEGACY）。

安装：`sudo ./scripts/cachyos/install-facetimehd.sh`（固件、DKMS、Camera 补丁一起部署）。

## 使用纪律

- **不要**把 `bt-hex/*.hex` 转成 `.hcd` 或 symlink 成 `BCM.hcd`。
- **不要**用 macOS 的 blob 覆盖 `linux-firmware` 的 `brcmfmac*`。
- `bt-hex/`、`facetimehd/firmware.bin` 属 Apple 版权固件，仅个人备份，勿公开分发。
