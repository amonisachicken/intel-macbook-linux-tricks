# MacBookAir7,2 硬件实测

> 采集：2026-12-14，macOS 10.15.7 (19H2)；Linux 安装/复测：2026-12-15，CachyOS 7.3.8（**第一台，Mid 2017**）。
> 第二台（Early 2015）于 2026-12-18 在 CachyOS 7.3.9 下采集/安装；其 macOS 侧版本尚未确认，见 §0.1。
> 采集入口：`ssh cachyos@mb-pro-08.local`（原 macOS 用户为 `macos`；密码不入库）。
> macOS 原始数据在 `hardware/raw/`（被 `.gitignore` 忽略）；`hardware/summary.md` 是脚本摘要。
> 序列号/MAC 地址已脱敏；不要在本文件写入完整序列号、UUID 或密码。

## 0. 第一台（Mid 2017）机型识别

| 项目 | 值 |
|---|---|
| 机型标识 | `MacBookAir7,2` |
| 第一台显示名 | MacBook Air (13-inch, 2017) |
| 主板 `board-id` | `Mac-937CB26E2E02BB01` |
| macOS | 10.15.7 (19H2)，保留为维护系统（未升级） |
| Boot ROM / SMC | `182.0.0.0.0` / `2.27f2` |
| SIP / FileVault | SIP Enabled / FileVault Off |
| Linux | CachyOS 7.3.8-1-cachyos，LTS 6.18.67-1-cachyos-lts 回退 |

> `MacBookAir7,2` 同时用于 **Early 2015** 和 **Mid 2017** 两代（主板 ID 相同）。
> 第一台 CPU 是 1.8 GHz i5-5350U、8 GB，序列号年份码落在 2017 年，按 **2017 款**登记。
> 第二台见 §0.1。

## 0.1 第二台（Early 2015，2026-12-18 Linux 实测）

> 仅 Linux 侧勘察/安装；macOS 版本、SIP/FileVault 和全量固件待启动 macOS 后补采。
> 验收原始日志：[`verify`](hardware/verify-2026-12-18.log)、
> [`audio-loopback`](hardware/audio-loopback-2026-12-18.log)、
> [`camera-test`](hardware/camera-test-2026-12-18.log)。

| 项目 | 值 |
|---|---|
| 机型/主板 | `MacBookAir7,2` / `Mac-937CB26E2E02BB01`；无 T1/T2 |
| CPU / 内存 | Intel Core i5-5250U @ 1.60 GHz（2C/4T，Broadwell）/ 8 GB（`free` 7.7 GiB） |
| GPU / 屏幕 | Intel HD Graphics 6000，`i915` / 13" 1440×900，背光可调 |
| 存储 | **原装 Apple/Samsung SATA SSD 113 GiB**（`144d:a801`，AHCI）；非第一台的 WD SN570 |
| 磁盘布局 | `sda1` 200 MB Apple EFI（未动；含 `MBA71.fd` 与旧 `EFI/Microsoft` 残留）；`sda2` 50.3 GiB APFS macOS；`sda3` 4 GiB swap；`sda4` 4 GiB ESP /boot；`sda5` 54.5 GiB btrfs `CACHY_ROOT`（`@`、`@home` 等 subvol） |
| macOS | 分区与 NVRAM `Mac OS X`、Recovery OS 保留；版本/启动性未知；NVRAM 还残留 `Windows Boot Manager`（无 Windows 系统分区） |
| 固件 | Boot ROM `430.140.3.0.0`（2022-04-18），与第一台 `182.0.0.0.0` 不同；SMC 版本待 macOS 确认 |
| Wi-Fi | BCM4360 `14e4:43a0`；`broadcom-wl-dkms` + `wl`；2026-12-18 已连 `Home_5G`，5 GHz / 5745 MHz（`iw`） |
| 蓝牙 | BCM20702B0 USB `05ac:828f`；`hci0` 存在，可扫描（设备列表未留存） |
| 音频 | CS4208；主线 `snd-hda-codec-cs420x`；440 Hz 扬声器→内置麦回环通过（见上日志） |
| 摄像头 | BCM1570 `14e4:1570`；`facetimehd 0.7.2` + 5.60.0；`/dev/video0` 1280×720 YUYV 抓帧，Y 均值 120.9 / std 32.5 |
| 键盘/触控板 | USB `05ac:0291`；键盘 USB HID，触控板 `bcm5974`（不是 applespi/SPI） |
| 电池 | SMP `bq20z451`；2026-12-18 初测循环 **49**，满充 7496 / 设计 7200 mAh（读数约 104%，UPower energy-full 56.22 / 54 Wh）；AC 接入后充电正常 |
| 风扇 | `applesmc` 可见；`mbpfan` active |
| 睡眠 | deep；2026-12-18 合盖短测 4m47s 通过；2026-12-18 22:11:39 → 12-19 10:34:20 合盖长测 12h22m40s 通过，success=1；AC 断开、仅 WiFi 5 GHz；长测电量读数 78%→78%，唤醒后 WiFi/蓝牙/键鼠/摄像头/音频/LightDM/原会话恢复；长测 BMS 数值有延迟，不做精确功耗结论 |
| 其他 | Thunderbolt 2 控制器已加载；SD 读卡器 `05ac:8406`；无内置以太网，现有 USB AX88179 |

与第一台的关键差异是 CPU、SSD、BootROM、macOS 版本（待采）、磁盘布局。其余部件型号相同，
Linux 驱动路线沿用本文件第一台的结论。第二台 `verify.sh` 在 NTP 同步后为 0 FAIL / 0 WARN；
`bootstrap.sh` 返回 0。
7.3.9 启动日志中 `wl_pci_probe` 触发 `Unpatched return thunk in use` WARNING；`wl` 功能正常，
待观察是否需换 LTS 对比。2026-12-18 合盖 deep 短睡眠 4m47s 与长睡眠 12h22m40s 均通过，
日志见 [`hardware/sleep-test-2026-12-18.log`](hardware/sleep-test-2026-12-18.log)、
[`hardware/sleep-test-long-2026-12-18.log`](hardware/sleep-test-long-2026-12-18.log)。

## 1. 第一台部件总表

| 部件 | macOS 采集 | Linux 实测（2026-12-15） |
|---|---|---|
| CPU | Intel Core i5-5350U @ 1.80 GHz，2C/4T（Broadwell） | ✅ `intel_pstate`/schedutil，正常 |
| 内存 | 8 GB | zram 7.6 GiB + 16 GiB swap 分区 |
| GPU | Intel HD Graphics 6000，1536 MB | ✅ `i915` |
| 屏幕 | 13.3"，1440×900 | ✅ i915 backlight；HiDPI 需调缩放 |
| 存储 | **WD Blue SN570 500 GB NVMe**（后换，非 Apple 原装） | ✅ `nvme`，500 GB GPT |
| Wi-Fi | **Broadcom BCM4360** (`14e4:43a0`) | ✅ `wl` 已加载；**已连接 Home_5G（5 GHz / 5745 MHz）**，有线 AX88179B 也在 |
| 蓝牙 | **BCM20702B0**，USB `05ac:828f` | ✅ `btusb`，`hci0` 可扫描 |
| 音频 | **CS4208**，layout-id 126，codec SSID `0x106b7e00` | ✅ 主线驱动；扬声器→内置麦 440 Hz 回环通过 |
| 键盘/触控板 | `AppleHSSPI`（macOS 内部控制器） | ✅ **USB `05ac:0291` + `bcm5974`**（不是 applespi） |
| 摄像头 | **BCM1570** (`14e4:1570`) | ✅ `/dev/video0`，抓 1280×720 JPEG |
| 电池 | SMP，循环 66，Condition Normal，满充 6003 mAh | 健康度约 **85.0%**（charge_full 6077/7150 mAh；长睡眠后重算） |
| 风扇 | SMC | ✅ `mbpfan` active；`sensors` 可见 |
| 雷电 | Thunderbolt 2，控制器固件 27.2 | ❓ 未接设备、未测睡眠/热插拔 |
| 以太网 | 无内置；当前 USB **AX88179B** (`0b95:1790`) | ✅ 安装/维护用有线网 |
| T1/T2 | 无 | 非 T2 路线（标准 Linux 栈） |
| NFC | 无 NFC 用途；macOS 仍带 `nfrestore` | 不需要 |
| 环境光传感器 | macOS 有 | 一般不可用，手动亮度 |

## 2. 第一台逐项证据

### 2.1 Wi-Fi

macOS：

```
Card Type: AirPort Extreme  (0x14E4, 0x117)     ← 14e4:43a0 = BCM4360
Firmware Version: Broadcom BCM43xx 1.0 (7.77.111.1 AirPortDriverBrcmNIC-1615.2)
Supported PHY Modes: 802.11 a/b/g/n/ac
```

Linux：

```text
03:00.0 Network controller: Broadcom BCM4360 802.11ac Dual Band Wireless Network Adapter [14e4:43a0]
Kernel driver in use: wl
wlan0 ... UP / connected to Home_5G (5745 MHz)
nmcli device wifi list  → 能看到 Home (2.4G) 和 Home_5G (149) 等
```

- 安装的是 `broadcom-wl-dkms 6.30.223.271-50`；`linux-firmware` 没有 BCM4360 固件，
  `brcmfmac` 也不匹配该 PCI ID。**不能**把 macOS 的 `AirPortBrcmNIC` kext 搬给 Linux。
- `iw dev wlan0 scan` / `nmcli device wifi list` 已验证可扫描；TV/2.4G/5G AP 都可见。
- **已连接 `Home_5G`**：5745 MHz / ch149，5 GHz，IP 192.0.2.101；同时 USB 有线网
  （`Wired connection 1`，AX88179B）也保持连接。NetworkManager 使用 wpa_supplicant 后端，
  `rfkill` 未被 soft-block。
- 内核升级会触发 wl 的 DKMS 重编；保留 `linux-cachyos-lts 6.18.67` 作为回退。
- 2026-12-15 引导日志可见 `wl: loading out-of-tree module ... module verification failed`
  的 taint 提示（专有模块正常现象），不是加载失败。

### 2.2 蓝牙

```
Chipset: 20702B0
Transport: USB
Vendor ID: 0x05AC, Product ID: 0x828F
Firmware Version: v150 c9318
```

Linux：

```text
usb 1-3.3: Product: Bluetooth USB Host Controller   (05ac:828f)
Bluetooth: hci0: BCM: chip id 73 build 1126
Bluetooth: hci0: BCM: product 05ac:828f
Bluetooth: hci0: CachyOS
bluetoothctl scan on → 能看到附近设备
```

- 不需要 `8250_dw` / `hci_uart`（那是 2016/2017 Pro 的 UART 路径）。
- macOS 10.15 没有 `/usr/share/firmware/bluetooth/`；DFU 在
  `IOBluetoothUSBDFU.kext/Contents/Resources/20702_828F.dfu`，不是 Linux `.hcd`。
- 本次 `btusb` 直接工作，没有看到 `Direct firmware load failed`；本机未需要补 `.hcd`。
- 2023 年曾有 BCM20702B0 在 MacBook 上失效的回归（Bug 217651），后续内核已修复。

### 2.3 音频

```
Codec: Cirrus Logic CS4208
Subsystem Id: 0x106b7e00
HDA 控制器: pci8086,9ca0，PCI subsystem 8086:7270
layout-id = 126 (0x7e)
```

- 主线 `snd-hda-codec-cs420x` 枚举成功，存在 `Master` / `Speaker` / `Headphone` /
  `Capture` / `Internal Mic Boost` 等控件。`dmesg` 显示 autoconfig 把 0x12 当 Fixed Speaker、
  0x10 当 HP Out。
- **2026-12-15 回环测试**：在 `Master 63%`、`Speaker 100%` 下播放 440 Hz 双声道测试音，
  同时用 `card0` 内置麦录音 2 秒；录音中 440 Hz 分量显著（RMS 3902、440 Hz 幅度 5514，
  满量程 32768）。说明**扬声器输出 + 内置麦克风采集链路可用**。
- 本次**没有**安装 `macbook12-audio-driver`，也**没有**使用 `model=mba6`。
- 背景：2026-09 主线曾为 PCI 子系统 `8086:7270` 加 MBA7,2 的 CS4208 fixup，随后
  7.4-rc3 因回归 revert；本项目不依赖该补丁。若以后换内核后扬声器无声，再优先试
  `options snd-hda-codec-cs420x model=mba6`。不要装 A1534 的 `macbook12-audio-driver`。

### 2.4 键盘 / 触控板

macOS 侧（采集时）：

```
AppleHSSPIDevice: "Apple Internal Keyboard / Trackpad", Transport = SPI
SPI Serial = FM77...; idVendor = 0x05ac, idProduct = 0x0291
```

**Linux 实测（更正早先结论）**：

```text
lsusb: Bus 001 Device 003: 05ac:0291 Apple, Inc. Apple Internal Keyboard / Trackpad
usb 1-5: Apple Internal Keyboard / Trackpad
  interface 0/1: usbhid / hid_apple（键盘）
  interface 2:   bcm5974（触控板）
dmesg: applespi spi-APP000D:00: USB interface already enabled
/proc/bus/input/devices:
  Name="Apple Inc. Apple Internal Keyboard / Trackpad" Phys=usb-0000:00:14.0-5/input1
  Name="bcm5974" ...                                     Phys=usb-0000:00:14.0-5/input0
```

- **Linux 下本机内置键鼠走 USB，不是 SPI**：键盘是 USB HID + `hid_apple`，触控板是
  `bcm5974`。`applespi` 模块会加载但检测到 USB interface 已启用后退出，不提供输入设备。
- 不要照搬 MacBookPro14,1 的 `applespi`/`spi_pxa2xx`/`applespi-reset` 配置；
  `SLEEP_HOOKS=0`，model 目录里没有 SPI 的 `modules-load.d`。
- `verify.sh` 已改为同时识别 USB `bcm5974` 与 SPI `applespi` 两类机型。
- 若想使用 F1–F12，USB 键盘走 `hid_apple fnmode`（`modinfo hid_apple` 可见 `fnmode` 参数），
  不是 `applespi fnmode`。
- `keyd` 已安装并运行（左 Cmd→Ctrl，Caps/右 Cmd→Super）；`--keyd` 的配置已生效。

### 2.5 摄像头

```
FaceTime HD Camera
Model ID: Apple Camera VendorID_0x106B ProductID_0x1570
PCI: 14e4:1570 (BCM1570)
```

Linux：

```text
facetimehd module loaded
/dev/video0 (video group)
v4l2-ctl: YUYV/YVYU, 1280x720@30
gst-launch v4l2src io-mode=rw → /tmp/cam-test.jpg (JPEG, 1280x720, 198 KB; not black)
```

- 本机 macOS 10.15 的 `AppleCameraInterface.kext` 有实体二进制，`__DATA,ISP_FIRMWARE`
  段解出 **5.60.0**（1,417,220 字节，SHA256 `240ef2e9…4330`），与 14,1/10,1 同一份。
- `facetimehd-dkms 0.7.2` + `facetimehd-data` 已安装；`/dev/video0` 可用。
- 拍到的测试帧是 1280×720、非黑（平均亮度 0.426）。Camera 应用使用打过 v4l2src 补丁的
  `pantheon-camera-v4l2`，`CAMERA_IO_MODE=rw`。

### 2.6 存储 / 磁盘（装机后实测）

```text
WD Blue SN570 500GB SSD (第三方 NVMe，PCIe，固件 234110WD)
/dev/nvme0n1
  p1 200M   vfat   Apple EFI（保留，未格式化；仅 EFI/APPLE/CACHES）
  p2 44.1G  apfs   macOS 10.15.7（缩小后的维护系统）
  p3 16G    swap   swap 分区
  p4 56.3G  ntfs   数据盘 1（约 60 GB 十进制）
  p5 56.2G  ntfs   数据盘 2（约 60 GB 十进制）
  p6 4G     vfat   新建 ESP，挂 /boot（Limine）
  p7 90G    btrfs  CACHY_ROOT，挂 /（subvol @ 等；/tmp bind 到 /var/tmp）
  p8 199G   btrfs  CACHY_HOME，挂 /home
```

- 安装器最终布局是 **90 GB 根 + 199 GB home + 16 GB swap**（原计划 140/160）。
  当前 `/` 约 24 GB 已用、66 GB 可用；`/home` 约 6.5 GB 已用、191 GB 可用；
  `/boot` 约 303 MB 已用、3.7 GB 可用。
- 两块 NTFS 都是**纯数据盘**：`disk0s3`/`disk0s4`（现在是 p4/p5）里是 `BootCamp6.0.6136.zip`、
  `Users/windows`、`QQBrowser`、`office`、`qq`、`wechat`、影音/游戏等；两者都没有
  `Windows/`、`Program Files/`，不是可启动的 Windows 系统。
- **Apple SSD 已被换成 WD SN570**：无 Apple SSD 控制器、无 `t302` 固件可备份。
- `nvme0n1p1` 的 Apple ESP 仍是原样；Linux 使用 p6 的新 ESP，没动 p1。
- boot 分区里有 Limine 内核/initramfs 和约 60 个 snapper 快照条目；4 GB 目前够用。
- 16 GB swap 与 7.6 GB zram 并存；项目默认 zram-only，但这里保留 swap 不影响使用。

### 2.7 电池 / 电源

- 电池 `SMP`，芯片 `bq20z451`；macOS：循环 **66**，Condition **Normal**，满充 6003 mAh。
- Linux `upower`：长睡眠后 **85.0%** 健康度（charge_full 6077/7150 mAh）；macOS 的 6003/7150 mAh ≈84%，与之一致。
- 说明：早先看到的 89.1%（charge_full 6374 mAh）是能量计旧估值；重启/长睡眠后电量计重算为 6077 mAh。
- 8 GB 内存、无 T2、无独显；适合日常/开发，不适合重载编译。
- 项目默认 `power-profiles-daemon`，`bootstrap.sh --power ppd` 已执行。
- 无内置以太网；长期用 USB 网卡，睡眠后需确认 USB 网卡恢复。

### 2.8 雷电

```
Thunderbolt Bus:
  Device Name: MacBook Air
  Firmware Version: 27.2
  Link Speed: Up to 20 Gb/s x1
  Link Controller Firmware Version: 0.15.0
  Status: No device connected
```

- Thunderbolt 2（不是 TB3/USB4）；控制器固件 27.2 不在磁盘上，不能单独刷写。
- 尚无外设/热插拔/睡眠恢复实测；不要套用 TB3 的参数。

### 2.9 启动、系统与服务

- macOS 10.15.7 保留在 p2；Boot ROM `182.0.0.0.0`；没有升级到 Monterey。
- Limine 在 p6 的新 ESP，NVRAM 里仍有 macOS 条目。默认内核 `linux-cachyos 7.3.8`，
  LTS 为回退。`lightdm` / `graphical.target` 正常，Pantheon 登录界面已启动。
- 已安装/启用：`keyd`、`mbpfan`、`facetimehd`、`NetworkManager`、
  `systemd-timesyncd`、`systemd-resolved`、`power-profiles-daemon`、`bluetooth`。
- `bootstrap.sh` 已应用：USTC 源、NTP（`ntp.aliyun.com ntp.ntsc.ac.cn time.apple.com`）、
  固定 DNS `180.76.76.76/8.8.8.8`、`/tmp` bind 到 `/var/tmp`、Pantheon、字体/壁纸/
  Wine 游戏/PWA/星火商店等。`verify.sh` 复跑全部 PASS（NTP 在首轮刚开机时短暂未同步，
  数秒后同步成功）。
- `fcitx5` 配置已写入，`ibus` 仍安装；首次登录后若输入法切换异常，可按项目提示
  `sudo pacman -Rns ibus`。`Microsoft YaHei` 已注入，首次 `fc-list` 检查是时机问题，
  现在可识别。
- **深层短睡眠测试（2026-12-15，默认 deep）通过**：RTC wakealarm 后
  `systemctl suspend`，日志 `PM: suspend entry (deep)` 02:21:53 → `PM: suspend exit`
  02:22:43。唤醒后 `wlan0` 重新关联 `Home_5G`、USB 网卡重获 DHCP、蓝牙 powered、
  bcm5974 键盘触控板、facetimehd `/dev/video0`、CS4208 声卡都仍在；LightDM 会话恢复。
  deep 已写入 `model.conf` 的 `SLEEP_MODE`；`set-mem-sleep.sh deep` 已写入 Limine；02:33 已重启生效，`/proc/cmdline` 含 `mem_sleep_default=deep`，s2idle 不采用。

### 2.10 长睡眠测试（2026-12-15，deep）

- 条件：合盖；AC 未接（`ADP1 online=0`）；仅 WiFi（USB 网卡在 02:34:58 拔出）；蓝牙无配对设备；
  RTC wakealarm 清空、WoWLAN disabled、无 `WakeSystem=yes` timer；cmdline 已含 `mem_sleep_default=deep`。
- 时间：`Lid closed` **02:35:07** → `PM: suspend entry (deep)`；`Lid opened` **11:11:16** →
  `PM: suspend exit`。单次 suspend，无重启；持续时间 **8 小时 36 分 09 秒**（30,969 s）。
- 电池（临时 systemd-sleep hook，pre/post）：
  - `charge_now`: 6,002,000 → 5,853,000 µAh（满 6,077,000）= **98.77% → 96.31%**；
    掉电 **149 mAh / 2.45 个百分点**。
  - 电压 8.167 → 7.947 V；按满充 46.2 Wh 折算约 **-1.13 Wh**，8.6 h 平均约 **0.13 W**。
  - AC 全程未接；循环 66；满充容量未变（6077 mAh）。
- 唤醒后：`wlan0` 重连 `Home_5G`（5 GHz，新 DHCP 192.0.2.106）、蓝牙 powered、
  `bcm5974` 键盘/触控板、`facetimehd` `/dev/video0`、CS4208 声卡都在；无 failed unit；
  `verify.sh` 全部 PASS。测试用临时 hook 已删除。
- 原始前/后记录：[`hardware/sleep-test-2026-12-15.log`](hardware/sleep-test-2026-12-15.log)。

### 2.11 s2idle 研究短测（2026-12-15，未采用）

- 临时切换 `/sys/power/mem_sleep` 为 `s2idle`，RTC `+300s` 后 `systemctl suspend`；
  `PM: suspend entry (s2idle)` 11:18:32 → `PM: suspend exit` 11:23:07（4 分 35 秒，单次，无重启）。
- 功能：能正常唤醒；WiFi、蓝牙、键鼠、相机、音频均在；`systemctl --failed` 无失败。
  但用户会话有若干 GNOME/X11/xdg-desktop-portal 恢复相关告警（系统级无失败 unit）。
- **掉电数据不可用于功率比较**：pre 5,514,000 µAh / 7.537 V → post 5,633,000 µAh / 8.154 V，
  `charge_now` 反而 +119,000 µAh（+2.0 个百分点）；AC 全程 `ADP1 online=0`，没有充电。
  这是桌面高负载下电池电压被拉低、进入 s2idle/唤醒后电压与电量计恢复造成的瞬态；5 min 的真实
  s2idle 耗电远小于该跳变。
- 当前已恢复 `deep`；`SLEEP_MODE` 仍为 `deep`。原始记录：
  [`hardware/sleep-test-s2idle-2026-12-15.log`](hardware/sleep-test-s2idle-2026-12-15.log)。

## 3. 第一台下一步

见 [`compatibility.md`](compatibility.md) 的验收与剩余项。
