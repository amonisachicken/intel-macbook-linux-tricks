# MacBookAir5,1 兼容性与已知坑

> **状态：2026-12-17 已安装并完成首轮验收。** CachyOS 7.3.7-2-cachyos（LTS 6.18.66 也已安装）、
> Pantheon Wayland、LightDM；用户已登录图形会话。`bootstrap.sh --desktop pantheon --power ppd --keyd`
> 全部完成，`verify.sh --model macbookair5-1` 在 NTP 同步后**没有 FAIL / WARN**。
> 本机：MacBook Air (11-inch, Mid 2012)，macOS 10.8.5 仍保留，Boot ROM `429.0.0`，
> SMC `2.4f19`，无 T1/T2。
>
> 标 ✅ 为本次实测，⚠️ 为已知问题/待观察，❓ 为尚未测。

## 1. 总表（2026-12-17 实测）

| 部件 | 状态 | 驱动 / 组件 | 说明 |
|---|---|---|---|
| CPU / 调度 | ✅ | `intel_pstate` / schedutil | i5-3317U，Ivy Bridge 双核 |
| 核显 | ✅ | `i915` | Intel HD 4000；Pantheon Wayland 会话正常 |
| 屏幕 / 亮度 | ✅ / ❓ | `i915` backlight | 1366×768；物理亮度键未测 |
| 存储 | ✅ | `ahci` | Samsung 512 GB **SATA** SSD；无 t302/NVMe |
| Wi-Fi（BCM43224） | ✅ | **`wl`（broadcom-wl-dkms 6.30.223.271-50）** | `14e4:4353`；`wlan0` 已连接 Home_5G（5 GHz / 5745 MHz） |
| 蓝牙（BCM20702A1） | ✅ | `btusb` | USB `05ac:821f`；`hci0`，扫描到 BLE 设备；不需要 `.hcd` |
| 音频（CS4206） | ✅ | 主线 `snd-hda-codec-cs420x` | layout-id 85，SSID `106b:5500`；440 Hz 回环通过 |
| 键盘 / 触控板 | ✅ | USB HID + `hid_apple` / `bcm5974` | **不是** applespi/SPI |
| 摄像头 | ✅ | `uvcvideo` + `pantheon-camera-v4l2` | UVC `05ac:8510`；mmap 抓帧成功，rw 失败 |
| 电池 / 温度 | ✅ | `applesmc` | 循环 55，容量 78.66%，满充 29.89 Wh / 设计 38 Wh |
| 风扇 | ✅ | `mbpfan` / SMC | `mbpfan` active，fan1 约 2281 RPM |
| 输入法 | ✅ / ⚠️ | `fcitx5` | Pantheon 会话中已运行；`ibus` 仍安装（可移除） |
| Vulkan / 水果忍者 | ⚠️ | — | HD 4000 Vulkan 不完整；**按用户要求不安装 Fruit Ninja** |
| 睡眠 | ✅ deep S3 长睡眠 / s2idle 研究 | `deep`（S3） | deep：合盖 3h32m42s，唤醒后设备/Wi-Fi/桌面恢复；s2idle：4m44s（AC）；S3 电量数据异常，未作功耗结论 |
| 雷电 1 | ❓ 未测 | `thunderbolt` | 控制器固件 23.4；无外设测试 |
| 环境光传感器 | — | — | 无独立固件；亮度一般手动 |
| 以太网 / SD | — | — | 11" 款无内置以太网、无 SD 卡槽；当前用 USB AX88179B |
| T1 / T2 | — | — | 无 T2，标准 Linux 栈 |

## 2. 已知坑与处理

### 2.1 Wi-Fi：CachyOS/chwd 实际选择 `wl`，不是 brcmsmac

- 本机 PCI `14e4:4353` = **BCM43224**。CachyOS 安装器/chwd 安装的是
  **`broadcom-wl-dkms` 6.30.223.271-50**（`wl`），并写入
  `/etc/modprobe.d/01-chwd-net-blacklist.conf`，把 `brcmsmac`/`bcma`/`b43`/`ssb` 禁用。
- `lspci -nnk -d 14e4:4353` 显示 `Kernel driver in use: wl`；`iw dev` 有 `wlan0`，
  `nmcli device wifi list` 可看到 `Home_5G` 等 AP。已在 Pantheon/NetworkManager 中连接
  **Home_5G（5 GHz / 5745 MHz）**；s2idle 与 deep 长睡眠唤醒后连接均自动恢复。
- 主线方案本可以是 `bcma` + `brcmsmac` + `linux-firmware` 的
  `bcm43xx-0.fw` / `bcm43xx_hdr-0.fw`，但它们目前被黑名单禁用。**不要在没有重新验证的
  情况下卸掉 broadcom-wl 或删除黑名单**；如果以后要切回主线，先准备好有线/恢复路径，
  再移除黑名单并单独测试 2.4/5 GHz、睡眠恢复和吞吐。
- `wl` 是树外模块（`updates/dkms/wl.ko`），内核升级后依赖 DKMS 重编；升级内核后先看
  `dkms status` / `modinfo -n wl`。当前已为 7.3.7-2-cachyos 与 6.18.66-2-cachyos-lts 编译。
- 不要使用 macOS 的 `AirPortBrcm4331`/`AppleAirPortBrcm43224` kext 或任何 macOS Wi-Fi
  blob；它们不能给 Linux 用，也不是本机 `wl` 的固件来源。
- 验证：
  ```bash
  lspci -nnk -d 14e4:4353
  iw dev
  nmcli device wifi list
  dkms status
  dmesg | grep -iE 'wl:|BCM4353|brcm'
  ```
- 说明：我们用 `iw dev wlan0 scan` 手工扫过一次时，日志里出现过
  `ERROR @wl_cfg80211_get_tx_power`；`nmcli` 扫描正常。这不影响 driver 绑定，关联/吞吐待实测。

### 2.2 蓝牙：BCM20702A1 是 USB，macOS 只有 `.dfu`

- USB `05ac:821f`；`btusb` 识别为 `hci0`，`bluetoothctl` 可 `scan on` 并看到 BLE 设备。
- macOS 10.8.5 只有 `IOBluetoothUSBDFU.kext` 里的 `.dfu`（已随全量备份保存）；
  `.dfu` 是 macOS 的 DFU 镜像，**不是** Linux 的 `.hcd`，不要改名使用。
- 本次没有看到 `.hcd` 加载失败，**没有安装** `broadcom-bt-firmware`。若换内核后出现：
  ```bash
  dmesg | grep -iE 'bluetooth|btusb|hci0|firmware'
  ```
  且明确请求 `BCM20702A1-05ac-821f.hcd`，再补 `broadcom-bt-firmware`（AUR）。
- 不要套用 2016/2017 Pro 的 `8250_dw`/`hci_uart` 配置；本机不是 UART 蓝牙。

### 2.3 音频：CS4206，主线 CS420x

- Codec `0x10134206` = CS4206；SSID `0x106b5500`；layout-id 85。
- 实际使用主线 `snd-hda-codec-cs420x`；没有装 `snd-hda-macbookpro-dkms`、
  `macbook12-audio-driver` 或 `snd-hda-codec-cs8409`，也没有 out-of-tree 音频驱动。
- 2026-12-17 回环测试：`speaker-test -D plughw:CARD=PCH,DEV=0 -c2 -twav -l1 -t sine -f 440`
  播放 440 Hz；同时用内置麦 `arecord -D plughw:CARD=PCH,DEV=0 -f S16_LE -r 48000 -c1 -d4`
  录 4 秒。录音中 440 Hz 分量约 1014/32768（RMS 约 643/32768），`Master` 72%、
  `Capture` 100%——**扬声器 + 内置麦克风链路可用**。
- 耳机/麦克风组合口切换、外接耳机麦克风未做物理测试。
- 验证：
  ```bash
  dmesg | grep -iE 'snd_hda|cs420|codec'
  grep -h 'Codec:' /proc/asound/card*/codec#* 2>/dev/null
  amixer -c0 sget Master
  speaker-test -c2 -twav -l1
  ```
- `firmware/macos-only/applehda/layout85.xml` 与 `Platforms.xml` 只作 GPIO/路由排障参考，
  不要放进 `/lib/firmware`。目前没有已验证的 `model=` quirk 需要写。

### 2.4 键盘 / 触控板：USB，不是 SPI/applespi

- 本机 USB `05ac:0249`；键盘用 `hid_apple`，触控板用 `bcm5974`。Pantheon 会话已由该键鼠
  带起并正常使用，`verify.sh` 报 `Apple USB 键盘/触控板已识别（bcm5974）`。
- macOS 的 `AppleHSSPI`/`AppleUSBTopCase` 不代表 Linux 要用 applespi；不要加
  `spi_pxa2xx_*`、applespi 的 `modules-load.d` 或睡眠 hook。
- F1–F12 行为可调 `hid_apple` 的 `fnmode`（如需要）：
  ```bash
  echo 'options hid_apple fnmode=2' | sudo tee /etc/modprobe.d/hid_apple.conf
  ```
  不要写成 `options applespi fnmode=2`。触控板手势/三指拖拽在 Pantheon 里未逐项验收。

### 2.5 摄像头：UVC，mmap 必需，**不要装 facetimehd**

- USB UVC `05ac:8510`，`/dev/video0` 为主视频节点；`v4l2-ctl --list-devices` 显示
  `FaceTime HD Camera (Built-in)`。没有 `14e4:1570`（BCM1570），`facetimehd` 不适用。
- 实测（2026-12-17）：
  - `gst-launch v4l2src device=/dev/video0 io-mode=mmap ... jpegenc` 成功抓帧（640×480 与
    1280×720；设备支持 YUYV 最高 1280×720@10、MJPG 等）；
  - **`io-mode=rw` 失败**：`streaming stopped, reason not-negotiated (-4)`。因此
    `model.conf` 用 `CAMERA_IO_MODE="mmap"`，并已安装 `pantheon-camera-v4l2`（`IgnorePkg`
    已加入 `pantheon-camera`/`pantheon-camera-v4l2` 防更新覆盖）。
  - 测试帧在当前环境下偏暗（不是全黑，底部可见光源），成像质量/曝光需在明亮环境物理确认。
- Camera 应用：`pantheon-camera-v4l2`，设备 `/dev/video0`；环境变量写在
  `/etc/environment.d/90-macbook-camera.conf` 与用户级 `~/.config/environment.d/`；用户级
  `io.elementary.camera.desktop` 的 `Exec` 也带 `CAMERA_DEVICE`/`CAMERA_IO_MODE`。
- 本地修复留存：`/opt/macbook-revived/macbookair5-1/`（`reapply.sh`、`FIXES.md`、
  `cache/`）；更新后若官方 `pantheon-camera` 覆盖回来，按 `FIXES.md` 重放。
- 注意：GStreamer/Wine 启动时 Mesa 会打印
  `MESA-INTEL: warning: Ivy Bridge Vulkan support is incomplete`；这与摄像头功能无关。

### 2.6 存储与分区（安装后）

- 盘是 `SAMSUNG MZNTN512HDJH-00000`，**SATA**；Linux 用 `ahci`，不是 NVMe。
- `lsblk` 当前布局：`sda1` Apple EFI（200 MB）、`sda2` macOS 10.8.5（29.8 GB）、
  `sda3` Recovery（620 MB）、`sda4` 未挂载 vfat ESP（512 MB）、`sda5` Debian root（64 GB）、
  `sda6` swap（16 GB）、`sda7` **ESP2 `/boot`（4 GB，Limine）**、`sda8` CachyOS root（100 GB）、
  `sda9` CachyOS home（262 GB）。另有 `zram0` 7.7 GB。
- 当前 `BootCurrent=0001`（Limine），`efibootmgr` 里还保留 Debian、Mac OS X、Recovery 条目；
  本次没有改启动顺序，也没有擦除 Debian/macOS 分区。
- `/tmp` 已 bind 到 `/var/tmp`（sda8 btrfs），重启后实测生效。
- 本机没有 Apple NVMe/t302 控制器，不需要 `t302` 固件；macOS 仍可用（未在本次启动验证）。

### 2.7 睡眠 / 雷电 / 风扇

- **s2idle 研究测试（2026-12-17，通过）**：运行时临时把 `/sys/power/mem_sleep` 设为
  `[s2idle] deep`，设 RTC wakealarm +300s 后 `systemctl suspend`。
  - `PM: suspend entry (s2idle)` 16:50:32 → `PM: suspend exit` 16:55:16，**4 分 44 秒**；
    设定唤醒时间 16:55:16，单次挂起、无重启（uptime 连续）。
  - 唤醒后：`wlan0` 自动回到 `Home_5G`（5 GHz）、LightDM 会话仍在、`hci0` 存在、
    音频 CS4206/HDMI、`/dev/video0`、`bcm5974`、`wl` 均正常；`systemctl --failed` 为空。
  - **测试时 AC 在线（充电中）**，电池 46%→50%，不能用于掉电/功率对比；
    要比较 s2idle 与 S3 的功耗需拔掉电源、稳定空闲后重测 ≥30–60 分钟。
  - `wakealarm` 被清空；原始记录见
    [`hardware/sleep-test-s2idle-2026-12-17.log`](hardware/sleep-test-s2idle-2026-12-17.log)。
- **deep S3 长睡眠（2026-12-17，通过）**：合盖 `Lid closed` 17:04:09 → 开盖 `Lid opened` 20:36:52，
  `PM: suspend entry (deep)` 17:04:10 → `PM: suspend exit` 20:36:52，共 **3 小时 32 分 42 秒**；
  单次挂起、无重启。唤醒后 LightDM/Pantheon、Wi-Fi、`hci0`、CS4206/HDMI 音频、`/dev/video0`、
  `bcm5974`、`wl` 均恢复，`systemctl --failed` 为空。
  **电量数据异常**：pre/post 都是 `ADP1_online=0`（status Discharging），但
  `charge_now` 2,814,000→3,033,000 µAh、capacity 57→61；日志中未见 AC 插拔事件。
  因此这次不能给出可信的 S3 耗电结论（可能是电量计校准，或测试期间曾接电）；需控电重测。
  原始记录见 [`hardware/sleep-test-deep-2026-12-17.log`](hardware/sleep-test-deep-2026-12-17.log)。
- **已切到/持久 deep S3**：运行时 `echo deep > /sys/power/mem_sleep`（当前 `[deep]`），
  `set-mem-sleep.sh deep` 写入 `/etc/default/limine` 与 `/boot/limine.conf`
  （`mem_sleep_default=deep`；已重启验证，当前 `/proc/cmdline` 含该参数）。
  `model.conf` 已设 `SLEEP_MODE="deep"`。
- 未安装任何 sleep hook（`SLEEP_HOOKS="0"`）；本机不需要 `brcmfmac`、`applespi` 或 T2 的 hook。
- 备注：现在是 wl + USB 蓝牙 + UVC，s2idle 与 deep 唤醒后外设均恢复，未观察到失联。
- 雷电 1 控制器固件 23.4；有 `thunderbolt` 内核栈但未接设备、未测热插拔/睡眠恢复。
- 风扇由 SMC 管理；`mbpfan` 已 `active`，`sensors` 可见 `fan1_input` 约 2281 RPM，
  温度约 51–71 °C（2026-12-17 采集）。曲线为项目默认 55/72/85 °C。

### 2.8 Vulkan 与 Wine 游戏（本机特别约束）

- 核显 Intel HD 4000（Gen 7）没有完整可用的 Vulkan：Mesa 在运行 GStreamer/Wine 时打印
  `Ivy Bridge Vulkan support is incomplete`。用户确认本机不安装**水果忍者**。
- `model.conf` 设：
  ```bash
  WINE_GAMES="pvz angrybirds angrybirds-seasons"
  ```
  `bootstrap.sh` 会把它们转成多个 `--game`；当前已装 `~/.wine-pvz`、`~/.wine-angrybirds`、
  `~/.wine-angrybirds-seasons`（另有 `~/.wine-win7games`），**不存在** `~/.wine-fruitninja`、
  `~/.local/bin/fruitninja` 或水果忍者菜单项。
- `install-wine-games.sh` 现在只在选中 `fruitninja` 时才安装 Vulkan 依赖；本机选择了三个
  非 Vulkan 游戏，因此不因水果忍者额外安装 `vulkan-intel`/`lib32-vulkan-*`。
- 其他 Wine 游戏只验证了前缀/启动器落盘，未在 Pantheon 当前会话里逐个启动试玩。
- 不要为了水果忍者强行装 Vulkan 包或改 Mesa 配置；用户已明确不需要。

### 2.9 输入法 / ibus

- `fcitx5` 已安装并在当前 Pantheon 会话中运行；拼音配置来自 `configs/fcitx5/`。
- `ibus` 仍安装（`ibus 1.5.35-1`），启动日志里出现过 `IBus Daemon` 启动失败；
  项目其它机型也有这个现象。若输入法切换异常，可：
  ```bash
  sudo pacman -Rns ibus
  ```
  然后在 Pantheon 里注销重登。当前 fcitx5 运行中，未观察到输入法阻塞。

### 2.10 老系统 macOS 10.8.5

- 10.8.5 是 Mountain Lion（2012），早已无安全更新；本次保留在 sda2，没有升级或擦除。
- 它在 10.11 之前，**没有 SIP**；`csrutil` 等命令不存在是正常的。
- 老系统没有 `/usr/share/firmware`、`/usr/standalone/firmware`；固件在
  `/System/Library/Extensions` kext、`/usr/standalone/i386` 与 ESP 中，详见
  [`firmware/README.md`](firmware/README.md)。

## 3. 已完成的验收清单

- [x] `lspci -nnk -d 14e4:4353` 使用 `wl`；`wlan0` 可扫描；无固件加载失败
- [x] `btusb` 识别 `hci0`；`bluetoothctl scan on` 可用；无需 `.hcd`
- [x] CS4206 声卡枚举；扬声器→内置麦 440 Hz 回环通过
- [x] `bcm5974` + USB HID 键鼠/触控板可用；未加载 applespi 配置
- [x] `/dev/video0` 出帧；mmap 成功、rw 失败；`pantheon-camera-v4l2` 已安装
- [x] `sensors`、`upower -i`、`mbpfan` 状态；fan1 约 2281 RPM；电池循环 55 / 容量 78.66%
- [x] `systemctl --failed` 为空；LightDM 运行，Pantheon Wayland 用户会话已登录
- [x] `verify.sh --model macbookair5-1`：**0 FAIL / 0 WARN**
- [x] `/tmp` 在磁盘；NTP 国内源 + 全局 DNS 生效
- [x] 三个 Wine 游戏 + 8 个 Win7 小游戏；**未安装水果忍者**
- [x] Wi-Fi 关联 `Home_5G`（5 GHz / 5745 MHz）
- [x] s2idle 研究测试通过（AC，4m44s）；deep S3 长睡眠通过（3h32m42s）；deep 已设为默认（Limine / 运行时）
- [ ] S3 长期功耗数据：本次 pre/post AC=0 但电量反而升高，需控电重测
- [ ] 耳机/麦克风组合口、雷电 1 外设、屏幕亮度键、触控板手势
- [ ] 从固件菜单切换启动 macOS 10.8.5 / Debian（本次未测）
