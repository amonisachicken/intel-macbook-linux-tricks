# MacBookPro12,1 — MacBook Pro (Retina, 13-inch, Early 2015)

2015 款 13" Retina（A1502，i5-5257U，Intel Iris 6100，**无 T1/T2、无 Touch Bar**）。
2026-12-17 从 macOS 12.7.6 实机采集；**2026-12-18 已安装 CachyOS 7.3.9-1-cachyos + Pantheon**，
完成 bootstrap 与 `verify.sh`（0 FAIL / 0 WARN）。
同型号第二台（macOS 10.11.6，电池已报 Service）于 2026-12-21 入库，在保留 macOS 的前提下
安装了 CachyOS 7.3.9 + Pantheon，`verify.sh` 0 FAIL / 0 WARN；见下文「第二台」。

## 状态

- [x] 硬件已采集（`hardware.md` + `hardware/raw/`，原始数据 gitignore）
- [x] 固件已排查（`firmware/README.md`、`manifest.tsv`）
- [x] 全量固件已取回：`firmware/macos-only/macos-12.7.6/`（约 **1.6 GB**，gitignore，仅本机）
  - 含 SystemKC、完整 `/System/Library/Extensions`、DriverExtensions、`/Library/Extensions`、
    7 组预装外设固件资产、`MBP121.fd` 等；通用树与既有 12.7.6 逐文件一致。
- [x] CachyOS 已安装：`linux-cachyos 7.3.9-1-cachyos`（运行中）+ `linux-cachyos-lts 6.18.68`；
  `sda4` 4 GB ESP `/boot`，Limine 默认启动 Linux，macOS 保留在 `sda2`。
- [x] `bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 完成（RC=0）；
- [x] 蓝牙温重启恢复：`apple-bt-recover.service`；deep 立刻唤醒修复：`lid0-wakeoff.service`
- [x] `compatibility.md` 已更新为实测结果；`model.conf` 已填 `SLEEP_MODE="deep"`、`SLEEP_LID_WAKE="off"`
- [x] `verify.sh`：0 FAIL / 0 WARN；`systemctl --failed` 为空
- [ ] 物理/人工验收未完成项见 `compatibility.md` §2.9（耳机/低音、蓝牙配对、雷电 2、读卡器等）
- [ ] CS4208 低音单元（woofer）问题仍开放（见 §2.3）

## 第二台（macOS 10.11.6 → CachyOS，2026-12-21）

- 同型号（`MacBookPro12,1`，i5-5257U / 8 GB / Iris 6100 / 2560×1600 / APPLE SSD SM0128G），
  序列号 `C17R****FVH3`（已脱敏）。安装前是 **macOS 10.11.6 (15G22010)** 单系统；
  Boot ROM `489.0.0` / SMC `2.28f7`，Boot Mode Normal、SIP enabled、FileVault Off。
- 现在为 **CachyOS 7.3.9-1-cachyos + Pantheon（Wayland）+ LightDM** 与 macOS 双系统；
  `linux-cachyos-lts 6.18.68-1` 同装作为回退；`verify.sh --model macbookpro12-1` **0 FAIL / 0 WARN**
  星火商店 `5.3.6`、WorkBuddy 已安装。
- 分区：`sda1` 200 MB Apple EFI（保留未动）、`sda2` 65.5 GB **macOS 10.11.6 保留**、
  `sda3` Recovery HD、`sda4` 4 GB 新 ESP `/boot`（Limine）、`sda5` 42.7 GB btrfs 根。
  原先 50.1 GB 的 APFS 容器空间被用于新建 sda4/sda5；**未删除 sda1/sda2/sda3**。
- 引导：Limine 第一启动项，`default_entry=1` 指向顶层 direct CachyOS 条目，cmdline 含
  `mem_sleep_default=deep`；`verify.sh` 的 Limine direct 哈希检查 PASS。
  **Limine 菜单没有 macOS 项**；macOS 数据仍在 `sda2`，但 Option 键能否启动 macOS 本次未实测，
  旧 NVRAM `Mac OS X` 条目指向已被复用的分区 4，可能已失效。详见
  [`hardware/summary-linux-2026-12-21.md`](hardware/summary-linux-2026-12-21.md)。
- 安装过程：`bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 首轮在 WorkBuddy 的
  AUR 步骤因无人值守 `paru` 需要 sudo 密码而中止；随后用 TTY 装好 WorkBuddy，并手动补跑
- 电池：设计 6,559 mAh，满充 **2,843 mAh（约 43%）**、Linux `capacity` 44.2%，**298 循环**，
  macOS 报 **Service Battery**。
- 实测：摄像头 `/dev/video0` 1280×720 YUYV 抓帧 1,843,200 字节（非黑帧）；
  CS4208 440 Hz 扬声器→内置麦回环 RMS 约 1088、440/1000 Hz 分量比约 34.6。
- Wi-Fi：已连接 **Home_5G**，5745 MHz / 400 Mbit/s / -45 dBm，当前 IP `192.0.2.105`；
  系统没有 `brcmfmac43602-pcie.txt`，**无板级 NVRAM 文件也能连 5 GHz**（与第一台一致）。
- 睡眠：2026-12-21 22:13:33 → 22:39:11 合盖 deep **25m38s** 通过；随后
  22:44:26 → 2026-12-22 11:50:14 过夜合盖 deep **13h05m48s** 通过（同一 boot 未重启；
  `suspend_stats` 累计 success=2 / fail=0）。两次唤醒后 Wi-Fi 5GHz、DNS Global only、
  LightDM/图形会话、`/dev/video0`、`bcm5974`、蓝牙 `hci0`、CS4208/HDMI codec 均恢复，
  `systemctl --failed` 为空。AC 全程未接（用户确认）；Service Battery 下电量计读数异常
  （过夜：ACPI capacity 28→36%，但 `charge_now` +533 mAh、UPower 显示 82–83%；用户确认夜间
  未插电，已排除充电），不能用于功耗。
  见 [`hardware/sleep-test-lid-2026-12-21.log`](hardware/sleep-test-lid-2026-12-21.log) 与
  [`hardware/sleep-test-long-2026-12-21.log`](hardware/sleep-test-long-2026-12-21.log)。
- DNS：已锁定仓库的 **180.76.76.76 / 8.8.8.8**，无链路级 DNS；Wi-Fi/有线连接均设
  `ignore-auto-dns=yes`，dispatcher 已安装。
- 硬件摘要：[`hardware/summary-macos-10.11.6.md`](hardware/summary-macos-10.11.6.md)（安装前 macOS）、
  [`hardware/summary-linux-2026-12-21.md`](hardware/summary-linux-2026-12-21.md)（实装与验收）、
  [`hardware/verify-2026-12-21.log`](hardware/verify-2026-12-21.log)、
  [`hardware/sleep-test-lid-2026-12-21.log`](hardware/sleep-test-lid-2026-12-21.log)、
  [`hardware/sleep-test-long-2026-12-21.log`](hardware/sleep-test-long-2026-12-21.log)。
- 固件：10.11.6 属于老布局（没有 `/usr/share/firmware`、`/usr/standalone/firmware`），已用
  `scripts/macos/dump-all-firmware-legacy.sh --all-kexts` 全量取回。机器专属备份在
  `firmware/macos-only/macos-10.11.6/`（4,483 文件，742,984,759 字节，gitignore）；通用研究副本在
  [`firmware/unassigned/macos-10.11.6/`](../../firmware/unassigned/README.md)（3,802 文件，0 链接，
  1,986 个新哈希）。本机固件版本：`IO80211Family 11.1`、`IOBluetoothFamily 4.4.6`、
  `AppleHDA 274.12`、`AppleCameraInterface 5.46.0`；摄像头 ISP 仍是项目在用的 5.60.0（Linux 不要
  换成本机较旧的 `01.43.00`）。
- 待办：Option 键验证 macOS 启动；蓝牙配对、音频物理听感/woofer；电池 Service 状态下的
  续航评估（电量计读数异常，功耗结论需先校准）。

## 这台机器的关键点（第一台 macOS 12.7.6 的 Linux 实测）

1. **Wi-Fi BCM43602 在本机实测不需要 NVRAM**：虽然 `linux-firmware` 仍没有
   `brcmfmac43602-pcie.txt`，本机直接连上 5 GHz（5745 MHz，400 Mbit/s，约 -48 dBm）。
   不要把项目 13,2 的“必须 NVRAM”经验照搬过来；也不要装 `broadcom-wl`。见 §2.1。
2. **内置键盘/触控板是 USB 05ac:0273，不是 applespi/SPI**：Linux 用 `bcm5974` + `hid_apple`；
   `applespi` 会自动加载但不绑定。不要套 13,2/14,1 的 applespi 配置。见 §2.6。
3. **Apple USB 蓝牙有温重启 reset 超时**：`BCM: Reset failed (-110)`。已新增
   `install-apple-bt-recover.sh`（开机和 resume 检测，必要时给 xHCI 端口断电再上电）。
   该修复对 `05ac:8290/8294` 通用，也覆盖 `MacBookPro11,5` 的同类芯片。见 §2.2。
4. **deep S3 可用但必须禁用 LID0 唤醒**：默认 LID0 使能时入睡约 8 秒即醒；2026-12-18 15:01
   在用户确认不操作后把 LID0 恢复 enabled 复测，仍在 11 秒后醒，确认不是误操作。关闭后
   RTC 2m6s 测试通过，Wi-Fi/蓝牙/摄像头/键鼠/LightDM 均恢复。代价：**开盖不唤醒，需按电源键**。
   `SLEEP_HOOKS=0`；本机是 AHCI SSD，不需要 NVMe D3cold 规则。见 §2.5。
5. **音频 CS4208**：440 Hz 扬声器→麦克风回环通过；100 Hz 低音回环弱/异常，woofer 问题仍是开放的
   （omarchy#12217）。不要装 `macbook12-audio-driver`（只支持 12" MacBook9,1/10,1）。见 §2.3。
6. **摄像头 BCM1570**：`facetimehd 0.7.2` + 5.60.0；`/dev/video0` 1280×720 抓帧成功，深度睡眠后仍可用。
7. 原 Apple ESP 只有 209.7 MB（仅留 `EFI/APPLE`）；已另建 4 GB ESP 给 Limine，勿格式化 `sda1`。
8. 128 GB / 8 GB 板载内存；FileVault Off；macOS SIP `Custom Configuration`（NVRAM 有 Boot Camp 痕迹），
   按“非标准 macOS”保留。机身只有 Thunderbolt 2/USB-A/HDMI/SD，没有 USB-C。

## 与其它机型的差异

| 项目 | 本机 12,1 | MacBookPro13,2 | MacBookPro14,1 | MacBook10,1 |
|---|---|---|---|---|
| CPU | i5-5257U（15 W Broadwell） | i5-6267U（28 W） | i5-7360U | m3-7Y32 / i7-7Y75 |
| 屏幕 | 2560×1600 13.3" | 2560×1600 | 2560×1600 | 2304×1440 |
| Wi-Fi | **BCM43602，实测免 NVRAM** | BCM43602，需 NVRAM | BCM4350 `43a3` | BCM4350 `43a3` |
| 蓝牙 | **BCM20703A1 USB + 温重启恢复** | BCM20703A2 UART | BCM4350C0 UART | BCM4350 UART |
| 音频 | **CS4208，woofer 待解决** | CS8409，需 DKMS | CS8409，需 DKMS | CS4208，`macbook12-audio-driver` |
| 摄像头 | BCM1570 | iBridge UVC | BCM1570 | BCM1570 |
| 键盘 | **USB bcm5974** | SPI applespi | SPI applespi | SPI applespi |
| 睡眠 | **deep + 关 LID0** | s2idle | s2idle | s2idle |
| 风扇 | 1 | 2 | 1 | 0 |
| 雷电 | 2× TB2 | 4× TB3 | 2× TB3 | 无 |
| 存储 | Apple SSD SM0128G，PCIe **AHCI** | Apple S3X NVMe | KIOXIA NVMe | Apple NVMe |
| 原 EFI | 209.7 MB（新建 4 GB ESP） | 314.6 MB | 209.7 MB | 314.6 MB |

**不能直接套用 14,1/10,1 的睡眠、键盘结论；也不能直接套用 13,2 的 NVRAM/s2idle 结论。**

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（`SLEEP_MODE=deep`、`SLEEP_LID_WAKE=off`、`KEYBOARD=bcm5974` 等） |
| `hardware.md` | 逐部件实测（macOS + Linux）与验收结果 |
| `compatibility.md` | 兼容性矩阵、已知坑、未完成项与验收命令 |
| `firmware/README.md` | Linux 视角的固件结论（Wi-Fi、CS4208、摄像头、蓝牙等） |
| `firmware/manifest.tsv` | 逐组件固件结论 |
| `firmware/MACOS-ONLY.md` | 两台的全量固件备份说明（第一台 12.7.6；第二台 10.11.6） |
| `firmware/facetimehd/firmware.bin` | BCM1570 5.60.0 摄像头固件（gitignore） |
| `firmware/macos-only/macos-12.7.6/` | 第一台 1.6 GB 全量固件/容器（gitignore，仅本机） |
| `firmware/macos-only/macos-10.11.6/` | 第二台 10.11.6 全量固件/容器，4,483 文件 / 约 743 MB（gitignore，仅本机） |
| `hardware/summary-macos-10.11.6.md` | 第二台安装前 macOS 硬件摘要、磁盘与固件版本 |
| `hardware/summary-linux-2026-12-21.md` | 第二台 CachyOS 实装、分区/引导、验收与待办 |
| `hardware/sleep-test-deep-2026-12-18.log` | 第一台 deep S3 RTC 测试原始前/后记录 |
| `hardware/verify-2026-12-18.log` | 第一台 `verify.sh` 完整输出（MAC 已脱敏） |
| `hardware/verify-2026-12-21.log` | 第二台 `verify.sh` 完整输出（MAC 已脱敏） |
| `hardware/sleep-test-lid-2026-12-21.log` | 第二台合盖 deep 睡眠 pre/post（25m38s） |
| `hardware/sleep-test-long-2026-12-21.log` | 第二台合盖 deep 过夜睡眠 pre/post（13h05m48s） |
| `hardware/summary.md`、`hardware/raw/` | macOS 采集结果（raw gitignore） |
| `config/` | 暂无；通用修复由 `scripts/cachyos/` 安装（不占机型配置目录） |

## 下一步

1. 物理验收：耳机/低音、蓝牙配对、雷电 2、读卡器、触控板手势、Camera 应用内画面。
2. 深睡复测：合盖长睡眠（注意开盖不唤醒，需按电源键）；如要 s2idle 对比再单独测。
3. 可选调优：`tlp`、mbpfan 曲线、iGPU Vulkan/解码、clm_blob/监管域（thermald 已启用）。
5. 运行 `./scripts/check-model.sh macbookpro12-1`（本机已 0 warning）。
6. 第二台专项验收：Option 键验证 macOS、蓝牙配对与音频物理听感，见
   [`hardware/summary-linux-2026-12-21.md`](hardware/summary-linux-2026-12-21.md)。

> 固件/驱动均为 Apple 版权，仅个人设备备份，不提交、不分发。
