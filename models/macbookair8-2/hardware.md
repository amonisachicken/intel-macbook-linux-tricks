# MacBookAir8,2 硬件实测

> 采集：2026-12-13，macOS 14.8.8 (23J620)，用 `scripts/macos/collect.sh`（原始数据在 `hardware/raw/`，gitignore）。
> 这台是 **T2 机型**：键盘/触控板/摄像头/音频/环境光/Touch ID 都挂在 Apple T2 的虚拟 USB（BCE）后面，
> Linux 侧要靠 `t2bce`（旧名 `apple-bce`）才能看到它们，**不是** `applespi`。

## 速览

| 项目 | 实测值 |
|---|---|
| 机型标识 | `MacBookAir8,2`（MacBook Air Retina 13", 2019） |
| SoC / CPU | Intel Core i5-8210Y（Amber Lake-Y，2C/4T，1.6 GHz 基频，4 MB L3，无睿频禁用项） |
| 核显 | Intel UHD Graphics 617 |
| 内存 | 8 GB LPDDR3-2133（板载，不可换） |
| 屏幕 | 13.3" 2560×1600 Retina（227 ppi），True Tone，P3 |
| 存储 | APPLE SSD AP0256N 251 GB（NVMe x4，8 GT/s），`disk0` |
| Wi-Fi | Broadcom BCM4355（PCI `14e4:43dc`，`Card Type 0x14E4, 0x843`），802.11ac 2×2，实测 866 Mbit/s @ 信道 149 |
| 蓝牙 | BCM4355，UART，FW `v77 c5338` |
| 音频 | T2 音频子系统（经 BCE 暴露）；内置双扬声器 + 三麦克风阵列；3.5 mm 耳机孔 |
| 摄像头 | FaceTime HD 720p，USB UVC `05ac:8514`（挂在 T2 虚拟总线上） |
| 键盘 / 触控板 | 三代蝶式键盘 + Force Touch 触控板 + Touch ID，全部是 T2 虚拟 USB 设备 |
| 接口 | 2× Thunderbolt 3（USB-C，40 Gb/s）+ 3.5 mm |
| 电池 | 设计 4381 mAh / 49.9 Wh；当前满充 3549 mAh（≈81%），224 循环 / 1000，状态 Normal |
| T2 / bridgeOS | 控制器 `Apple T2`，bridgeOS `23P6068`；iBridge `23.16.16068.0.0` |
| EFI 固件 | Boot ROM `2103.160.2.0.0`，OS Loader `580.140.1~106` |
| 系统安全 | SIP enabled / Authenticated Root enabled / FileVault Off |
| Thunderbolt 固件 | 47.5（控制器固件更新载荷在 ESP 上，见 `firmware/MACOS-ONLY.md`） |

## 逐部件

### CPU / GPU

- `machdep.cpu.brand_string` = `Intel(R) Core(TM) i5-8210Y CPU @ 1.60GHz`；`hw.ncpu` = 4（2 核 4 线程）。
- 核显 UHD 617：Linux 用 `i915`，`intel_iommu=on iommu=pt` 是 T2 的必需内核参数（t2linux 要求），
  与核显直通/音频 pass-through 相关。
- 无独显、无 eGPU 支持问题（Air 只有核显）。

### 内存 / 存储

- 8 GB 板载 LPDDR3，`hw.memsize` = 8589934592。跑桌面够用，开虚拟机/编译吃紧。
- SSD 是 Apple 定制的 NVMe（AP0256N），**T2 机型在 Linux 下能直接看到它**（`nvme` 驱动，
  t2linux 标注"Internal Drive / SSD 自内核 5.4 起可用"），不需要额外的 block 驱动。
- 现有分区（采集时）：`disk0s1` EFI 314.6 MB（可用 296 MB）、`disk0s2` APFS（macOS，54.7 GB）、
  `disk0s4` "LEO" Microsoft Basic Data 196 GB（**空分区，疑似已为 Linux 预备；格式化前务必确认里面没数据**）。

### Wi-Fi（BCM4355）

- `ioreg` 里 `RequestedFiles` 明确列出芯片要的 4 个文件：
  `hawaii.trx` / `hawaii-X2.txcb` / `hawaii-X2.clmb` / `P-hawaii-X2_M-YSBC_V-u__m-4.3.txt`。
- 也就是说：固件目录是 `C-4355__s-C1`，平台代号 `hawaii`，OTP 组合 `YSBC-u-4.3`，天线 `X2`。
- macOS 驱动版本 `wl0: Jul 8 2023 … 9.30.503.0.32.5.87`。
- 5 GHz 实测 866 Mbit/s、-45 dBm（信道 149 / 80 MHz），射频本身没问题。
- **Linux 必须用 macOS 的 apple 变体固件**，linux-firmware 没有 → 见 `firmware/wifi-map.tsv`。

### 蓝牙（BCM4355）

- 与 Wi-Fi 同芯片，`Transport: UART`，`Firmware Version: v77 c5338`。
- macOS 侧只有 Apple 升级格式的 `BCM4355-MiniDriver-uart.hex` / `BCM4355-Updater.hex`，
  **不是** Linux 的 `.hcd`。t2linux 的 `firmware.sh` 明确跳过这类 "older (UART) chips"，
  说明走芯片 ROM 即可。实机能否配对等装完再验。

### 音频

- `system_profiler SPAudioDataType` 只有"MacBook Air 麦克风/扬声器"，没有任何 HDA codec 信息；
  `ioreg` 里 `audio-codec-info = <00000000>`、`layout-id = <00000000>`。
- 也就是说 macOS 走的是 T2 自己的音频通道，Linux 侧不是 `snd_hda_codec_cs8409`（13,2/14,1）
  也不是 `cs4208`（12"），而是 **`t2bce` 音频 + 机型 speaker 布局**（CachyOS 用
  `apple-t2-audio-config`，t2linux 用 `t2-better-audio`）。
- 不要装 `snd-hda-macbookpro-dkms-git`（那是 CS8409 机型的）。

### 摄像头

- 不是 BCM1570、不在 PCI 上：`FaceTime HD Camera (Built-in)` 是 USB 设备
  `05ac:8514`（`VendorID_1452 ProductID_34068`，版本 2.01），挂在 `Apple T2 Controller` 下。
- Linux 用 `uvcvideo`（T2 把它当普通 UVC 摄像头暴露）；**不要装 facetimehd**。
- 注意 t2linux 的状态表把 Camera 标为 "Working（t2bce）"：没有 `t2bce` 时这个 UVC 设备根本不会出现。

### 键盘 / 触控板 / Touch ID

- USB 树：`Apple Internal Keyboard / Trackpad`、`Ambient Light Sensor`、`FaceTime HD Camera`、
  `Headset`、`Apple T2 Controller`——全是 T2 的虚拟设备。
- 所以 `applespi`/`apple_ibridge` 这些非 T2 驱动**完全不适用**；要 `t2bce`（7.2 内核起拆成
  `t2bce_dma`/`t2bce_core`/`t2bce_vhci`）。
- 触控板能用但不如 macOS（无力反馈、无掌压抑制）；Touch ID 只能用在 macOS 里注册过的手指。

### 风扇 / 温度 / 电源

- 单风扇，SMC 管理；Linux 侧用 `t2fanrd`（t2linux），**不是** `mbpfan`。
- 电池：设计 4381 mAh，满充 3549 mAh（≈81%），224 循环，30.5 °C，`Condition: Normal`。
  按 Apple 的 80% 门槛已经接近，长期用建议关注鼓包。

### T2 / bridgeOS / EFI

- `system_profiler SPiBridgeDataType`：`Apple T2安全芯片`，Firmware `23P6068`。
- `System Firmware Version: 2103.160.2.0.0`，iBridge `/usr/standalone/firmware/t302` 存在（93 个 `.pak`）。
- ESP 上 `EFI/APPLE` 16 MB（含 `Firmware.scap` 与雷电更新载荷 `…-C1_47.5-R0.bin`）。
- **T2 的 bridgeOS 本体不在磁盘上**，无法备份成可刷写镜像；恢复只能 macOS 更新 / Apple Configurator DFU。

## 采集命令（可复现）

```bash
ssh owner@mb-air-01.local "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh
scp -r owner@mb-air-01.local:/tmp/mac-hw.tar.gz models/macbookair8-2/hardware/
```

单项核对：

```bash
sysctl -n hw.model hw.memsize hw.ncpu machdep.cpu.brand_string
system_profiler SPHardwareDataType SPiBridgeDataType SPBluetoothDataType
ioreg -l -w0 | grep -i RequestedFiles        # Wi-Fi 要的固件名
ioreg -r -c AppleSmartBattery | grep -E 'DesignCapacity|MaxCapacity|CycleCount'
diskutil list; diskutil info disk0s1
```
