# macOS 专用固件全量备份 — MacBookPro14,1（第二台，macOS 13.6.5）

> 采集时间：2026-12-15，`MacBookPro14,1` 第二台（原装 256 GB Apple SSD，电池 568 循环），
> macOS 13.6.5 (22G610)，System Firmware 526.0.0.0.0 / SMC 2.43f11，FileVault On、SIP On。
> 存放：`firmware/macos-only/macos-13.6.5/`（已 gitignore；约 472 MB，仅本机）。
>
> 这些文件用于 macOS 回滚、研究和跨机型比对，**不要**装进 Linux。
> Linux 实际需要的固件结论仍见 [README.md](README.md) 与 [manifest.tsv](manifest.tsv)。

## 为什么有这份备份

`extract-firmware.sh` 只回答“Linux 需不需要”；这份保存本机**无论 Linux 能不能用**都取回的固件与固件容器：

- ESP `EFI/APPLE` 整棵：当前 EFI 镜像 `MBP141.fd`、EFI/SMC 胶囊、Thunderbolt/EFI/SMC 更新载荷和更新器；
- macOS 13 的两棵 KernelCollection：本机的 Wi-Fi、蓝牙、摄像头、音频驱动二进制实际都在这里；
- 本机 Wi-Fi/BT/摄像头/音频 kext 壳与 AppleHDA 资源；
- AppleHDA 的 CS8409 layout 54 / Platforms 解压结果；
- `kmutil`、kextstat、nvram 等研究元数据。

与机型/芯片无关的通用固件树另存于仓库根
[`firmware/unassigned/macos-13.6.5/`](../../../firmware/unassigned/README.md)，
不在本目录混放。

## 内容

| 路径 | 文件数 | 说明 | Linux 为什么不用 |
|---|---:|---|---|
| `efi/APPLE/` | 11 | ESP 的 `EFI/APPLE`：`EXTENSIONS/Firmware.scap`、`FIRMWARE/MBP141.fd`、`UPDATERS/MULTIUPDATER/`、`LOG/BOOT-1.LOG`、`CACHES/CAFEBEEF` | Apple EFI/SMC 固件；Linux 不加载、不能刷 |
| `kernelcollections/BootKernelExtensions.kc` | 1 | 66 MB；含 `AirPortBrcmNIC 1400.1.1`、`IOBluetoothFamily 9.0.0`、`IO80211FamilyLegacy 1200.12.2b1` | 本机 Wi-Fi/BT 驱动固件容器；Linux 用 `brcmfmac` + linux-firmware 或芯片 ROM |
| `kernelcollections/SystemKernelExtensions.kc` | 1 | 356 MB；含 `AppleCameraInterface 7.13.0`、`AppleHDA 440.2` 等 | 摄像头 ISP/音频驱动容器；Linux 用 facetimehd / CS8409 DKMS |
| `kexts/` | 94 | `IO80211Family`、`IO80211FamilyLegacy`、`IOBluetoothFamily`、`AppleCameraInterface`、`AppleHDA` 的壳与资源 | macOS 专用 |
| `applehda/` | 2 | `layout54.xml`、`Platforms.xml`（从 `.xml.zlib` 解压） | 仅排障参考 |
| `camera/` | 2 | 从 SystemKC 的 `AppleCameraInterface 7.13.0` 解出 `ISP-firmware.bin`（`S2ISP-01.57.00`），附说明 | Linux 侧 facetimehd 使用同一镜像；与既有 10.14.6 固件同哈希 |
| `info/` | 9 | `kmutil inspect`、`kextstat`、`nvram -p`、目录快照等；含序列号/MAC | — |
| `README.md`、`manifest.tsv`、`SHA256SUMS` | 3 | 说明、逐组件清单、逐文件哈希 | — |

合计 **122 个数据文件**（另有 3 个根目录文档），约 **472 MB**。普通文件哈希见
`firmware/macos-only/macos-13.6.5/SHA256SUMS`；没有符号链接。

## 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/APPLE/FIRMWARE/MBP141.fd` | `a1dc6c5fd6b87bd973ea303e60cc2a770d4dae86c15d4578d60289261f706120` |
| `efi/APPLE/EXTENSIONS/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `efi/APPLE/UPDATERS/MULTIUPDATER/Mac-B4831CEBD52A0C4C-C0_5.92.0-C0_41.5-R0.bin` | `321fb496150fdac4958a018748e0080a812efaebeb7573351a7dfffb8f91f658` |
| `kernelcollections/BootKernelExtensions.kc` | `dc14acf38931a074155c3d9e27f8e853fdf10520ba0c31abced70e9ac0ce7039` |
| `kernelcollections/SystemKernelExtensions.kc` | `98beae21388ab4d7b2b655c342f431c0c39199d85cdb69dce55509bb33c74dbb` |
| `applehda/layout54.xml` | `9455eeda2b1e1edb16830f7fdbee3ee8ca1cff9facd2cdd0b399b0018c8d6c91` |
| `camera/ISP-firmware.bin` | `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330` |

`Firmware.scap` 与其它机型的同款备份哈希一致（`ee7833…c039`）；`MBP141.fd` 内可读到
`EFI Version 526.0.0.0.0`、BIOS ID `MBP141.88Z.F000.B00.2311151626`。

## KernelCollection 是必需的

macOS 13 上，`/System/Library/Extensions` 里的 `AirPortBrcmNIC`、`IOBluetoothFamily`、
`AppleCameraInterface`、`AppleHDA` 多已只剩 `Info.plist`/签名；实际 Mach-O 驱动在
`/System/Library/KernelCollections/*.kc`。本机 `kmutil inspect` 实测：

- BootKC：`com.apple.driver.AirPort.BrcmNIC 1400.1.1`、`com.apple.iokit.IOBluetoothFamily 9.0.0`；
- SystemKC：`com.apple.driver.AppleCameraInterface 7.13.0`、`com.apple.driver.AppleHDA 440.2`。

所以只备份 kext 壳会丢掉 Wi-Fi、蓝牙、摄像头和音频驱动的实际固件载体。`info/kmutil-*.txt`
是这两棵 KC 的完整清单。

已从 KC 单独拆出：

- SystemKC 中 AppleCameraInterface 7.13.0 的 `__DATA,ISP_FIRMWARE` 段，解压为
  `camera/ISP-firmware.bin`（1,417,220 字节，`S2ISP-01.57.00` / `7.0.3`，哈希
  `240ef2e9…4330`），与项目已有的 macOS 10.14.6 固件（1.57.00 / 5.60.0）完全相同。
  这说明 macOS 13 上“kext 只剩壳”并不等于固件消失，它仍在 KC 里。

尚未单独拆出：

- BootKC 中 AirPortBrcmNIC 的 BCM4350 Wi-Fi 固件本体（macOS 报告版本 7.77.111.1）；
  对应的 `AirPortBrcmNIC 1400.1.1` 二进制已整棵保存在 BootKC。

## 不可得 / 未备份

- **SMC 固件本体**：只有 `Firmware.scap` 与 `.smc` 更新载荷，当前版本 2.43f11。
- **Thunderbolt 控制器固件本体**：只有 41.5 更新载荷；控制器内的当前值无法直接读成文件。
- **SSD 固件**：根盘 `APPLE SSD SM0256L`（固件 `CXS4LA0Q`，PCI `144d:a804`），用户态没有
  可复制的独立固件文件；本机未发现对应的更新包。
- **NVRAM/SMC 键值**：不是固件；`info/nvram.txt` 及第二台硬件采集留作参考。
- **T2 bridgeOS / T2 专属固件**：本机不是 T2 机型；`/usr/standalone/firmware` 中的
  S4E/t302 等 T2 载荷作为无关研究材料保存在通用树中。
- **ESP 根目录**：只备份 `EFI/APPLE`，未拷 `.Trashes` / `.fseventsd`；ESP 剩余约 275 MiB。

## 使用限制

- 这些是 Apple 版权固件/驱动；仅为本机备份，不要再分发。
- 不要在 Linux 里刷写 `MBP141.fd`、`Firmware.scap`、`.smc`、Thunderbolt `.bin`。
- 本机 FileVault 为 On；在缩小 APFS、装双系统前应先在 macOS 内解密并备份。
