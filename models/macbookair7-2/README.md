# MacBookAir7,2 — MacBook Air (13-inch, Early 2015 / Mid 2017)

> 同型号目前有两台，均为 13" Broadwell、非 T1/T2、8 GB、1440×900：
>
> - **第一台（Mid 2017）**：i5-5350U，WD SN570 500GB；macOS 10.15.7 (19H2) 保留，Boot ROM
>   `182.0.0.0.0`；2026-12-15 安装 CachyOS 7.3.8 + Pantheon，LTS 6.18.67 回退。
> - **第二台（Early 2015）**：i5-5250U，原装 Apple/Samsung 128GB SATA；macOS 分区保留（版本待启动
>   确认），Boot ROM `430.140.3.0.0`；2026-12-18 安装 CachyOS 7.3.9 + Pantheon，LTS 6.18.68 回退。
>
> 两台同为 BCM4360 / BCM20702B0 / CS4208 / BCM1570 / USB `bcm5974`，驱动路线一致。下面“机型要点”
> 及“第一台”各节以第一台实测为准，第二台记录见下节。

## 第二台（Early 2015，2026-12-18 安装）

- 机型/配置：DMI `MacBookAir7,2`，主板 `Mac-937CB26E2E02BB01`；**i5-5250U 1.60 GHz**、8 GB、HD 6000、
  1440×900；无 T1/T2。CPU 说明这是 Early 2015，而不是第一台的 Mid 2017。
- 存储：原装 Apple/Samsung SATA SSD 113 GiB（`144d:a801`，AHCI）。`sda1` 200 MB Apple EFI 未动
  （含 `EFI/APPLE/FIRMWARE/MBA71.fd` 与旧 `EFI/Microsoft` 残留）；`sda2` 50.3 GiB APFS（macOS 保留）；
  `sda3` 4 GiB swap；`sda4` 4 GiB ESP（`/boot`，Limine）；`sda5` 54.5 GiB btrfs `CACHY_ROOT`
  （subvol `@`、`@home` 等；`/tmp` 已 bind 到 `/var/tmp`）。清理临时部署仓库后根分区约
  15 GiB 已用、40 GiB 可用；`/boot` 约 347 MiB 已用。
- 固件/系统：Boot ROM `430.140.3.0.0`（2022-04-18），与第一台的 `182.0.0.0.0` 不同；macOS 版本、
  SIP/FileVault 与本机全量固件待启动 macOS 后补采。NVRAM 仍有 `Mac OS X`、Recovery OS 和
  `Windows Boot Manager`；分区表没有 Windows 系统分区，疑似历史 Boot Camp 残留，暂不清理。
- 安装：CachyOS 7.3.9-1-cachyos（LTS 6.18.68 回退）；2026-12-18 执行
  `bootstrap.sh --desktop pantheon --audio --power ppd --keyd`，返回 0。LightDM + Pantheon、NTP/DNS、
- 验收（详见 [`compatibility.md`](compatibility.md) §6）：
  - [x] NTP 同步后 `verify.sh --model macbookair7-2`：**0 FAIL / 0 WARN**（
    [`hardware/verify-2026-12-18.log`](hardware/verify-2026-12-18.log)）；
  - [x] Wi-Fi：`broadcom-wl-dkms` + `wl`，`Home_5G` 已连接（`iw dev wlan0 link` 报 **5 GHz / 5745 MHz**）；
  - [x] 音频：CS4208 主线驱动；440 Hz 扬声器→内置麦回环，440 Hz 幅度 18,912.6、窗口 RMS 13,398.7
    （[`hardware/audio-loopback-2026-12-18.log`](hardware/audio-loopback-2026-12-18.log)）；
  - [x] 摄像头：`facetimehd` + `/dev/video0`，1280×720 YUYV 抓帧 Y 均值 120.9 / 标准差 32.5
    （[`hardware/camera-test-2026-12-18.log`](hardware/camera-test-2026-12-18.log)）；
  - [x] 蓝牙 `hci0` 可扫描；`mbpfan` active；键盘触控板 `bcm5974`；
  - [x] **deep 合盖短睡眠**：Lid closed 22:01:53 → `PM: suspend entry (deep)` 22:01:54 →
    Lid opened 22:06:39 → `PM: suspend exit` 22:06:40，单次 **4m47s**；suspend_stats
    `success=1`、失败计数全 0；Wi-Fi 5745 MHz、蓝牙、`bcm5974`、`/dev/video0`、CS4208、
    LightDM 与原图形会话均恢复（[`hardware/sleep-test-2026-12-18.log`](hardware/sleep-test-2026-12-18.log)）。
  - [x] **deep 合盖长睡眠**：2026-12-18 22:11:39 合盖 → 12-19 10:34:20 开盖，单次 **12h22m40s**；
    `suspend_stats` `success=1`、失败计数全 0；AC 未接、仅 WiFi 5 GHz；电量读数 78%→78%，
    `charge_now` 5654→5648 mAh（-6 mAh；唤醒后 50 秒内又降到 5630 mAh，BMS 有延迟，不能做精确功耗评估）；
    唤醒后 WiFi 5745 MHz、蓝牙、`bcm5974`、`/dev/video0`、CS4208、LightDM/原会话与用户 portal 均恢复
    （[`hardware/sleep-test-long-2026-12-18.log`](hardware/sleep-test-long-2026-12-18.log)）。
  - [ ] macOS 启动/版本/全量固件与 Thunderbolt 2 待验。
- 与第一台的关键差异：2015 i5-5250U vs 2017 i5-5350U；Apple 128 GB SATA vs WD 500 GB NVMe；
  Boot ROM 430 vs 182；无 NTFS 数据盘；根分区没有单独 `/home`、用 `/@home`。
- 7.3.9 启动日志中 `wl` 在 `wl_pci_probe` 触发过一次 `Unpatched return thunk in use` WARNING；
  Wi-Fi 5745 MHz 关联和扫描正常，列为观察项（可用 LTS 内核对照）。

## 机型要点（第一台实测）

这台机器**没有 T2**，Linux 的主要坑在 Wi-Fi/音频/输入三处，现已实测定位：

- Wi-Fi 是 **BCM4360 (`14e4:43a0`)**：`brcmfmac` 不支持，必须用 `broadcom-wl-dkms`；
  已装 `wl` 并**连接 `Home_5G`（5745 MHz / 149，5 GHz 实测可用）**；
- 音频是 **CS4208**：主线 `snd-hda-codec-cs420x` 原生可用；**2026-12-15 扬声器→内置麦 440 Hz 回环通过**，
  没有装 out-of-tree 驱动；kernel 7.3.8 下未使用 `model=mba6`；
- 键盘触控板在 Linux 下是 **USB `05ac:0291` + `bcm5974`**（不是 SPI/applespi）——
  macOS 的 `AppleHSSPI` 不代表 Linux 要用 applespi；`applespi` 加载后会报
  “USB interface already enabled”，不提供输入设备；
- 摄像头是 **BCM1570**，`facetimehd-dkms 0.7.2` + 5.60.0 固件；**`/dev/video0` 可抓 1280×720 JPEG**；
- 蓝牙是 USB **BCM20702B0 (`05ac:828f`)**，`btusb`；**`hci0` 已识别并可扫描**；
- 风扇：`mbpfan` 已安装并 active，`sensors` 有风扇/温度；电池健康约 **85%**（charge_full 6077/7150 mAh，长睡眠后重算；循环 66）。

## 第一台（2017）状态

- [x] 硬件已采集（[`hardware.md`](hardware.md)、`hardware/`；原始 `hardware/raw/` 被 gitignore）
- [x] 固件已排查并完成**全量备份**（[`firmware/README.md`](firmware/README.md)）
- [x] `model.conf` 已填写并有 Linux 实测备注
- [x] 已安装 CachyOS 7.3.8 + Pantheon；`bootstrap.sh` 全套已执行（NTP/DNS、/tmp bind、keyd、
  Pantheon、mbpfan、facetimehd、字体/壁纸/应用/星火等）
- [x] `verify.sh`：**没有 FAIL/WARN**
- [x] Wi-Fi：`Home_5G` 已连接（5 GHz / 5745 MHz）；`wl` 驱动正常
- [x] 短睡眠测试：**deep** 模式通过（RTC 唤醒，外设全部恢复），已写入 `SLEEP_MODE="deep"`
- [x] 长睡眠：合盖 **8 小时 36 分 09 秒**（deep，仅 WiFi、AC 断开）；电量 98.8% → 96.3%（-149 mAh / 约 -1.13 Wh，平均约 0.13 W）；唤醒后设备恢复
- [x] s2idle 研究短测（5 min）：功能通过；因 pre 在桌面负载下电量计/电压跳变，**掉电数据不可比**；未采用
- [ ] 待用户实测：macOS 仍可启动、Thunderbolt 2 外设（s2idle 不采用）

## 第一台当前磁盘（2026-12-15 装机后）

| 分区 | 大小 | 内容 |
|---|---|---|
| `nvme0n1p1` | 200 MB FAT32 | Apple EFI（保留，未格式化；仅 `EFI/APPLE/CACHES`） |
| `nvme0n1p2` | 44.1 GiB APFS | macOS 10.15.7（缩小后的维护系统，未升级） |
| `nvme0n1p3` | 16 GiB swap | 安装器创建的 swap 分区（另有 7.6 GiB zram） |
| `nvme0n1p4` | 56.3 GiB NTFS | 原数据盘 1（约 60 GB 十进制） |
| `nvme0n1p5` | 56.2 GiB NTFS | 原数据盘 2（约 60 GB 十进制） |
| `nvme0n1p6` | 4 GiB FAT32 | 新建 ESP，Limine 的 `/boot` |
| `nvme0n1p7` | 90 GiB btrfs | `CACHY_ROOT` 根文件系统（subvol `@` 等，`/tmp` bind 到 `/var/tmp`） |
| `nvme0n1p8` | 199 GiB btrfs | `CACHY_HOME`，单独 `/home` |

> 你原计划是 `140 GB / + 160 GB /home`；安装器最终落成 **90 GB / + 199 GB /home + 16 GB swap**。
> 根分区目前约 24 GB 已用、66 GB 可用（其中一部分是用户后装的 chatgpt/claude 桌面包与 snapper 快照）；`/home` 约 6.5 GB 已用、191 GB 可用。16 GB swap 与 zram 并存，可按需保留或以后回收。
> 原 `nvme0n1p1` 没动。Limine 默认入口为 `linux-cachyos 7.3.8`，NVRAM 中 macOS 条目仍在。

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（bootstrap/verify 读取） |
| `hardware.md` | 第一台逐部件实测（macOS + Linux）与第二台摘要 |
| `compatibility.md` | 兼容性矩阵、已知坑、安装结果和验收（第二台见 §6） |
| `config/` | 目前为空；两台都不需要 SPI/applespi 或模型专属 modprobe |
| `firmware/` | Linux 固件结论 + 第一台全量备份说明；第二台待补采 |
| `firmware/macos-only/` | 第一台 148 MB / 644 个文件，gitignore，仅本机 |
| `hardware/` | 第一台采集原始数据 + 第二台验收日志（`raw/` 被 gitignore） |
| `hardware/verify-2026-12-18.log` | 第二台 `verify.sh` 结果（0 FAIL / 0 WARN） |
| `hardware/audio-loopback-2026-12-18.log` | 第二台 CS4208 440 Hz 回环 |
| `hardware/camera-test-2026-12-18.log` | 第二台 FaceTime HD 抓帧统计 |
| `hardware/sleep-test-2026-12-18.log` | 第二台 deep 合盖短睡眠 pre/post |
| `hardware/sleep-test-long-2026-12-18.log` | 第二台 deep 合盖长睡眠 pre/post（12h22m40s） |

## 关键文件

- [`hardware.md`](hardware.md)：CPU/GPU/Wi-Fi/蓝牙/音频/摄像头/SSD/电池/磁盘布局
- [`hardware/sleep-test-2026-12-15.log`](hardware/sleep-test-2026-12-15.log)：长睡眠原始 pre/post 记录
- [`hardware/sleep-test-s2idle-2026-12-15.log`](hardware/sleep-test-s2idle-2026-12-15.log)：s2idle 研究短测原始 pre/post 记录
- [`hardware/verify-2026-12-18.log`](hardware/verify-2026-12-18.log)：第二台最终验收（0 FAIL / 0 WARN）
- [`hardware/audio-loopback-2026-12-18.log`](hardware/audio-loopback-2026-12-18.log)：第二台 440 Hz 回环
- [`hardware/camera-test-2026-12-18.log`](hardware/camera-test-2026-12-18.log)：第二台摄像头抓帧
- [`hardware/sleep-test-2026-12-18.log`](hardware/sleep-test-2026-12-18.log)：第二台合盖 deep 短睡眠 pre/post
- [`hardware/sleep-test-long-2026-12-18.log`](hardware/sleep-test-long-2026-12-18.log)：第二台 deep 长睡眠 pre/post
- [`compatibility.md`](compatibility.md)：Linux 实测、已知坑和验收状态
- [`firmware/README.md`](firmware/README.md)：每个部件“要不要从 macOS 抄”
- [`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)：全量固件备份清单与关键哈希

## 第一台剩余事项

目前系统已可登录桌面使用（LightDM 运行，默认 graphical.target）。
第一台剩余建议按这个顺序：

1. 按 Option 键确认 macOS 维护系统仍能启动；
2. 雷电 2 外设尚未实测；
3. 如果要用 F1–F12，USB 键盘走 `hid_apple`（`fnmode=2`），不是 `applespi`；
4. 睡眠模式已固定为 `deep`（`model.conf` 的 `SLEEP_MODE`，`set-mem-sleep.sh deep` 已写入 Limine；已重启生效，cmdline 含 `mem_sleep_default=deep`）；
5. 长睡眠已测并收录（见 `compatibility.md` §2.6）；s2idle 5min 研究短测也已记录（见 §2.6），但掉电不可比。若要 s2idle 功率对比，需在稳定空闲/刚重启后测 ≥30–60min。
