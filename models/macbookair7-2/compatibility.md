# MacBookAir7,2 兼容性与已知坑

> **第一台（Mid 2017）状态：2026-12-15 已安装并完成首轮验收。** CachyOS 7.3.8 + Pantheon，
> 内核 LTS 6.18.67 作为回退；Limine；`bootstrap.sh` 全套已应用。
> macOS 10.15.7 保留为维护系统（**未升级**），Boot ROM `182.0.0.0.0`，SMC `2.27f2`。
>
> **第二台（Early 2015）状态：2026-12-18 已安装 CachyOS 7.3.9 + Pantheon，`verify.sh` 0 FAIL / 0 WARN
> （NTP 同步后复跑）；Wi-Fi 5 GHz、CS4208 回环、FaceTime 抓帧、蓝牙扫描、mbpfan 与
> 4m47s 合盖 deep 短睡眠与 12h22m40s 合盖 deep 长睡眠均通过；macOS 启动/版本和固件待验，详见 §6。**
>
> 标 ✅ 为实测，⚠️ 为已通但待用户确认，❓ 为尚未测。

## 1. 第一台总表（2026-12-15 实测）

| 部件 | 状态 | 驱动 / 组件 | 说明 |
|---|---|---|---|
| CPU / 调度 | ✅ | `intel_pstate` / schedutil | Broadwell 双核 |
| 核显 | ✅ | `i915` + Mesa | 1440×900 |
| 屏幕 / 亮度 | ✅ | `i915` backlight | HiDPI 可调 |
| NVMe（WD SN570） | ✅ | `nvme` | 500 GB 后换盘 |
| Wi-Fi（BCM4360） | ✅ | **`broadcom-wl-dkms` → `wl`** | 已连接 `Home_5G`（5745 MHz / ch149，5 GHz）；USB 有线网也在 |
| 蓝牙（BCM20702B0） | ✅ | `btusb` | `hci0` 存在，扫描到设备 |
| 音频（CS4208） | ✅ | 主线 `snd-hda-codec-cs420x` | 440 Hz 扬声器→内置麦回环通过；无 out-of-tree 驱动 |
| 键盘 / 触控板 | ✅ | **USB `05ac:0291` + `bcm5974`** | **不是 applespi/SPI**；`applespi` 加载后自行退出 |
| 摄像头 | ✅ | `facetimehd-dkms 0.7.2` + 5.60.0 | `/dev/video0`，1280×720 JPEG |
| 电池 / 温度 | ✅ | `applesmc` | 健康度约 85.0%（长睡眠后重算；循环 66） |
| 风扇 | ✅ | `mbpfan` | 服务 active，`sensors` 可见 |
| 睡眠 | ✅（deep，已选定） | 当前/持久均为 deep | 短测 50 s + 长测 8h36m09s；长测掉电 2.45%/约 1.13 Wh/0.13 W；s2idle 5min 研究短测功能通过但掉电不可比；未装 sleep hook |
| 雷电 2 | ❓ | `thunderbolt` | 未接设备、未测热插拔/睡眠 |
| SD 读卡器 | ❓ | 内核 reader | 未测 |
| 环境光传感器 | ❌ | — | 手动亮度 |
| T1 / T2 | — | 无 | 按非 T2 路线 |

## 2. 已知坑与处理

### 2.1 Wi-Fi：BCM4360 必须用 broadcom-wl

- `14e4:43a0`，`brcmfmac` 不匹配，`linux-firmware` 也没有 4360 固件。
- 已装 `broadcom-wl-dkms 6.30.223.271-50`；`wl` 已加载并**已连接 `Home_5G`**
  （5745 MHz / ch149，5 GHz；IP 192.0.2.101），同时保留 USB 有线网
  （`Wired connection 1`，AX88179B）可用。
- 重新连接（如需要）：
  ```bash
  nmcli device wifi connect "Home_5G" password '<密码>'
  # 或者登录桌面后在网络菜单点选
  ```
- 内核升级会触发 `wl` DKMS 重编；`broadcom-wl-dkms` 的版本要跟上内核，否则先切
  `linux-cachyos-lts 6.18.67` 回退。
- 不要 blacklist `wl`，不要把 macOS 的 `AirPortBrcmNIC` kext 放进 `/lib/firmware`。
- 第二台（7.3.9）启动日志中 `wl_pci_probe` 触发过一次 `Unpatched return thunk in use` WARNING；
  `wl` 已加载，`Home_5G` 5745 MHz 连接和扫描正常。暂未见功能故障，列为观察项；可用
  `linux-cachyos-lts` 对照。
- 参考：[ArchWiki Broadcom wireless](https://wiki.archlinux.org/title/Broadcom_wireless)、
  [MacBookAir7,2 Linux notes](https://github.com/mrvictory1/macbookair72-linux)。

### 2.2 蓝牙：BCM20702B0 是 USB，不是 UART

- `05ac:828f`；`btusb` 已识别 `hci0`，`bluetoothctl scan on` 可扫到设备。
- 本机没有 `8250_dw` / `hci_uart` 需求；不要把 14,1/10,1 的 `apple-bluetooth.conf` 套过来。
- 暂不需要 `broadcom-bt-firmware`；未看到 `.hcd` 加载失败。若未来出现
  `Direct firmware load ... BCM20702A1-05ac-828f.hcd failed`，再补 AUR
  `broadcom-bt-firmware`。
- macOS 的 `20702_828F.dfu` 不是 Linux `.hcd`，不要把 `.dfu` 改名。
- 2023 年曾有 BCM20702B0 的 MacBook 回归（[Bug 217651](https://bugzilla.kernel.org/show_bug.cgi?id=217651)），
  后来修复；升级内核后若蓝牙消失，先查该方向。

### 2.3 音频：CS4208 当前主线可用

- `snd-hda-codec-cs420x` 已枚举，codec SSID `0x106b7e00`，layout-id 126；
  有 `Master` / `Speaker` / `Headphone` / `Capture` / `Internal Mic Boost` 控件。
- **实测**：`aplay` 播放 440 Hz 双声道测试音，同时用内置麦录音，录音中 440 Hz 分量明显；
  扬声器和内置麦克风链路工作。没有装 `macbook12-audio-driver`，没有使用 `model=mba6`。
- 背景：2026-09 主线曾为 PCI 子系统 `8086:7270` 加 MBA7,2 fixup，2026-11 在 7.4-rc3
  因回归被 revert。当前 7.3.8 实测可用，所以**不要**为它装 A1534 的 out-of-tree 驱动。
- 如果以后换内核出现“声卡在但没有声音”，再试：
  ```bash
  echo 'options snd-hda-codec-cs420x model=mba6' | sudo tee /etc/modprobe.d/80-cs4208.conf
  sudo reboot
  ```
  然后 `speaker-test -c2 -twav -l1`。仍不行再考虑本地 quirk/换内核。
- 不要在 CS4208 机型装 CS8409 的 `snd-hda-macbookpro-dkms-git`，也不要装
  `macbook12-audio-driver`（那是 12" A1534 的功放序列）。

### 2.4 键盘 / 触控板：USB `bcm5974`（更正）

**这是本机型最容易被误判的点**：macOS ioreg 里确实有 `AppleHSSPIDevice`，但 Linux 下：

```text
lsusb: 05ac:0291 Apple, Inc. Apple Internal Keyboard / Trackpad
  usbhid + hid_apple  → 键盘
  bcm5974             → 触控板
dmesg: applespi spi-APP000D:00: USB interface already enabled
```

- 所以本机**不是 SPI/applespi**。不要加 `spi_pxa2xx_platform` / `spi_pxa2xx_pci` 的强制加载，
  也不要装 `applespi-reset` 睡眠 hook（本机 `SLEEP_HOOKS=0`）。
- 不要因为网上同类 `MacBookAir7,2` 讨论而 blacklist applespi 来“修”键盘；问题不在它。
  若升级后键鼠失效，按 USB/bcm5974/hid_apple 方向排查，并先切 LTS 内核对比。
- 想用 F1–F12（而不是媒体键优先）：本机走 `hid_apple` 的 `fnmode`，例如：
  ```bash
  echo 'options hid_apple fnmode=2' | sudo tee /etc/modprobe.d/hid_apple.conf
  sudo mkinitcpio -P && sudo reboot
  ```
  不要照搬 `options applespi fnmode=2`。
- `keyd` 已启用（左 Cmd→Ctrl，Caps/右 Cmd→Super）；`verify.sh` 已能识别 bcm5974。

### 2.5 摄像头：BCM1570 已出图

- `facetimehd-dkms 0.7.2` + `facetimehd-data 5.1.5769-2` 已安装；固件来自本机
  `AppleCameraInterface.kext` 的 5.60.0（SHA256 `240ef2e9…4330`）。
- `/dev/video0` 支持 YUYV/YVYU 1280×720@30；GStreamer 通过 `v4l2src io-mode=rw` 抓到
  198 KB JPEG，画面非黑。桌面 Camera 使用打过 v4l2src 补丁的 `pantheon-camera-v4l2`
  （`CAMERA_IO_MODE=rw`）。
- 不要装 CS8409/CS4208 音频驱动；摄像头和音频是两颗不同的芯片。
- 当前 `/dev/video0` 权限：`crw-rw---- root:video`，用户 `cachyos` 已在 `video` 组。

### 2.6 风扇、电池、睡眠

- `mbpfan` 已安装且 active；`sensors` 可见 `Exhaust` 风扇与温度。
- 电池健康度约 **85.0%**（charge_full 6077/7150 mAh，长睡眠后重算）；循环 66（macOS 采集，Condition Normal）。
- 已选定 **deep** 并写入 `model.conf`；目标机已用 `set-mem-sleep.sh deep` 写入 Limine 默认 cmdline（`/etc/default/limine` 与 `/boot/limine.conf` 均含 `mem_sleep_default=deep`），**已重启生效**（02:33，`/proc/cmdline` 已含 `mem_sleep_default=deep`）。
- **2026-12-15 短睡眠：deep 通过。** 设 RTC wakealarm 后 `systemctl suspend`，
  日志显示 `PM: suspend entry (deep)` 02:21:53、`PM: suspend exit` 02:22:43
  （约 50 s 含唤醒耗时）。唤醒后：
  - `wlan0` 重新连接 `Home_5G`，IP 恢复；USB 网卡重获 DHCP；
  - 蓝牙 `hci0` 仍为 powered，`bcm5974` 键盘/触控板、`facetimehd` 相机、
    CS4208 声卡与 HDMI 均仍在；`/dev/video0` 恢复；
  - 无 `systemd` 失败 unit；LightDM/桌面会话恢复。
- **2026-12-15 长睡眠：deep 通过。** 合盖 **02:35:07 → 11:11:16**，单次 suspend、无重启，
  共 **8 小时 36 分 09 秒**；唤醒源 `Lid opened`。条件：AC 未接、仅 WiFi（USB 网卡在
  02:34:58 拔出）、蓝牙无配对设备、无 RTC/timer 唤醒源。
  - 电量 6,002,000 → 5,853,000 µAh（满 6,077,000）：**98.77% → 96.31%**，掉电 **149 mAh
    = 2.45 个百分点**；按满充约 46.2 Wh 折算约 **-1.13 Wh**，8.6 h 平均约 **0.13 W**。
  - 唤醒后 `wlan0` 重连 `Home_5G`（5 GHz，DHCP 192.0.2.106），蓝牙、`bcm5974`、
    `facetimehd`、CS4208、`/dev/video0` 均恢复；`verify.sh` 全 PASS；无 failed unit。
  - 原始 pre/post 记录：[`hardware/sleep-test-2026-12-15.log`](hardware/sleep-test-2026-12-15.log)。
- **2026-12-15 s2idle 研究短测（未采用）**：临时设 `s2idle`，RTC +300 s，`PM: suspend entry (s2idle)`
  11:18:32 → `PM: suspend exit` 11:23:07（4 分 35 秒，单次、无重启）。功能上可唤醒；WiFi、蓝牙、
  键鼠、相机、音频均在；系统 `--failed` 为空。用户会话有若干 GNOME/X11/xdg-desktop-portal
  恢复告警（系统级无失败 unit）。
  - **不能用于掉电/功率对比**：pre 为 5,514,000 µAh / 7.537 V，post 为 5,633,000 µAh / 8.154 V，
    `charge_now` 反升 119,000 µAh（+2.0 个百分点）；AC 全程 offline。这是桌面高负载下电压被拉低、
    进入 s2idle 后电压/电量计恢复的瞬态；5 min 的真实 s2idle 耗电远小于该跳变。
  - 若要得到可与其他机型对比的 s2idle 瓦数，需在稳定空闲/刚重启后测 ≥30–60 分钟。
  - 原始记录：[`hardware/sleep-test-s2idle-2026-12-15.log`](hardware/sleep-test-s2idle-2026-12-15.log)。
- 未安装 thunderbolt / brcmfmac / applespi 任何 sleep hook（`SLEEP_HOOKS=0`）。
  - `brcmfmac` hook 不适用（本机用 wl）。
  - `applespi` hook 不适用（本机键鼠是 USB bcm5974）。
  - Thunderbolt 2 的 sleep hook 也没有经过验证。
- **s2idle 不采用**。deep 在本机验证可用，`SLEEP_MODE="deep"` 已写入机型配置；
  s2idle 5 分钟功能短测已完成（能唤醒，掉电数据不可比），若要对比功率需更长时间/稳定空闲测试。

### 2.7 桌面 / 输入法

- Pantheon + LightDM 已安装；`graphical.target` 与 `lightdm.service` 正常，登录界面已启动。
- `fcitx5` 配置/自启/env 已写入，拼音用户词库已恢复；首次启动检查时提示过“未能读取当前输入法”
  和“系统仍安装 ibus”，这是无用户会话时的检查结果。登录后若切换异常，可执行
  `sudo pacman -Rns ibus` 后重新登录。
- Windows 字体已注入 151 个；`Microsoft YaHei` 在首次 `fc-list` 检查时因缓存时机误报，
  后续已能识别。
- Wine 游戏安装期间出现 `XDG_RUNTIME_DIR` 警告（root 安装没有桌面会话），相关前缀已生成；
  桌面登录后如某个游戏异常，再单独验证。

## 3. 第一台实际安装结果

| 分区 | 大小 | 用途 |
|---|---|---|
| `nvme0n1p1` | 200 MB | Apple EFI（原样保留） |
| `nvme0n1p2` | 44.1 GiB | macOS 10.15.7（未升级，维护系统） |
| `nvme0n1p3` | 16 GiB | swap |
| `nvme0n1p4` | 56.3 GiB | NTFS 数据盘 1（约 60 GB 十进制） |
| `nvme0n1p5` | 56.2 GiB | NTFS 数据盘 2 |
| `nvme0n1p6` | 4 GiB | 新 ESP，`/boot`（Limine） |
| `nvme0n1p7` | 90 GiB | btrfs `/`（`CACHY_ROOT`） |
| `nvme0n1p8` | 199 GiB | btrfs `/home`（`CACHY_HOME`） |

- 原计划 140 GB `/` + 160 GB `/home`，最终安装器产物是 **90 GB + 199 GB + 16 GB swap**。
  目前 `/` 约 24 GB 已用、66 GB 可用（含用户后装的 chatgpt/claude 桌面包与快照）；`/home` 约 6.5 GB 已用、191 GB 可用；
  `/boot` 约 303 MB 已用、3.7 GB 可用。空间足够，不需要现在重排。
- /boot 里已有约 60 个 snapper 快照条目；`/tmp` 已 bind 到 `/var/tmp`。
- Limine 默认 `linux-cachyos 7.3.8`，LTS 6.18.67 作为回退；NVRAM 里 macOS 条目仍在。
- 两块 NTFS 都是纯数据盘，不是 Windows 系统；不要误以为有 Boot Camp 可启动系统。
- 16 GB swap 与 zram 并存；项目默认是 zram-only。保留无碍，若要回收空间以后可再处理。

## 4. 第一台首轮验收结果（`verify.sh`）

```text
系统/模型            PASS
NTP（aliyun/ntsc/apple） PASS（首轮刚开机尚未同步，数秒后同步成功）
/tmp 在磁盘 btrfs     PASS
DNS 180.76.76.76 / 8.8.8.8 PASS
Wi-Fi wl + wlan0     PASS（Home_5G 5745 MHz 已连接）
蓝牙 hci0             PASS
CS4208 音频           PASS（另做了 440 Hz 回环）
键盘/触控板 bcm5974   PASS
风扇/mbpfan           PASS
电源 / mem_sleep deep PASS
摄像头 /dev/video0    PASS
固件加载错误          PASS
总体：没有致命项
```

- `lightdm` 在重启后 active；`keyd`、`mbpfan`、`bluetooth`、`NetworkManager`、
  `systemd-timesyncd`、`systemd-resolved`、`power-profiles-daemon` 均 active。
- 首轮 NTP 同步等待约 40 秒；之后复跑 `verify.sh` 无 WARN/FAIL。
- 2026-12-15 02:21 的 deep 短睡眠测试：Wi-Fi（5G）、蓝牙、键盘触控板、摄像头、
  音频、USB 网卡全部恢复；详见 §2.6。
- 2026-12-15 02:35–11:11 的 deep 长睡眠（8h36m09s）：掉电 2.45% / 149 mAh / 约 1.13 Wh
  （平均约 0.13 W）；唤醒后设备全部恢复；详见 §2.6。
- 2026-12-15 11:18 的 s2idle 5min 研究短测：功能正常，但因 pre 负载下电量计/电压跳变，掉电数据不可比；详见 §2.6。

## 5. 第一台仍未完成 / 建议下一步

- [ ] macOS 维护系统启动验证（按 Option 菜单）。
- [ ] Thunderbolt 2 外设与热插拔。
- [x] 睡眠模式已固定为 deep（`SLEEP_MODE="deep"`，Limine cmdline 已写入并重启生效）。
- [x] 长睡眠（8h36m09s）掉电与唤醒恢复已测（见 §2.6）。
- [x] s2idle 5min 研究短测（功能通过；掉电数据不可用；未采用）。
- [ ] 如需 F1–F12，配置 `hid_apple fnmode=2`。
- [ ] 如想回收 16 GB swap 或恢复原 140/160 分区方案，再单独处理（不建议现在动）。
- [x] Wi-Fi 关联（Home_5G 5 GHz）。
- [x] deep 短睡眠/唤醒（RTC 唤醒）与设备恢复。

## 6. 第二台（Early 2015，2026-12-18）

DMI 仍是 `MacBookAir7,2`，但 CPU 是 **i5-5250U 1.60 GHz**、SSD 是**原装 Apple/Samsung 128 GB
SATA**、Boot ROM 是 `430.140.3.0.0`；macOS APFS 分区保留（版本/启动性待确认），CachyOS 7.3.9 +
Pantheon，LTS 6.18.68 回退。磁盘布局和硬件摘要见 [`hardware.md`](hardware.md) §0.1，
安装状态见 [`README.md`](README.md) 的“第二台”。

- 2026-12-18 `bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 返回 0；LightDM +
- `verify.sh --model macbookair7-2`：**0 FAIL / 0 WARN**（NTP 同步后复跑），
  [日志](hardware/verify-2026-12-18.log)。
- Wi-Fi：`wl` + `broadcom-wl-dkms`；`Home_5G` 已连接，`iw dev wlan0 link` 显示 **5 GHz / 5745 MHz**。
- 音频：CS4208 主线驱动；440 Hz 扬声器→内置麦回环，窗口 RMS 13398.7、440 Hz 幅度 18912.6，
  [日志](hardware/audio-loopback-2026-12-18.log)。
- 摄像头：`facetimehd 0.7.2` + 5.60.0，`/dev/video0` 1280×720 YUYV 抓帧，Y 均值 120.9 / 标准差
  32.5，非黑帧，[日志](hardware/camera-test-2026-12-18.log)。
- 蓝牙：`hci0` 可扫描；风扇 `mbpfan` active；键盘/触控板 `bcm5974`；电池循环 49，UPower 读数健康度约
  104%（满充 7496 / 设计 7200 mAh，充电正常）。
- 2026-12-18 合盖 deep 短睡眠通过：Lid closed 22:01:53 → `PM: suspend entry (deep)` 22:01:54 →
  Lid opened 22:06:39 → `PM: suspend exit` 22:06:40，单次 4m47s（AC 未接、仅 WiFi 5 GHz）；
  `suspend_stats` success=1、所有失败计数为 0。唤醒后 `wlan0` 重连 Home_5G 5745 MHz
  （192.0.2.117），蓝牙控制器 powered，`/dev/video0`、`bcm5974`、CS4208、LightDM 与原图形
  会话均在。[原始 pre/post](hardware/sleep-test-2026-12-18.log)。
- 2026-12-18 22:11:39 → 2026-12-19 10:34:20 合盖 deep 长睡眠 **12h22m40s** 通过：单次 suspend、
  success=1、失败计数全 0；AC 未接、仅 WiFi 5 GHz；电量读数 78%→78%，`charge_now`
  5654→5648 mAh（-6 mAh；唤醒后 50 秒内又降到 5630 mAh，BMS 更新有延迟，不能据此做精确功耗评估）。
  唤醒后 WiFi 5745 MHz、蓝牙、`bcm5974`、`/dev/video0`、CS4208、LightDM/原会话和用户 portal 均恢复；
  [原始 pre/post](hardware/sleep-test-long-2026-12-18.log)。
  `wpa_supplicant bgscan` 提示和 lightdm-greeter 退出时的 `xdg-desktop-portal-gtk` 启动失败是暂时日志；
  当前用户 portal 服务 active，系统无 failed unit。
- 待验：macOS 启动、版本、SIP/FileVault 与本机全量固件；Thunderbolt 2 外设与 SD 卡读取。
- 7.3.9 启动日志中 `wl` 的 `Unpatched return thunk in use` WARNING 见 §2.1；Wi-Fi 关联正常。
