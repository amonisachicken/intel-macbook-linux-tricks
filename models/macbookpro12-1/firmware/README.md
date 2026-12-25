# MacBookPro12,1 固件结论

> 采集：2026-12-17，macOS 12.7.6 (21H1320)，System Firmware 489.0.0.0.0，SMC 2.28f7。
> **2026-12-18 已在 CachyOS 7.3.9 上复核下列 Linux 结论。**
> 机器/固件全量备份说明见 [MACOS-ONLY.md](MACOS-ONLY.md)；逐项清单见 [manifest.tsv](manifest.tsv)。

## 先看结论

| 部件 | Linux 需要从 macOS 取固件？ | 实测结论 |
|---|---|---|
| Wi-Fi BCM43602（`14e4:43ba`） | **否：固件和 NVRAM 都不用** | `linux-firmware` 的 `brcmfmac43602-pcie.bin` 足够；本机**没有** `brcmfmac43602-pcie.txt` 也连上 5 GHz（400 Mbit/s）。见 §1 |
| 蓝牙 BCM20703A1（USB `05ac:8290`） | **否** | `btusb`；无 05ac:8290 的 `.hcd`。温重启会出现 `BCM: Reset failed (-110)`，已由 `apple-bt-recover` 恢复。见 §4 |
| 摄像头 BCM1570（`14e4:1570`） | **是，但仓库已有** | `facetimehd` 固件 5.60.0，SHA256 `240ef2e9…4330`；本次从本机 `AppleCameraInterface 7.9.1` 再次解出同哈希；已实测抓帧。见 §2 |
| 音频 CS4208 | **否** | 主线 `snd-hda-codec-cs420x`；SSID `106b:7b00` / layout-id 123。440 Hz 回环通过；woofer（低音）仍待解决。见 §3 |
| 键盘/触控板 | **否** | **USB** `05ac:0273`：`bcm5974` + `hid_apple`；**不是 applespi/SPI** |
| 风扇/电池/温度 | **否** | SMC；`mbpfan` active；单风扇 |
| SSD（`APPLE SSD SM0128G`） | **否** | PCIe AHCI（`144d:a801`），无独立固件；Linux 用 `ahci`，不是 NVMe 场景 |
| Thunderbolt 2 | **否** | 控制器固件 27.1，磁盘上没有独立更新载荷；`thunderbolt` 驱动，未接设备验证 |
| T2 | **不适用** | 没有 T2/T1 |
| 读卡器/其他 | **否** | 05ac:8406 SD 读卡器、Intel HDA/GPU 等系统驱动 |

## 1. Wi-Fi BCM43602：本机实测无需 NVRAM

- macOS：`Card Type 0x14E4, 0x133`，PCI `14e4:43ba`，`AirPort.BrcmNIC 1400.1.1`，
  固件 `7.77.111.1`；`boardid 0x133` / `boardrev 0x1315`。
- Linux 本机（CachyOS 7.3.9）：`brcmfmac` 请求 `brcm/brcmfmac43602-pcie`，
  加载 `BCM43602/1 wl0 7.35.177.61`；`/lib/firmware/brcm/` 只有 `brcmfmac43602-pcie.bin/.ap.bin`，
  **没有** `brcmfmac43602-pcie.txt`。实测连接 Home_5G（5745 MHz，40 MHz，400 Mbit/s，约 -48 dBm），
  深度睡眠后仍连接。
- `dmesg` 有 `no clm_blob available` / `no txcap_blob available`，但不影响当前 5 GHz 使用。
  `iw reg get` 当前是 global `country CN`。
- 因此不要把项目 `MacBookPro13,2`（boardid 0x157 / boardrev 0x1108）的“必须 NVRAM”
  经验当成 12,1 的前置步骤。若以后 5 GHz/握手异常，再按 kernel bug 193121 的
  `brcmfmac43602-pcie.txt` 路径排查；**不要**安装 `broadcom-wl` / `bcmwl`。
- 若 probe 报 `chip backplane type 15 is not supported`，再检查并关闭该 PCI 设备的 runtime PM
  （本机当前未遇到）。

## 2. 摄像头：固件已在仓库，实测可抓帧

- 本机 `AppleCameraInterface 7.9.1`（SHA256 `a9099d3b…`）仍带 `__DATA,ISP_FIRMWARE`
  gzip 段；解出 1,417,220 字节，SHA256 `240ef2e9…4330`（`S2ISP-01.57.00`），
  与 `models/macbookpro14-1` / `models/macbook10-1` 的 `facetimehd/firmware.bin` 相同。
- Linux 安装：`facetimehd-dkms 0.7.2` + `facetimehd-data` + `pantheon-camera-v4l2`。
  `/dev/video0` 为 1280×720 YUYV/YVYU，`v4l2-ctl` mmap 抓帧 1,843,200 字节，非黑帧。
- 注意：`scripts/macos/extract-firmware.sh` 在本次 macOS 12.7.6 上把相机误判为 “none”
  （只找 kext Resources；实际 kext 7.9.1 仍有 ISP 段）。以本文/`manifest.tsv` 为准。

## 3. 音频 CS4208：440 Hz 回环通过，低音单元仍待解决

- macOS：`AppleHDA 340.2`，layout-id 123，codec vendor `0x10134208`，SSID `106b:7b00`。
- Linux：主线性 `snd_hda_codec_cs420x`，`line_outs=2`（0x12/0x13）、`hp_outs=1`（0x10）；
  `Speaker`、`Bass Speaker`、耳机路径均被识别；`AUDIO_DRIVER` 留空，未装第三方驱动。
- **实测**：Master 63%、Speaker/Bass Speaker 100% 时，440 Hz 回环（扬声器→内置麦）RMS ≈
  1986/32768，440 Hz 分量显著，链路可用；100 Hz 录音被亚声频/低频噪声主导，100 Hz 分量弱且
  不稳定，**不能证明 woofer 正常**。与 `omacom/omarchy#12217` 的开放问题一致。
- 不要安装 `macbook12-audio-driver` / 运行 `install-cs4208-speaker.sh`：只支持
  MacBook9,1/MacBook10,1，不支持 MacBookPro12,1（leifliddy issue #87 也报告 12,1 装后仍无扬声器）。
- 本机 `firmware/macos-only/.../applehda/layout123.xml`、`Platforms.xml` 可作排障参考。
- 耳机插拔/麦克风/物理听感待人工确认。

## 4. 其他

- **键盘/触控板**：Linux `lsusb` 是 **USB `05ac:0273` Internal Keyboard/Trackpad**，
  由 `bcm5974` + `hid_apple` 驱动；`applespi` 会自动加载但不绑定（`USB interface already enabled`）。
  不要照 13,2/14,1 配 applespi 的 `modules-load.d` 或睡眠 hook。
- **蓝牙**：macOS `BCM_20703A1`，USB `05ac:8290`，v169 c4825；
  Linux `btusb`，无 `.hcd`。温重启后可能 `hci0: command 0x0c03 tx timeout` /
  `BCM: Reset failed (-110)`；已安装 `apple-bt-recover.service`（启动/恢复时检测不到控制器
  就对 xHCI 端口断电再上电，覆盖 05ac:8290/8294）。macOS 的 `20703_8290.dfu` 不是 Linux `.hcd`。
- **SSD/存储**：`APPLE SSD SM0128G` 是 PCIe AHCI；Linux 用 `ahci`，不适用 NVMe D3cold。
- **睡眠**：本机选用 deep S3，必须关闭 LID0 唤醒（默认会使 deep 入睡约 8 秒后立刻醒来）；
  `lid0-wakeoff.service` 已安装；RTC 测试见 `../hardware/sleep-test-deep-2026-12-18.log`。
  未安装 brcmfmac/thunderbolt/applespi sleep hook。
- **T2/T1**：无；**不要刷写** `MBP121.fd`、`Firmware.scap`、kext、`.afu/.dfu`。

## 全量与差量

- 本机新采集：SystemKC、全量 `/System/Library/Extensions`（含 AMD GPU 固件 kext 等）、
  DriverExtensions、`/Library/Extensions`、7 组预装 MobileAccessoryUpdate 固件资产、
  `MBP121.fd`、`BroadcomBluetooth20703USBTransport` 等。
- 本机 `/usr/share/firmware`、`/usr/standalone/firmware`、`/usr/standalone/i386`、
  AppleHDA Resources 与既有 `firmware/unassigned/macos-12.7.6/` **669 文件 + 1,382 链接逐项相同**，
  未重复取。
- 全部文件位于 `firmware/macos-only/macos-12.7.6/`（gitignore，本机）；详见
  [MACOS-ONLY.md](MACOS-ONLY.md)。

## 第二台（macOS 10.11.6，2026-12-21 入库）

同型号第二台，系统为 macOS 10.11.6 (15G22010)。硬件 ID 与第一台一致：Wi-Fi `14e4:43ba`
（BCM43602）、摄像头 `14e4:1570`（BCM1570）、蓝牙 USB `05ac:8290`（BCM20703A1）、
CS4208（layout-id 123）、`APPLE SSD SM0128G`（PCIe AHCI）、USB 键鼠。**Linux 结论沿用第一台**，
不要因为系统更老就改驱动栈。

- 这台没有 `/usr/share/firmware`、`/usr/standalone/firmware`，固件内嵌在 kext 中；全量备份见
  [`MACOS-ONLY.md`](MACOS-ONLY.md)「第二台」一节，通用研究副本在
  [`../../../firmware/unassigned/macos-10.11.6/`](../../../firmware/unassigned/README.md)。
- 该机版本较旧：`IO80211Family 11.1`（`AirPortBrcm4360` 内嵌 BCM43602 固件 `7.21.95.178`）、
  `IOBluetoothFamily 4.4.6`（BT `v119 c4633`）、`AppleHDA 274.12`、`AppleCameraInterface 5.46.0`；
  摄像头 ISP 解出 `S2ISP-01.43.00`（`e3e6034a…2d3d`），比项目使用的 5.60.0（`240ef2e9…4330`）旧，
  **只作研究，不要替换** `firmware/facetimehd/firmware.bin`。
- BCM43602 仍无独立板级 NVRAM 文件；第一台实测免 NVRAM。第二台也已连接 **Home_5G**
  （5745 MHz / 400 Mbit/s），系统没有 `brcmfmac43602-pcie.txt`，同样在无板级 NVRAM 文件下连上 5 GHz。
- 第二台电池已报 `Service Battery`（满充约设计 43%），不属于固件结论，但装机前需评估供电/续航。

## 仍待取得/未作为文件存在

- BCM43602 板级 NVRAM：**本机 Linux 实测不需要**，未取得；保留为研究/后备。
- SMC 固件本体、Thunderbolt 控制器固件（27.1）、SSD 固件：无独立文件/不可导出。
- T2 bridgeOS：本机无 T2。
