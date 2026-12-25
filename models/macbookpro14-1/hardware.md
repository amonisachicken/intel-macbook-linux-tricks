# 硬件实测报告 — MacBookPro14,1

> 数据来源：2026-12-04 通过 SSH 在目标机上执行 `scripts/macos/collect.sh` 采集；
> 原始输出见本目录 `hardware/`（`raw/` 为原始文件，`summary.md` 为摘要）。
> 序列号等已在文档中脱敏。
>
> **同型号现在有两台。** 本文 §1–§3 的 Linux 实测以第一台为主；第二台于 2026-12-15
> 单独采集了 macOS 13.6.5 的硬件概况，原始数据在 `hardware/raw/macos-13.6.5/`，
> 摘要为 [`summary-macos-13.6.5.md`](hardware/summary-macos-13.6.5.md)，差异见 §1.1。
> **两台的原装 SSD、电池和 EFI 镜像不同，EFI/固件数据不要混用。**

## 1. 第一台总览（Linux 实测基准）

| 项目 | 实测值 | 对 Linux 的意义 |
|---|---|---|
| 机型标识 | `MacBookPro14,1` | 2017 款 13"（功能键版，无 Touch Bar） |
| 芯片组 | Kaby Lake，PCH `8086:9d4e` 等 | 标准 x86_64，无 T2，驱动栈走常规路径 |
| CPU | `i5-7360U` 2.30 GHz，2 核 4 线程，4 MB L3 | `intel_pstate` + `schedutil`；支持 HWP |
| 内存 | 8 GB（2×4 GB LPDDR3-2133，板载） | 不可升级；建议开 zram |
| GPU | Intel Iris Plus 640（`8086:5926`） | `i915` 原生支持，VA-API/Mesa 正常 |
| 屏幕 | 13.3" 2560×1600（227 PPI），内屏 eDP | HiDPI 需 1.5×–2× 缩放；PSR 可能引起闪屏 |
| 存储 | KIOXIA KBG40ZNS256G，256 GB NVMe，PCIe 3.0 ×4 | `nvme` 原生；**非** Apple 专用主控，Linux 无坑 |
| Wi-Fi | Broadcom BCM4350（`14e4:43a3`） | `brcmfmac` + `brcmfmac4350c2-pcie.bin`（linux-firmware 已含） |
| 蓝牙 | BCM4350C0，**UART**（ACPI `BCM2E7C`，`\_SB.PCI0.URT0.BLTH`） | `8250_dw` + `hci_uart`；用芯片 ROM，不需 `.hcd` |
| 音频 | Cirrus CS8409（`0x10138409`）+ CS42L83 + 4× SSM3515 | **需 DKMS 驱动**，否则扬声器静音 |
| 摄像头 | Broadcom BCM1570（`14e4:1570`） | 主线无驱动；`facetimehd` 实验性 |
| 键盘/触控板 | Apple SPI（`spi-APP000D:00`），Force Touch 触控板 | `applespi` 内核驱动；压力触感不支持 |
| 电池 | SMP bq20z451，设计 4790 mAh，满充 4243 mAh（88.6%），41 循环 | `applesmc` 可读；无充电阈值 |
| 雷电 | Thunderbolt 3（Intel NHI `8086:15d2`） | 基本可用；热插拔靠 `bolt` |
| USB | 两个 XHCI 控制器（`8086:9d2f` / `8086:15d4`） | 正常 |
| 无线唤醒 | 支持 WoWLAN | 可在 Linux 关闭以减少待机耗电 |
| 安全 | SIP **开启**，FileVault **关闭** | FileVault 关闭对缩容/双系统更省事 |
| EFI 分区 | 209.7 MB（Apple 标配） | 装引导器前必须确认余量，见安装文档 |

## 1.1 同型号第二台（原装 Apple SSD，macOS 13.6.5，2026-12-15 采集）

| 项目 | 第二台实测 | 与第一台的差异 / 对 Linux 的影响 |
|---|---|---|
| 机型 / CPU / 内存 / GPU | `MacBookPro14,1` / i5-7360U / 8 GB / Iris Plus 640 | 相同；沿用第一台的驱动结论 |
| macOS | 13.6.5 (22G610) | 第一台为 13.7.8；第二台尚未到终版，抹盘前建议先在 macOS 下更新并再次备份 |
| System Firmware / SMC | 526.0.0.0.0 / 2.43f11 | 第一台为 529.140.2.0.0 / 2.43f11；Apple 固件只能通过 macOS 更新 |
| 存储 | **APPLE SSD SM0256L** 251 GB，固件 `CXS4LA0Q`（`144d:a804`） | 第一台是换过的 KIOXIA KBG40ZNS256G；两台都是标准 NVMe，`nvme` 驱动即可 |
| EFI 分区 | **314.6 MB**，仅用 25 MB，剩约 275 MiB；当前只有 `EFI/APPLE` | 第一台原为 209.7 MB；第二台虽大一些，仍不够 Limine/GRUB，仍需另建 4 GB ESP |
| 安全 | SIP On，**FileVault On** | 第一台 FileVault Off；缩 APFS / 装双系统前必须先解密并备份 |
| 电池 | 4790 mAh 设计 / 3581 mAh 满充，**74.8%**，**568 循环**，Condition Normal | 第一台 88.6% / 41 循环；第二台已明显老化，但仍可正常供电 |
| Wi-Fi / 蓝牙 | BCM4350（`14e4:43a3`）/ BCM4350（UART）；macOS Wi-Fi 7.77.111.1、BT v134 c5628 | 与第一台固件版本相同；Linux 仍用 `brcmfmac4350c2-pcie.bin` + 芯片 ROM |
| 音频 / 摄像头 | CS8409（`0x10138409`，layout 54）/ BCM1570（`14e4:1570`） | 与第一台相同；Linux 仍需 CS8409 DKMS 与 facetimehd |
| 第三方 kext | `/Library/Extensions` 有 `SoftRAID.kext`、`HighPointIOP.kext`、`HighPointRR.kext` | 存储 RAID 相关，未见固件文件；不装进 Linux，不影响本机型驱动路线 |
| 显示 / 雷电 / USB | 2560×1600；Thunderbolt 3（`8086:15d2`）；两个 XHCI | 相同 |

第二台的机器专属全量固件备份见
[`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)
（macOS 13.6.5，EFI/APPLE + 两棵 KernelCollection，约 472 MB）；通用固件树另存于
[`firmware/unassigned/macos-13.6.5/`](../../firmware/unassigned/README.md)。

## 2. 逐项说明

### 2.1 CPU / 内存

- `i5-7360U` 是双核四线程的 15 W 芯片，Linux 下用 `intel_pstate` 的 `powersave`/`schedutil` 即可；
  CachyOS 默认的 BORE 调度器对轻负载本本友好，但**编译/多任务**时风扇会更积极，配合 `mbpfan` 曲线即可。
- 8 GB 板载内存是这台机器未来最大的瓶颈。建议：
  - 开启 zram（CachyOS 默认 `zram-generator`，确认 `zram0` 存在）；
  - 浏览器标签控制在合理数量；
  - 不要开休眠（hibernation），swap 文件在 APFS 共存场景下容易踩坑。

### 2.2 显示

- 2560×1600 @ 227 PPI。KDE Plasma Wayland 下建议全局缩放 **1.5×**（等效 1707×1067），
  或 1.6×；GNOME 可用 2× + 字体微调。纯 1× 在 13" 上字太小。
- 已知风险：部分 Kaby Lake + eDP 面板在 `i915` 的 PSR（Panel Self Refresh）下会间歇闪屏/花屏。
  若出现，内核参数加 `i915.enable_psr=0`。
- 亮度调节走 `i915` 原生背光；F1/F2 亮度键由 `applespi` 上报，实际可用性需装完实测。

### 2.3 存储

- 这台机器的 SSD 是 **KIOXIA BG4（KBG40ZNS256G）**，标准 NVMe 协议。2017 13" 原厂是 Apple 专用接口，
  说明这台已通过转接卡换过盘——对 Linux 反而是好事：`nvme` 驱动直接识别，不涉及 Apple ANS 主控。
- 建议启用 `fstrim.timer`；btrfs + `compress=zstd` 可再挤出一些空间。

### 2.4 Wi-Fi（BCM4350 / `14e4:43a3`）

- macOS 里显示 `Card Type: Wi-Fi (0x14E4, 0x170)`，`0x170` 是 Apple 的子系统编码；PCI ID 实为 `14e4:43a3` = BCM4350。
- Linux 侧 `brcmfmac` 使用 `brcm/brcmfmac4350c2-pcie.bin`，**本机 `linux-firmware 20261019` 已包含**（含 `.zst` 压缩）。
  实测 `modinfo brcmfmac` 的别名表包含 `pci:v000014E4d000043A3sv*sd*bc02sc80i*`，驱动层面明确支持。
- 已知调优：关闭 Wi-Fi 省电（见 `../../configs/NetworkManager/`），否则视频会议/SSH 有延迟抖动。
- 5 GHz、802.11ac 均正常；蓝牙与 Wi-Fi 共用天线，属正常设计。

### 2.5 蓝牙（BCM4350C0，UART）

这是本机型最容易踩坑的部分，务必按下面来：

| 事实 | 结论 |
|---|---|
| 传输是 **UART** 不是 USB（`Transport: UART`，Chipset `BCM_4350`） | 需要 `8250_dw` 建出 `ttyS4`，再由 `hci_uart` 绑定 |
| 芯片是 **C0** 修订，内置 ROM `003.001.134 build 1532` | 直接可用，**不需要**外部 `.hcd` |
| AUR `bcm4350-firmware` 提供的是 **C5** 修订的 `BCM-0a5c-6412.hcd` | **不要装、不要 symlink 成 `BCM.hcd`**，会把芯片搞到无响应 |
| 某些"优化脚本"会 blacklist `8250_dw` | **绝对不要**，否则蓝牙彻底消失 |

配置只有两行：`8250_dw`、`hci_uart` 写进 `/etc/modules-load.d/`（见 `config/modules-load.d/apple-bluetooth.conf`）。

### 2.6 音频（CS8409 + CS42L83 + SSM3515）

- HDA codec `VendorProductID = 0x10138409`（CS8409），功放为 4 颗 SSM3515（`AppleHDATDMAmpSSM3515`）。
- 内核虽有 `snd-hda-codec-cs8409`，但**不会初始化 Apple 的功放 GPIO**，结果是声卡枚举正常、扬声器无声。
- 方案：`snd-hda-macbookpro`（davidjo）DKMS，AUR 包名 **`snd-hda-macbookpro-dkms-git`**。
  该驱动同时处理扬声器、耳机、麦克风；装完需重启。
- 这是本机唯一"必须装第三方驱动"的部件。

### 2.7 摄像头（BCM1570）

- PCI `14e4:1570`，macOS 用 `com.apple.driver.AppleCameraInterface`（`AppleCamIn`）驱动。
- 主线内核无此驱动；社区 `facetimehd` 为树外 DKMS，且 2026 年才有进入 staging 的补丁。
- **固件实际仍在本机**：macOS 13 的 `AppleCameraInterface.kext` 只剩壳，但真正的驱动二进制在
  `SystemKernelExtensions.kc`；其中的 `__DATA,ISP_FIRMWARE` 段（gzip）解出 **1,417,220 字节**，
  内容为 `S2ISP-01.57.00`（Linux 侧常称 5.60.0），SHA256
  `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`。
  这与 macOS 10.14.6（Mojave）里提取的固件完全相同；2026-12-15 已从第二台 macOS 13.6.5 的
  SystemKC 重新解出核对。
- 项目已有 `firmware/facetimehd/firmware.bin`，Linux 侧用 `facetimehd-dkms 0.7.2` 已出图
  （`/dev/video0`，1280×720 JPEG）；旧的 1.43.00 固件会报 `Sensor is null after hNVStorage Validate` 并黑屏。
- 结论：摄像头**可用**，无需按“不可用”规划。

### 2.8 键盘 / 触控板

- 键盘与触控板都在 SPI 总线上（`AppleHSSPIController`），Linux 由 `applespi` 驱动（内核 ≥ 5.3）。
- 键盘：可用。`applespi` 模块参数实测有 `fnmode`（`1` = 媒体键优先，默认，接近 macOS；`2` = F1–F12 优先）、
  `fnremap`、`iso_layout`、`touchpad_dimensions`。要 F 区优先就写 `options applespi fnmode=2`。
- 触控板：单指/双指滚动/三指手势基本可用；**Force Touch 的压力感应与触觉反馈不支持**，
  按压表现为普通点击（`libinput` 的 clickpad 行为）。
- 建议在桌面环境里把"双指滚动""轻点即点击"打开，手感最接近 macOS。

### 2.9 电池 / 电源

- 设计容量 4790 mAh，当前满充 4243 mAh → **健康度 88.6%**，循环仅 **41 次**（基本没用过）。
- 容量损失主要来自**日历老化**（2017 年出厂），不是循环。
- Mac 的 SMC 不支持 Linux 下的充电阈值（TLP 的 `START/STOP_CHARGE_THRESH_BAT*` 无效）。
  如果仍保留 macOS，可先用 `bclm` 把上限设到 80%，该设置写在 SMC 里，Linux 也会受益。
- 待机：默认 **s2idle**（实测唤醒约 5 秒）；deep S3 在 Pro 上会让 Thunderbolt resume 约 40 秒，故不作为默认。详见 `compatibility.md` §2.4。

### 2.10 其它

- **雷电 3**：两个 USB-C 口均为雷电 3（40 Gb/s），外接显示器/扩展坞基本可用；热插拔需 `bolt` 服务。
- **无读卡器、无 Touch Bar、无 Touch ID**——都省事。
- **环境光传感器**：Linux 无标准驱动，自动亮度不可用（手动调）。
- **键盘背光**：`applesmc` 暴露 `kbd_backlight`，可用。

## 3. 与"装 Linux 前必须知道"的三条

1. **不要抹掉 macOS 之前不验证**：先双系统跑 1–2 周，确认 Wi-Fi、蓝牙、音频、睡眠都 OK。
2. **第一台原 EFI 209.7 MB、第二台 314.6 MB**：两者都不够 Limine/GRUB 的要求；保留 macOS
   时要在缩容后另建 4 GB ESP，不要动 Apple 的 `disk0s1`（见安装文档）。
3. **第一台已到 macOS 13.7.8 终版；第二台仍在 13.6.5**：第二台抹盘前应先在 macOS 下更新到
   最新可用的 13.7.8（固件需要 macOS 才能更新），并再次采集/备份新固件；之后再装 Linux。

## 4. 复现采集

在仓库根目录执行：

```bash
ssh apple@MacBook-Pro.local "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh
scp -r apple@MacBook-Pro.local:/tmp/mac-hw.tar.gz hardware/
```

`collect.sh` 只读取信息、不改系统，普通用户即可运行。
