# MacBookPro11,5 — MacBook Pro (Retina, 15-inch, Mid 2015)

2015 款 15" Retina（A1398，i7-4870HQ，16 GB，Iris Pro 5200 + AMD Radeon R9 M370X 2 GB，
**无 T1/T2、无 Touch Bar**）。2026-12-18 从 `mb-pro-03.local` 的
**macOS 11.6 (20G165)** 采集；同日已在 `mb-pro-04.local` 安装
**CachyOS 7.3.9-1-cachyos + Pantheon**，完成 `bootstrap.sh` 与 `verify.sh`。

## 状态

- [x] 硬件已采集（`hardware.md` + `hardware/raw/`，原始数据 gitignore）
- [x] 固件已排查（`firmware/README.md`、`manifest.tsv`）
- [x] 全量固件已取回：
  - `firmware/macos-only/macos-11.6/`：**5,585 个数据文件 / 约 2.0 GB**（gitignore，仅本机），
    含两棵 KernelCollection（BootKC 63 MB + SystemKC 449 MB）、完整 `/System/Library/Extensions`、
    DriverExtensions、`/Library/Extensions`、6 组预装外设固件资产、`MBP114.fd` 等；
  - 通用四棵树按新版本归档于 [`firmware/unassigned/macos-11.6/`](../../NON-FREE.md)：
    534 文件 + 1,020 符号链接 / 约 152 MB；其中 161 个文件为既有仓库没有的哈希。
- [x] CachyOS 已安装：`linux-cachyos 7.3.9-1-cachyos`（运行中）+ `linux-cachyos-lts 6.18.68`；
  `sda4` 4 GB ESP `/boot`（Limine），macOS 保留在 `sda2`，`sda5` 100 GB 根分区、`sda6` 325.7 GB `/home`。
- [x] `bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 完成；LightDM + Pantheon greeter
- [x] 顶部 panel：按项目默认隐藏 wingpanel 网络/蓝牙插件，保留 `blueman-applet` + `nm-applet`
  （软件包未卸载；入口/恢复见 [`docs/04-pantheon.md`](../../docs/04-pantheon.md)）。
- [x] 机型级修复：Apple USB 蓝牙温重启恢复 `apple-bt-recover.service` 已安装，并在温重启实测中通过端口断电 + `usbreset` 自动恢复；
  Xorg AMD DDX 冲突已处理（见下）；**不需要** `lid0-wakeoff` 或 `brcmfmac`/`applespi` 睡眠 hook。
- [x] `model.conf` 已回填：`SLEEP_MODE="deep"`、`SLEEP_HOOKS="0"`；Wi-Fi/音频/摄像头/风扇等实测已写入。
- [x] `verify.sh --model macbookpro11-5`：**0 FAIL / 0 WARN**；`systemctl --failed` 为空；NTP 已同步。
- [x] `deep` 睡眠 RTC 2 分钟实测通过；摄像头抓帧、440 Hz 音频回环、5 GHz Wi-Fi（免 NVRAM）已验证。
- [ ] 剩余人工/物理验收见 `compatibility.md` §2.10（低音 woofer、蓝牙配对、雷电 2、读卡器、手势、游戏等）。

## 这台机器的关键点

1. **Wi-Fi BCM43602 实测不需要 NVRAM**：`/lib/firmware/brcm/` 没有 `brcmfmac43602-pcie.txt`，
   但 `brcmfmac` 在 CachyOS 7.3.9 上直接连上 Home_5G（5745 MHz，400 Mbit/s，约 -44 dBm）。
   项目 13,2 的 NVRAM 经验不能套用到本机；**不要装 `broadcom-wl`**。见 `compatibility.md` §2.1。
2. **CS4208 音频**：SSID `106b:8000` / layout 128；上游 `cs4208_mac_fixup_tbl` 目前没有
   `106b:8000`，落到默认 GPIO0。440 Hz 扬声器→内置麦回环通过；100 Hz 低音弱/异常，
   **woofer 问题与 12,1 类似、仍未解决**。不要装 12 英寸的 `macbook12-audio-driver`。见 §2.3。
3. **键盘/触控板是 USB TopCase**：`05ac:0274`，`hid_apple` + `bcm5974`；不是 applespi/SPI，
   不要装 applespi 睡眠 hook。12,1 在 Linux 下也是 USB bcm5974（`05ac:0273`），不是 SPI。见 §2.6。
4. **图形：当前只暴露 AMD 独显**：Linux 的 `lspci` 只有 R9 M370X（`1002:6821`），
   由 `amdgpu` 驱动并点亮 LightDM/Pantheon；Iris Pro 5200（`8086:0d26`）未出现，可能需要
   `apple_set_os` 类方案，**iGPU/混合显卡尚未启用**。见 §2.7。
5. **Xorg DDX 冲突**：CachyOS 安装器/chwd 给 AMD 独显装了 `xf86-video-amdgpu`，其版本与
   Pantheon 依赖的 `xorg-server` ABI 冲突；已移除该可选 DDX，改用 `amdgpu` 内核驱动 + modesetting。
   安装脚本已加保护（见 `scripts/cachyos/desktop-pantheon.sh`）。见 §2.9。
6. **摄像头是 BCM1570**：5.60.0 固件仓库已有（从本机 `AppleCameraInterface 7.6.0` 解出同哈希）；
   `facetimehd-dkms 0.7.2` 已装，`/dev/video0` 1280×720 YUYV 抓帧成功。见 §2.5。
7. **蓝牙是 USB 的 BCM20703A1 `05ac:8290`**：`btusb`；linux-firmware 无 05ac:8290 的 `.hcd`；
   macOS 的 `20703_8290.dfu` 不是 Linux 格式。温重启后 btusb reset 超时；`apple-bt-recover.service`
   用端口断电 + `usbreset` 自动恢复（已实测）。见 §2.2。
8. **存储是 PCIe AHCI 的 APPLE SSD SM0512G，不是 NVMe**；Linux 用 `ahci`，不要套 NVMe D3cold 规则。
9. **ESP 与分区**：原 Apple ESP 209.7 MB 未动；新建 4 GB ESP（`sda4`）给 Limine，macOS 保留。
   机身**无 USB-C、无 RJ45**；安装盘用 USB-A，网络准备 USB 以太网/手机共享。

## 与其它机型的差异

| 项目 | 本机 11,5 | MacBookPro12,1 | MacBookPro13,2 | MacBookPro14,1 |
|---|---|---|---|---|
| CPU | i7-4870HQ（4C/8T，47 W） | i5-5257U（2C/4T，15 W） | i5-6267U | i5-7360U |
| 屏幕 | 2880×1800 15.4" | 2560×1600 13.3" | 2560×1600 | 2560×1600 |
| GPU | **Iris Pro 5200 + R9 M370X；当前仅 dGPU 暴露** | Iris 6100（无 dGPU） | Iris 550（无 dGPU） | Iris Plus 640（无 dGPU） |
| Wi-Fi | BCM43602 `43ba`（boardid 0x152，**实测免 NVRAM**） | BCM43602 `43ba`（0x133，**实测免 NVRAM**） | BCM43602 `43ba`（0x157，需 NVRAM） | BCM4350 `43a3`（开箱） |
| 蓝牙 | BCM20703A1 **USB** | BCM20703A1 USB | BCM20703A2 UART | BCM4350C0 UART |
| 音频 | CS4208 `106b:8000` / layout 128 | CS4208 `106b:7b00` / layout 123 | CS8409，需 DKMS | CS8409，需 DKMS |
| 键盘/触控板 | **USB TopCase 05ac:0274**（bcm5974） | USB 05ac:0273（bcm5974） | SPI（applespi） | SPI（applespi） |
| 摄像头 | BCM1570 | BCM1570 | iBridge UVC | BCM1570 |
| 风扇 | 2 | 1 | 2 | 1 |
| 雷电 | 2× TB2 | 2× TB2 | 4× TB3 | 2× TB3 |
| 存储 | SM0512G 512 GB，PCIe **AHCI** | SM0128G 128 GB，PCIe **AHCI** | Apple S3X NVMe | KIOXIA NVMe |
| EFI 分区 | 209.7 MB（另建 4 GB ESP） | 209.7 MB（另建 4 GB ESP） | 314.6 MB | 209.7 MB |

**不能直接套用 13,2/14,1 的 applespi/睡眠结论，也不能把 13,2 的“必须 NVRAM”套到本机。**

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（已回填 Linux 实测；`SLEEP_MODE="deep"`） |
| `hardware.md` | 逐部件实测 + macOS/Linux 证据 |
| `compatibility.md` | 兼容性矩阵、已知坑、安装与验收状态 |
| `firmware/README.md` | Linux 视角的固件结论（Wi-Fi、CS4208、摄像头、GPU 等） |
| `firmware/manifest.tsv` | 逐组件固件结论 |
| `firmware/MACOS-ONLY.md` | 全量固件差量说明（KC、完整 Extensions、外设固件、`MBP114.fd` 等） |
| `firmware/facetimehd/firmware.bin` | BCM1570 5.60.0 摄像头固件（gitignore） |
| `firmware/macos-only/macos-11.6/` | 约 2.0 GB 全量固件/容器（gitignore，仅本机） |
| `hardware/summary.md`、`hardware/raw/` | macOS 侧 collect.sh 采集结果（raw gitignore） |
| `hardware/verify-2026-12-18.log` | Linux `verify.sh` 结果（0 FAIL / 0 WARN） |
| `hardware/sleep-test-deep-2026-12-18.log` | deep S3 RTC 测试记录 |
| `hardware/audio-loopback-2026-12-18.log` | CS4208 440/100 Hz 回环测试记录 |
| `hardware/camera-test-2026-12-18.log` | facetimehd 1280×720 抓帧统计 |
| `hardware/bluetooth-recover-2026-12-18.log` | 温重启后蓝牙恢复记录 |
| `config/` | 暂无本机专属配置（通用层 + 机型探测足够） |

## 下一步

剩余主要是人工/物理验收，见 [`compatibility.md`](compatibility.md) §2.10：

1. 听感确认扬声器低音/耳机/麦克风；woofer 若确认静音，按 12,1 的开放问题单独研究，不阻塞使用；
2. 蓝牙配对/音频、雷电 2 外设、SD 读卡器、触控板手势、Fn/快捷键；
3. 长睡眠/合盖与电量、s2idle 对比、dGPU/iGPU 切换与功耗（当前为 dGPU 单显）；
4. 如要启用 Iris Pro 5200，研究 `apple_set_os`/混合显卡方案，并回填本目录文档；
5. 以后重装时使用 `bootstrap.sh --desktop pantheon --audio --power ppd --keyd`；

> 固件/驱动均为 Apple 版权，仅个人设备备份，不提交、不分发。
