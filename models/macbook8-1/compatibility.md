# MacBook8,1 兼容性

## 结论（当前，2026-12-25）

**完整 bootstrap 已完成；2026-12-25 用户验收：相机正常、声音正常、Wi-Fi 5G 已连接、WG 已销毁、物理键盘/触控板正常、macOS 10.10.5 可启动。**
桌面/应用/Pantheon/LightDM、CS4208 音频、facetimehd 摄像头、SPI 键盘触控板、keyd、NTP/DNS、
`ufw`、`systemd-resolved`、`lightdm`、`keyd` 均 active，`systemctl --failed` 为空；
`wg-quick@wg0` 已 inactive/disabled，`/etc/wireguard` 空，目标现为 LAN（Wi-Fi 5G `Home_5G`，
`192.0.2.113`）。**蓝牙已于 2026-12-25 修复（BCM4350C0 可用、扫描正常，配对/连接待用户现场验收）；** 长睡眠 12h16m 恢复成功但耗电偏高；已补 MacBook8,1 D3cold/sleep hook。

| 功能 | 当前状态 | 说明 |
|---|---|---|
| Wi-Fi | 已连接 5G | `Home_5G`，5745 MHz（信道 149），signal -45 dBm，rx 866.6 Mbit/s / tx 585.0 Mbit/s；2026-12-25 在 CN 下用 `scan flush freq 5745` 复核可见；卡级 `revinfo` 与跨机型对照见 [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md) §3.4；2.4G 与长睡后重载未测 |
| 蓝牙 | **已修复（2026-12-25），现场验收待做** | DSDT 覆盖 + `macbook81-bt` DKMS + 冷启动服务 + GPIO36 mux 保险；`hci0: BCM4350C0 UART 37.4 MHz`（chip id 92），`bluetoothctl` 控制器可用、BLE 扫描正常；配对/连接/音频与 s2idle 唤醒后状态待验收；LTS 内核未适配。详见下节 |
| 音频 | 正常（用户验收） | CS4208 layout-id 100；`macbook12-audio-driver` 已在 7.3.9/LTS 加载，内置扬声器改用 PipeWire 软件音量；用户 2026-12-25 确认声音正常 |
| 摄像头 | 正常（用户验收） | BCM1570 / facetimehd；`/dev/video0` 存在，verify PASS；用户 2026-12-25 确认相机正常；`1675_01XX.dat` 可选固件 WARN |
| 键盘/触控板 | 正常（用户验收） | SPI PIO DKMS + `irqpoll`；无 SPI 超时；用户 2026-12-25 确认物理键盘/手势正常 |
| 风扇 | 不适用 | 无风扇，不装 mbpfan |
| 睡眠 | 长睡眠 resume 成功；耗电偏高 | 01:36:52→13:52:52（12h16m）s2idle 恢复成功；`suspend_stats success=1/fail=0`；root/btrfs 0 错误；5G 重连；applespi/brcmfmac hook 生效；电池 77→11%（~5.4%/h，待优化） |
| T2 / T1 / Thunderbolt | 不适用 | 无 |
| 双系统 | 分区保留；macOS 可启动（用户确认） | p1 Apple ESP / p2 macOS 45.8 GB / p3 Recovery 620 MB 未动；Limine `BootOrder: 0001,0080`，macOS 0080/0081 保留；用户 2026-12-25 确认可启动 |
| 电池 | 正常 | 循环 28，Condition Normal，满充 4682 mAh |
| WG 生命周期 | 已完成（目标端销毁） | 2026-12-25 目标本地 `finish-bootstrap`：wg0 inactive/disabled、`/etc/wireguard` 空、快照清理；服务端 peer 未改；目标现 LAN `192.0.2.113` |

## 键盘/触控板：MacBook8,1 特有坑

原装 `spi_pxa2xx_pci` 在该机的 Wildcat Point GSPI（`8086:9ce6`）上使用 DMA，DMA 握手永不完成，
表现为：`applespi spi-APP000D:00: SPI transfer timed out` 每秒刷屏，键盘/触控板不可用
（live 与 base 默认内核都复现）。修复：

- 安装 `macbook8-spi-pxa2xx-nodma-dkms`（来源：`omacom/omarchy-pkgs`
  `pkgbuilds/macbook8-spi-pxa2xx-nodma-dkms`，强制该控制器走 PIO）；
- blacklist 原生 `spi_pxa2xx_pci`，把 `spi_pxa2xx_pci_nodma` 写进 `/etc/mkinitcpio.conf` 的
  `MODULES`，重建两套内核 initramfs；
- Limine cmdline 增加 `irqpoll`（GSPI IRQ 在这台机器上需要轮询处理）；
- 重启后确认 `spi_pxa2xx_pci_nodma` 加载、无 `SPI transfer timed out`、输入设备存在。
- 修复材料留在目标 `/opt/macbook-revived/macbook8-1/spi/`。这是 base 实装时额外补的必要修复；
  后续 bootstrap 应保留该 DKMS 与 cmdline 参数。

## 音量/扬声器（2026-12-25）

- 现象：音量滑块约 10% 时内置扬声器已接近最大。
- 根因：音频驱动附带的 `51-macbook-cs4208-softvol.conf` 只匹配
  `alsa_card.pci-0000_00_1f.3`（MacBook9,1/10,1）。MacBook8,1 的 HDA 控制器在 `00:1b.0`，
  规则不生效，PipeWire 仍使用硬件 Master；但 CS4208 的内置扬声器没有可用的硬件音量控制
  （Master 不衰减内置扬声器），于是滑块在低百分比时实际仍是满音量。安装脚本还固定使用
  `amixer -c0`（本机 card0 是 HDMI），未设置真正的 CS4208/card1 硬件增益。
- 修复：新增 `configs/wireplumber/wireplumber.conf.d/51-macbook8-cs4208-softvol.conf`，
  匹配 `alsa_card.pci-0000_00_1b.0` 并设 `api.alsa.soft-mixer=true`；`install-cs4208-speaker.sh`
  改为按 codec 自动找 CS4208 声卡（本机 card1）再设 Master / Line Out / PCM 100% 并
  `alsactl store`。目标已安装系统级规则、硬件增益 100%、重启 WirePlumber；`pactl` sink flags
  已无 `HW_VOLUME_CTRL`，音量由 PipeWire 软件控制；用户 2026-12-25 验收声音正常。
- 后续：硬件 Master / Line Out / PCM 保持 100%，用桌面音量或 `wpctl set-volume` 调节；
  `alsamixer` 的 Master 不再代表实际扬声器音量。

## 蓝牙：MacBook8,1 的修复（2026-12-25）

- 硬件：BCM4350C0 over LPSS UART `00:15.5`（`\_SB.PCI0.URT0`）。ACPI 声明了两个 serdev 子设备：
  `SSDC`（`_CID apple-uart-ssdc`，SSD 调试口）与 `BLTH`（`_HID BCM2E7C`，真实蓝牙，带 `BTPU/BTPD/BTLP`），
  Linux serdev 每 UART 只允许一个子设备。UART 最高 2,764,800（44.2368 MHz / 16），与芯片上电速率吻合；
  LPSS DMA（00:15.0）在本机不可用，需 PIO。完整排查过程见 [`bluetooth/README.md`](bluetooth/README.md)。
- 修复组成（`scripts/cachyos/install-macbook81-bluetooth.sh` 一键安装）：
  1. DSDT 覆盖：`SSDC._STA=0`（mkinitcpio `acpi_override`），BLTH 独占 serdev 槽位；
  2. DKMS `macbook81-bt/1.0`（补丁在 `bluetooth/patches/`）：`hci_bcm` 在 serdev 路径开启硬件流控并拉高 RTS、
     `_DSM` 波特率读不到时以 3 Mbaud 兜底、`BCM2E7C` 设 `no_early_set_baudrate`（这颗 ROM 固件会执行
     `0xfc18`，之后两端速率对不上、HCI 全部丢失）、MacBook8,1 上驱动不再做 BTPD/BTPU 电源循环；
     `8250_lpss` 强制 PIO；
  3. `macbook81-bt-poweron.service`：等 brcmfmac 就绪后用 acpi_call 冷启动芯片（BTPD → 0.7 s →
     `BTLP 0` 紧接 `BTPU`，两轮），再加载 `hci_uart`；`hci_uart` 与 `dw_dmac_pci` 在
     `/etc/modprobe.d/macbook81-bt.conf` 中黑名单，避免 udev 在 5 s 时提前加载；
  4. 保险：PCH GPIO36（UART mux 选择脚）由 udev 规则在 `00:15.5` 出现时拉低（本机固件默认已是蓝牙侧）。
- 结果：`hci0: BCM: chip id 92`、`BCM4350C0 UART 37.4 MHz Gamay Murata UHE`、`BCM (003.001.082) build 1288`；
  `bluetoothctl show` 控制器 Powered: yes；BLE 扫描发现周边设备，dmesg 无 `Frame reassembly failed` /
  `unknown advertising packet type`。`verify.sh` 蓝牙项全部 PASS。
- 关键教训：驱动自己的电源循环会让芯片处于“能回 HCI_Reset 但后续命令全丢”的半死状态；裸 tty 下同样的
  命令序列正常。调试时用 TX/RX 字节转储定位到 `0xfc18` 波特率切换是最后一道坎。
- 待验收：配对/连接/音频传输；s2idle 唤醒后蓝牙；`linux-cachyos-lts 6.18` 上补丁未适配（LTS 启动项无蓝牙）。

## 与 MacBook9,1 / 10,1 的关键差异

| 项目 | MacBook8,1（本机） | MacBook9,1 | MacBook10,1 |
|---|---|---|---|
| 世代 | Broadwell（2015） | Skylake（2016） | Kaby Lake（2017） |
| CPU/GPU | M-5Y31 / HD 5300 | m3-6Y30 / HD 515 | m3-7Y32 等 / HD 615 |
| macOS（本机现有） | **10.10.5 (14F2511)** | 12.7.6 | 多版本 |
| Boot ROM | MB81.0174.B00 | 529.120.1.0.0 | 529.140.2.0.0 |
| 音频 layout-id | **100** | 101 | 102 |
| 蓝牙 | BCM4350C1 | BCM4350 | BCM4350 |
| NVMe / 根端口 | **03:00.0 / 00:1c.4** | 01:00.0 / 00:1c.0 | 01:00.0 / 00:1c.0 |
| 摄像头 PCI | 02:00.0 | 03:00.0 | 03:00.0 |
| Wi-Fi PCI | 01:00.0 | 02:00.0 | 02:00.0 |

- 不要直接复用 9,1/10,1 的 macOS 侧固件结论（Boot ROM/EFI 版本、layout-id 都不同）；
- CS4208 扬声器驱动的功放时序需按 layout 100 实测；
- 睡眠修复的 PCI 地址必须按本机改；SPI 键盘修复是本机独有的，9,1/10,1 不需要。

## 待实测 / 待解决

1. 长睡眠耗电优化：s2idle 12h16m 掉电 66%（~5.4%/h；MacBook9,1 约 1.2%/h）；需查 Broadwell s2idle、蓝牙控制器电源状态等。
2. 蓝牙现场验收：配对/连接/音频；s2idle 唤醒后蓝牙状态；LTS 内核适配（可选）。
3. Wi-Fi 2.4G、长睡后 `brcmfmac` 重载；5G 149 已实测连接。
4. 电池阈值、USB-C 外接、输入法键盘布局（系统输入源 zh-Hans）。
5. 相机/声音/键盘触控板/macOS 启动已由用户确认；蓝牙已修复，待现场配对验收。

## 下一步

- 完整 bootstrap、用户验收、WG 销毁、相机/声音/Wi-Fi 5G/键盘触控板/macOS 启动均已完成；
- 长睡眠 s2idle 12h16m 已恢复成功；下一步分析耗电偏高；
- 蓝牙已修复（目标 `/opt/macbook-revived/macbook8-1/bluetooth/` 留存补丁与说明）；
- 保留 SPI PIO DKMS + `irqpoll`；不要装 mbpfan、Thunderbolt hook、CS8409；
- 待做：Wi-Fi 2.4G/长睡后重载；
- 本机无 `/usr/share/firmware`、`/usr/standalone/firmware`（macOS 10.10 老布局，不是采集失败）；
  全量材料见 [`firmware/README.md`](firmware/README.md)。
