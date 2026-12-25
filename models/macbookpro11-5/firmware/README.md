# MacBookPro11,5 固件结论

> 采集：2026-12-18，macOS 11.6 (20G165)，System Firmware 427.140.8.0.0，SMC 2.30f2。
> **2026-12-18 已在 CachyOS 7.3.9 上复核下列 Linux 结论。**
> 机器/固件全量备份说明见 [MACOS-ONLY.md](MACOS-ONLY.md)；逐项清单见 [manifest.tsv](manifest.tsv)。

## 先看结论

| 部件 | Linux 需要从 macOS 取固件？ | 实测结论 |
|---|---|---|
| Wi-Fi BCM43602（`14e4:43ba`） | **否：固件和 NVRAM 都不用** | `linux-firmware` 的 `brcmfmac43602-pcie.bin` 足够；本机**没有** `brcmfmac43602-pcie.txt` 也连上 5 GHz（-44 dBm，400 Mbit/s）。见 §1 |
| 蓝牙 BCM20703A1（USB `05ac:8290`） | **否** | `btusb`；无 05ac:8290 的 `.hcd`；`20703_8290.dfu` 不是 Linux 格式。温重启 reset 超时由 `apple-bt-recover`（端口断电 + `usbreset`）恢复。见 §4 |
| 摄像头 BCM1570（`14e4:1570`） | **是，但仓库已有** | `facetimehd` 固件 5.60.0，SHA256 `240ef2e9…4330`；已安装 `facetimehd-dkms 0.7.2`，`/dev/video0` 抓帧成功。见 §2 |
| 音频 CS4208 | **否** | 主线 `snd-hda-codec-cs420x`；SSID `106b:8000` / layout-id 128；440 Hz 回环通过，100 Hz 低音弱/异常，woofer 未解决。见 §3 |
| 键盘/触控板 | **否** | USB TopCase `05ac:0274` → `hid_apple` + `bcm5974`；**不是 SPI/applespi** |
| GPU | **否** | Linux 当前只暴露 R9 M370X `1002:6821`（`amdgpu`）；Iris Pro 5200 `8086:0d26` 未出现；`linux-firmware` 有 `verde_*`；macOS AGX/AMD 容器只作研究 |
| 风扇/电池/温度 | **否** | SMC；`mbpfan` active；双风扇 |
| SSD（`APPLE SSD SM0512G`） | **否** | PCIe AHCI（`144d:a801`），未发现独立固件；Linux 用 `ahci`，不是 NVMe 的 D3cold 场景 |
| Thunderbolt 2 | **否** | 控制器固件 27.1，磁盘上没有独立更新载荷；Linux `thunderbolt` 驱动已加载，未接设备验证 |
| T2 | **不适用** | 没有 T2/T1 |
| 读卡器/其他 | **否** | SDXC、Intel HDA/GPU 等，系统驱动为主 |

## 1. Wi-Fi BCM43602：本机实测无需 NVRAM

- macOS：`Card Type 0x14E4, 0x152`，PCI `14e4:43ba`，驱动 `AirPort.BrcmNIC 1400.1.1`，
  固件 `7.77.111.1`；`boardid 0x152` / `boardrev 0x1315`。
- Linux 本机（CachyOS 7.3.9）：`brcmfmac` 请求 `brcm/brcmfmac43602-pcie`，
  加载 `BCM43602/1 wl0 7.35.177.61 (r598657) FWID 01-ea662a8c`；
  `/lib/firmware/brcm/` 只有 `brcmfmac43602-pcie.bin` / `.ap.bin`，**没有**
  `brcmfmac43602-pcie.txt`。实测连接 Home_5G（5745 MHz，40 MHz，400 Mbit/s，约 -44 dBm），
  深度睡眠后仍连接。
- `dmesg` 有 `no clm_blob available` / `no txcap_blob available`，但不影响当前 5 GHz 使用。
  `iw reg get` 为 global `country CN`。
- 因此不要把项目 `MacBookPro13,2`（boardid 0x157 / boardrev 0x1108）的“必须 NVRAM”
  经验当成本机前置步骤；12,1 与本机 11,5 均实测免 NVRAM。若以后 5 GHz/握手异常，再按
  kernel bug 193121 的 `brcmfmac43602-pcie.txt` 路径排查；**不要**安装 `broadcom-wl` / `bcmwl`。
- 若 probe 报 `chip backplane type 15 is not supported`，再检查并关闭该 PCI 设备的 runtime PM。
- 睡眠：本机 deep 实测唤醒后 5 GHz 仍连接（见 compatibility.md §2.4）；不需要 s2idle 重载 hook。

## 2. 摄像头：固件已在仓库，不需要再找

- 本机 `AppleCameraInterface 7.6.0`（SHA256 `24d27270…dce2`）仍带 `__DATA,ISP_FIRMWARE`
  gzip 段；解出 1,417,220 字节，SHA256 `240ef2e9…4330`（`S2ISP-01.57.00`），
  与 `models/macbookpro14-1`/`macbook10-1` 的 `facetimehd/firmware.bin` 相同。
- Linux：`facetimehd-dkms 0.7.2` + `facetimehd-data 5.1.5769-2` 已安装，`/dev/video0`
  1280×720 YUYV/YVYU @30fps；抓帧 Y 均值 105.6、std 40.8，不是黑帧。
- 注意：`scripts/macos/extract-firmware.sh` 这次给出 `camera none`（因本机没有可用 Python 3，
  且脚本只找 kext 的 Resources 文件）；实际 kext 二进制含 ISP 段，已人工解出。以本文和
  `firmware/macos-only/.../camera/ISP-firmware.bin` 为准；脚本待修。

## 3. 音频 CS4208：440 Hz 链路通过，低音仍待解决

- macOS：`AppleHDA 283.15`，`layout-id = <80000000>`（128），codec vendor `0x10134208`
  （CS4208），codec SSID `106b:8000`；另有 AMD HDMI 音频 codec `1002:aa01`。
- Linux：`snd_hda_codec_cs420x` 生效；上游 `cs4208_mac_fixup_tbl`（Linux 6.17 / 2026-12 树）
  只有 `106b:5d00/5e00/6c00/7100/7200/7800/7b00/7f00`，**没有 `106b:8000`**，
  会回落到 `CS4208_MAC_AUTO` → 默认 `CS4208_GPIO0`。
- 实测：Master 45%、Speaker/Bass Speaker 100%、Capture 80%、Internal Mic Boost 100% 时，
  440 Hz 扬声器→内置麦回环可检测到（440 Hz 幅度 45.9，邻近频点 ≤11.5）；
  100 Hz 测试幅度 5.6、45 Hz 噪声 23.5，低音段弱/异常。**woofer 与 12,1 一样未解决**。
- 需要时可试 `snd_hda_intel model=mbp11`；该 quirk 只多 SPDIF switch，**不是 woofer 修复**。
- **不要**运行 `scripts/cachyos/install-cs4208-speaker.sh` 或设置
  `AUDIO_DRIVER="macbook12-audio-driver"`：该 out-of-tree 驱动 README 明确只支持
  MacBook9,1/MacBook10,1（12 英寸）。
- 本机 `firmware/macos-only/macos-11.6/applehda/layout128.xml`、`Platforms.xml` 已从本机资源解出，
  供 HDA 排障。

## 4. 其他

- **键盘/触控板**：USB `05ac:0274`（Apple Internal Keyboard / Trackpad，USB TopCase），
  Linux `hid_apple` + `bcm5974` 已识别；**不是** 13,2/14,1 的 SPI；12,1 在 Linux 下也是 USB bcm5974。
  不要装 applespi 或 applespi 睡眠 hook。
- **蓝牙**：macOS 报告 `BCM_20703A1`，USB 05ac:8290，固件 v169 c4825，
  macOS 驱动 `BroadcomBluetooth20703USBTransport 8.0.5`。Linux 用 `btusb`，`hci0` 正常；
  linux-firmware 里没有 05ac:8290 的 `.hcd`；`20703_8290.dfu` 在
  `firmware/macos-only/.../extensions/IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext/Contents/Resources/`
  中（不是 Linux `.hcd`）。已安装 `apple-bt-recover.service` 处理温重启/恢复后控制器缺失；
  11,5 实测端口断电后还需 `usbreset 05ac:8290` 才能恢复，已加入该回退。
- **GPU**：Linux 当前只暴露 R9 M370X（`1002:6821`，Venus XT，2 GB；`amdgpu`）；
  Iris Pro 5200（`8086:0d26`）未出现在 `lspci`，`i915` 未加载，可能需要 `apple_set_os` 类方案。
  `linux-firmware` 已含 `verde_*`；macOS 的 `AGXFirmwareKext*`/AMD 容器只作研究，
  **不要**装进 Linux。背光为 `gmux_backlight`。
- **SSD/存储**：`APPLE SSD SM0512G` 是 PCIe AHCI；`AppleAHCIPort`/`AppleAHCI` 在驱动。
  本项目其它 12/13/14,x 机型的 NVMe D3cold 规则不要直接套到本机。
- **T2/T1**：无。注意 macOS 11.6 的非 T2 机器也有 `/usr/standalone/firmware/t302`，
  不能用它判断 T2；本仓库的 `dump-all-firmware.sh` 历史上有此误判。
- **不刷写**：`MBP114.fd`、`Firmware.scap`、kext、`.afu` 都不要刷进/装进 Linux。

## 全量与差量

- 本机**新采集**（模型专属，约 2.0 GB）：两枚 KC 与 `.elides`、全量 `/System/Library/Extensions`
  （5,429 文件）、`/System/Library/DriverExtensions`、`/Library/Extensions`、6 组
  `MobileAccessoryUpdate` 预装外设固件（50 文件 / 14 个 `.afu`/`.bin`）、ESP `MBP114.fd`
  与 `Firmware.scap`、选定的 Wi-Fi/BT/摄像头/音频 kext 二进制、layout128/Platforms 解压结果、
  摄像头 ISP 固件与信息快照。
- macOS 11.6 的通用四棵树（`/usr/share/firmware`、`/usr/standalone/firmware`、
  `/usr/standalone/i386`、AppleHDA Resources）是项目**此前没有的 OS 版本**，整树归档到
  `firmware/unassigned/macos-11.6/`：534 文件 + 1,020 链接。其中 161 个文件的哈希在既有仓库中
  找不到（share-firmware 136、standalone 19、standalone-i386 3、applehda-resources 3）；
  其余 373 个与既有版本同哈希，为保持 11.6 版本树完整仍一并保留。
- 全部文件位于 `firmware/macos-only/macos-11.6/` 与 `firmware/unassigned/macos-11.6/`（均 gitignore，本机）；
  详见 [MACOS-ONLY.md](MACOS-ONLY.md)。
