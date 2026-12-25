# 硬件实测 — MacBookAir4,2

> macOS 采集：2026-12-19 22:14 CST；方式：SSH 到
> `owner@mb-air-13.local`，macOS 10.8.5，
> `scripts/macos/collect.sh` + 补充 `ioreg`/`system_profiler`/`pmset`/`nvram`。
> **Debian 安装后首轮复核：2026-12-19 晚/2026-12-20 凌晨**，SSH 到
> `owner@mb-air-14.local`（Debian 13.8，kernel 6.12.117）。
> 原始数据在 `hardware/raw/`（含序列号/UUID/无线地址，已 `.gitignore`）。
> 完整安装与验收记录见 [`docs/30`](../../../../docs/debian/30-macbookair4-2-baseline.md)。

## 1. 整机

| 项 | 实测值 | 备注 |
|---|---|---|
| 型号 | MacBook Air（13-inch, Mid 2011） | `MacBookAir4,2` |
| CPU | Intel Core **i5-2557M** @ 1.70 GHz | 2 核 / 4 线程 / 3 MB L3；Sandy Bridge；AVX，无 AVX2 |
| 内存 | **4 GB**（2×2 GB DDR3 1333） | 板载不可升级；Linux 可见约 3.7 GiB |
| 固件 | Boot ROM **`135.0.0`**，SMC **`1.73f66`** | Linux 侧未刷写 |
| 原系统 | OS X **10.8.5**（12F45） | 该机型最高 10.13（High Sierra），保留 |
| 现系统 | **Debian 13.8 (trixie) XFCE 4.20.1** | kernel `6.12.117+deb13-amd64`；LightDM/X11 |
| 用户 | `owner`（sudo、`render` 等组） | 密码登录；自动登录禁用；当前 GUI 会话需重新登录后 `render` 生效 |
| 卷标 | macOS 根卷 `Hackintosh HD` | EFI 无 OpenCore/Clover；硬件为真 `MacBookAir4,2` |
| 引导 | 64-bit EFI；`debian` + `Mac OS X` | 共享 Apple ESP；Recovery 保留 |

### 磁盘与分区（Debian 安装后实际）

| 分区 | 大小 | 文件系统 / 标签 | 当前用途 |
|---|---|---|---|
| `sda1` | 209.7 MB | vfat `EFI` | Apple ESP；Debian `/boot/efi`；`Firmware.scap` 哈希未变 |
| `sda2` | 27.5 GiB | HFS+ `Hackintosh HD` | macOS 10.8.5（保留，未挂载） |
| `sda3` | 619.9 MiB | HFS+ `Recovery HD` | macOS Recovery |
| `sda4` | 512 MiB | vfat `ESP` | **空**；保留 |
| `sda5` | 32 GiB | ext4 `/` | Debian 根；可选层并清理后约 20 GiB 已用、约 10 GiB 可用 |
| `sda6` | 4 GiB | vfat | **空**；保留 |
| `sda7` | 156.3 GiB | btrfs `CACHY` | **空**；保留，未回收 |
| `sda8` | 12.8 GiB | swap | swap |

- 安装时使用了 p5 32 GiB `/` + p8 swap；入库时的 220.7 GB exFAT `Linux` 被拆成
  p4–p8，但 p4/p6/p7 未使用，**不要在没有确认的情况下回收**。
- SSD：APPLE SSD **SM256C**，SATA；macOS 报告 `SMART Verified`；Debian
  `smartctl -H` 为 **PASSED**。
- `/tmp` 已重定向到 `/var/tmp`（`findmnt /tmp` = `/dev/sda5[/var/tmp]` ext4），
  重启后 `tmp.mount` active；部署克隆已清理。
- EFI 引导：`debian`（当前，shim/GRUB）+ `Mac OS X`；`EFI/APPLE` 下只有
  `Firmware.scap`，没有 `MBA41*.scap`。

## 2. 显示与 GPU

| 项 | 值 |
|---|---|
| GPU | Intel **HD Graphics 3000**（Sandy Bridge），`8086:0116` |
| 显存 | 384 MB（共享系统内存，macOS 报告） |
| 屏幕 | 13.3" LCD，**1440×900**，eDP-1 |
| Linux 驱动 | **`i915` + `modesetting`**（实测绑定） |
| Linux 3D | Mesa 25.0.7；`glxinfo -B`：Intel HD Graphics 3000 (SNB GT2)，OpenGL 3.3，direct rendering |
| 用户渲染权限 | `owner` 已加入 `render`；`/dev/dri/renderD128` 为 `root:render 0660`；当前 GUI 会话需重新登录 |
| Linux VA-API | `i965` driver 2.4.1；`vainfo` 可列出 H.264/MPEG2/VC1 解码与 H.264 编码入口 |
| Linux 背光 | **`acpi_video0`** 0–15 |

**首轮实测**：`xrandr` 当前 1440×900；`vainfo` 默认先尝试 iHD（本机初始化失败），
随后回退 i965 成功，因此默认环境也能工作；需要的话可显式设置
`LIBVA_DRIVER_NAME=i965`。`brightnessctl -d acpi_video0 set 10/15` 在 root 下
验证可调；普通用户直接写 sysfs 会 permission denied，F1/F2 热键与 udev
权限规则尚未单独验收。

**风险/未测**：外接 Mini DisplayPort/Thunderbolt 显示、WebGL 具体场景、
长时间视频硬解、HDMI 音频尚未单独验收。

## 3. 存储

| 项 | 值 |
|---|---|
| 型号 | APPLE SSD **SM256C**（SATA） |
| 容量 | 251 GB（标称 256 GB） |
| SMART | macOS Verified；Debian `smartctl -H` **PASSED** |
| Debian 根 | 32 GiB ext4，验收后 5.5 GiB 已用、25 GiB 可用 |
| Linux swap | 12.8 GiB（`sda8`） |
| 保留空分区 | `sda4` 512 MiB、`sda6` 4 GiB、`sda7` 156.3 GiB |

SSD 控制器固件不可从 macOS 用户态提取。根分区 32 GiB 对基线和一般应用可用，
但 4 GB 内存 + 可选层（Wine/游戏/字体/壁纸）下应关注余量；`sda7` 是否复用需确认。

## 4. Wi-Fi

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM43224**（PCI `14e4:4353`；macOS 报 `0x14E4, 0xE9`） |
| macOS 驱动 / 固件 | `AirPort_Brcm4331`；Broadcom BCM43xx `5.106.98.100.17` |
| Linux 驱动 | **`broadcom-sta-dkms`（`wl`）6.30.223.271-26**；2026-12-20 起取代 `brcmsmac` |
| Linux 固件 | `wl` 驱动内置 Broadcom 二进制；不再使用 `brcm/bcm43xx-*.fw` |
| 当前连接 | 5 GHz 信道 149（5745 MHz）；`wl` 链路 300 Mbit/s，信号约 -43 dBm；接口 `wlp2s0` |

**首轮实测（brcmsmac）**：

- 接口 `wlp2s0b1`，5 GHz 已连接；省电 off；无 rfkill 阻塞。
- 上一启动周期完成约 226 MB 的 apt 下载与 CLI 47.8 MB 下载，无断连；
  但 2026-12-20 安装 1.8 GiB 可选层时，持续负载下 RX 降到 6.5 Mbit/s、
  LAN 约 0.2 MB/s（50 MiB 超过 120 秒）。4,2 历史上有
  `sendampdu`/`No fifo space` 告警与降速报告；本轮确认降速可复现。

**2026-12-20 切换 `wl` 后实测**：

- 安装 `broadcom-sta-dkms 6.30.223.271-26`（trixie `non-free`），DKMS 构建
  `wl.ko`；5 GHz 信道 149，链路 300 Mbit/s，信号约 -43 dBm。
- 50 MiB 传输 3 秒，1.8 GiB 资产传输 90 秒；`lsmod` 仅 `wl`、无 `brcmsmac`。
- `brcmsmac` / `bcma` / `b43` / `b43legacy` / `b44` / `brcm80211` / `ssb`
  已 blacklist；`/etc/apt/sources.list.d/99-broadcom-wl.list` 保留 non-free 源。
  不要同时加载 `wl` 与 `brcmsmac`；5,1 / 3,1 仍使用 `brcmsmac`。
- 运行时已验证；**尚未重启验证开机自动加载**。不要直接搬 macOS 的
  `IO80211Family` 固件给 Linux。

## 5. 蓝牙

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM20702A1**（`05ac:821f`） |
| 总线 | USB；`BRCM20702 Hub`（`0a5c:4500`）下 |
| macOS 固件 | `v156 c5917`；Bluetooth 4.1.7f4 |
| Linux 驱动 | `btusb` + `btbcm`；`hci0` UP/RUNNING；HCI 4.0 |
| Linux 固件 | **不需要 `.hcd`**；macOS `20702_821F.dfu` 仅备份 |

首轮实测：`bluetooth` service active；`hci0` 名称 `mb-air-19`，UP/RUNNING；
`/usr/sbin/rfkill list` 无阻塞；5 秒扫描**未发现设备**。实际配对/连接及蓝牙
音频尚未测试。`.dfu` 不是 Linux 的 `.hcd`，不要改名混用。

## 6. 音频

| 项 | 值 |
|---|---|
| Codec | Cirrus Logic **CS4206**（`0x10134206`，revision `0x100302`） |
| Codec SSID | **`0x106b:0x5b00`** |
| HDA 控制器 | Intel PCH `8086:1c20` |
| layout-id | **91**（`0x5b`；`AppleHDA.kext/layout91.xml`） |
| Linux 驱动 | `snd_hda_codec_cirrus`（内核原生，无 DKMS） |
| Linux quirk | **`CS420X_MBA42`**，自动命中 `SND_PCI_QUIRK(0x106b, 0x5b00)`；不要写 `model=mbp55` |
| 已确认 pin | 0x0b speaker `0x90100120`；0x0d mic `0x90a00110`（与内核 MBA42 表一致） |
| 接口 | 内置扬声器、组合耳机/外接麦克风、内置麦克风、HDMI/DP |

**首轮实测**：

- `dmesg`：CS4206 autoconfig，`line_outs=1 (0xb) type:speaker`、
  `hp_outs=1 (0x9)`、`Mic=0xd`。
- `aplay -l`：CS4206 Analog + 3 个 HDMI；混音器有 Master / Speaker / Headphone /
  PCM / Capture / Mic Boost / IEC958 / Auto-Mute Mode。
- 880 Hz 测试音经 `plughw:0,0` 播放，同时 `plughw:0,0` 录音；在音频有效窗口内
  麦克风信号中 880 Hz Goertzel 能量显著上升、播放前后回落，说明链路有响应。
- **待确认**：录音电平较低，内置扬声器实际音量/音质需要人工听感确认；
  耳机、耳机麦克风、HDMI/DP 音频尚未测。

## 7. 摄像头

| 项 | 值 |
|---|---|
| 设备 | FaceTime Camera (Built-in)，USB **`05ac:850a`** |
| 类别 | UVC；macOS 报 `UVC Camera VendorID_1452 ProductID_34058` |
| Linux 驱动 | `uvcvideo`；`/dev/video0`（采集）+ `/dev/video1` |
| 格式 | **仅 YUYV 4:2:2**（无 MJPG），最大 640×480 |
| 固件 | 在设备内；磁盘无独立固件 |
| 注意 | 与 3,1 的 `05ac:850a` 相同；**不要装 `facetimehd`** |

**首轮实测**：`v4l2-ctl --list-devices` 识别 FaceTime Camera；以 640×480 YUYV
连续抓取 5 帧成功（3,072,000 B），每帧亮度统计非空、非全黑；末帧亮度上升，
表现为自动曝光。`guvcview` 已安装，便于人工预览。

## 8. 键盘 / 触控板

| 项 | 值 |
|---|---|
| 设备 | Apple Internal Keyboard / Trackpad，USB **`05ac:024c`**，版本 2.09 |
| Linux 键盘 | `hid_apple` / `usbhid`；keyd 日志确认匹配 Apple Internal Keyboard |
| Linux 触控板 | `bcm5974`；libinput |
| 键盘背光 | `smc::kbd_backlight` 0–255；root `brightnessctl` 实测 0→128→0 |
| 触控板 | tap-to-click、自然滚动已启用；三指手势待人工确认 |
| 键盘映射 | keyd：F9–F11 音量、左 Command→Ctrl、CapsLock→中英文切换组合；xbindkeys：F3 rofi、F4 Podium |

**首轮实测**：keyd service active，日志显示
`DEVICE: match 05ac:024c:21458be1 (Apple Inc. Apple Internal Keyboard / Trackpad)`；
排除的是 `0000:0006:bdb72f48 (Video Bus)`。xbindkeys 运行中，XTest 按 F3
成功启动 `rofi -show window`；Podium 二进制存在且 service 运行中。
F4 → Podium、F9–F11、左 Command、CapsLock 中文切换及三指手势待人工按键验收。

## 9. 电源 / 电池 / 风扇 / 睡眠

| 项 | 值 |
|---|---|
| 电池 | SMP **bq20z451**；设计 6700 mAh / 满充 4816 mAh；**473 循环** |
| 电池健康 | upower：满充 36.12 Wh / 设计 50.25 Wh，**capacity 71.88%**；macOS Service Battery |
| 采集/验收时 | 充电中（AC）；约 87%（验收后）；温度约 25–29 °C |
| 风扇 | applesmc；mbpfan active；实测约 **2001 RPM**（min 2000 / max 6500） |
| 温度 | 验证时 CPU 约 **67 °C**（Package/Core 0），非满载；随负载/充电变化 |
| Linux 睡眠 | S3 deep：logind 合盖 suspend、`SuspendState=mem`、`MemorySleepMode=deep`；`mem_sleep` = `s2idle [deep]` |
| TLP | 1.8.0 active；AC performance / BAT schedutil；Wi-Fi 省电 off |
| 其他 | `nm-applet` 延迟启动；`fstrim.timer` active；无 failed unit |

**未完成**：尚未实际执行 S3 挂起/唤醒或长睡眠；4,2 历史上有“合盖后显示不灭”
报告，首次测试应看系统是否进入 suspend、屏幕是否熄灭、Wi-Fi/蓝牙/音频/
触控板是否恢复。电池健康约 72%，建议做真实续航测试并评估换电池。

## 10. 端口与扩展

- 2 × USB 2.0、1 × Thunderbolt / Mini DisplayPort、1 × SDXC 卡槽
- MagSafe 1、3.5 mm 耳机/麦克风组合口
- Wi-Fi 802.11 a/b/g/n、Bluetooth 4.0（BCM20702A1）
- 无内置 RJ45；无 FireWire

## 11. 约束与风险

1. **不要重排整盘**：macOS（`sda2`）、Recovery（`sda3`）、Apple ESP（`sda1`）保留；
   Debian 当前使用 `sda5` 根 + `sda8` swap；`sda4`/`sda6`/`sda7` 为空，回收前需确认。
2. **不要格式化 Apple ESP**：`Firmware.scap` 哈希 `ee783355…` 未变；
   Debian 只新增了 `EFI/debian`/`EFI/BOOT`。
3. **内存 4 GB 不可升级**：已装 zram-tools（lz4、50%）+ earlyoom；不要套用 8 GB 的余量判断。
4. **音频需要人工听感**：专用 `CS420X_MBA42` 已在；不要写 `model=mbp55`；
   麦克风 880 Hz 链路有响应，但音量和外设音频仍待测。
5. **Wi-Fi 已切到 `wl`**：`brcmsmac` 在负载下约 0.2 MB/s；现用
   `broadcom-sta-dkms`，5 GHz 300 Mbit/s，blacklist 已生效。5,1/3,1 仍用 `brcmsmac`；
   下次重启验证 `wl` 自动加载。
6. **电池已老化**：`capacity 71.88%`；不要把“电池耐用”作为验收前提。
7. **4,2 合盖历史问题**：S3 配置已有，实际挂起/显示状态必须实测。
8. **背光普通用户权限**：屏幕/键盘背光当前 root 可调；F1/F2/F5/F6 热键与 udev
   权限规则未在本轮加入。
9. **可选层已装**：root 32 GiB，清理后余约 10 GiB；如后续迁移 `/home` 或增装，
   先确认容量方案，不要擅自回收空的 `sda4`/`sda6`/`sda7`。
