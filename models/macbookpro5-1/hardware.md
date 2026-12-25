# 硬件实测 — MacBookPro5,1

> macOS 采集：2026-12-22 21:07 CST（Asia/Shanghai）；SSH 到
> `owner@mb-pro-02.local`（`192.0.2.113`），macOS **10.5.8（9L31a）**，
> `scripts/macos/collect.sh` + 补充 `ioreg`/`system_profiler`/`diskutil`/`fdisk`。
> 原始数据在 `hardware/raw/`（含序列号/UUID/无线地址，已 `.gitignore`）。
> **2026-12-24 已在 Debian 13.8 下完成首轮实测**，见第 12 节；
> 前 11 节保留入库（macOS 10.5.8）时的实测与预判原文。

## 1. 整机

| 项 | 实测值 | 备注 |
|---|---|---|
| 型号 | MacBook Pro（15-inch, Late 2008） | `MacBookPro5,1`（A1286） |
| CPU | Intel Core 2 Duo **P8600** @ 2.40 GHz | 2 核 / 2 线程 / 3 MB L2 / 1067 MHz FSB；64-bit、VT-x、SSE4.1；无 AVX/SSE4.2（x86-64-v1） |
| 内存 | **2 GB**（2×1 GB DDR3 1067） | 2 个插槽；Apple 官方最大 4 GB，当前 Boot ROM 下非官方可到 **8 GB**（2×4 GB） |
| 固件 | Boot ROM **`MBP51.007E.B06`**，SMC **`1.33f8`** | 未刷写；EFI 中有对应 `MBP51_007E_06B_LOCKED.scap` |
| 原系统 | macOS **10.5.8（9L31a）** | 32-bit 内核；该机型最高可到 OS X El Capitan（10.11） |
| 用户 | `owner`（admin） | SSH 已启用；仅 `daemon`/`owner`/`nobody`/`root` |
| 引导 | 64-bit EFI；Apple ESP 200 MiB | 启动卷 macOS 仍 blessed；**混合 MBR**，Windows XP 分区在 MBR 中为活动分区 |
| 序列号 | `W890****M1G0`（已脱敏） | 完整值仅在 `raw/` 与本地转储 |

### 磁盘与分区（入库时）

```text
disk0  232.9 GiB  GUID_partition_scheme  Hitachi HTS543225L9SA02 (250 GB SATA HDD)
├── disk0s1  200.0 MiB   EFI            Apple ESP（无 EFI/BOOT、无第三方引导）
├── disk0s2  200.9 GiB   Apple_HFS      Macintosh HD（macOS 10.5.8；已用约 128 GiB，余约 73 GiB）
└── disk0s3   31.7 GiB   Microsoft Basic Data BOOTCAMP（NTFS；Windows XP Home Edition，已用约 18 GiB）
```

- **没有 Recovery HD 分区**；`diskutil list` 只有上述 3 个分区。
- `disk0s3` 在 macOS 中只读挂载于 `/Volumes/BOOTCAMP`；`boot.ini` 显示
  **Microsoft Windows XP Home Edition**，另有 AutoCAD 2010 等程序与约 2 GB `pagefile.sys`。
- `fdisk -d /dev/rdisk0` 显示 **混合 MBR**：保护项 `0xEE`、macOS `0xAF`、
  Windows `0x07`（活动 `*`）。分区改动必须同时维护 GPT 与 MBR，不能只改 GPT。
- 磁盘 SMART：macOS 报告 **Verified**；尚未用 `smartctl` 读取详细属性。
- 光驱：MATSHITA DVD-R UJ-868（SuperDrive）；Linux `/dev/sr0`（`root:cdrom 0660`），
  `owner` 已在 `cdrom` 组（2026-12-24 复核）；新装机用
  `scripts/debian/ensure-cdrom-group.sh --user <用户>`。
  Brasero/wodim 刻录还依赖 `@cdrom memlock 65536` KB；已由该脚本安装，详见
  [`docs/39`](../../docs/debian/39-macbookpro5-1-brasero-burn.md)。

## 2. 显示与 GPU

| 项 | 值 |
|---|---|
| 集成 GPU | NVIDIA **GeForce 9400M**（MCP79），`10de:0863`，256 MB 共享显存 |
| 独立 GPU | NVIDIA **GeForce 9600M GT**，`10de:0647`，256 MB 独立显存 |
| 当前显示 | 内置 Color LCD，**1440×900**，主显示接在 9400M 上 |
| 切换硬件 | ACPI 中存在 `GMUX` 设备，`gMux-version = 1.7.3` |
| macOS 驱动 | NVIDIA NV50 系列（NVDANV50HAL / NVDAResman / GeForce）；`GPUSwitch 2` |
| Linux 预期 | `nouveau`（9400M 为 NVAC/MCP79，9600M GT 为 NV96） |
| Linux 实测 | **未安装**；双 GPU、背光、有效切换均待验证 |

> 这是机型库里第一台 **NVIDIA 双 GPU** 机器。3,1 的 MCP89/320M 需要
> `nouveau.noaccel=1` + Xorg `AccelMethod none`，但 5,1 的 9400M/9600M GT 不能直接套用；
> 首次装机应先只验证 9400M 的 2D 点亮/背光，再决定是否需要软件渲染、nouveau 参数或
> 禁用独立 GPU。不要在没有实测前把 `noaccel=1` 写死为跨机型默认。
>
> `GMUX` 在 ACPI 中可见，但这不等于 Linux 的切显卡路径一定可用；gfxCardStatus 的
> SMC 切 GPU 路径也不是 Linux 驱动的现成方案。

## 3. 存储

| 项 | 值 |
|---|---|
| 型号 | Hitachi **HTS543225L9SA02**，250 GB，5400 RPM，SATA |
| macOS 根卷 | `disk0s2` 200.9 GiB HFS+，128 GiB 已用 / 73 GiB 可用 |
| Boot Camp | `disk0s3` 31.7 GiB NTFS，Windows XP Home Edition，18 GiB 已用 / 14 GiB 可用 |
| Linux | **未安装**；不能自动整盘安装 |
| SMART | macOS Verified；无 Debian `smartctl` 数据 |

- **盘是机械 HDD，不是 SSD**；换 2.5" SATA SSD 会显著改善系统响应。
- 现有可用空间分布在 macOS（73 GiB）和 Boot Camp（14 GiB）内部，没有空闲分区；
  需要先确认是否保留 Windows、是否缩小 macOS。
- HDD 控制器/电池电量计固件不可从 macOS 用户态提取。

## 4. Wi-Fi

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM4322**，PCI **`14e4:432b`**（macOS 报 `0x14E4, 0x8D`） |
| macOS 驱动 | `AppleAirPortBrcm4311.kext`（`AirPort_Brcm43xx` 3.6.7 / 367.91.22） |
| macOS 固件版本 | `Broadcom BCM43xx 1.0 (5.10.91.22)` |
| 当前连接 | `Home_5G`，5 GHz，信道 149 |
| Linux 驱动 | **未安装**；`brcmsmac` **不支持 BCM4322** |
| Linux 候选 | `broadcom-sta-dkms`（`wl`）或 `b43`（需 `b43/ucode16_mimo.fw` 等额外固件） |
| 转储可用性 | 10.5 的 `AppleAirPortBrcm4311`（3.6.7）不能直接被 `b43-fwcutter` 021 提取，报 unknown MD5；不要依赖它当现成 b43 固件 |

- 3,1/4,2/5,1 的 BCM43224（`14e4:4353`）走 `brcmsmac`，**5,1 不适用**。
- 这是 10.5 转储中新出现的 Wi-Fi 容器：`AppleAirPortBrcm4311`（3.7 MB）与 `AirPortAtheros`；
  4,2/5,1 的转储只有 Brcm43224/Brcm4331/Brcm4360/Atheros40。
- 建议：装机时优先用有线网（见 §10）完成安装，再在 `wl` 与 `b43` 之间实测；
  如走 `b43`，需要另外准备 Debian 可用的 b43 固件，不能直接拷 macOS 的 kext。

## 5. 蓝牙

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM2046B1**（Apple 蓝牙模块） |
| USB | `05ac:8213`，挂在 `0a5c:4500` **BRCM2046 Hub** 下 |
| macOS 驱动/固件 | Apple Bluetooth Software **2.1.10f2**；固件版本 180（368） |
| 已知配对 | `Leadsound-i20` 耳机、`AppleMagicMouse`（历史记录） |
| Linux 预期 | `btusb`；05ac:8213 需要 `BTUSB_RESET`（2009 年内核已有该 quirk） |
| Linux 固件 | macOS 10.5 转储中**没有** `IOBluetoothUSBDFU.kext` / `.dfu` / `.hcd`；预计由芯片 ROM 工作，不需从 macOS 搬固件，待实机验证 |

- 3,1/4,2/5,1 的 `.dfu` 转储中有 `2046_8213.dfu`；它不是 Linux 的 `.hcd`，
  本机 10.5 也没有这份 DFU。不要把 `.dfu` 改名使用。

## 6. 音频

| 项 | 值 |
|---|---|
| Codec | Realtek **ALC885**（`0x10ec0885`，revision `0x100103`） |
| Codec SSID | **`0x106b:4000`** |
| HDA 控制器 | NVIDIA MCP79 `10de:0ac0` |
| layout-id | **64**（`0x40`） |
| macOS 驱动 | AppleHDA **1.7.1**，`AppleHDAFunctionGroupALC885` |
| Linux 预期 | `snd_hda_codec_realtek`；内核按 SSID `0x106b:4000` 应用 **`ALC885_MB5`**（可显式 `model=mb5`） |
| 已知坑 | 内核注释明确提到 MBP5,1/5,2 的耳机 jack sense 不完美；耳机/耳麦要实测 |

- 这是机型库里第一台 **ALC885**，不能用 3,1/5,1 的 `model=mbp55` 或 4,2 的 CS4206 规则。
- 10.5 的 AppleHDA 把 layout 数据内嵌在 `AppleHDAPlatformDriver.kext/Contents/Info.plist`，
  `Contents/Resources` 下没有按 layout 编号的 `.xml.zlib`，所以本次 `applehda/` 为空；
  这是 10.5 的格式差异，不是解压失败。
- 端口：内置扬声器、耳机/外接麦克风组合口、内置麦克风、Line In、S/PDIF；需逐项验收。

## 7. 摄像头

| 项 | 值 |
|---|---|
| 设备 | **Built-in iSight**，USB **`05ac:8507`** |
| 类别 | USB 视频（UVC 复合设备，`bDeviceClass=239`） |
| Linux 预期 | `uvcvideo`；05ac:8507 不需要加载旧 iSight 固件（旧机型 05ac:8300 才需要） |
| 转储 | 本机没有 `AppleUSBVideoSupport.kext`；本机摄像头固件在设备内 |
| 实测 | 未安装 Linux；macOS 10.5 的 `system_profiler SPCameraDataType` 不输出 |

## 8. 键盘 / 触控板

| 项 | 值 |
|---|---|
| 设备 | **Apple Internal Keyboard / Trackpad**，USB **`05ac:0236`**，版本 0.77 |
| Linux 键盘 | `hid_apple`（待验证键位/背光） |
| Linux 触控板 | `bcm5974`（内核文档明确列出 MacBook Pro unibody 5 系列） |
| 键盘背光 | 预计 `smc::kbd_backlight`；macOS 有背光键盘，Linux 待验证 |
| IR | 内置 IR 接收器 USB `05ac:8242`（Linux 红外驱动，低优先级） |
| 键盘映射 | 尚未配置 keyd/xbindkeys |

## 9. 电源 / 电池 / 风扇 / 睡眠

| 项 | 实测值 |
|---|---|
| 电池型号 | SMP **bq20z951**，Firmware 002a |
| 设计容量 | **4600 mAh** |
| 满充容量 | **1019 mAh**（约 **22.2%**）；当前剩余 1008 mAh |
| 循环次数 | **106** |
| macOS 状态 | **Check Battery**；AC 连接、正在充电 |
| 充电状态 | 采集时 99%，电压约 12.4 V，充电电流约 382 mA |
| 风扇 | 尚未用 Linux `applesmc`/`mbpfan` 读取；macOS 有 SMC 风扇 |
| 睡眠 | 未安装；按项目默认应为 S3 deep，双 GPU 机器首次挂起/唤醒需重点实测 |

> 电池只有约 22% 设计容量，虽然循环数不高（106），但 macOS 已报 **Check Battery**。
> 先按插电使用规划，并实测实际续航；日常使用前建议校准或更换电池，不要以“可离电续航”为前提。
> 2 GB 内存 + 机械 HDD + 老化电池是三处明显的体验瓶颈。

## 10. 端口与扩展（按 PCI/USB 实测）

- 2 × USB 2.0（NVIDIA EHCI/OHCI 控制器）；内置 iSight、键盘/触控板、蓝牙、IR
- 1 × **FireWire 800**（LSI FW643，`11c1:5901`，800 Mb/s；Linux `firewire_ohci`）
- 1 × **Gigabit Ethernet**（NVIDIA MCP79，`10de:0ab0`；Linux `forcedeth`）
- 1 × Mini DisplayPort；MagSafe 1；3.5 mm 音频组合口
- ExpressCard/34 插槽（15" unibody 2008）；无 SDXC、无 Thunderbolt
- 802.11 a/b/g/n（BCM4322，2.4/5 GHz）；Bluetooth 2.1 + EDR（BCM2046B1）
- SuperDrive（MATSHITA UJ-868）

> 有线网卡可作为 Debian 安装期的稳定网络路径；Wi-Fi 的 `wl`/`b43` 选择放在装完系统后验证。

## 11. 约束与风险

1. **不要重排整盘/自动分区**：macOS、Apple ESP、Boot Camp Windows XP 都可能需要保留；
   而且当前是 **混合 MBR**，只改 GPT 会破坏 Windows 启动。
2. **Boot Camp 里有约 18 GiB 数据**：Windows XP Home + AutoCAD 2010；删/缩之前必须由发起人确认，
   并先备份。没有 Recovery HD。
3. **电池严重老化**：22.2% 容量、macOS Check Battery；先按插电使用规划，更换电池另议。
4. **2 GB 内存**：Debian XFCE + Chromium 会很紧；先装 zram/earlyoom，能升级到 8 GB 更好。
5. **双 NVIDIA GPU**：Linux 下首选 9400M 点亮的验证路径；3,1 的 `noaccel=1` 不是本机结论。
6. **BCM4322 不是 brcmsmac**：候选 `wl` 或 `b43`，且 `b43-fwcutter` 021 不能直接切本机 10.5 驱动。
7. **ALC885 用 `ALC885_MB5`（`model=mb5`）**：耳机 jack sense 有已知不完美；不要套 CS4206/`mbp55`。
8. **蓝牙 BCM2046B1** 需要复位 quirk；`2046_8213.dfu` 不是 Linux 的 `.hcd`。
9. **摄像头 05ac:8507** 是 UVC；不要装 `facetimehd`。
10. **HDD 5400 RPM**：可用但慢；SSD 升级是可选项，不是入库存档前提。

## 12. Debian 13.8 安装后实测（2026-12-24）

系统：Debian 13.8 (trixie)，kernel `6.12.117+deb13-amd64`，XFCE 4.20.2，LightDM；
用户 `owner`。详细安装/基线记录见
[`docs/34`](../../docs/debian/34-macbookpro5-1-baseline.md)。

### 12.1 磁盘（安装器实际结果）

```text
sda1  200 MiB   vfat    EFI            Apple ESP / /boot/efi（未格式化；Firmware.scap 未变）
sda2   29.3 GiB hfsplus Hackintosh HD  macOS 10.5.8 保留
sda3  619.9 MiB hfsplus Recovery HD
sda4    5.3 GiB swap
sda5  197.3 GiB ext4    /              约用 5.5 GiB
```

- **Windows XP / Boot Camp 分区已被移除**（安装时用户选择），混合 MBR 不再存在。
- EFI 引导项：`debian`（shimx64）+ `Mac OS X`。
- `EFI/APPLE/EXTENSIONS/Firmware.scap`：15,729,264 B，SHA256
  `ee783355…`（与安装前一致）。
- 机型专属 `EFI/APPLE/FIRMWARE/MBP51_007E_06B_LOCKED.scap` 在当前 ESP 中**已不存在**；
  仓库 `firmware/macos-only/` 有归档。
- `/tmp` 已 bind 到 `/var/tmp`（`findmnt /tmp` = `/dev/sda5[/var/tmp] ext4`）。

### 12.2 GPU / 背光

- `nouveau` 同时绑定两块 GPU：9400M（`10de:0863`，NVAC）、9600M GT（`10de:0647`，G96）。
- 桌面渲染在 **9400M**：`glxinfo -B` → `NVAC (0x863)`、Mesa 25.0.7、
  `direct rendering: Yes`、`Accelerated: yes`、Video memory 250 MB。
- 背光节点为 **`/sys/class/backlight/gmux_backlight`**（Apple GMUX 1.7.3），
  `max_brightness=77978`、当前 `16083`；nouveau 日志明确
  “Apple GMUX detected: not registering Nouveau backlight interface”。
- 未测：9600M GT 参与渲染/切换、VA-API/VDPAU。

### 12.3 Wi-Fi（BCM4322 → b43）

- `brcmsmac` 不支持 `14e4:432b`；首次启动 `b43` 报
  `b43/ucode16_mimo.fw` 缺失，未生成无线接口。
- 安装 `firmware-b43-installer 1:019-14`（从 USTC `contrib`）后：
  `b43-phy1: Loading firmware version 784.2`，`wlan0` 出现。
- `nmcli dev wifi list` 能看到 2.4G 与 5G，含 `Home_5G`（信道 149，信号 95）。
- **尚未关联**（无 PSK）；吞吐/断连待测。Wi-Fi 省电已由 NM 配置关闭。

### 12.4 音频（ALC889A / MB5）

- Codec：`Realtek ALC889A`，Vendor `0x10ec0885`，Subsystem `0x106b4000`，
  Revision `0x100103`；`/proc/asound/card0`。
- 已写 `/etc/modprobe.d/51-snd-hda-mb5.conf`：`options snd-hda-intel model=mb5`。
- 自动配置 pin：HP 0x14、Line In 0x18、Fixed Speaker 0x18/0x1a、
  Internal Mic 0x19、Ext Mic 0x1b、Line 0x15、SPDIF 0x1e/0x1f。
- 功能测试：`aplay` 880 Hz 时 `arecord` 从内置麦克风录音，
  RMS 由约 1.4k（静音）升到约 20k（播放），880 Hz Goertzel 能量升高约 6 个数量级；
  **扬声器 + 内置麦克风链路可用**。
- 未测：耳机、外接麦克风、Line In、S/PDIF；耳机 JACK sense 在 MB5 上已知不完美。

### 12.5 摄像头 / 输入

- iSight `05ac:8507`（UVC）：`/dev/video0`、`/dev/video1`；
  `v4l2-ctl --stream-mmap --stream-count=5` → 3,072,000 B（640×480 YUYV ×5），
  首 200,000 字节均值 99，非黑帧。
- 触控板 `bcm5974`：`libinput Tapping Enabled=1`、`NaturalScrolling Enabled=1`。
- keyd 2.5.0：`match 05ac:0236 ... (Apple, Inc. Apple Internal Keyboard / Trackpad)`，
  忽略 `bcm5974` 与 `applesmc` 设备；F9–F11/左 Command/CapsLock 映射已配置。
- 未测：物理按键、触控板手势。

### 12.6 风扇 / 温度 / 电池 / 存储

- applesmc 双风扇：Left 2001 RPM、Right 2001 RPM（min 2000 / max 6200）；
  mbpfan 2.4.0 active（58/74/86，polling 2）。
- 温度（AC、空闲）：`TC0P 56.5 °C`、`TG0D 69.5 °C`、`TTF0 65.0 °C`。
- **电池读数异常**：`charge_full=65,259,000 µAh`（设计 4,600,000 µAh）、
  `capacity=1419%`、upower `energy-full=714.586 Wh`；macOS 安装前为
  **1019/4600 mAh（约 22%）/ Check Battery**。
  结论：内核/电量计在这台机器上的换算不可信，**百分比与剩余时间不可用**；
  先按插电使用，必要时更换电池或做校准实验。
- HDD：`smartctl` **PASSED**，`Power_On_Hours 2228`，温度 26 °C，5400 rpm。
- zram0：859 MiB lz4 swap（50% 内存）；earlyoom active。

### 12.7 与预判的差异

| 项 | 入库预判 | 实测 |
|---|---|---|
| Wi-Fi | 候选 `wl` / `b43`，需另备固件 | **`b43` + Debian `firmware-b43-installer` 即可**，无需 `wl`/DKMS |
| GPU | 双 GPU 风险高，可能需 `noaccel` | `nouveau` 正常，9400M 直接渲染；**未用** `noaccel` |
| 背光 | 预计 `nv_backlight` | 实际 **`gmux_backlight`**（GMUX 接管） |
| 音频 | 预计 `model=mb5` | 已写 `model=mb5`，扬声器/内置麦克风链路通过 |
| 电池 | macOS 约 22% | Linux 电量计读数错乱；macOS 数值仍为参考 |
| 引导 | 混合 MBR + Boot Camp | 安装后 **Boot Camp 已删除**，纯 GPT + Apple ESP |
