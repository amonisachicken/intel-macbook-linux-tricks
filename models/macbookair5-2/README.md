# MacBookAir5,2 — MacBook Air (13-inch, Mid 2012)

> 13.3" Ivy Bridge MacBook Air，非 T1/T2；i5-3427U、4 GB、1440×900、128 GB SATA SSD。
> macOS **10.8.5 (12F45)** 在盘上，Boot ROM `MBA51.00EF.B04`，SMC `2.5f9`。
> 2026-12-23 经 SSH 只读采集，同日取回全量固件（`firmware/macos-only/`，425 MB /
> 5,016 个普通文件，5,014 个有 SHA256）。**2026-12-23 已安装 CachyOS 7.3.9 并完成完整 bootstrap**（Pantheon/LightDM；Limine），`verify.sh --model macbookair5-2` 0 FAIL/0 WARN；验收期间通过 WireGuard 验证。验收后用户已执行 finish-bootstrap 销毁目标 WG 凭据，现经 LAN 管理。2026-12-23/24 deep S3 合盖短睡眠 6m28s、长睡眠 4h30m40s 功能通过；长睡眠电池读数异常（BMS 唤醒后未稳定），功耗待控电复测。2026-12-24 `SLEEP_MODE="deep"` 已写入 Limine 并重启验证（cmdline 含 `mem_sleep_default=deep`，运行时 `[deep]`，verify 0 FAIL/0 WARN）。

## 一句话

这是项目登记的第一台 **13 英寸 Mid 2012**（`MacBookAir5,2`），与已有的 11 英寸
`MacBookAir5,1`、13 英寸 Mid 2011 `MacBookAir4,2` 同属 macOS 10.8.5 老系统机型。硬件识别完整，
固件全部与既有 10.8.5 归档重复，**没有需要并入通用副本的新固件**。

- Wi-Fi 是 **BCM43224 (`14e4:4353`)**（与 Air5,1 / Air4,2 同芯片）；**2026-12-23 实装后实测由 `brcmsmac` 驱动并连接 Home_5G（5 GHz）**；`broadcom-wl-dkms` 未安装，后续可按需切换。
- 蓝牙是 **BCM20702A1（USB `05ac:821f`）**，预期 `btusb`；
- 音频是 **CS4206**，SSID `106b:5600`、layout-id **86**（Air5,1 是 85，Air4,2 是 91）；
- 摄像头是 **USB UVC `05ac:8510`**，不需要 facetimehd；
- 键盘/触控板是 USB **`05ac:024c`**（Air4,2 同，Air5,1 是 0249）；
- 内置 SD 读卡器（USB `05ac:8404`），**没有**内置以太网；
- 电池 `bq20z451`：设计 6700 mAh / 满充 5531 mAh（约 82.6%）、循环 **243**、macOS 报 Normal；
- 采集时磁盘：`disk0s2` 31.5 GB macOS、`disk0s3` 650 MB Recovery、`disk0s4` 89 GB ExFAT
  （卷标 `Debian`，**不是** Debian 系统）。采集时还有一块 8.1 GB `Mac OS X Install ESD` USB 盘；安装后分区见下文。

## 状态

- [x] 硬件已采集（[`hardware.md`](hardware.md)、`hardware/`；`hardware/raw/` 被 gitignore）
- [x] 全量固件已取回并校验（[`firmware/README.md`](firmware/README.md)、[`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)）
- [x] `model.conf` 已填（Wi-Fi 驱动按实装实测改为 `brcmsmac`）
- [x] 分区准备与安装：`sda4` 4 GB vfat `/boot`、`sda5` 78.9 GB btrfs；`sda1/sda2/sda3` 未动
- [x] CachyOS 7.3.9 base + `linux-cachyos`/`linux-cachyos-lts` + Limine；SSH/UFW/WG 首启验证
- [x] Wi-Fi 已连 Home_5G（5 GHz，`brcmsmac`）
- [x] `verify.sh --model macbookair5-2`：0 FAIL / 0 WARN
- [x] 验收后销毁目标机 WG 本地凭据（`finish-bootstrap`）；现经 LAN（当前 Wi-Fi DHCP `192.0.2.107`，长睡眠前 `.105`；有线 `.108` 未接）管理
- [x] deep S3 合盖短睡眠 6m28s；长睡眠 4h30m40s（均单次挂起、无重启、开盖唤醒；唤醒后 Wi-Fi/桌面/设备恢复）
- [x] `SLEEP_MODE="deep"` 写入 `/etc/default/limine` + `/boot/limine.conf`，重建 initramfs、重启验证：`/proc/cmdline` 含 `mem_sleep_default=deep`，运行时 `[deep]`，verify 0 FAIL/0 WARN
- [ ] 长睡眠电池读数受控复测
- [ ] 蓝牙 / 音频 / 摄像头 / 风扇 / 长睡眠功耗受控复测 / 雷电 / SD 逐项验收

## 实测的 macOS 侧

| 部件 | 本机硬件 / macOS 结果 |
|---|---|
| CPU / 核显 | Intel Core i5-3427U @ 1.80 GHz（2C/4T） / Intel HD Graphics 4000 (`8086:0166`)，macOS 报 512 MB |
| 显示 | 13.3"，1440×900；Built-In DisplayPort |
| 内存 | 4 GB（板载） |
| Wi-Fi | BCM43224 `14e4:4353`；macOS 用 `AirPortBrcm4331`，固件 5.106.98.100.17 |
| 蓝牙 | BCM20702A1，USB `05ac:821f`，固件 v151 c5845 |
| 音频 | CS4206，SSID `106b:5600`，layout-id 86；内置麦/扬声器、组合耳机口、HDMI 输出 |
| 摄像头 | FaceTime HD，UVC `05ac:8510`（VendorID_1452 ProductID_34064） |
| 键盘 / 触控板 | USB `05ac:024c`（TopCase） |
| 存储 | `APPLE SSD TS128E`，128 GB **SATA** SSD |
| 电池 / 风扇 | SMC / `bq20z451`；设计 6700 mAh、满充 5531 mAh、循环 243，Condition Normal |
| 雷电 | Thunderbolt 1，控制器固件 23.4 |
| 存储卡 | 内置 SD 读卡器，USB `05ac:8404` |
| 以太网 | 无内置 |
| 系统 | OS X 10.8.5 (12F45)，Darwin 12.5.0；启动卷 `Hackintosh HD` |
| T1 / T2 | 无 |

## Linux 实装与完整 bootstrap（2026-12-23）

- 磁盘：`sda4` 4 GB vfat `ESP2` → `/boot`，`sda5` 78.9 GB btrfs → `/`（`@/@root/@srv/@cache/@tmp/@log/@home`）；`sda1/sda2/sda3`（macOS EFI/macOS/Recovery）未动；未建 swap 分区。
- 用户 `owner`，主机名 `mb-air-17`；root SSH 禁用，管理机公钥登录；`owner` 已加 wheel sudoers。
- NetworkManager 复制有线和 Wi-Fi 连接；管理期 `wg-quick@wg0` 启用（198.51.100.11），首次启动后经 WireGuard SSH 验证成功；验收后执行 `finish-bootstrap`，`wg0` inactive/disabled、`/etc/wireguard` 为空、快照无副本，现经 LAN 管理（当前 Wi-Fi DHCP `192.0.2.107`，长睡眠前 `.105`；有线 `.108` 未接）。
- UFW active，保留 `198.51.100.6`（管理期 WG 来源）与 `192.0.2.0/24`（LAN）的 22/tcp 规则；WG 销毁后 `198.51.100.6` 规则无对应接口；`systemctl --failed` 为 0。
- `libdisplay-info 0.4.0`，gala/mutter 链接 `.so.4`，无需 Air4,2 的 0.3.0 降级。
- 安装器 base 的 UFW 曾切断 live SSH（已恢复）；后续重装不得在 live 阶段运行 UFW，见远程安装仓库的 `docs/no-live-ufw.md`。
- 睡眠短测（2026-12-23）：电池供电、Wi-Fi-only 合盖 `19:47:27 → 19:53:55`，`PM: suspend entry (deep)` → `exit` 共 **6m28s**；单次挂起、无重启、开盖唤醒；LightDM/Pantheon、Wi-Fi（`brcmsmac`）、`hci0`、CS4206/HDMI、`/dev/video0/1`、`bcm5974` 恢复，0 failed；容量 40→39、`charge_now` -37,000 µAh（含约 64s 清醒）。日志见 [`hardware/sleep-test-deep-2026-12-23.log`](hardware/sleep-test-deep-2026-12-23.log)。
- 睡眠长测（2026-12-23/24）：正确路径 hook，电池供电、Wi-Fi-only，`Lid closed 20:01:08 → opened 00:31:49`，`PM: suspend entry (deep)` 20:01:09 → `exit` 00:31:49，共 **4h30m40s**；单次挂起、无重启、开盖唤醒；唤醒后 LightDM/owner seat0/gala、Wi-Fi、hci0、CS4206/HDMI、/dev/video0/1、bcm5974 恢复，0 failed；NetworkManager 00:31:55 重连 Home_5G，DHCP 变 `192.0.2.107`。**电池读数异常**：pre 36% / 2,402,000 µAh，post 34% / 2,217,000 µAh，但唤醒后 3 分钟降到 29% / 1,880,000 µAh（UPower 40.2%→34.3%），BMS/库仑计未稳定，不能据此算 S3 功耗；长测当时 cmdline 无 `mem_sleep_default`、`SLEEP_MODE` 留空。日志见 [`hardware/sleep-test-deep-long-2026-12-23.log`](hardware/sleep-test-deep-long-2026-12-23.log)。
- 睡眠持久化（2026-12-24）：`set-mem-sleep.sh deep` 写入 `/etc/default/limine` 和 `/boot/limine.conf`（备份已留），`limine-update` 重建两个内核 initramfs；重启后 `/proc/cmdline` 含 `mem_sleep_default=deep`、`/sys/power/mem_sleep` 为 `s2idle [deep]`；Limine direct 哈希有效；`/opt` 的 `verify.sh` 退出 0、无 FAIL/WARN（首次刚开机时 NTP 未同步 WARN，等待后复跑通过）。
- 物理未验证：蓝牙配对、CS4206 音频/耳机口、摄像头实拍、SD、雷电 1、长睡眠功耗受控复测；系统/网络/引导已通过 `verify.sh`（deep S3 短/长睡眠功能已通过）。

## 磁盘：采集时与安装后

采集时（macOS 10.8.5）：

| 分区 | 大小 | 内容 |
|---|---|---|
| `disk0s1` | 209.7 MB | EFI（只有通用 `Firmware.scap`） |
| `disk0s2` | 31.5 GB | macOS 10.8.5（`Hackintosh HD`，HFS+） |
| `disk0s3` | 650 MB | macOS Recovery HD |
| `disk0s4` | 89 GB | ExFAT，卷标 `Debian`（**不是** Linux 系统） |

- 采集时另有 `disk1`：8.1 GB USB，`Mac OS X Install ESD`。

Linux 安装后（2026-12-23）：

| 分区 | 大小 | 内容 |
|---|---|---|
| `sda1` | 200 MB | macOS EFI（只有通用 `Firmware.scap`） |
| `sda2` | 31.5 GB | macOS 10.8.5（`Hackintosh HD`） |
| `sda3` | 650 MB | macOS Recovery HD |
| `sda4` | 4 GB | vfat `ESP2`，`/boot`（Limine） |
| `sda5` | 78.9 GB | btrfs root/home（`@/@root/@srv/@cache/@tmp/@log/@home`） |

- `sda1`/`sda2`/`sda3` 未动；原 `sda4` 的 89 GB ExFAT 被重分为 `sda4`+`sda5`。
- 未创建 swap 分区；目标使用 zram，后续如需要可加 swapfile。

## 目录

| 路径 | 内容 |
|---|---|
| [`model.conf`](model.conf) | 机型元数据（bootstrap/verify 读取） |
| [`hardware.md`](hardware.md) | 逐部件 macOS 实测 + Linux 实装/完整 bootstrap 结果/待验清单 |
| [`compatibility.md`](compatibility.md) | 兼容性、已知坑、验收清单 |
| config/ | 暂无本机专属配置 |
| firmware/ | Linux 固件结论 + 全量备份（`macos-only/` 被 gitignore） |
| hardware/ | 采集原始数据（`raw/` 被 gitignore）；含 [`sleep-test-deep-2026-12-23.log`](hardware/sleep-test-deep-2026-12-23.log)、[`sleep-test-deep-long-2026-12-23.log`](hardware/sleep-test-deep-long-2026-12-23.log) |

## 固件与文档

- [`firmware/README.md`](firmware/README.md)：组件结论、关键哈希、与既有 10.8.5 归档的比对
- [`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)：全量备份清单与校验
- [`firmware/manifest.tsv`](firmware/manifest.tsv)：本机全量 dump 的组件清单
- 通用研究副本：[`firmware/unassigned/macos-10.8.5/`](../../firmware/unassigned/README.md)
  （本机未发现新固件哈希，未改动）

## 下一步

1. 物理验收：蓝牙配对、CS4206 音频/耳机口、UVC 摄像头实拍、SD、雷电 1；补长睡眠功耗受控复测。
2. Wi-Fi 当前为 `brcmsmac`；若 5 GHz 吞吐/稳定性不足，再评估 `broadcom-wl-dkms`（`wl`），不要盲目切换。
3. 切回 macOS 验证启动；保留的 `Boot0080 Mac OS X` / Recovery 条目应可选。
5. 后续重装/远程安装遵守 remoteinstall 仓库的硬性规定：**live 阶段禁止安装/启用 UFW**。

## 注意

- 这台机器**没有 T1/T2**，不适用 t2linux/t2bce；不要套用 Air8,2 / Pro14,1 的 applespi/SPI 结论。
- 13 英寸 5,2 与 11 英寸 5,1 的 CPU/内存/电池/音频 layout/键盘 USB ID 不同；不要直接复制
  Air5,1 的实测结论当成本机结论。
- macOS 侧没有 `/usr/share/firmware`、`/usr/standalone/firmware`，这是 10.8.5 的正常布局，
  不是采集失败。
- 本机 EFI 只有通用 `Firmware.scap`；NVRAM 里虽有 `MBA51_00EF_B04_LOCKED.scap` 引用，
  磁盘上没有该文件。不要用别的机型的 `.scap` 刷写。
- 当前目标 SSH 允许 `owner` 公钥登录，root 登录禁用；UFW 只放行 `198.51.100.6` 与局域网 22/tcp。
  重装时不要在 live 阶段运行 UFW；本机安装事故见远程安装仓库 `docs/no-live-ufw.md`。
- 本文档不保存序列号、UUID、MAC 或密码；原始采集数据在 `hardware/raw/` 与
  `firmware/macos-only/info/`，均已 gitignore。
