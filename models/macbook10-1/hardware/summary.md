# MacBook10,1 硬件摘要

> 详细实测见 `hardware.md`；原始数据在 `hardware/raw/`（Omarchy）与 `hardware/raw/mojave/`（macOS，均 gitignore）。

```text
机型: MacBook (12-inch, 2017) / MacBook10,1
CPU:  Intel Core m3-7Y32（2C/4T，无风扇）
内存: 8 GB LPDDR3
GPU:  Intel HD Graphics 615
屏幕: 2304x1440
存储: APPLE SSD AP0256J 251 GB NVMe
Wi-Fi: BCM4350 14e4:43a3 / brcmfmac
BT:   BCM4350 UART（芯片 ROM，无 .hcd）
音频: CS4208（7.x 内核原生 snd_hda_codec_cs420x）
摄像头: BCM1570 / facetimehd + 5.60.0 固件
电池: 设计 5550 mAh / macOS 满充 4879 mAh / 429 循环
T2: 无
EFI: 314.6 MB（Apple），另建 4 GiB CACHY_EFI
macOS: 10.14.6 (18G103)，SIP on，FileVault off
```

## CachyOS 安装结果（2026-12-07）

- 双系统：macOS（p2 APFS）+ CachyOS（p6 btrfs），`/boot` = p4 4 GiB FAT32 `CACHY_EFI`。
- 内核 `linux-cachyos` 7.3.7；已移除 deckify；`lts` 保留作 fallback。
- 睡眠 s2idle；已装 Pantheon + LightDM、keyd、fcitx5、基础应用。
- 摄像头 `/dev/video0` 已出图；`pantheon-camera-v4l2`。
