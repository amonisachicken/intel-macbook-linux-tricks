# 全量固件备份说明（MacBookAir4,2，OS X 10.8.5）

> 采集：2026-12-19，经 SSH 只读采集（用户/密码不入库）。
> 系统：OS X 10.8.5 (12F45)；Boot ROM `135.0.0`；SMC `1.73f66`。
> 脚本：`scripts/macos/dump-all-firmware-legacy.sh --all-kexts`（root，只读复制）。
> 位置：`firmware/macos-only/`（gitignore，仅本机保留）。
> 规模：**425 MB / 5,016 个普通文件 / 0 个符号链接**；`SHA256SUMS` 覆盖 5,014 个文件
> （不含 `README.md` 与 `SHA256SUMS` 自身），本地校验 **5,014 / 5,014 通过**。
> 仅个人设备备份，Apple 版权，勿再分发。
> Linux 尚未安装；安装后的驱动结论写入 [`README.md`](README.md)。

## 为什么用 legacy 脚本

10.8.5（Mountain Lion）**没有** `/usr/share/firmware`，也**没有** `/usr/standalone/firmware`：

- Wi-Fi/蓝牙固件在 `/System/Library/Extensions` 的 kext 里（本机 Wi-Fi 固件内嵌在
  `AirPortBrcm4331` 二进制中；蓝牙在 `IOBluetoothUSBDFU.kext` 的 `.dfu` 里）；
- EFI/SMC 更新胶囊在 `/usr/standalone/i386/Firmware.scap` 与 ESP 的
  `EFI/APPLE/EXTENSIONS/Firmware.scap`；
- 现代的 `dump-all-firmware.sh` 走的是 T2/新布局路径，不覆盖这台机器；
- 用 `--all-kexts` 额外把整棵 `/System/Library/Extensions`、`/usr/standalone/i386`、
  `/Library/Extensions` 一起取回，并保留 EFI 与信息快照。

## 内容

| 路径 | 来源 | 内容 |
|---|---|---|
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | ESP（只读优先挂载） | 通用 EFI/SMC 更新胶囊；**没有** `EFI/APPLE/FIRMWARE/` 机型专属载荷与 `CACHES/` |
| `efi/Firmware-standalone-i386.scap` | `/usr/standalone/i386/Firmware.scap` | 根卷上的同一通用胶囊 |
| `standalone-i386/` | `/usr/standalone/i386` | 13 个文件：`boot.efi`、`Firmware.scap`、`EfiLoginUI/`、`tmbootpicker.efi` 等 |
| `kexts-all/` | `/System/Library/Extensions` | **4,148 个文件、约 315 MB**；含多芯片 Wi-Fi 驱动内嵌固件、19 个 Broadcom 蓝牙 `.dfu`、AMD/NVIDIA GPU、AppleHDA 等 |
| `kexts/` | 选定的固件容器 | 727 个文件：IO80211Family、IOBluetoothFamily、AppleHDA、摄像头、触控板/键盘、SMC、GPU 等 |
| `applehda/` | AppleHDA Resources 解压 | 78 个 `layout*.xml` / `Platforms.xml`（本机 CS4206 对应 `layout91.xml`） |
| `found/` | 兜底文件搜索 | 20 个固件类文件：19 个 `.dfu` + `Firmware.scap`（与 `kexts-all` 内重复，仅便于查找） |
| `info/` | system_profiler/ioreg/kextstat/nvram/pmset | 25 个信息快照 |
| `kexts-local/` | `/Library/Extensions` | 本机为空 |
| `manifest.tsv` | 脚本生成 | 127 行组件清单（含缺失/不可得说明） |
| `SHA256SUMS` | 脚本生成 | 5,014 个文件哈希 |

- 文件统计来自本地 `find`：5,016 普通文件 + 0 符号链接；`manifest.tsv` 的 127 行里包含
  `kexts-local`（空目录）、`usr-share-firmware`/`standalone-firmware`（missing）等条目。
- 目标机 dump 后生成 `SHA256SUMS`；经 `.tar.gz` 传回本地后再校验一次，两次均
  5,014 / 5,014 通过。

## 本机关键项

| 项目 | 路径 / 值 | 说明 |
|---|---|---|
| ESP 通用 EFI/SMC 胶囊 | `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | SHA256 `ee783355…8bc039`；与其它机型同哈希 |
| 根卷 EFI/SMC 胶囊 | `standalone-i386/Firmware.scap` | 与通用胶囊同哈希 |
| Wi-Fi 驱动（固件内嵌） | `kexts-all/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4331.kext/Contents/MacOS/AirPortBrcm4331` | SHA256 `0b2b245b…9dc5a06`；匹配 `pci14e4,4353`；Linux 不用 |
| 蓝牙 DFU | `kexts/IOBluetoothFamily.kext/.../20702_821F.dfu` | SHA256 `2231c1b4…b07f03`；不是 `.hcd` |
| 音频 layout | `applehda/layout91.xml` | SHA256 `c83be40c…fdb1c5`；仅排障参考 |
| 完整驱动树 | `kexts-all/` | 4,148 文件 / 约 315 MB |

## 与既有 10.8.5 归档的关系

- `firmware/unassigned/macos-10.8.5/` 来自 `MacBookAir5,1`，包含：
  `kexts-all/`（4,148）、`standalone-i386/`（13）、`applehda-resources/`（108）、`applehda/`（78），
  合计 4,347 个文件。
- 本机与它比对：`kexts-all`、`standalone-i386`、`applehda` **全部逐文件同哈希**；本机 dump
  没有单独拆 `applehda-resources`（原始 `.xml.zlib` 已在 `kexts-all/AppleHDA.kext` 内）。
- 本机新增 25 个哈希：`info/` 24 个、`manifest.tsv` 1 个；**没有新增固件内容**，所以通用研究副本
  未改动。
- 本机 EFI 比 `MacBookAir5,1` 少 3 个文件：只有通用 `Firmware.scap` 与根卷副本，没有
  `EFI/APPLE/FIRMWARE/` 下的机型专属 `.scap` 与 `EFI/APPLE/CACHES/`；因此本机 dump 为
  5,016 文件，Air5,1 为 5,019 文件。

## 不可提取 / 没有独立文件的

- **SMC 独立固件**：只在 EFI capsule 里，无独立文件。
- **Boot ROM 本体**：在 SPI Flash 里；这里只有更新胶囊。
- **GPU VBIOS**：Intel HD 3000 的选项 ROM 在 EFI 内，无独立文件。
- **Thunderbolt 1 控制器固件 8.1**：系统只报版本，磁盘上无文件。
- **SSD 控制器固件**：Apple 256 GB SATA SSD 在盘内，用户态不可提取。
- **电池电量计固件 406**：在 `bq20z451` 芯片内。
- **摄像头固件**：UVC `05ac:850a` 设备内部，无文件。
- **蓝牙 `.hcd`**：macOS 只提供 `.dfu`。
- **Wi-Fi 内嵌固件**：保留 kext 容器，未单独 carve。
- **Recovery HD 的 BaseSystem**：未单独拆；主系统 kext 已全量备份。
- **NVRAM/SMC 键值**：不是固件；部分由 `info/` 留档。

## 重做（需要时）

```bash
scp scripts/macos/dump-all-firmware-legacy.sh <user>@<host>:/tmp/
ssh -t <user>@<host> \
  "sudo bash /tmp/dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-mba42"
# 在目标机输入密码；把 /tmp/mac-all-fw-mba42.tar.gz 传回
scp <user>@<host>:/tmp/mac-all-fw-mba42.tar.gz .
tar --no-same-owner -xzf mac-all-fw-mba42.tar.gz \
  -C models/macbookair4-2/firmware/macos-only --strip-components=1
```

- 脚本只往输出目录复制、只读优先挂载 EFI，不修改 NVRAM/EFI；需要 root。
- 临时目录/脚本/压缩包在取回后删除，不在目标机留下部署副本。
