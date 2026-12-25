# MacBook9,1 — MacBook (Retina, 12-inch, Early 2016)

2016 款 12 英寸 MacBook（无风扇、无 T2、无 Thunderbolt）。目前只有**一台**记录，
信息来自目标机本地采集包、2026-12-23 经 SSH 的采集与全量固件比对；**已于 2026-12-24
完成 CachyOS 安装、完整 bootstrap、verify、s2idle 短测与 5h55m 合盖长睡**（保留 macOS 12.7.6）。

## 硬件速览

| 项目 | 值 |
|---|---|
| 机型标识 | MacBook9,1 |
| macOS | 12.7.6 (21H1320)，该机型终版 |
| CPU | Intel Core m3-6Y30 @ 0.90 GHz（Skylake，4 线程） |
| 内存 | 8 GiB |
| GPU | Intel HD Graphics 515 |
| 显示 | 2304×1440 Retina |
| EFI / SMC | 529.120.1.0.0 / 2.35f108 |
| Wi-Fi | 14e4:43a3，BCM4350C2，`brcmfmac` |
| 蓝牙 | BCM4350，UART，芯片 ROM |
| 音频 | CS4208，AppleHDA layout-id **101** |
| 摄像头 | 14e4:1570，BCM1570 `facetimehd` |
| T2 / T1 | 无 / 无 |

## 状态

- [x] 机型/硬件概览已采集（采集包 `hardware/facts.json`、`hardware/summary.md`）
- [x] 包内 `SHA256SUMS` 校验通过（9/9，2026-12-23）
- [x] `firmware/` 已收录采集包结论；摄像头固件 5.60.0 与项目已验证哈希一致
- [x] `model.conf` 已填写；`s2idle` + NVMe D3cold 修复沿用 MacBook10,1 的 12 寸配方
- [x] 通过 SSH 采集原始硬件 → `hardware/raw/`（U.S. 键盘、电池 31 循环、ESP 314.6 MB、空 ExFAT `CACHY` 210 GB）
- [x] 按 AGENTS.md 第 0 条做全量固件 dump 并比对：本机无新增固件哈希（与 macOS 12.7.6 既有归档逐文件相同）；`MB91.fd` 不在磁盘
- [x] 真机安装 CachyOS（2026-12-24，双系统；macOS 12.7.6 与 Apple ESP 保留；Limine 第一启动项）
- [x] 双系统启动已由用户确认：macOS 12.7.6 可正常启动（2026-12-24）
- [x] 完整 bootstrap + `verify.sh`：无 FAIL；唯一 WARN 为 `facetimehd/1675_01XX.dat` 可选校准文件
- [x] s2idle RTC 30s 短测；唤醒后相机/音频/蓝牙/Wi-Fi 均在；`mem_sleep_default=s2idle`
- [x] 合盖长睡 5h55m53s（2026-12-24，电池 98%→91%，AC=0）：verify 无 FAIL、failed=0，相机/音频/蓝牙/Wi-Fi/键盘均恢复
- [x] 物理验收（用户手动）：扬声器/耳机/麦克风试听、蓝牙配对/传输、fcitx5 图形桌面输入切换均正常（2026-12-24）
- [x] BCM4350 Wi-Fi 149 研究备份（2026-12-24）：卡级 `revinfo`、固件、日志、扫描与既有 macOS 参考，
      见 `hardware/raw/linux-20261224-wifi149-full/`（raw，不进 Git）；要点与限制见
      [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md) §3.1.1

## 实装与验收（2026-12-24）

- 系统：CachyOS，`linux-cachyos 7.3.9-1-cachyos` + `linux-cachyos-lts 6.18.68-1-cachyos-lts`；
  主机名 `owner-macbook`，用户 `owner`（wheel、SSH 公钥、密码）；root SSH 已禁用。
- 分区：`nvme0n1p1` Apple ESP 未动；`p2` macOS 12.7.6 APFS 保留；`p3` 4 GiB vfat `/boot`；
  `p4` 191.6 GiB btrfs `/`，子卷 `@ @root @srv @cache @tmp @log @home`。
- 引导：Limine 第一启动项，macOS 仍在 BootOrder；顶层 direct 条目 + `default_entry: 1`，
  cmdline 含 `mem_sleep_default=s2idle`。
- 驱动/修复：`macbook12-audio-driver`、`macbook12-bluetooth-driver`、`facetimehd-dkms 0.7.2`
  三套 DKMS 均为双内核构建；`facetimehd` suspend/shutdown no-op 补丁、NVMe 路径禁 D3cold、
  brcmfmac s2idle 重载、applespi 唤醒钩子均已安装。
  Win7/Wine 游戏、Windows/macOS 字体、壁纸、PWA。
- Wi-Fi：Linux `brcmfmac` 连接 `Home_5G` 5 GHz **5745 MHz（149）**；本机（U.S. 键盘）
  未复现 MacBook10,1 U.S. 机器扫不到 149 的问题；本机是国行机身，同现场对照、卡级
  `revinfo` 与信道表复核见 [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md)。
- 睡眠：`rtcwake -m mem -s 30` 实测 `PM: suspend entry (s2idle)` / `PM: suspend exit`；
  唤醒后相机抓帧、音频 codec、蓝牙控制器、Wi-Fi 均在；btrfs device stats 全 0。
- 合盖长睡（2026-12-24 04:40:53→10:36:46，5h55m53s，电池、AC=0）：`PM: suspend entry (s2idle)`
  → `PM: suspend exit`；电池 98%→91%，charge_now 5160000→4801000 µAh（约 359 mAh），
  循环 32 不变；唤醒后 `verify.sh` 无 FAIL（仅可选 facetimehd 校准 WARN）、`failed=0`，
  `applespi`/`facetimehd`/`cs420x`/`brcmfmac`/`hci_uart`、相机抓帧、Wi-Fi 5745 均恢复，
  btrfs device stats 全 0。
- 物理验收：扬声器/耳机/麦克风试听、蓝牙配对/传输、fcitx5 图形桌面输入切换已于 2026-12-24 由用户手动验证正常。
- 安装/验收日志在远程安装项目的 `logs/macbook9-1-install/`。
- WG 凭据已于 2026-12-24 销毁：目标机本地执行 `/usr/local/bin/finish-bootstrap`，复核
  `wg0`/`wg-quick@wg0` 已移除、`/etc/wireguard` 为空、Snapper 快照无 `wg0.conf` 副本；
  现经 LAN 管理（脚本保留在 `/usr/local/bin/finish-bootstrap`）。

## 与 MacBook10,1（2017 款 12 寸）的关系

同模具、同硬件栈（BCM4350C2 / CS4208 / BCM1570 / applespi / 无风扇 / 无雷电），
可复用其驱动与流程，但**以下差异必须独立验证**：

| 项目 | MacBook9,1（本机） | MacBook10,1 |
|---|---|---|
| CPU/GPU | Skylake m3-6Y30 / HD 515 | Kaby Lake m3-7Y32 等 / HD 615 |
| macOS | 12.7.6 (21H1320) | 10.14.6 / 12.7.6 / 10.15.7 三个变体 |
| EFI | 529.120.1.0.0 | 529.140.2.0.0 |
| 音频 layout-id | **101** | 102 |

- 本机已实测 s2idle 短睡/5h55m 合盖长睡、Linux 下 149 可见并连接；扬声器/耳机/麦克风、
  蓝牙配对/传输、fcitx5 图形桌面输入已由用户手动验证正常；Wi-Fi 更长时假死未做长测；
- macOS 侧固件结论不要与 MacBook10,1 混用（EFI 版本不同）；
- 无风扇：不要装 mbpfan；无 Thunderbolt：不要装 Thunderbolt 睡眠 hook。

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（bootstrap/verify 读取） |
| `hardware.md` | 硬件结论 + 2026-12-24 Linux 实测 |
| `compatibility.md` | 兼容性与待验证项 |
| `config/modules-load.d/` | `8250_dw` + `hci_uart`（蓝牙 UART，沿用 12 寸配置） |
| `firmware/manifest.tsv` | 采集包固件结论 |
| `firmware/facetimehd/firmware.bin` | 5.60.0 摄像头固件（与项目已验证同哈希；已 gitignore） |
| `firmware/wifi-map.tsv` | 采集包输出；非 T2，无映射 |
| `hardware/facts.json` | 采集包结构化事实 |
| `hardware/summary.md` | 采集包摘要 |
| `hardware/raw/linux-20261224-wifi149-full/` | BCM4350 Wi-Fi 149 研究备份（raw，含本机 MAC/序列号；不进 Git） |

## 注意

- 采集包**只**包含 Linux 需要的摄像头固件，不是全量备份；EFI/SMC、Wi-Fi/BT kext、
  AppleHDA、KernelCollection 已用 `scripts/macos/dump-all-firmware.sh` 取回并逐文件比对
  （本机无新增哈希），详见 `firmware/README.md`。
- 采集包不含序列号/UUID，本目录也不要加入此类信息。
- 摄像头固件为 Apple 版权材料，仅限本机个人使用，已 gitignore。
