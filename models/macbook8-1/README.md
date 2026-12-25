# MacBook8,1 — MacBook (Retina, 12-inch, Early 2015)

2015 款 12 英寸 MacBook（Broadwell、无风扇、无 T2、无 Thunderbolt）。目前只有**一台**记录：
来自 owner（`owner@mb-12-01.local`），macOS 10.10.5 (14F2511)。信息来自目标机本地生成的
「Intel Mac 机型适配实用工具 1.0.3」采集包（`MacBook-macbook8-1-20261225`）、2026-12-24 的
SSH 硬件采集和 `dump-all-firmware-legacy.sh --all-kexts` 全量固件比对。
**2026-12-24 已安装 CachyOS base；2026-12-25 完成完整 bootstrap**（保留 macOS 10.10.5 分区）。**2026-12-25 已修复内置蓝牙**（`bluetoothctl` 可见 BCM4350C0、扫描正常）；桌面、应用、音频、摄像头、SPI 键盘/触控板等已安装。**2026-12-25 用户验收：相机正常、声音正常（音量修复后）、Wi-Fi 5G 已连接、WG 已销毁、键盘/触控板正常、macOS 可启动。**

## 硬件速览

| 项目 | 值 |
|---|---|
| 机型标识 | MacBook8,1 |
| macOS | 10.10.5 (14F2511) |
| CPU | Intel Core M-5Y31 @ 0.90 GHz（2 核 4 线程，Broadwell） |
| 内存 | 8 GiB |
| GPU | Intel HD Graphics 5300 |
| 显示 | 2304×1440 Retina |
| Boot ROM / SMC | MB81.0174.B00 / 2.25f87 |
| Wi-Fi | 14e4:43a3，BCM4350C2，`brcmfmac` |
| 蓝牙 | BCM4350C1，UART，芯片 ROM（macOS `v82 c5384`） |
| 音频 | CS4208，AppleHDA layout-id **100** |
| 摄像头 | 14e4:1570，BCM1570 `facetimehd` |
| 存储 | APPLE SSD AP0256H 251 GB，NVMe `03:00.0` / 根端口 `00:1c.4` |
| 电池 | 循环 28，Condition Normal，满充 4682 mAh |
| T2 / T1 | 无 / 无 |

## 状态

- [x] 机型/硬件概览已采集（`hardware/facts.json`、`hardware/summary.md`）
- [x] 采集包 `SHA256SUMS` 校验通过（9/9，2026-12-24 UTC）
- [x] 通过 SSH 采集原始硬件 → `hardware/raw/`（U.S. 键盘、ESP 314.6 MB、CoreStorage HFS+、238.14 GB 可用、现有 macOS 无 Linux 分区）
- [x] 按 AGENTS.md 第 0 条做全量 legacy 固件 dump 并比对：4,639 文件，**1,613 个哈希此前未收录**；
      通用副本在 `firmware/unassigned/macos-10.10.5/`，本机专属快照在 `firmware/macos-only/macos-10.10.5/`
- [x] `model.conf` 已按已知信息填写（12 寸驱动栈；睡眠字段留待实测）
- [x] 真机安装 CachyOS base（2026-12-24；双系统，保留 macOS 10.10.5 分区）
- [x] 首次启动、Limine direct 默认项、SSH、WireGuard、UFW 验证通过
- [x] MacBook8,1 SPI 键盘/触控板 PIO 修复（DKMS + `irqpoll`）加载，输入设备已创建
- [x] 完整验收 `verify.sh --model macbook8-1`：除蓝牙外全部 PASS（Wi-Fi rfkill 在验收时已解除）
- [x] 用户验收 2026-12-25：相机正常、声音正常、Wi-Fi 5G 已连（Home_5G 5745 MHz/149）；目标端 WG 已销毁
- [x] 用户验收：物理键盘/触控板正常；macOS 10.10.5 可启动
- [x] 机身：用户 2026-12-25 确认底部无 CCC 标志和中文、美式键盘，即非国行（macOS 10.10.5 的
      `IO80211Locale` 为 ETSI，但 Linux 下 149 可用，是销售区域假说的反例）
- [x] BCM4350 Wi-Fi 149 研究备份（2026-12-25）：卡级 `revinfo`、固件、日志与带 `flush` 的扫描，见
      `hardware/raw/linux-20261225-wifi149-full/`（raw，不进 Git）；跨机型对照见
      [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md) §3.4
- [x] 蓝牙修复（2026-12-25）：DSDT 覆盖 + `macbook81-bt` DKMS + 冷启动服务 + GPIO36 mux 保险；`bluetoothctl` 可见 BCM4350C0（chip id 92），BLE 扫描正常；见 `bluetooth/README.md`
- [ ] 蓝牙现场验收：配对/连接/音频；s2idle 唤醒后蓝牙状态；LTS 内核未适配
- [x] 长睡眠准备：s2idle + MacBook8,1 `03:00.0`/`00:1c.4` D3cold 规则 + `macbook-no-d3cold`/`applespi-reset`/`brcmfmac-unload` hook
- [x] 长睡眠物理验收（2026-12-25 01:36:52→13:52:52，12h16m）：resume 成功，root/btrfs 0 错误、5G 重连、applespi/brcmfmac hook 生效；电池 77→11%（耗电偏高，待优化）
- [ ] 长睡眠耗电优化（~5.4%/h；MacBook9,1 约 1.2%/h）

## 实装（base，2026-12-24）

- 分区：p1 Apple ESP 300 MB、p2 macOS 45.8 GB、p3 Recovery 620 MB **未动**；
  新建 p4 4 GiB vfat `ESP2` `/boot` + p5 183 GiB btrfs `/`（子卷 `@ @root @srv @cache @tmp @log @home`）；
  无 swap 分区，zram 7.7 GiB。
- 系统：CachyOS `7.3.9-1-cachyos` + `6.18.68-1-cachyos-lts`；Limine 顶层 direct 默认项，
  `default_entry: 1`、`remember_last_entry: no`；BootOrder `0001,0080`，Limine 第一，macOS 0080/0081 保留。
- 用户 `owner`（uid 1000，wheel），主机名 `owner-macbook`；root SSH 禁用，管理机公钥已写入；
  base 阶段 `sshd` / `NetworkManager` / `wg-quick@wg0` / `ufw` / `systemd-resolved` 均 active；验收后 WG 已销毁（现为 Wi-Fi 5G/LAN）。
- 网络：base 阶段 USB 以太网 DHCP `192.0.2.102`、WG `198.51.100.11`；验收后 WG 已销毁，现为 Wi-Fi 5G `Home_5G` / `192.0.2.113`；UFW `allow ssh` 全来源 IPv4+IPv6。
- **SPI 键盘/触控板**：MacBook8,1 的 Wildcat Point GSPI（`8086:9ce6`）DMA 握手在 7.x / 6.18 LTS 上失败，
  原生 `spi_pxa2xx_pci` 导致 applespi 持续 `SPI transfer timed out`、内置键鼠不可用。已安装
  `macbook8-spi-pxa2xx-nodma-dkms`（来自 `omacom/omarchy-pkgs` 的 PIO 补丁，DKMS 双内核），
  将该模块写入 initramfs、blacklist 原生驱动，并在 Limine cmdline 加 `irqpoll`。重启后
  `spi_pxa2xx_pci_nodma` 加载，SPI 超时消失，`Apple SPI Keyboard` / `Apple SPI Touchpad` 输入设备创建
  （物理按压/触控待用户确认）。修复材料留在目标 `/opt/macbook-revived/macbook8-1/spi/`。
  未做睡眠、NTP/DNS 固化；Wi-Fi 尚未配置（`wlan0` down）。
- WG 生命周期：已于 2026-12-25 由用户在目标本地执行 `finish-bootstrap` 销毁（日志见 remoteinstall
  `logs/macbook8-1-install/finish-bootstrap.log`）；wg0 停用/禁用、配置删除、快照清理；目标切回 LAN
  `192.0.2.113`（Wi-Fi 5G）；服务端 peer/管理侧客户配置保留。
- 安装日志与配置备份在 remoteinstall 仓库 `logs/macbook8-1-install/`。

## 完整 bootstrap（2026-12-25）

- 命令：`./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd`；临时
  systemd 单元 `ExecMainStatus=0`、`Result=success`（未加 `--s2idle`，见下）。
- 安装：Pantheon/LightDM/gala；Spark Store 5.3.6；Wine 11.23 + 7 个 Win7 小游戏 + PvZ/愤怒的小鸟/
  Pi；CS4208 音频（7.3.9/LTS 双内核）、facetimehd、SPI PIO 键盘修复；keyd；NTP/DNS；字体/壁纸；
  `/tmp` 绑定 `/var/tmp`（下次启动生效）。
- `verify.sh --model macbook8-1`：Limine direct、时间同步、临时目录、DNS、Wi-Fi 接口/驱动、
  蓝牙服务/hci0、hci_uart/8250_dw、音频、键盘/触控板、电源/s2idle、摄像头、相机应用兼容性均 PASS；
  **唯一 FAIL：BlueZ 无可用控制器**。Wi-Fi rfkill 软阻塞在验收时已 `rfkill unblock all`；
  摄像头有 `facetimehd/1675_01XX.dat` 可选固件 WARN。
- 蓝牙（2026-12-25 已修复，详见 [`bluetooth/README.md`](bluetooth/README.md)）：BCM4350C0 经 LPSS UART
  `00:15.5`，ACPI 下 `SSDC` 与 `BLTH` 争抢 serdev 槽位；固件默认 GPIO36 已选蓝牙。修复由四部分组成：
  DSDT 覆盖（`SSDC._STA=0`）、`macbook81-bt` DKMS（serdev 流控+RTS、3 Mbaud 初始速率兜底、
  `BCM2E7C` 不做 0xfc18 波特率切换、MacBook8,1 上驱动不做电源循环、8250_lpss 强制 PIO）、
  `macbook81-bt-poweron.service`（等 brcmfmac 就绪后用 acpi_call 冷启动芯片再加载 hci_uart，
  hci_uart 的 udev 自动加载已黑名单）与 GPIO36 mux 保险规则。结果：`hci0: BCM: chip id 92` /
  `BCM4350C0 UART 37.4 MHz Gamay Murata UHE`，BLE 扫描无解析错误。
- 睡眠：为蓝牙排查已把 Limine 设为 `mem_sleep_default=s2idle`；`verify.sh` 的 s2idle 检查通过。
  2026-12-25 已补 MacBook8,1 专用 `03:00.0`/`00:1c.4` D3cold udev 规则、`macbook-no-d3cold`
  （强制 s2idle、禁 D3cold、s2idle 前卸载/恢复后重载 brcmfmac、记录电池）及
  `applespi-reset`/`brcmfmac-unload` hook。长睡眠 12h16m 后 resume 成功；root/btrfs 无错误、
  5G 重连、钩子生效；但电池 77→11%（约 5.4%/h）耗电偏高，待优化。
- 收尾：部署仓库、临时源码/缓存、误装的 stock `linux`/`acpi_call`、临时 sudo NOPASSWD 已清理；
  WG 已于 2026-12-25 销毁；目标现在 LAN-only。`finish-bootstrap --dry-run` 与正式销毁均已完成。

## 用户验收（2026-12-25）

- WG：用户在目标本地执行 `finish-bootstrap`（2026-12-25T00:58:08+08:00）；日志确认
  wg-quick@wg0 已停止/禁用、`/etc/wireguard/wg0.conf` 已删除、Snapper 快照中无副本、
  wg0 接口不存在；服务端 peer 未改动。目标现在仅 LAN：Wi-Fi 5G `Home_5G`，
  `192.0.2.113`（mDNS `mb-12-02.local`）。
- Wi-Fi：Linux 已连接 5GHz：`Home_5G`，5745 MHz（信道 149），signal -45 dBm，
  rx 866.6 Mbit/s / tx 585.0 Mbit/s；2.4G 与长睡后重载未测。
- 相机：用户确认正常；声音：用户确认正常（CS4208 软件音量修复后）；蓝牙当时记录为待修，同日稍后已修复（见上）。
- 键盘/触控板：用户确认物理键盘/手势正常。macOS 10.10.5 可启动（用户确认）。
  长睡眠 12h16m 后恢复成功；电池 77→11% 耗电偏高（见下）。
- 验收日志：remoteinstall `logs/macbook8-1-install/{finish-bootstrap.log,acceptance-2026-12-25.txt}`。

## 与 9,1 / 10,1（2016/2017 12 寸）的关系

同模具、同硬件栈（BCM4350 / CS4208 / BCM1570 / 无风扇 / 无雷电），可复用驱动与流程，但**以下差异必须独立验证**：

| 项目 | MacBook8,1（本机） | MacBook9,1 | MacBook10,1 |
|---|---|---|---|
| 世代 | Broadwell（2015） | Skylake（2016） | Kaby Lake（2017） |
| macOS | **10.10.5** | 12.7.6 | 10.14.6/12.7.6/10.15.7 |
| Boot ROM | MB81.0174.B00 | 529.120.1.0.0 | 529.140.2.0.0 |
| 音频 layout-id | **100** | 101 | 102 |
| NVMe / 根端口 | **03:00.0 / 00:1c.4** | 01:00.0 / 00:1c.0 | 01:00.0 / 00:1c.0 |
| 摄像头 PCI | 02:00.0 | 03:00.0 | 03:00.0 |
| Wi-Fi PCI | 01:00.0 | 02:00.0 | 02:00.0 |

- 本机 macOS 10.10.5 是**老布局**：没有 `/usr/share/firmware`、`/usr/standalone/firmware`，固件内嵌在 kext；
  全量备份用 `dump-all-firmware-legacy.sh --all-kexts`。
- 本机 macOS 自带的 `AppleCameraInterface 5.36.0` 只提供旧的 **S2ISP-01.40.00**（`504fcf15…966e`）；
  装机仍使用项目验证的 5.60.0（`S2ISP-01.57.00`，`240ef2e9…4330`）。
- ESP 上只有通用 `Firmware.scap`，NVRAM 仍引用 `MB81_0174_B00_LOCKED.fd`，但该文件不在磁盘；
  不要格式化或改写 Apple ESP。
- 无风扇：不要装 mbpfan；无 Thunderbolt：不要装 Thunderbolt 睡眠 hook。

## 采集工具对比

- 采集工具 1.0.3 在 macOS 10.10.5 上 headless 运行成功，`facts.json` 的机型/CPU/GPU/显示/Boot ROM/SMC、
  Wi-Fi/蓝牙/音频/摄像头结论与 SSH 原始数据一致；它正确解出 CS4208 / layout 100，并从
  `AppleCameraInterface.kext` 解出摄像头旧固件（给出“非已知哈希”警告，状态 `partial`）。
- 采集工具**不采集**分区/ESP/电池/键盘/NVMe PCI/NVRAM/kext；这些由 `collect.sh` / 全量 dump 补。
- `collect.sh` 摘要的“音频”字段在 10.10.5 上为空（`SPAudioDataType` 没有 codec 字段），原始
  `hda.txt` 仍有 `IOHDACodecVendorID` / `layout-id`；采集工具的归一化结果更适合直接填 `model.conf`。
- 本次还修正了 `dump-all-firmware-legacy.sh` 把 BCM1570 误判为 USB UVC 的说明。详见
  [`hardware.md`](hardware.md) §5 与 [`firmware/README.md`](firmware/README.md)。

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（bootstrap/verify 读取） |
| `hardware.md` | 硬件结论 + 采集工具对比 |
| `compatibility.md` | 兼容性与待验证项 |
| `config/modules-load.d/apple-bluetooth.conf` | `8250_dw` + `hci_uart`（蓝牙 UART，沿用 12 寸配置） |
| `firmware/README.md` | 固件结论与全量归档说明 |
| `firmware/manifest.tsv` | 采集包固件结论 |
| `firmware/wifi-map.tsv` | 采集包输出；非 T2，无映射 |
| `firmware/facetimehd/firmware.bin` | 项目已验证的 5.60.0 摄像头固件（gitignore） |
| `firmware/macos-only/macos-10.10.5/` | 全量 dump 本机快照（raw，含序列号/MAC，gitignore） |
| `hardware/facts.json`、`hardware/summary.md` | 采集包结构化事实与摘要 |
| `hardware/raw/` | SSH 采集原始输出（含序列号/MAC，gitignore） |

## 注意

- 采集包**只**包含 Linux 需要的摄像头固件，不是全量备份；EFI/SMC、UVC 无关固件、Wi-Fi/BT kext、
  AppleHDA、整棵 Extensions 由 legacy 全量脚本取回。
- 采集包不含序列号/UUID；本目录也不要加入此类信息。
- 摄像头 5.60.0 与全量归档为 Apple 版权材料，仅限本机个人使用，已 gitignore。
- 下一步：分析长睡眠 ~5.4%/h 耗电（Broadwell s2idle 等）；蓝牙现场配对/连接与 s2idle 唤醒后状态验收；WG 已销毁；macOS/键盘触控板已验收。
