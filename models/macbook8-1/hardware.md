# MacBook8,1 硬件采集

> 数据来源：目标机本地生成的「Intel Mac 机型适配实用工具 1.0.3」采集包
> `MacBook-macbook8-1-20261225`（2026-12-24 UTC / 目标机本地 2026-12-25 01:39 NZDT），
> 以及随后经 SSH（`owner@mb-12-01.local`）用 `scripts/macos/collect.sh` 补采的
> `hardware/raw/` 和 `scripts/macos/dump-all-firmware-legacy.sh --all-kexts` 全量 dump。
> **2026-12-24 已安装 CachyOS base 并首次启动**（保留 macOS 10.10.5）；详细实装与 SPI 键盘修复见
> [`README.md`](README.md) 与 [`compatibility.md`](compatibility.md)。以下“Linux 侧”以实装记录为准，
> 未实测项仍为按同模具 12 寸机型的待验证建议。

## 1. 机型与系统

| 项目 | 值 |
|---|---|
| 机型标识 | MacBook8,1 |
| 机型名称 | MacBook (Retina, 12-inch, Early 2015) |
| macOS | 10.10.5 (14F2511) |
| 架构 | x86_64 |
| T2 / T1 | 否 / 否 |
| CPU | Intel(R) Core(TM) M-5Y31 CPU @ 0.90 GHz（2 核 4 线程） |
| 内存 | 8 GiB（8,589,934,592 字节） |
| GPU | Intel HD Graphics 5300 |
| 显示 | 2304 × 1440 Retina |
| Boot ROM / 系统固件 | MB81.0174.B00 / macOS 10.10 无独立 System Firmware 字段 |
| SMC | 2.25f87 |
| 系统语言/输入源 | 键盘 HID CountryCode 33（U.S. 布局）；NVRAM `prev-lang:kbd` = `zh-Hans:0` |

## 2. 关键部件

| 部件 | 值 | Linux 侧（待实测） |
|---|---|---|
| Wi-Fi | `14e4:43a3`，BCM4350C2；PCI 01:00.0；macOS `AirPortBrcm4360 930.37.3`，Broadcom `7.15.166.24.3` | `brcmfmac` + linux-firmware `brcm/brcmfmac4350c2-pcie.bin`；macOS 不提供 Linux 可用的 clm_blob，5 GHz 信道可能受限 |
| 蓝牙 | BCM4350C1，UART，macOS `v82 c5384`，Product ID `0x828E` | `8250_dw` + `hci_uart`；芯片内置 ROM，不需要 `.hcd`；7.x 可能需要 `macbook12-bluetooth-driver` 的 hci_bcm 补丁 |
| 音频 | CS4208（`0x10134208`），layout-id **100**（`0x64`） | 7.x 内核原生 `snd_hda_codec_cs420x` 负责耳机/麦克风；内置扬声器需 `macbook12-audio-driver` |
| 摄像头 | `14e4:1570`，BCM1570 `facetimehd`，PCI 02:00.0；macOS `AppleCameraInterface 5.36.0` | `facetimehd-dkms` + 5.60.0 固件（项目已验证）；不要用本机 macOS 10.10.5 解出的旧 S2ISP-01.40.00 |
| 键盘/触控板 | `AppleHSSPIHIDDriver` / `AppleTopCaseHIDEventDriver`，HID CountryCode 33 | 预期 `applespi`（SPI 键盘/触控板） |
| 风扇 | 无 | 不装 mbpfan |
| Thunderbolt | 无（仅 USB-C） | 不装 Thunderbolt 睡眠 hook |

- 本机 macOS 当前已连接 **Home_5G**：802.11ac，**5 GHz 149**，Country Code CN，Locale ETSI，
  发送速率 585 Mbit/s，信号 -49 dBm。这只能说明 macOS 侧硬件/区域配置可用，
  Linux `brcmfmac` 下仍需重新测试 149 与长睡重载。
- 音频 codec 在 `SPAudioDataType` 里没有字段，但 `ioreg` 的 `IOHDACodecVendorID` = 269697544
  （`0x10134208`），`layout-id` = `<64000000>`（100）。采集工具正确解出 CS4208 / 100；
  `collect.sh` 最初摘要“音频”一栏为空，本次已加 fallback 从 `hda.txt` 解析（现在为 CS4208）。

## 3. 磁盘、引导与电池

| 项目 | 值 |
|---|---|
| SSD | APPLE SSD AP0256H，251 GB，PCIe x4 5.0 GT/s，固件 `5.844.01` |
| 分区 | `disk0s1` EFI 314.6 MB；`disk0s2` Apple_CoreStorage 250.0 GB；`disk0s3` Recovery HD 650.0 MB |
| 卷 | CoreStorage 逻辑卷 `未命名`，HFS+，249.66 GB，可用 238.14 GB，未加密 |
| 当前系统 | 无 Linux 分区/引导项 |
| 电池 | 循环 28，Condition Normal，满充 4682 mAh（采集时 1563 mAh，未充电） |
| EFI 镜像 | ESP 只有 `EFI/APPLE/EXTENSIONS/Firmware.scap` 与启动日志；NVRAM 引用的 `MB81_0174_B00_LOCKED.fd` 不在磁盘 |

- **NVMe 是 `03:00.0`，根端口 `00:1c.4`**，与 MacBook9,1/10,1 的 `01:00.0` / `00:1c.0` 不同。
  若复用 12 寸的 s2idle + 禁 D3cold 方案，必须按本机 PCI 地址改规则，不能直接照搬。
- Apple ESP 仅 314.6 MB；按项目规范，Limine 仍应新建独立的 ≥4 GiB FAT32 `/boot`，不要扩大或
  格式化 Apple ESP。当前 `disk0s2` 是 CoreStorage/HFS+，分区前先用 macOS 做好备份。
- 电池循环 28、健康 Normal，暂无供电异常；仍建议安装前做一次满充/放电观察。

## 4. 固件采集

- **T2 Wi-Fi**：不适用。
- **FaceTime HD**：采集工具从 `AppleCameraInterface.kext` 的 `__DATA,ISP_FIRMWARE` 段解出
  **S2ISP-01.40.00**（1,421,316 字节，SHA256 `504fcf15…966e`），比项目已验证的 5.60.0 旧，
  状态为 `collected-unverified`；`firmware/facetimehd/firmware.bin` 已放入项目验证过的
  5.60.0（`240ef2e9…4330`）。
- **Wi-Fi**：不取，linux-firmware 已含。
- **蓝牙**：不取 `.dfu`/`.hex`；芯片走内置 ROM。
- **音频**：无固件。
- 按 AGENTS.md 第 0 条做了全量 dump：4,639 个文件，1,613 个哈希为仓库此前没有的；
  通用副本在 `firmware/unassigned/macos-10.10.5/`，本机专属快照在
  `firmware/macos-only/macos-10.10.5/`。详见 [`firmware/README.md`](firmware/README.md)。

## 5. 采集工具对比（2026-12-24）

同一台机器先跑采集工具（headless `--collect`），再用 `collect.sh` + legacy 全量 dump 复核：

| 信息/能力 | 采集工具 1.0.3 | `collect.sh` | legacy 全量 dump |
|---|---|---|---|
| 机型/macOS/CPU/内存/GPU/显示/Boot ROM/SMC | ✅ `facts.json` + `summary.md` | ✅ 原始 `system_profiler` | ✅ `info/` |
| Wi-Fi PCI/芯片、蓝牙芯片/传输、音频 codec/layout、摄像头 PCI | ✅ 已归一化（CS4208/100、BCM4350C2/C1） | ⚠️ 多数有；摘要“音频”曾为空，已补 fallback | ✅ 原始 `ioreg`/`system_profiler` |
| 摄像头 ISP 固件 | ✅ 解出并做已知哈希校验（本机旧版给出警告） | ❌ 不提取（需另跑 `extract-firmware.sh`） | ❌ 只存 `AppleCameraInterface.kext`，不解段 |
| 分区/ESP/电池/键盘/NVRAM/kext/NVMe PCI | ❌ 按设计不采集 | ✅ | ✅ `info/` + `diskutil` |
| 全量固件归档（EFI/kext/无关固件） | ❌ 按设计不采集 | ❌ | ✅ `--all-kexts` |
| 隐私 | 不写序列号/UUID；目录 0700、zip 0600 | raw 含序列号/MAC/NVRAM（已 gitignore） | `info/nvram.txt` 含序列号/MAC（已 gitignore） |
| 在 macOS 10.10.5 上 | ✅ 成功，状态 `partial`（仅旧摄像头固件警告），`SHA256SUMS` 9/9 | ✅ 成功 | ✅ 成功 |

结论：

- 采集工具在 macOS 10.10.5 上可运行，**适合填 `model.conf` 和判断 Linux 固件需求**；本机
  `facts.json` 的字段与 SSH 原始数据一致。它把 `model_year` / `system_firmware_version` 留空
  （10.10 没有 System Firmware 字段），年份据机型补为 2015。
- 采集工具不采集磁盘/电池/键盘/NVMe 地址，这些对装机分区和睡眠修复很关键，必须用 SSH 或
  `collect.sh` 补。
- `collect.sh` 的摘要音频字段最初在 10.10.5 上为空，是 `SPAudioDataType` 没有 codec 字段所致；
  本次已加 `hda.txt` fallback（输出 CS4208），原始 `hda.txt` 仍保留。采集工具的归一化结果更直接。
- legacy dump 原先误把 BCM1570 记为 UVC/U 盘内固件，已在本次修正；摄像头 ISP 的实际提取仍靠
  采集工具（或新脚本）。采集工具输出包 `SHA256SUMS` 自检 9/9 通过，包内无本机序列号/UUID。

## 6. 实装与下一步

- 2026-12-24 base；2026-12-25 完整 bootstrap（`--desktop pantheon --audio --power ppd --keyd`），
  CachyOS `7.3.9-1` + `6.18.68-1` LTS；Limine 双系统；p4 4 GiB `/boot`、p5 183 GiB btrfs `/`，
  无 swap 分区（zram 7.7 GiB）。
- base/完整验收：SSH、WireGuard、UFW、NetworkManager、systemd-resolved、Limine direct、
  `systemctl --failed` 为空。完整 `verify.sh` 唯一 FAIL 是蓝牙；用户 2026-12-25 验收相机/声音正常、5G 已连、WG 已销毁。
- SPI 键盘/触控板：`macbook8-spi-pxa2xx-nodma-dkms`（PIO）+ `irqpoll`；输入设备已创建、无 SPI 超时。
- 蓝牙（2026-12-25 已修复）：BCM4350C0 UART 下 `SSDC` 与 `BLTH` 双 serdev（DSDT 覆盖关闭 SSDC）；
  `macbook81-bt` DKMS（serdev 流控、3 Mbaud 兜底、不做 `0xfc18` 波特率切换、MacBook8,1 不做驱动电源循环、
  8250 PIO）+ 冷启动服务（acpi_call BTPD/BTPU，再加载 hci_uart）+ GPIO36 mux 保险；
  `hci0: BCM4350C0 UART 37.4 MHz`（chip id 92），扫描正常。详见 [`bluetooth/README.md`](bluetooth/README.md)。
- 睡眠：s2idle 已设（蓝牙排障需要），物理 sleep/resume 与 NVMe `03:00.0`/`00:1c.4` D3cold
  尚未测试；sleep hook 未装。
- 音量：内置扬声器无可用硬件音量；上游 WirePlumber 规则只匹配 00:1f.3，本机 00:1b.0，
  10% 即接近满音量。已新增 51-macbook8-cs4208-softvol.conf（soft-mixer）并修正 installer
  的 CS4208 card 检测；目标已应用，用户 2026-12-25 验收声音正常。
- 2026-12-25 用户验收：相机正常、声音正常、Wi-Fi 5G 已连接（Home_5G，5745 MHz/149）；
  WG 已在目标端销毁（finish-bootstrap.log），目标现 LAN 192.0.2.113/115（Wi-Fi DHCP）；蓝牙已修复。
- 长睡眠 2026-12-25：01:36:52→13:52:52（12h16m）s2idle；resume 成功，root/btrfs 0 错误，5G 重连，
  applespi/brcmfmac hook 生效；suspend_stats success=1/fail=0；电池 77→11%（~5.4%/h，偏高，待优化）。
- 下一步：蓝牙现场配对/连接与 s2idle 唤醒后状态验收；分析 s2idle 耗电。
