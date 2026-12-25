# MacBookPro13,2 固件结论

> 采集：2026-12-09，macOS 10.14.6 (18G103)，Boot ROM `529.120.1.0.0`，SMC `2.37f25`，T1/iBridge `14Y910`。
> 选择性排查：`scripts/macos/extract-firmware.sh`；全量备份：`scripts/macos/dump-all-firmware.sh`。

## 一句话

这台机器的 Linux 固件需求很少：**Wi-Fi 芯片固件在 linux-firmware 里，但缺板级 NVRAM；蓝牙/摄像头/音频都不需要从 macOS 抄固件。**
真正要保住的是 **Apple ESP 上的 iBridge 固件**（T1 的 Touch Bar/摄像头/ALS 依赖它）。

## 结论表

| 部件 | Linux 结论 | 处理 |
|---|---|---|
| Wi-Fi BCM43602（`14e4:43ba`） | ⚠️ 固件有，校准缺 | `linux-firmware` 的 `brcmfmac43602-pcie.bin`；**另需** `brcmfmac43602-pcie.txt` 板级 NVRAM（真实 MAC + 校准） |
| 蓝牙 BCM20703A2（UART） | ✅ 不需要固件 | 芯片内置 ROM；`8250_dw` + `hci_uart`；不要 C5 的 `.hcd` |
| 摄像头（iBridge UVC `05ac:8600`） | ✅ 不需要固件 | `uvcvideo` 开箱；**不要装 facetimehd** |
| 摄像头（BCM1570 ISP） | 备份 | kext 里仍带 5.60.0（`240ef2e9…4330`），与 14,1/10,1 同款；本机不用 |
| 音频 CS8409 | ✅ 无固件 | 需 `snd_hda_macbookpro` DKMS；AppleHDA layout 54 仅作排障参考 |
| Touch Bar / T1 | 固件在 iBridge | 需要 `apple-ib-tb` 驱动；**不要抹掉 Apple ESP 上的 `EFI/APPLE`** |
| EFI / SMC | 不需要 | 更新载荷在 `Firmware.scap`；Linux 不加载、不能刷 |
| 雷电 / NVMe / 风扇 | 不需要 | 无用户可提取固件；睡眠参数见 `../compatibility.md` §2.5 |

## 目录

```
firmware/
├── manifest.tsv                  Linux 视角逐组件结论
├── README.md                     本文件
├── facetimehd/
│   ├── firmware.bin              5.60.0 ISP 固件（本机不需要，备份）
│   └── README.md                 来源、哈希
├── MACOS-ONLY.md                 全量固件备份说明
└── macos-only/                   全量备份（152 MB，gitignore）
    ├── efi/                      Firmware.scap + EMBEDDEDOS + OC config + boot.efi
    ├── ibridge/                  iBridge1_1Customer.bundle（T1 全量）
    ├── fud/                      MultiUpdater
    ├── nfrestore/                NFC 固件
    ├── wifi/                     macOS 全量 Wi-Fi 缓存
    ├── kexts/                    AirPortBrcmNIC/4360/4331、IOBluetoothFamily、AppleCameraInterface、AppleHDA Resources
    ├── applehda/                 layout54.xml、Platforms.xml（解压）
    ├── camera/                   ISP-firmware.bin（BCM1570，本机不用）
    ├── info/                     硬件/驱动快照
    ├── manifest.tsv              全量清单
    └── SHA256SUMS                全部文件哈希
```

## 关键提醒

1. **Wi-Fi**：只装 `linux-firmware` 不够；没有 `brcmfmac43602-pcie.txt` 时通常只有 2.4G/弱信号/握手失败。NVRAM 要用本机真实 MAC，拒绝 `AA:BB:CC:DD:EE:11`、`ccode=0`、`regrev=1` 的占位文件。详见 `../compatibility.md` §2.1。
2. **不要用 macOS 的 Wi-Fi 固件替换 linux-firmware**：macOS 是 7.77.61.2，Linux 是 7.35.x；两者不通用。
3. **摄像头不要装 facetimehd**：本机是 iBridge UVC，不是 BCM1570。看到 `05ac:1281` 说明 T1 在 Recovery Mode，回 macOS 正常关机。
4. **Touch Bar 的 Esc/F1–F12**：没有 `apple-ib-tb` 就没有这些键；装驱动后不要 live-reload。
5. **ESP**：`efi/Firmware.scap` 和 `ibridge/iBridge1_1Customer.bundle` 是备份，不是 Linux 固件；装 Linux 时保留 `disk0s1` 的 `EFI/APPLE`。
6. **版权**：`facetimehd/firmware.bin`、`macos-only/` 均为 Apple 版权，仅个人设备备份，不要再分发；`models/*/firmware/macos-only/` 与 `*.bin` 已在 `.gitignore`。

## 与 14,1/10,1 的固件差异

| 项目 | 13,2 | 14,1 | 10,1 |
|---|---|---|---|
| Wi-Fi 固件 | `brcmfmac43602-pcie.bin` + **NVRAM** | `brcmfmac4350c2-pcie.bin` | 同 14,1 |
| 蓝牙 | BCM20703A2 ROM | BCM4350C0 ROM | BCM4350 ROM |
| 摄像头 | iBridge UVC，无固件 | BCM1570 + facetimehd 固件 | 同 14,1 |
| 音频 | CS8409，无固件 | CS8409，无固件 | CS4208，无固件 |
| T1/iBridge | **有**，需保留 ESP 固件 | 无 | 无 |
| 全量备份 | 152 MB（含 61 MB iBridge） | 仅 bt-hex + facetimehd | 26 MB（EFI/kext/AppleHDA） |
