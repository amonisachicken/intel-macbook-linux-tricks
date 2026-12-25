# macOS 专用固件全量备份（不适用于 Linux）

> 采集时间：2026-12-09，MacBookPro13,2，macOS 10.14.6 (18G103)
> 存放：`firmware/macos-only/`（已 gitignore；约 152 MB，仅本机）
>
> 这些文件给 macOS 回滚/排查留底，**不要**装进 Linux。Linux 实际需要的固件见
> `firmware/manifest.tsv` 与 `firmware/README.md`。
>
> 生成：`scripts/macos/dump-all-firmware.sh`（root，只读复制，不改固件）。

## 为什么有这份备份

`extract-firmware.sh` 只抄"Linux 用得上"的；这份反过来，把机器上能找到的固件容器全部抄下来：

- EFI/SMC 更新胶囊、EFI Embedded OS；
- T1/iBridge 全量恢复包（LLB/iBoot/iBSS/iBEC/SEP/DeviceTree/restore dmg/kernelcache）；
- macOS 的 Wi-Fi/BT/摄像头 kext（固件内嵌）；
- AppleHDA 的 CS8409 layout/Platforms；
- NFC 固件、FUD 更新器；
- 本机 BCM1570 ISP 固件（kext 里带的，虽然本机摄像头不用）。

## 目录与关键文件

| 路径 | 大小 | 说明 | Linux 为什么不用 |
|---|---|---|---|
| `efi/Firmware.scap` | 15 MB | Apple EFI/SMC 固件更新胶囊（UEFI capsule，内含 15 MB 固件卷与 SMC 载荷；`MacName` 为 `ROMEXT1.88Z.0002.B00.0710231738`） | Linux 不加载、不能刷 |
| `efi/EMBEDDEDOS/` | 30 MB | EFI Embedded OS（`combined.memboot`）、FDR 数据 | macOS 固件更新/恢复用 |
| `efi/OC-config.plist` | 37 KB | 当前 OpenCore 配置（不是固件） | 仅备份启动器设置 |
| `efi/ESP-boot.efi` | 24 KB | ESP 上的 Apple `boot.efi`（不是固件） | 回滚参考 |
| `ibridge/iBridge1_1Customer.bundle/` | 61 MB | T1 (x619) 全量恢复包：LLB/iBoot/iBSS/iBEC/SEP/DeviceTree/restore dmg/kernelcache | Linux 不用，但 **ESP 上的 iBridge 固件必须保留** |
| `fud/MultiUpdater/` | 128 KB | EFI 固件更新器 + 各机型 im4m | Linux 不用 |
| `nfrestore/` | 12 MB | NFC 控制器固件（JCOP/PN5xx/SN100） | 与本机 Wi-Fi/BT/摄像头无关 |
| `wifi/` | 13 MB | macOS 全量 Wi-Fi 固件缓存（C-4355/C-4364/C-4377） | 本机 BCM43602 用 linux-firmware |
| `kexts/AirPortBrcmNIC` | 8.8 MB | macOS BCM43602 驱动（固件内嵌） | Linux 用 brcmfmac，勿替换 |
| `kexts/AirPortBrcm4360` / `AirPortBrcm4331` | 6.4 / 2.3 MB | 其他 Broadcom 驱动（本机未使用） | 否 |
| `kexts/IOBluetoothFamily` | 1.2 MB | macOS 蓝牙栈 | Linux 用 8250_dw + hci_uart + ROM |
| `kexts/AppleCameraInterface` | 757 KB | macOS 摄像头驱动（内含 BCM1570 ISP 段） | 本机用 iBridge UVC |
| `kexts/AppleHDA-Resources/` | 620 KB | CS8409 的 layout/Platforms | 仅排障参考 |
| `applehda/layout54.xml` | 80 KB | 解压后的 CS8409 layout 54 | 仅排障参考 |
| `applehda/Platforms.xml` | 468 KB | 解压后的 Platforms | 仅排障参考 |
| `camera/ISP-firmware.bin` | 1.4 MB | 从 kext 解出的 BCM1570 5.60.0 固件 | 本机不需要；同款给 facetimehd 机型 |
| `info/` | 2.1 MB | system_profiler / ioreg / kextstat 快照 | — |
| `manifest.tsv` | 8 KB | 逐组件清单 | — |
| `SHA256SUMS` | 48 KB | 全部文件哈希（416 个文件） | — |

## 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `ibridge/.../all_flash.x619ap.production/sep-firmware.x619.RELEASE.im4p` | `9f967a49dd4089cbc77c57059f6873bbc703f4686c23df1bda12f00789e7716b` |
| `kexts/AirPortBrcmNIC` | `0cb382381e13f83a3d0503b77457d70005f747b4af3984099180bb6af56d5ceb` |
| `kexts/IOBluetoothFamily` | `0693278a5d733ae913d05ab088603547ae5c8c3810352627b34bba2a198fcdd6` |
| `kexts/AppleCameraInterface` | `7584ba814b459308756538f33dc56418a94753946add3f364be33b102bc39904` |
| `applehda/layout54.xml` | `9455eeda2b1e1edb16830f7fdbee3ee8ca1cff9facd2cdd0b399b0018c8d6c91` |
| `applehda/Platforms.xml` | `a1f788cb4f5cbd56ac70b8f356e2a349136c5392377a17dad8b2cecda83ed965` |
| `camera/ISP-firmware.bin` | `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330` |

全量哈希见 `macos-only/SHA256SUMS`。

## Firmware.scap 里是什么

- 7-Zip 识别为 UEFI capsule（`Type = UEFIc`），可列出 `MacName.raw`（74 字节）和
  `32F2ADF8.raw`（14,469,262 字节）。
- `MacName.raw`：`$IBIOSI$ ROMEXT1.88Z.0002.B00.0710231738`，即 EFI Boot ROM 版本串。
- 内部是一个 15 MB 的 EFI Firmware Volume（FFS2，`_FVH`），含 EFI 固件与 SMC 更新载荷；
  不是 Linux 可直接加载的固件，也不要在 Linux 里刷写。
- 本机当前 Boot ROM `529.120.1.0.0`、SMC `2.37f25`，以系统实际版本为准。

## 没有备份/不可得的

- **SMC 固件**：没有独立文件，只有 `Firmware.scap` 里的更新载荷。
- **Thunderbolt 控制器固件**：系统显示 41.5，但不在磁盘上以文件存在。
- **SSD 固件**：APPLE SSD AP0256J，控制器固件不可从 macOS 用户态提取。
- **Touch Bar 固件**：属于 T1/iBridge 固件的一部分，见 `ibridge/`。
- **NVRAM/SMC 键值**：不是固件；硬件采集里另有记录。
- **EFI/OC 的 kexts/OpenCore.efi**：不是固件，本备份只留 `config.plist`；整盘回滚请直接
  `dd` 整个 `disk0s1`（或至少把 `EFI/OC` 整个目录拷走）。
- **iBridge 在 ESP 上的运行副本**：`EFI/APPLE` 已备份 `Firmware.scap`/`EMBEDDEDOS`；
  如果要做整盘回滚，建议另外 `dd` 整个 `disk0s1`。

## 使用限制

- 这些是 Apple 版权固件/驱动；仅为本机备份，不要再分发。
- 它们不能替代 macOS 安装盘；回滚仍应依赖 Time Machine / Internet Recovery。
- Linux 侧不要用 macOS 的 Wi-Fi/BT blob 覆盖 `linux-firmware`，也不要把蓝牙 `.hcd` 塞给 BCM20703A2。
- 全量备份里的 `info/` 含 Wi-Fi MAC、电池序列等，已 gitignore；不要公开。
