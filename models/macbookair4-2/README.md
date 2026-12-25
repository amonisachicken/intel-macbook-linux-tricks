# MacBookAir4,2 — MacBook Air (13-inch, Mid 2011)

> 13.3" Sandy Bridge MacBook Air，非 T1/T2；i5-2557M、4 GB、1440×900。
> macOS **10.8.5 (12F45)** 在盘上，Boot ROM `135.0.0`，SMC `1.73f66`。
> 2026-12-19 经 SSH 只读采集，同日取回全量固件（`firmware/macos-only/`，425 MB /
> 5,016 个普通文件，5,014 个有 SHA256）；**2026-12-21 已实装 CachyOS 7.3.9 +
> Pantheon Wayland，完整 bootstrap / verify、相机、deep S3、DNS 锁死均完成**。

## 一句话

这是项目目前第二台 macOS 10.8.5 老系统机型（第一台是 11" 的 `MacBookAir5,1`）。
芯片组合与 Air5,1 相近，但**不是同一台机器**：

- Wi-Fi 同样是 **BCM43224 (`14e4:4353`)**；安装器未自动装 wl，已手工安装 `broadcom-wl-dkms` + blacklist，`wl` 已加载、可扫描；
- 蓝牙 **BCM20702A1（USB `05ac:821f`）**，`btusb`；
- 音频 **CS4206**，但 SSID `106b:5b00`、layout-id **91**（Air5,1 是 layout 85）；
- 摄像头是 **USB UVC `05ac:850a`**（Air5,1 是 `05ac:8510`），不需要 facetimehd；
- 键盘/触控板是 USB `05ac:024c`（Air5,1 是 `05ac:0249`）；
- 13.3" 面板 **1440×900**、电池设计容量 **6700 mAh**、4 GB 内存；
- 电池循环 **473**、满充 4,816 mAh（约 72%）、macOS 报 **Service Battery**。

**固件比对结论**：`kexts-all`（4,148 文件）、`standalone-i386`（13）、`applehda`（78）
以及 `kexts/`、`found/` 的全部内容，与项目既有 `macos-10.8.5` 归档**逐文件同哈希**；
本次新增的 25 个哈希全部是 `info/` 与 `manifest.tsv`，**没有新的固件二进制**。
本机 EFI 比 Air5,1 更“干净”：只有通用 `Firmware.scap`，没有 `EFI/APPLE/FIRMWARE/` 下的
机型专属载荷与 `CACHES/`。因此没有需要并入 `firmware/unassigned/` 的新固件内容。

## Linux 实装结果（2026-12-21）

- CachyOS 7.3.9-1-cachyos / 6.18.68-1-cachyos-lts；Limine direct 默认；macOS 10.8.5 与
  Debian 13 保留。最终分区：`sda1` Debian EFI、`sda2` macOS、`sda3` Recovery、`sda4`
  空 vfat、`sda5` Debian 13、`sda6` 4 GB vfat `/boot`、`sda7` 156.3 GB btrfs（`@`/`@root`/
  `@srv`/`@cache`/`@tmp`/`@log`/`@home`）、`sda8` 12.8 GB swap。
- Pantheon Wayland + LightDM（修复 `libdisplay-info` 0.3.0 / v2 相机 ISA）；fcitx5；
  Antigravity；Win7/Wine 3 款；PWA；相机 v4l2 9.0.0-3（x86-64-v2，用户确认画面正常）。
- `bootstrap.sh` 完整运行 exit 0；重启后 `verify.sh` 无 FAIL；deep S3 三次测试（含 13h17m
  长睡眠）通过并写入 Limine；DNS 仅 Global `180.76.76.76 8.8.8.8`，无 per-link DHCP DNS。
- Wi-Fi 已由用户连接 `Home_5G`（凭据不记录；长睡眠期间 unmanaged）；未接：蓝牙配对、
  音频物理听感、SD/雷电外设、s2idle 对照。电池约 74% 容量、循环 473。

## 状态

- [x] 硬件已采集（[`hardware.md`](hardware.md)、`hardware/`；`hardware/raw/` 被 gitignore）
- [x] 全量固件已取回并校验（[`firmware/README.md`](firmware/README.md)、[`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)）
- [x] `model.conf` 已按实装实测更新（Wi-Fi `wl`、CS4206、UVC、bcm5974、mbpfan、deep、DNS）
- [x] CachyOS 安装（sda6/sda7/sda8；macOS 与 Debian 保留）
- [x] 完整 bootstrap / `verify.sh` / 相机 / deep S3 / DNS
- [x] Wi-Fi 已由用户连接 `Home_5G`（凭据不记录）
- [ ] Wi-Fi 睡眠后恢复、蓝牙配对、音频物理听感、SD/雷电、s2idle、换电池

## 实测的 macOS 侧

| 部件 | 本机硬件 / macOS 结果 |
|---|---|
| CPU / 核显 | Intel Core i5-2557M @ 1.70 GHz（2C/4T） / Intel HD Graphics 3000 (`8086:0116`)，VRAM 384 MB |
| 显示 | 13.3"，1440×900；面板 EDID `LP133WP1-TJA3`；Built-In DisplayPort |
| 内存 | 4 GB（板载） |
| Wi-Fi | BCM43224 `14e4:4353`；macOS 用 `AirPortBrcm4331` 驱动；已连接 Home_5G（5 GHz / 149 信道） |
| 蓝牙 | BCM20702A1，USB `05ac:821f` |
| 音频 | CS4206，SSID `106b:5b00`，layout-id 91；内置麦/扬声器、组合耳机口、HDMI 输出 |
| 摄像头 | FaceTime HD，UVC `05ac:850a` |
| 键盘 / 触控板 | USB `05ac:024c`（TopCase） |
| 存储 | `APPLE SSD SM256C`，256 GB **SATA** SSD |
| 电池 / 风扇 | SMC / `bq20z451`；设计 6700 mAh、满充 4816 mAh、循环 473，Service Battery |
| 雷电 | Thunderbolt 1，控制器固件 8.1 |
| 存储卡 | 内置 SD 读卡器，USB `05ac:8404` |
| 以太网 | 无内置；Wi-Fi |
| 系统 | OS X 10.8.5 (12F45)，Darwin 12.5.0；启动卷名 `Hackintosh HD` |
| T1 / T2 | 无 |

## 当前磁盘（最终）

| 分区 | 大小 | 内容 |
|---|---|---|
| `sda1` | 200 MB | Debian EFI（保留；Boot0000） |
| `sda2` | 27.5 GB | macOS 10.8.5（`Hackintosh HD`，保留） |
| `sda3` | 620 MB | macOS Recovery（保留） |
| `sda4` | 512 MB | 空 vfat（未动） |
| `sda5` | 32 GB | Debian 13（hostname `mb-air-18`，用户 `owner`，保留） |
| `sda6` | 4 GB | CachyOS `/boot`（Limine，ESP2） |
| `sda7` | 156.3 GB | CachyOS btrfs：`@`→`/`、`@home`、`@root`、`@srv`、`@cache`、`@tmp`、`@log` |
| `sda8` | 12.8 GB | swap |

- BootOrder：`0001` Limine、`0000` Debian、`0080` Mac OS X；`/boot/limine.conf` 顶层
  `/CachyOS Linux (direct)` 为默认项，`mem_sleep_default=deep`。
- macOS 分区 `sda2` 与 Recovery 未改；Debian `sda5` 未改。

## 目录

| 路径 | 内容 |
|---|---|
| [`model.conf`](model.conf) | 机型元数据（bootstrap/verify 读取） |
| [`hardware.md`](hardware.md) | 逐部件 macOS 实测与 Linux 实装结果 |
| [`compatibility.md`](compatibility.md) | 实装后兼容性、已验证项与未测项 |
| config/ | 暂无本机专属配置 |
| firmware/ | Linux 固件结论 + 全量备份（`macos-only/` 被 gitignore） |
| hardware/ | 采集原始数据（`raw/` 被 gitignore） |

## 固件与文档

- [`firmware/README.md`](firmware/README.md)：组件结论、关键哈希、与既有 10.8.5 归档的比对
- [`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)：全量备份清单与校验
- [`firmware/manifest.tsv`](firmware/manifest.tsv)：本机全量 dump 的组件清单
- 通用研究副本：[`firmware/unassigned/macos-10.8.5/`](../../firmware/unassigned/README.md)
  （本机未发现新固件哈希，未改动）

## 后续

1. Wi-Fi 睡眠后恢复（`Home_5G` 已连接，长睡眠期间 `wlan0` unmanaged）、蓝牙配对、
   音频/耳机口物理验收、SD 卡与 Thunderbolt 1 外设测试。
2. 如需 s2idle 对照；当前 deep S3 已三次合盖测试（含 13h17m 长睡眠）并持久化到 Limine。
3. 电池循环 473、容量约 74%，建议列入更换项；长睡眠已测 13h17m（71%→57%），继续观察。
4. 目标机部署仓库已按规范清理；修复材料在
   `/opt/macbook-revived/macbookair4-2`（相机、libdisplay、DNS dispatcher 等）。

## 注意

- 这台机器**没有 T2/T1**，不适用 t2linux/t2bce；也不要套用 Air8,2 / Pro14,1 的 applespi/SPI 结论。
- 13 英寸 4,2 与 11 英寸 5,1 的芯片相近，但**音频 layout、摄像头 ID、键盘 ID、内存、电池
  都不同**；不要直接复制 Air5,1 的实测结论当成本机结论。
- macOS 侧没有 `/usr/share/firmware`、`/usr/standalone/firmware`，这是 10.8.5 的正常布局，
  不是采集失败。
- 本机 EFI 只有通用 `Firmware.scap`；没有 `EFI/APPLE/FIRMWARE/` 下的机型专属载荷，若要更新
  固件需另找与本机匹配的 Apple 原始更新包，不要用别的机型的 `.scap` 刷写。
- 本文档不保存序列号、UUID、MAC 或密码；原始采集数据在 `hardware/raw/` 与
  `firmware/macos-only/info/`，均已 gitignore。
