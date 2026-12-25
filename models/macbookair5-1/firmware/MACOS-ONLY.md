# 全量固件备份说明（MacBookAir5,1，macOS 10.8.5）

> 采集：2026-12-16，主机 `mb-air-11.local`（用户 `apple`，密码不入库）。
> 系统：macOS 10.8.5 (12F45)；Boot ROM `429.0.0`；SMC `2.4f19`。
> 脚本：`scripts/macos/dump-all-firmware-legacy.sh --all-kexts`（root，只读复制）。
> 位置：`firmware/macos-only/`（gitignore，仅本机保留）。
> 规模：**433 MB / 5,019 个普通文件 / 0 个符号链接**；`SHA256SUMS` 覆盖 5,017 个文件
> （不含 `README.md` 与 `SHA256SUMS` 自身），**5,017 / 5,017 通过**。
> 仅个人设备备份，Apple 版权，勿再分发。
> Linux 侧（2026-12-17，CachyOS 7.3.7）：实际使用 `wl`/`btusb`/`uvcvideo`/`snd-hda-codec-cs420x`，
> 下列 macOS 固件/驱动均未复制到 Linux；全量备份仅为留存与研究。

## 为什么用 legacy 脚本

10.8.5（Mountain Lion）**没有** `/usr/share/firmware`，也**没有** `/usr/standalone/firmware`：

- Wi-Fi/蓝牙固件（以及摄像头驱动壳）在 `/System/Library/Extensions` 的 kext 里（本机 Wi-Fi
  固件内嵌在 `AirPortBrcm4331` 二进制中——macOS 用它匹配 `pci14e4,4353`；蓝牙在
  `IOBluetoothUSBDFU.kext` 的 `.dfu` 里）；
- EFI/SMC 更新胶囊在 `/usr/standalone/i386/Firmware.scap` 与 ESP 的
  `EFI/APPLE/EXTENSIONS/Firmware.scap` / `EFI/APPLE/FIRMWARE/MBA51.scap`；
- 现代的 `dump-all-firmware.sh` 走的是 T2/新布局路径，不覆盖这台机器。
- 所以用 `scripts/macos/dump-all-firmware-legacy.sh --all-kexts`：它默认只抄已知固件容器，加
  `--all-kexts` 后额外把整棵 `/System/Library/Extensions`、`/usr/standalone/i386`、
  `/Library/Extensions` 一起取回，并保留 EFI 与信息快照。

## 内容

| 路径 | 来源 | 内容 |
|---|---|---|
| `efi/EFI/` | ESP（只读优先挂载） | `EFI/APPLE/EXTENSIONS/Firmware.scap`、`EFI/APPLE/FIRMWARE/MBA51.scap`、`CACHES/` 等全部 |
| `efi/Firmware-standalone-i386.scap` | `/usr/standalone/i386/Firmware.scap` | 根卷上的 EFI/SMC 更新胶囊（与 ESP 上的通用胶囊同哈希） |
| `standalone-i386/` | `/usr/standalone/i386` | 13 个文件：`boot.efi`、`Firmware.scap`、`tmbootpicker.efi`、`EfiLoginUI/` 等 |
| `kexts-all/` | `/System/Library/Extensions` | **4,148 个文件、315 MB、225 个顶层条目：185 kext + 20 bundle + 20 plugin/ppp**；含多芯片 Wi-Fi 驱动内嵌固件（本机用 AirPortBrcm4331；AirPortBrcm4360/Atheros 等与本机无关）、AMD/NVIDIA GPU、19 个 Broadcom 蓝牙 `.dfu`、AppleHDA 全部 layout 等 |
| `kexts/` | 选定的固件容器 | IO80211Family、IOBluetoothFamily、AppleHDA、AppleCameraInterface、触控板/键盘、SMC、GPU 等 13 个 |
| `applehda/` | AppleHDA Resources 解压 | 78 个 `layout*.xml` / `Platforms.xml`（CS4206 对应 `layout85.xml`） |
| `found/` | 兜底文件搜索 | 20 个固件类文件：19 个 `.dfu` + `Firmware.scap`（与 `kexts-all` 内重复，仅便于查找） |
| `info/` | system_profiler/ioreg/kextstat/nvram/pmset | 25 个信息快照 |
| `kexts-local/` | `/Library/Extensions` | 本机为空 |
| `manifest.tsv` | 脚本生成 | 127 行组件清单（含缺失/不可得说明） |
| `SHA256SUMS` | 脚本生成 | 5,017 个文件哈希 |

- 文件统计来自本地 `find`：5,019 普通文件 + 0 符号链接；`manifest.tsv` 的 127 行里包含
  `kexts-local`（空目录）、`usr-share-firmware`/`standalone-firmware`（missing）、
  `gpu-vbios`/`ssd-firmware`/`battery-firmware`/`camera-firmware`（none）等条目。
- 目标机 dump 完成后，`SHA256SUMS` 在目标机上校验通过；经 `tar.gz` 传回本地后又校验一次，
  两次均 5,017 / 5,017。

## 本机关键项

| 项目 | 路径 / 值 | 说明 |
|---|---|---|
| ESP 通用 EFI/SMC 胶囊 | `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | SHA256 `ee783355…8bc039`；与其它机型同哈希 |
| 机型专属载荷 | `efi/EFI/APPLE/FIRMWARE/MBA51.scap` | SHA256 `3ac61820…b1b22e`；Linux 不加载、不能刷 |
| 根卷 EFI/SMC 胶囊 | `standalone-i386/Firmware.scap` | 与通用胶囊同哈希 |
| Wi-Fi 驱动（固件内嵌） | `kexts-all/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4331.kext/Contents/MacOS/AirPortBrcm4331` | SHA256 `0b2b245b…9dc5a06`；macOS 用它匹配 `pci14e4,4353`（`com.apple.driver.AirPort.Brcm4331` 6.1.5）；Linux 不用 |
| 蓝牙 DFU | `kexts/IOBluetoothFamily.kext/.../20702_821F.dfu` | SHA256 `2231c1b4…b07f03`；不是 `.hcd` |
| 音频 layout | `applehda/layout85.xml` | SHA256 `9c213386…f4bafa`；仅排障参考 |
| 完整驱动树 | `kexts-all/` | 4,148 文件 / 315 MB；含与本机无关、Linux 不可用材料 |

## 与通用研究副本的关系

`firmware/unassigned/macos-10.8.5/` 是从本备份抽取的**通用研究副本**：

- `kexts-all/`（4,148 文件 / 317,582,447 字节）
- `standalone-i386/`（13 文件 / 25,014,838 字节）
- `applehda-resources/`（108 文件 / 431,131 字节，原始 `.xml.zlib`）
- `applehda/`（78 文件 / 5,272,027 字节，解压后的 XML）

它**不含**本机 EFI、`info/`、`kexts/`、`found/`；这些留在 `firmware/macos-only/`。
两边都用同一份 SHA256 校验；通用副本 4,347 / 4,347 通过。

## 不可提取 / 没有独立文件的

- **SMC 独立固件**：只在 EFI capsule 里，无独立文件。
- **Boot ROM 本体**：在 SPI Flash 里；这里只有更新胶囊。
- **GPU VBIOS**：Intel HD 4000 的选项 ROM 在 EFI 内，无独立文件。
- **Thunderbolt 1 控制器固件 23.4**：系统只报版本，磁盘上无文件。
- **SSD 控制器固件**：Samsung SATA SSD 在盘内，用户态不可提取。
- **电池电量计固件 406**：在 `bq20z451` 芯片内。
- **摄像头固件**：UVC `05ac:8510` 设备内部，无文件。
- **蓝牙 `.hcd`**：macOS 只提供 `.dfu`。
- **Wi-Fi 内嵌固件**：保留 kext 容器，未单独 carve。
- **Recovery HD 的 BaseSystem**：未单独拆；主系统 kext 已全量备份。
- **NVRAM/SMC 键值**：不是固件；部分由 `info/` 留档。

## 重做（需要时）

```bash
scp scripts/macos/dump-all-firmware-legacy.sh apple@mb-air-11.local:/tmp/
ssh -t apple@mb-air-11.local \
  "sudo bash /tmp/dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-mba51"
# 在 macOS 上输入密码；把 /tmp/mac-all-fw-mba51.tar.gz 传回
scp apple@mb-air-11.local:/tmp/mac-all-fw-mba51.tar.gz .
```

- 脚本只往输出目录复制、只读优先挂载 EFI，不修改 NVRAM/EFI；需要 root。
- 临时目录/脚本在验收取回后应删除，不在目标机留下部署副本。
