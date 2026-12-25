# MacBookAir7,2 固件结论

> 采集：2026-12-14，macOS 10.15.7 (19H2)，Boot ROM `182.0.0.0.0`，SMC `2.27f2`。
> 选择性排查：`scripts/macos/extract-firmware.sh`；全量备份：`scripts/macos/dump-all-firmware.sh`
> + 手工补齐 `/usr/standalone/i386`、蓝牙 DFU（见 [`MACOS-ONLY.md`](MACOS-ONLY.md)）。
> 全量备份在 `firmware/macos-only/`（148 MB / 644 个文件，已 gitignore，仅本机）。
>
> **第二台（Early 2015，2026-12-18 加入）**：已安装 CachyOS；DMI Boot ROM
> `430.140.3.0.0`（2022-04-18），SSD 是原装 Apple 128GB SATA，不是第一台的 WD SN570。
> macOS 版本和本机全量固件尚未采集（待启动 macOS 后补）。两台驱动结论相同：Wi-Fi 不搬、
> 摄像头用 5.60.0、蓝牙 `.dfu` 不能直接当 `.hcd`。

## 一句话

这台机器**不是 T2**，所以不需要"把 Wi-Fi 固件抄给 Linux"那一套；但它的 Wi-Fi（BCM4360）在
Linux 下没有主线固件可用，得换 **broadcom-wl**。真正需要从 macOS 拿来给 Linux 的只有
**摄像头 BCM1570 的 ISP 固件**（已从本机 kext 解出，与 14,1/10,1 同哈希）。

## 结论表

| 部件 | Linux 结论 | 处理 |
|---|---|---|
| Wi-Fi **BCM4360** (`14e4:43a0`) | ❌ 主线不可用 | **不搬固件**；安装 `broadcom-wl-dkms`（AUR）；macOS 固件在 `AirPortBrcmNIC` kext 内，不能给 Linux；Linux 实测 `wl` 已加载、`wlan0` 可扫描 |
| 蓝牙 **BCM20702B0** (USB `05ac:828f`) | ✅/⚠️ | Linux 实测 `btusb` 已识别 `hci0`；缺固件时才用 `broadcom-bt-firmware`（AUR）；macOS 的 `20702_828F.dfu` 不是 `.hcd` |
| 摄像头 **BCM1570** (`14e4:1570`) | ✅ **需要且可用** | `facetimehd-dkms 0.7.2` + **5.60.0** 固件（SHA256 `240ef2e9…4330`） |
| 音频 **CS4208** | ✅ 不需要 codec 固件 | 主线 `snd-hda-codec-cs420x`；AppleHDA `layout126.xml` 仅作 GPIO/功放排障参考 |
| 键盘 / 触控板（USB） | ✅ 不需要固件 | `05ac:0291` USB HID + `bcm5974` + `hid_apple`（不是 applespi/SPI） |
| 风扇 / 电池 / 温度 | ✅ 不需要固件 | `applesmc` + `mbpfan` |
| SSD（WD SN570） | ✅ 不需要 Apple 固件 | 第三方 NVMe；控制器固件在盘内，不能从 macOS 提取 |
| 雷电 2 | ✅ 不需要 | 控制器固件 27.2 不在磁盘上 |
| EFI / SMC | 备份 | `Firmware.scap`（15.7 MB）；Linux 不加载、不能刷 |
| T1/iBridge | 与本机无关 | `iBridge1_1Customer.bundle` 是 T1 恢复包；本机非 T1 |
| T2 / bridgeOS | — | 本机没有 T2 |

## 目录

```text
firmware/
├── manifest.tsv              Linux 视角逐组件结论
├── README.md                 本文件
├── facetimehd/
│   └── firmware.bin          5.60.0 ISP 固件（gitignore；与 cache/facetimehd 同哈希）
├── MACOS-ONLY.md             全量固件备份说明
└── macos-only/               全量备份（148 MB，gitignore）
    ├── efi/                  Firmware.scap（来自 /usr/standalone/i386）
    ├── standalone-i386/      /usr/standalone/i386 整棵：boot.efi/apfs.efi/im4m/EfiLoginUI/SecureBoot
    ├── ibridge/              iBridge1_1Customer.bundle（T1 恢复包，本机不用）
    ├── fud/                  MultiUpdater
    ├── nfrestore/            NFC 固件
    ├── wifi/                 /usr/share/firmware/wifi（C-4355/C-4364/C-4377；不含 BCM4360）
    ├── kexts/                AirPortBrcmNIC/4360、IOBluetoothFamily、
    │                         IOBluetoothUSBDFU.kext（20702_828F.dfu 等）、
    │                         AppleCameraInterface、AppleHDA Resources
    ├── applehda/             layout126.xml、Platforms.xml（解压）
    ├── camera/               ISP-firmware.bin（同 facetimehd/firmware.bin）
    ├── info/                 硬件/驱动快照
    ├── manifest.tsv          全量清单
    └── SHA256SUMS            全部文件哈希
```

## 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `camera/ISP-firmware.bin`（5.60.0） | `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330` |
| `applehda/layout126.xml` | `ff954ef2c481a1275ca59de521b1be70fe0735a365be81a7f3395ef7b4a1367a` |
| `applehda/Platforms.xml` | `a1f788cb4f5cbd56ac70b8f356e2a349136c5392377a17dad8b2cecda83ed965` |
| `kexts/IOBluetoothUSBDFU.kext/.../20702_828F.dfu` | `085e3b05612fcf3e95d04e837a7e0277a2d13b5f8f53bb8447b3a204de0d5145` |
| `kexts/AirPortBrcmNIC` | `d6e4f559f94bcea608c761c4d22d61c9f9e67736b5d40f8f7f2bfdf6a14a6186` |
| `kexts/AirPortBrcm4360` | `d70be8792fbb0f2cabc74070710c4d57881058325d280bf8ccf6116060c7441c` |
| `kexts/IOBluetoothFamily` | `df25f1d1f985b1b3be2199803ccc6e1013588864175ad710e2158a3853ddad34` |
| `kexts/AppleCameraInterface` | `5b41e706bfa2de22fabd684fa83d2234e52efde0f9d47815a61910ed00912765` |

全量哈希见 `macos-only/SHA256SUMS`。

## 怎么用

- **摄像头**：`sudo ./scripts/cachyos/install-facetimehd.sh --model macbookair7-2`
  （脚本会用 `model.conf` 里的缓存包和固件，写 `/lib/firmware/facetimehd/firmware.bin`）。
- **Wi-Fi**：不要复制任何 macOS Wi-Fi 文件到 `/lib/firmware`；装 `broadcom-wl-dkms`
  并黑名单 `brcmfmac/b43/ssb/bcma`（见 [`../compatibility.md`](../compatibility.md) §2.1）。
- **蓝牙**：先用 `btusb`；只有在 dmesg 明确请求 `.hcd` 时才补 `broadcom-bt-firmware`。
  `macos-only` 里的 `.dfu` 是保留来源证据，不是可直接加载的 Linux 固件。
- **音频**：`layout126.xml`/`Platforms.xml` 仅排障参考，不要放进 `/lib/firmware`；
  主线用的是内核里编译好的 CS4208 表。
- **EFI/SMC/Thunderbolt/SSD**：都不能刷、也不该刷；保留备份即可。

## 没有取到 / 不可得的

- **SMC 独立固件**：没有单独文件，更新载荷只封装在 `Firmware.scap` 里。
- **Boot ROM 本体**：在 SPI Flash 里；磁盘上只有 `Firmware.scap` 更新胶囊，
  不是当前 Boot ROM 的完整镜像。
- **Thunderbolt 2 控制器固件**：系统只报版本 27.2，磁盘上无文件。
- **BCM4360 Wi-Fi 固件单独抽出**：固件内嵌在 `AirPortBrcmNIC` kext 二进制中；
  本备份保留了 kext，但 Linux 不使用它。
- **WD Blue SN570 固件**：盘是后换的第三方 NVMe；固件在控制器内，macOS 用户态不可提取。
- **T2 bridgeOS / SEP**：本机没有 T2，不适用。
- **T1/iBridge 运行副本**：`iBridge1_1Customer.bundle` 已备份，但本机没有 T1，
  Apple ESP 上也只有空的 `CACHES`；装 Linux 时仍不要动 `disk0s1`。

## 与其它机型的固件差异

| 项目 | Air7,2（本机） | Pro14,1 | Pro13,2 | Air8,2（T2） |
|---|---|---|---|---|
| Wi-Fi | BCM4360 → `broadcom-wl`，无 Linux 固件 | BCM4350，`linux-firmware` | BCM43602 + 板级 NVRAM | BCM4355 需 macOS apple 变体 |
| 蓝牙 | BCM20702B0 USB，可能要 `.hcd` | BCM4350 UART ROM | BCM20703A2 UART ROM | BCM4355 UART ROM |
| 摄像头 | BCM1570 + facetimehd | BCM1570 + facetimehd | iBridge UVC | T2 UVC |
| 音频 | CS4208（quirk 待验证） | CS8409 DKMS | CS8409 DKMS | T2/BCE |
| 键盘/触控板 | **USB `bcm5974`** | SPI `applespi` | SPI `applespi` | T2 BCE 虚拟 USB |
| 全量备份 | **148 MB（644 文件）** | 仅 bt-hex + facetimehd | 152 MB | 190 MB |
