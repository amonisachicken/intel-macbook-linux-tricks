# 兼容性矩阵与已知坑 — MacBookPro13,2

> 针对 `MacBookPro13,2`（2016 13" Touch Bar，A1706，4× Thunderbolt 3）。
> 本机目前只有 macOS 10.14.6，**尚未安装 CachyOS**；下表是"社区已验证 + 同代硬件推断"，
> 标 ⏳ 的条目必须装机后按 §5 复测。主要参考：
> [Dunedan/mbp-2016-linux](https://github.com/Dunedan/mbp-2016-linux)、
> [bgausden 的 13,2 Ubuntu 26.04/7.3 runbook](https://gist.github.com/bgausden/c7f8a3737c1e52a260dfcdb1fb2e90b2)、
> [kernel bug 193121](https://bugzilla.kernel.org/show_bug.cgi?id=193121)。

## 1. 总表

| 部件 | 状态 | 驱动/组件 | 备注 |
|---|---|---|---|
| CPU / 调度 | ✅ 开箱 | `intel_pstate` / `schedutil` | 28 W 双核，注意散热 |
| 核显 | ✅ 开箱 | `i915` + Mesa | Iris 550，2560×1600 |
| 屏幕/亮度 | ✅ 开箱 | `i915` backlight | 闪屏时 `i915.enable_psr=0` ⏳ |
| NVMe | ✅ 开箱 | `nvme` | Apple S3X `106b:2003`；睡眠需禁 D3cold |
| Wi-Fi | ✅ 已实测 | `brcmfmac` + 板级 NVRAM | 5G 5745 MHz / -38 dBm / 400 Mbit/s；见 §2.1 |
| 蓝牙 | ✅ 开箱 | `8250_dw` + `hci_uart` | BCM20703A2；芯片 ROM，不要 `.hcd` |
| 音频 | ✅ DKMS 已装 | `snd_hda_macbookpro` | `speaker-test` 已执行；麦克风偏小；见 §2.3 |
| 键盘 | ✅ 可用 | `applespi` | **Esc/F1–F12 在 Touch Bar 上**，没有驱动就没有这些键 |
| 触控板 | ✅ 基本可用 | `applespi` + `libinput` | 无 Force Touch 压感 |
| Touch Bar | ✅ 驱动已加载 | `apple-ib-tb` | 虚拟 HID 已创建；亮灯/按键待目视；见 §2.2 |
| Touch ID | ❌ 不可用 | — | — |
| 摄像头 | ✅ 已实测 | `uvcvideo` | `/dev/video0` `/dev/video1`；见 §2.4 |
| 电池/温度 | ✅ 可用 | `applesmc` | 容量/温度/循环可读；无充电阈值 |
| 风扇 | ✅ 可用 | `applesmc` + `mbpfan` | **双风扇**；`config/mbpfan.conf` 55/72/85 |
| 睡眠 | ⚠️ s2idle 已设 | s2idle + NVMe D3cold + TB hook | `[s2idle]`、D3cold=0 已生效；resume 待实测；见 §2.5 |
| 雷电 3 | ✅ 基本可用 | `thunderbolt` + `bolt` | 双 Alpine Ridge；未接设备，睡眠 hook 已装 |
| 键盘背光 | ✅ 可用 | `applesmc` | — |
| 环境光传感器 | ⚠️ 随 Touch Bar 驱动 | `apple-ib-als` | 不装就只能手动亮度 |

## 2. 已知坑与修复

### 2.1 Wi-Fi BCM43602：不是"装 linux-firmware 就行"

**症状**（社区在 13,2/13,3/14,2/14,3 上反复出现）：

- `nmcli device wifi list` 只有 2.4 GHz，看不到 5 GHz；
- 5 GHz 信号极弱（-90 dBm 级），离开 AP 一米就不稳；
- 连接 2.4 GHz 时 WPA 四次握手超时，NetworkManager 反复要求输入密码；
- `dmesg` 可能有 `brcmfmac: ... no clm_blob ... limited channels`、`Failed to reserve space in commonring`、`DMAR` 等。

**根因**：

1. `linux-firmware` 提供 `brcmfmac43602-pcie.bin`（芯片固件），但**不提供板级 NVRAM 校准**；没有它，5 GHz 表项是占位值。
2. `brcmfmac` 在 x86 Apple 机器上对 BCM43602 的国家码回退不完整（[kernel bug 193121](https://bugzilla.kernel.org/show_bug.cgi?id=193121)）。
3. deep S3 会让 BCM43602 走 remove/reprobe，重新加载固件后 5 GHz 基本回不来；**s2idle 能保住原固件实例**。
4. Linux 7.3.0–7.3.4 有 BCM43602 DMA/IOMMU 回归（Launchpad 2169339），7.3.5 上游修复（commit `7ed5dce55fa8`）。

**修复顺序**：

1. **准备一块能上网的备用通道**：USB-C 以太网、USB-C 转 A 的 2.4G 网卡，或手机 USB 网络共享。安装器/live 环境里 Wi-Fi 很可能不可用。
2. **装校准后的 NVRAM**（约 6 KiB，不能是占位文件）：
   - 目标路径：`/lib/firmware/brcm/brcmfmac43602-pcie.txt`（Arch/CachyOS 的 `/lib` 指向 `/usr/lib`；也可放 `/usr/lib/firmware/updates/brcm/` 覆盖）。
   - 文件必须含 `boardtype`、`boardrev`、`aa5g`、`pa5g`、`tssi` 等校准字段，且 `macaddr=` 是**本机真实 Wi-Fi MAC**。
   - **拒绝** `macaddr=AA:BB:CC:DD:EE:11`、`ccode=0`、`regrev=1` 这类社区占位/未校准文件。
   - 本机 MAC 在 macOS 的 `system_profiler SPAirPortDataType` 里（`hardware/raw/wifi.txt`，已 gitignore）。
   - 社区在 13,2 上验证过的来源：[kernel bug 193121 attachment 285753](https://bugzilla.kernel.org/attachment.cgi?id=285753)（约 6 KiB，SHA256 `bc92c3f7e5cd062506cc063ab12e98117764f1a851ef80cd93fbbd7a297b53e5`），把 `macaddr=` 改成自己的 MAC；`ccode=00`/`regrev=245` 让它服从内核监管域。另一个 14,2/14,3 的 dump 见 [MikeRatcliffe gist](https://gist.github.com/MikeRatcliffe/9614c16a8ea09731a9d5e91685bd8c80)（SHA256 `b109f3e6…2d06`），**不要混用**。
   - 备份原文件；改完后 `sudo reboot`，不要 live-reload `brcmfmac`。
3. **监管域**：`sudo iw reg set CN`（持久化可用 `cfg80211.ieee80211_regdom=CN` 或 `wireless-regdb`）；确认 `iw phy | grep -A20 "Frequencies"` 里 5180–5240 可用。
4. **AP 侧兼容**：优先 WPA2-only；如果 WPA2/WPA3 混合网络握手失败，对该连接：
   ```bash
   nmcli connection modify "<SSID>" 802-11-wireless.powersave 2
   nmcli connection modify "<SSID>" 802-11-wireless-security.pmf disable
   nmcli connection modify "<SSID>" 802-11-wireless.band a
   ```
   PMF 关闭是兼容性折衷，不要全局关。5 GHz 优先 36/40/44/48；149–165 在部分固件/监管域下不稳。
5. **s2idle，不要 deep**：见 §2.5。deep S3 下 5 GHz 在 resume 后基本不可恢复；`s2idle` 是这台机器 Wi-Fi 能用的前提。
6. **Linux 7.3 IOMMU 回归**：CachyOS 7.3.7 应已含 7.3.5 的修复，先不要加 `intel_iommu=off`；若 `dmesg` 出现 `DMAR: [DMA Read NO_PASID] ... 02:00.0` + `brcmfmac ... commonring`，临时在 Limine cmdline 加 `intel_iommu=off`（或 `iommu=pt`），等内核 ≥ 7.3.5 后再移除。
7. **不要装** `broadcom-wl` / `bcmwl-kernel-source` / `akmod-wl`；BCM43602 只能用内核 `brcmfmac`。
8. 如果 WPA 握手仍随机失败，可试 `iwd` 作为 NetworkManager 后端（`pacman -S iwd`，NetworkManager 的 wifi.backend=iwd）；这是社区对老 Broadcom 的常用兜底。
9. Arch Wiki 还记录了一个可选内核参数 `brcmfmac.feature_disable=0x82000`（BBS#298025，针对 `14e4:43ba`）；先配 NVRAM/监管域，仍不行再试，不要一上来就加。

> 结论：Wi-Fi 是这台机器**最大的装机风险**。裸装不是"能用但慢"，而是"可能连不上/反复掉"。先把 NVRAM + 监管域 + s2idle 配好，再谈日常使用。

### 2.1b Wi-Fi 密码窗口闪退（Pantheon）

- 症状：点需要密码的 Wi-Fi，`NMAWifiDialog` 窗口一闪就消失；日志里
  `io.elementary.wingpanel: Trying to measure NMAWifiDialog ... height 288, but it needs at least 354`
  反复出现，严重时 `gala` 直接 SIGSEGV（本机 2026-12-09 19:55 有一次 core）。
- 根因：Pantheon 的 `wingpanel-indicator-network` 用 `NMA.WifiDialog`，它依赖
  **`nm-applet` 作为 NetworkManager secret agent**；系统默认没装/没启动 `nm-applet` 时，
  对话框拿不到 secrets，窗口会立即关闭/闪退。
- 修复：
  ```bash
  sudo pacman -S --needed network-manager-applet
  # 让 nm-applet 登录自启（本机已写入系统 + 用户 autostart）
  # 重启 wingpanel 一次
  pkill -u "$USER" -f io.elementary.wingpanel
  ```
  然后重新点 Wi-Fi，密码框正常输入并连接。
- 仓库已把 `network-manager-applet` 和 `configs/pantheon/autostart/nm-applet.desktop`
  纳入 `desktop-pantheon.sh`，未来装 Pantheon 会自动带上。

### 2.1c Wi-Fi 密码框刚弹出时闪一下

- 症状：`nm-applet` 修好后密码框能输入，但**刚弹出时窗口闪一下/消失再出现**，之后稳定。
- 根因：Wayland 下 `transient_for` 异步附着，代码先设 parent 再立刻 `present()`，窗口先以
  无父窗口映射再重定位；同时 GTK4 在 288px 高度反复 measure 需要 354px 的
  `NMAWifiDialog` 内容。
- 修复：给 `wingpanel-indicator-network` 打补丁：
  - 去掉 `wifi_dialog.transient_for` / `hidden_dialog.transient_for`；
  - `set_size_request (480, 420)`，避免 measure 循环。
- 本机已安装补丁插件；本地修复包：
  ```text
  $HOME/wingpanel-network-patch/
  ├── libnetwork.so / libnetwork.so.orig
  ├── wingpanel-wifi-no-flash.patch
  ├── wingpanel-indicator-network-patched-src.tar.gz
  └── fix-wingpanel-network.sh
  ```
  系统更新覆盖 `wingpanel-indicator-network` 后，重跑：
  ```bash
  sudo ~/wingpanel-network-patch/fix-wingpanel-network.sh
  ```
- 仓库缓存与脚本：`cache/wingpanel-network/`、`scripts/cachyos/install-wingpanel-network-patch.sh`。
  包版本需为 8.0.1；版本变化时按 cache README 从源码重建。

### 2.1d Qt 主题（EasySur-Qt）

**为什么首次没有默认应用**：首次 bootstrap 时 `~/.local/share` 被 root 创建为
`root:root 755`，而 `install-easysur-qt.sh` 最后以 `apple` 运行上游 `install.sh`；
`install.sh` 一开始就要写 `~/.local/share/easysur-qt/original`，于是 EACCES 早退。
`apply-desktop-prefs.sh` 对 EasySur 用了 `|| warn`，失败只留下 warning，bootstrap
继续执行，所以出现“Kvantum/qt5ct/qt6ct 包已装、但 Qt 配置为空、Qt 应用仍默认样式”。

已修：
- `install-easysur-qt.sh` 在运行前创建并 chown `~/.local`、`~/.local/share`、`~/.config`；
- 安装后强制检查 `~/.local/bin/easysur-qt` 和
  `~/.config/environment.d/90-easysur-qt.conf`，缺失就报错，不再假成功；
- Qt5 的 WPS/VLC 另加 `qt5ct` desktop override（全局
  `QT_QPA_PLATFORMTHEME=qt6ct` 只覆盖 Qt6；Qt5 需要 qt5ct）。


- 已用 `scripts/cachyos/install-easysur-qt.sh --user apple` 安装 EasySur-Qt v0.8.0：
  - Kvantum 主题 `EasySur`；
  - `qt6ct` / `qt5ct` 的 EasySur light 调色板、WhiteSur-light 图标；
  - 全局 X11：`QT_QPA_PLATFORM=xcb`，所有 Qt 窗口由 Gala 画 EasySur 标题栏；
  - `~/.config/environment.d/90-easysur-qt.conf` 写
    `QT_QPA_PLATFORMTHEME=qt6ct`、`QT_QUICK_CONTROLS_STYLE=org.kde.desktop`。
- `environment.d` 要**重新登录**才对所有新应用生效；当前会话可用
  `eval "$(~/.local/bin/easysur-qt env)"` 或 `easysur-qt run --qt5 <app>` 验证。
- Qt5 应用（WPS/VLC）另加了用户级 desktop override，`Exec` 带
  `QT_QPA_PLATFORMTHEME=qt5ct`；菜单启动即走 qt5ct/Kvantum，不依赖全局变量。
- 本机 VLC 已实测确认 EasySur 风格。WPS 当前实例是配置前启动的；不强制重启，
  下次从菜单启动会带 override。
- 验证：`~/.local/bin/easysur-qt status`、`easysur-qt doctor`；Kvantum 配置在
  `~/.config/Kvantum/kvantum.kvconfig`，qt5ct/qt6ct 在 `~/.config/qt5ct/`、`~/.config/qt6ct/`。

### 2.1e 第三方 AP 兼容性：Xiaomi 17 Pro 2.4G 热点

- `Xiaomi 17 Pro` 作为 **2.4 GHz 热点**（ch1、WPA2）时，BCM43602 反复
  `CTRL-EVENT-ASSOC-REJECT status_code=16`，NetworkManager 随后提示重新输入密码；
  这不是密码错误，profile 里已有 PSK。
- 同一手机热点切到 **5 GHz（ch161、WPA2）后立即可连**；本机 Home 2.4/5G 和
  Office_5G 也都正常，说明是本机型老 BCM43602 固件与该 2.4G 热点（Wi-Fi 7/802.11be
  的 2.4G 能力组合）的兼容性问题，不是通用 Wi-Fi 故障。
- 规避：手机热点用 5 GHz，或把热点 2.4G 设为 Wi-Fi 5/4 兼容模式/换信道后重试。
  不建议用 `feature_disable=0x82000`（会去掉 802.11ac/VHT，失去 5G 高速）。
- 记录于 2026-12-09；未改系统配置，仅用于说明。

### 2.2 Touch Bar / T1：Esc 和功能键都在条上

**这是和 14,1 最大的体验差异**：13,2 的物理键盘没有 Esc、没有 F1–F12；它们由 Touch Bar 提供。没有 Touch Bar 驱动时：

- 没有 Esc（可用 keyd 把 CapsLock 映射成 Esc 应急）；
- 没有亮度/音量/媒体功能键（可用桌面控件/`brightnessctl`/`amixer` 代替）；
- Touch Bar 可能黑屏或停在最后状态；Touch ID 完全不可用。

**驱动现状**：

- 主线有 `apple-ibridge` / `apple-ib-tb` / `apple-ib-als` 的基础支持，但对 13,2 的 s2idle resume、64 位 report descriptor、Linux 7.3 的 ACPI API 变更并不完整。
- 目前可用的整合版是 [bgausden/mbp-t1-touchbar-driver](https://github.com/bgausden/mbp-t1-touchbar-driver) 的 pinned commit `a43c79f707aa4c9d97bae56e2ba32245d7cae509`（包含 PM resume、report fixup、error unwind、7.3 platform_driver 移植）。通过 DKMS 安装；具体步骤见该 gist 的 `install-mbp132-fixes.sh`，CachyOS 下把 apt 换成 pacman/paru、把 GRUB 换成 Limine 即可。
- **不要 live-reload** `apple_ib_tb` / `apple_ib_als` / `apple_ibridge`：部分重载会留下重复 sysfs，整套重载可能让机器无响应；只能装完重启。

> 本仓库已提供 `sudo ./scripts/cachyos/install-touchbar.sh`：pinned 源码 + DKMS +
> blacklist/modules-load/udev/usbmuxd 规则一次装好；本机已用它构建并加载成功。
> 换机复现时优先用这个脚本，不要再手抄 gist 的 Ubuntu 版安装器。

**配套规则**（否则 HID sensor hub / usbmuxd 会抢 iBridge 接口，摄像头和 Touch Bar 一起消失）：

```ini
# /etc/modprobe.d/blacklist-hid-sensor-ibridge.conf
blacklist hid_sensor_hub
blacklist hid_sensor_als
blacklist hid_sensor_trigger
blacklist hid_sensor_iio_common
```

```ini
# /etc/modules-load.d/apple-t1-touchbar.conf
apple-ib-tb
apple-ib-als
```

```udev
# /etc/udev/rules.d/99-apple-t1-touchbar.rules
ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="05ac", ATTR{idProduct}=="8600", RUN+="/bin/sh -c 'echo -n %k > /sys/bus/usb/drivers/usb/unbind; echo -n %k > /sys/bus/usb/drivers_probe'"
```

**usbmuxd 的坑**：usbmuxd 1.1.1 的 udev 规则会把 `05ac:8600` 设成未配置，导致 Touch Bar/ALS/摄像头消失；1.1.1-7+ 已修。检查 `/lib/udev/rules.d/39-usbmuxd.rules`，如果包含 `|5ac/8600/*`，复制到 `/etc/udev/rules.d/39-usbmuxd.rules` 并删掉这一段，然后 `udevadm control --reload-rules`。

**T1 恢复模式**：如果 `lsusb` 看到 `05ac:1281`（Apple Mobile Device Recovery Mode）而不是 `05ac:8600`，说明 T1 没被正常初始化。回 macOS 进桌面、正常关机，再回 Linux；不要试图在 Linux 里刷 T1。

**Touch Bar 固件/ESP**：T1 的工作依赖 Apple ESP 上的固件。装 Linux 时**不要格式化 `disk0s1`**；双系统另建 4 GB ESP 给 Limine。单系统至少先备份 `EFI/APPLE`，并接受 T1 可能失效的风险。

### 2.3 音频 CS8409：需要 DKMS，且不要期望"完美"

- codec：CS8409 `0x10138409`，subsystem `0x106b3600`，AppleHDA layout-id 54。
- 主线 `snd-hda-codec-cs8409` 不处理 Apple 的功放 GPIO/I2C 上电时序；需要 out-of-tree [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro)。
- CachyOS：
  ```bash
  sudo pacman -S --needed dkms linux-cachyos-headers base-devel
  paru -S snd-hda-macbookpro-dkms-git
  sudo reboot
  aplay -l && speaker-test -c2 -twav -l1
  ```
  项目里是 `sudo ./scripts/cachyos/bootstrap.sh --audio`（或 `install-audio-macbook.sh`）。
- 社区在 13,2 上验证过扬声器/耳机可用；内置麦克风电平偏低，录音需要放大。**睡眠/唤醒后的音频未验证**；如果掉声，优先重载 `snd_hda_intel` / codec，而不是找固件。
- 不要 live-reload `snd_hda_codec_cs8409`；装完重启。
- 如果 DKMS 编译失败，先看 `dkms status` 与 `/var/lib/dkms/.../log`；内核大版本升级后需要重编。

### 2.4 摄像头：iBridge UVC，驱动可用；Pantheon Camera 需要打补丁

- 设备：`05ac:8600 Apple iBridge`，UVC 接口；Linux `uvcvideo` 直接出 `/dev/video0`，720p。
- **不要装 `facetimehd`**：本机没有 `14e4:1570` PCI 设备；`CAMERA_DRIVER=""` 就是为此。
- **黑屏/卡死的根因**：普通 `pantheon-camera 9.0.0` 走 PipeWire/GStreamer 设备源
  （`pipewiresrc target-object=...`），在 iBridge UVC 上会黑屏或卡死；摄像头指示灯也不会亮。
  驱动本身没问题，`v4l2-ctl`/`gst-launch` 直接取流是正常的。
- **修复**：安装打过 v4l2src 补丁的 `pantheon-camera-v4l2`，并写：
  ```bash
  sudo ./scripts/cachyos/install-camera-app.sh --user apple
  # 已自动写入 ~/.config/environment.d/90-facetimehd-camera.conf
  #   CAMERA_DEVICE=/dev/video0
  #   CAMERA_IO_MODE=mmap
  ```
  重新登录后环境文件生效；**当前会话**里 `environment.d` 还没加载，直接点菜单会退回
  默认 IO 模式并黑屏。`install-camera-app.sh` 同时写用户级 desktop 覆盖：
  `~/.local/share/applications/io.elementary.camera.desktop`，其 `Exec` 直接带
  `env CAMERA_DEVICE=... CAMERA_IO_MODE=mmap`，所以**不用重新登录**，从菜单启动就生效。
  当前会话也可手动运行
  `CAMERA_DEVICE=/dev/video0 CAMERA_IO_MODE=mmap io.elementary.camera`。
  本机还留了自包含修复包 `$HOME/camera-repair/`（补丁包/源码/补丁/`fix-camera.sh`）；
  系统更新覆盖 Camera 后直接 `sudo ~/camera-repair/fix-camera.sh`，不需要联网。
- **验证取流**（不经过 GUI）：
  ```bash
  v4l2-ctl -d /dev/video0 --set-fmt-video=width=1280,height=720,pixelformat=MJPG \
    --stream-mmap --stream-count=10 --stream-to=/tmp/cam.mjpg
  file /tmp/cam.mjpg    # JPEG 1280x720
  ```
  取流期间摄像头指示灯应亮。
- 如果 `lsusb` 是 `05ac:1281`，回 macOS 正常关机再试。
- macOS 的 `AppleCameraInterface.kext` 里仍带 BCM1570 的 ISP 固件（5.60.0），已备份到
  `firmware/facetimehd/firmware.bin`，**本机不用**。

### 2.5 睡眠 / NVMe / Thunderbolt：只能 s2idle

**结论：这台机器用 s2idle，不要用 deep S3。**

- deep S3 下 BCM43602 会走 remove/reprobe，5 GHz 基本不可恢复；同时 Apple S3X NVMe 和两个 Alpine Ridge 控制器都可能 resume 失败。
- s2idle 下 Wi-Fi 固件实例保留，5 GHz 可以恢复；代价是待机耗电高（社区测得约 10.8%/h，且 iBridge 约 39.5 分钟一次唤醒）。

**必须做的三件事**：

1. **s2idle**：
   ```bash
   sudo ./scripts/cachyos/set-mem-sleep.sh s2idle
   cat /sys/power/mem_sleep     # 应显示 [s2idle] deep
   ```
2. **NVMe D3cold = 0**：Apple S3X 是 `106b:2003`，路径通常 `0000:01:00.0`：
   ```udev
   # /etc/udev/rules.d/85-mbp132-nvme-d3cold.rules
   ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x106b", ATTR{device}=="0x2003", ATTR{d3cold_allowed}="0"
   ```
   ```bash
   echo 0 | sudo tee /sys/bus/pci/devices/0000:01:00.0/d3cold_allowed
   ```
   本仓库已把规则放在 `config/udev.rules/85-mbp132-nvme-d3cold.rules`，`bootstrap.sh` 会复制到 `/etc/udev/rules.d/`；项目里的 `install-macbook10-d3cold.sh` 也做同样的事，但规则写死了 10,1 的 PCI 地址，13,2 用 vendor/device 匹配更稳。

3. **Thunderbolt 双子树**：两个 Alpine Ridge 域（社区 runbook 里是 `03:00.0` 和 `79:00.0`）在 s2idle 前要移除、唤醒后 rescan；只卸载 `thunderbolt` 模块不一定够。项目通用 hook `install-thunderbolt-sleep-hook.sh` 是"卸载模块"级别，13,2 建议按 bgausden 的 `mbp132-thunderbolt-fix` 做 PCI 子树级处理，并加：
   ```udev
   # /etc/udev/rules.d/86-mbp132-thunderbolt-d3cold.rules（本仓库 config/udev.rules/ 已含）
   ACTION=="add", SUBSYSTEM=="pci", DRIVER=="thunderbolt", ATTR{d3cold_allowed}="0"
   ```
   **不要**在挂着 Thunderbolt 存储时睡眠；hook 会移除 PCIe 子树，存储可能消失。

4. **cmdline**：`mem_sleep_default=s2idle`（项目 `set-mem-sleep.sh` 会写 Limine）。
   社区验证组合还含 `pcie_port_pm=off`，但同一份 runbook 后续记录它可能增加 s2idle 耗电；
   建议先只用 s2idle + D3cold + TB hook，确实遇到 TB/NVMe resume 问题再加 `pcie_port_pm=off`，并复测待机。
   Linux 7.3.0–7.3.4 再加 `intel_iommu=off`（全局关闭 IOMMU 的取舍）；7.3.5+ 先不加。

5. **iBridge 周期唤醒**：s2idle 下 iBridge 约 39.5 分钟唤醒一次，是耗电大头；bgausden 的 hook 会在睡眠时 disarm iBridge，代价是 Touch Bar/USB 设备不能唤醒，只能靠 LID/电源键。是否采用看你对续航的要求；本仓库暂不默认启用。

**验收**：

```bash
cat /sys/power/mem_sleep                  # [s2idle] deep
cat /sys/bus/pci/devices/0000:01:00.0/d3cold_allowed  # 0
sudo systemctl suspend
# 唤醒后
journalctl -b -k | grep -E 'PM: suspend|Touchbar (suspended|resumed)|brcmfmac|D3cold|thunderbolt'
iw dev wlan0 link                         # 应仍在 5G（如果 AP 有 5G）
```

### 2.5b BCM43602：s2idle 唤醒后 5G 能扫描但连不上

- 症状：5G AP 可见、信号很好、密码正确，但 `wpa_supplicant` 一直
  `CTRL-EVENT-ASSOC-REJECT`；2.4G 正常。`status_code=16` 是 `brcmfmac` 对连接失败的
  统一上报，不代表 AP 真的返回认证超时。
- 根因：BCM43602 在 s2idle resume 后固件状态异常；扫描正常，关联失败。
  本机日志显示每次 resume 后 `brcmfmac` 固件重新初始化，原有
  `/usr/lib/systemd/system-sleep/brcmfmac-unload` 只在 deep 模式动作，s2idle 下无用。
- 修复：新增 `configs/system-sleep/brcmfmac-s2idle-reload`，s2idle 睡前卸载
  `brcmfmac_wcc`/`brcmfmac`，唤醒后重新 `modprobe`，强制完整固件初始化。
  `macbookpro13-2/model.conf` 设 `BRCMFMAC_S2IDLE_RELOAD="yes"`，bootstrap 自动安装。
- 验证：
  - `/run/brcmfmac-s2idle-reload.log` 有 `pre`/`post` 记录；
  - 唤醒后手动 `nmcli connection up Home_5G` 成功，5745 MHz、-36 dBm；
  - 本机 2026-12-09 23:21 实测通过。
- 注意：唤醒后 NetworkManager 可能先自动连 2.4G `Home`；需要 5G 时手动选
  `Home_5G`。这是自动连接优先级问题，不是 5G 不可用。

### 2.6 键盘 / 触控板

- `applespi` 主线可用；键盘背光、亮度键（Touch Bar）走 SMC。
- 蝴蝶键盘 2 代：键程短、故障率高（2016–2019 维修计划已结束）；二手逐键测试。
- 触控板：`applespi` + `libinput`，双指滚动/三指手势可用；无 Force Touch 压感。
- 唤醒后触控板失联：项目 `applespi-reset` hook 会在 post 阶段重载 `applespi`；如果 `dmesg` 有 `Received corrupted packet ... tp-len 48`，就是这个问题。

### 2.7 显示 / HiDPI

- 2560×1600，227 ppi；1× 太小、2× 太大，Pantheon/GNOME 可用 1.5×，Firefox 用 `layout.css.devPixelsPerPx=1.5`。
- 13,2 没有 dGPU，亮度调节开箱可用；如果闪屏/花屏，先 `i915.enable_psr=0`，再考虑 `acpi_osi=Darwin`（影响面大，最后试）。
- 外接 4K 走 USB-C/DisplayPort Alt Mode；Thunderbolt 睡眠后外屏可能需要重插/`boltctl authorize`。

### 2.8 安装 / 双系统 / EFI

**强烈建议先双系统，不要直接抹盘。** 原因：

- T1/iBridge 的固件在 Apple ESP 上；抹掉 `disk0s1` 可能让摄像头/Touch Bar 失效；
- Wi-Fi/Touch Bar/睡眠都需要装完后慢慢调，保留 macOS 才能回退；
- 本机 macOS 是 10.14.6（Mojave），还有 235 GB 空闲，空间足够。

**步骤**：

1. **备份**：
   - Time Machine 或至少把重要数据拷走；
   - 备份 EFI：`sudo diskutil mount disk0s1`，把 `EFI/APPLE` 和 `EFI/OC` 拷到外置盘；
   - 本仓库的 `firmware/macos-only/` 已含 `Firmware.scap`、`EMBEDDEDOS`、`iBridge1_1Customer.bundle`，可作为离线备份。
2. **退出 iCloud / 查找我的 Mac**（T1 没有 T2 的 Activation Lock，但省事）。
3. **缩 APFS**：磁盘工具里把 APFS 容器缩小，留 ≥ 80 GB（建议 100 GB）未分配；FileVault 已关，直接缩。
4. **准备 USB-C 启动盘**：≥ 8 GB；这台机器只有 USB-C，需要 USB-C U 盘或 A→C 转接。若 Option 界面看不到，换 USB 2.0 盘/换转接头，或重置 NVRAM（`Cmd+Option+P+R`）。
5. **CachyOS 安装器手动分区**：
   - `disk0s1`（Apple EFI）**不要格式化、不要动**；
   - 在 APFS 尾部空闲区新建 **4 GB FAT32 + boot 标志**，挂 `/boot`（Limine 用）；
   - 新建 `/`：btrfs + `compress=zstd`；
   - 不建 swap，用 zram；
   - 引导器 Limine；Secure Boot 不开。
6. **装完先按 Option 验证**：macOS 与 Limine/CachyOS 两个入口都在。
7. **首次进 CachyOS 先解决网络**：USB-C 以太网/手机 USB 共享；然后按 §2.1 配 Wi-Fi NVRAM，再 `sudo pacman -Syu`。
8. **应用本仓库配置**：
   ```bash
   sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd
   sudo ./scripts/cachyos/verify.sh --model macbookpro13-2
   ```
   注意：`bootstrap.sh` 会按 `model.conf` 装 CS8409 DKMS、mbpfan、蓝牙模块、s2idle，并复制 `config/` 里的 Touch Bar 黑名单/模块/udev 规则；**不会**自动放 Wi-Fi NVRAM，也不会自动编译 Touch Bar DKMS——前者按 §2.1，后者用 `sudo ./scripts/cachyos/install-touchbar.sh`。
9. **单系统（不推荐，除非已充分验证）**：抹盘让安装器建 4 GB ESP + btrfs + Limine；但 T1 固件风险自负。若坚持，至少先把 `EFI/APPLE` 复制到新 ESP 的同名路径，并保留 macOS 安装 U 盘/Internet Recovery。

**EFI 现状**：`disk0s1` 314.6 MB，含 `EFI/APPLE`（iBridge/固件）与 `EFI/OC`（OpenCore 残留，29 MB）。ESP 里没有 `EFI/BOOT/BOOTx64.efi`，NVRAM 默认指向 macOS Preboot 的 `boot.efi`，所以 OC 当前不参与启动；但不要因此删 `EFI/APPLE`。

### 2.9 其他

- **端口**：4× TB3，无 USB-A/HDMI/SD；装系统/日常都需要扩展坞。
- **内存**：8 GB 板载，不能加；用 zram、少开 Electron/虚拟机。
- **SSD**：256 GB，双系统建议给 Linux 80–100 GB；macOS 只剩 13.5 GB used，空间充足。
- **电池**：13 循环、96.6% 健康，状态很好；但 Linux 待机耗电高，拔电不用时关机/挂起策略要调。
- **Wi-Fi 天线**：在转轴处，不要贴金属/遮挡；5 GHz 对角度敏感。
- **T1 不是 T2**：本项目适用（非 T2），但 T1 的 Touch Bar/摄像头/ALS 需要额外驱动；不要套用 t2linux 方案。

## 3. 与 14,1 / 10,1 的复现差异

| 项目 | 13,2 | 14,1 | 10,1 |
|---|---|---|---|
| Wi-Fi | BCM43602，需 NVRAM + s2idle | BCM4350，开箱 | BCM4350，开箱 |
| 摄像头 | iBridge UVC，`uvcvideo` | BCM1570，`facetimehd` | BCM1570，`facetimehd` |
| 音频 | CS8409 DKMS | CS8409 DKMS | CS4208 原生 |
| Touch Bar | 有，需 DKMS | 无 | 无 |
| 睡眠 | s2idle + NVMe D3cold + TB 双子树 | s2idle + TB hook | s2idle + NVMe D3cold |
| 风扇 | 2 | 1 | 0 |
| EFI | 314.6 MB + OC 残留 | 209.7 MB | 314.6 MB |

**不要直接套 14,1 的 Wi-Fi/摄像头结论，也不要套 10,1 的单风扇配置。**

## 4. 验收清单（装完逐项打勾）

```bash
sudo ./scripts/cachyos/verify.sh --model macbookpro13-2
```

- [ ] `lsusb` 有 `05ac:8600 iBridge`（不是 `05ac:1281`）
- [ ] `v4l2-ctl --list-devices` 有 `/dev/video0`，能出 720p
- [ ] `iw dev` 有 wlan0；`iw dev wlan0 link` 能连 5 GHz（配好 NVRAM 后）
- [ ] `dmesg | grep brcmfmac` 没有 repeated firmware/`commonring` 错误
- [ ] `bluetoothctl show` 有 controller，能配对鼠标/耳机
- [ ] `aplay -l` 有 CS8409 card，`speaker-test` 有声，耳机自动切换
- [ ] 键盘、触控板、双指滚动正常；Touch Bar 亮、Esc/F1–F12 可用（装了驱动后）
- [ ] `cat /sys/power/mem_sleep` 为 `[s2idle]`；`d3cold_allowed=0`
- [ ] 合盖/`systemctl suspend` 唤醒后 Wi-Fi、触控板、雷电设备都回来
- [ ] `sensors` 有双风扇与核心温度；`mbpfan` 会起转
- [ ] 电池容量/循环/温度可读

## 5. 本机实测（2026-12-09，CachyOS linux-cachyos 7.3.8）

- 安装形态：macOS + CachyOS 双系统；`nvme0n1p1` 314.6 MB Apple EFI 保留，
  `nvme0n1p5` 4 GB FAT32 `/boot`（Limine），`nvme0n1p6` 109 GB btrfs `/`；
  EFI 启动项 `Boot0000 CachyOS`，BootOrder `0000,0080`（macOS 仍在）。
- Wi-Fi：`/lib/firmware/brcm/brcmfmac43602-pcie.txt`（本机 MAC `AA:BB:CC:DD:EE:12`）
  + `WIRELESS_REGDOM="CN"` + `mem_sleep_default=s2idle`；`Home_5G` 5745 MHz，
  -38 dBm，400/300 Mbit/s；`iw dev wlan0 link` 正常。
- 音频：`snd-hda-macbookpro/0.1` DKMS 已装；`aplay -l` 有 `CS8409/CS42L83 Analog`；
  `speaker-test -c2 -twav -l1` 已执行；用户确认扬声器正常。
- 摄像头：`uvcvideo` 绑定 iBridge，`/dev/video0` `/dev/video1`；普通 Pantheon Camera 黑屏，已换 `pantheon-camera-v4l2` + `mmap`；用户确认菜单启动画面与指示灯均正常。
- Wi-Fi 密码框：曾因缺 `nm-applet` secret agent 闪退/触发 gala SIGSEGV；已装 `network-manager-applet` 并加 autostart，用户确认可正常输入连接。初始“闪一下”已由 patched `wingpanel-indicator-network` 修复，用户确认稳定。
- Touch Bar：`apple_ibridge` / `apple_ib_tb` / `apple_ib_als` 已加载，
  `iBridge Virtual HID` 已创建；`hid_sensor_hub` 已卸载/黑名单（重启后仍可能先加载，
  必要时 `modprobe -r hid_sensor_hub`）。
- 桌面：LightDM + Pantheon（gala Wayland）已启动；fcitx5、EasySur/WhiteSur、
  keyd、mbpfan 已配置。
  `~/.local/share` root 所有权报 `无法创建窗口: Permission denied`，已 chown 修复）；
  Node 用 `nodejs-lts-krypton 24.22.3`（CachyOS nodejs 26 的 libsimdjson.so.37 打包问题）。
  Pi 安装因 `pi.dev` TLS 证书校验失败未完成。
- 睡眠/唤醒：2026-12-09 19:07 与 19:08 两次 s2idle，日志有 `PM: suspend entry/exit (s2idle)`、
  `Touchbar suspended/resumed`；Wi-Fi 在 resume 后重新加载 BCM43602 固件并保持 5G；
  用户确认声音/网络/Touch Bar 均正常。
- **WPS / `/tmp`**：星火商店安装 WPS 时报 `xz: 写入错误：设备上没有空间` / `deb 解包失败`；
  查证 `/tmp` 为 3.8G tmpfs、WPS deb 1.2G、Installed-Size 约 4.06G，APM 版本 2.0.0（不是版本问题）。
  已执行 `redirect-tmp.sh`（`/tmp` → `/var/tmp` bind），重启后 `TMPDIR` 空间 89G，
  `apm ssinstall` 成功，`apm list` 显示 `wps-office ... [installed]`，桌面项已注册。
- 待办：雷电设备热插拔实测；Pi 安装（`pi.dev` TLS 校验失败）。

### 扩展坞/外设实测（2026-12-09 19:49–19:51）

- 接入的是一个 **USB-C Hub（Genesys Logic 05e3:0608 USB2.0 Hub）**，枚举为
  `usb 1-8`，速率 **480M（USB 2.0）**；下面挂过 Kingston DataTraveler 和
  HIKSEMI 58.6 GiB U 盘。
- 内核没有 xHCI/AER/PCIe 错误；USB 存储和 hub 的 attach/detach 都正常。
- **唯一真实告警**：`FAT-fs (sda1): Volume was not properly unmounted... Please run fsck.`
  出现两次（19:50:28、19:51:40）。这是 U 盘 FAT 分区之前没有正常卸载，不是扩展坞
  控制器错误；如果这块 HIKSEMI 盘有数据，重新插上后先：
  ```bash
  sudo fsck.vfat -n /dev/sda1     # 只检查
  # 有错误且已备份后再考虑 fsck.vfat -a /dev/sda1
  ```
- 测试期间系统在 19:50:56 进入 s2idle、19:51:17 唤醒；我们的 thunderbolt hook 在
  sleep 前卸载、wake 后重载 `thunderbolt`，所以有：
  ```text
  ACPI: bus type thunderbolt unregistered
  ...
  thunderbolt 0000:05:00.0: device links to tunneled native ports are missing!
  thunderbolt 0000:7b:00.0: device links to tunneled native ports are missing!
  ```
  这是已知/预期的 hook 行为（当前没有 TB 设备）。
- `boltctl list -a` 只看到两个 host domain，没有扩展坞设备；日志也没有
  Ethernet 接口、外接显示器（DP/HDMI 全部 disconnected）或 USB3 链接。
  如果这个坞带 HDMI/网口/USB3，说明这些功能没有被识别，需要按坞的型号另测；
  如果只是 USB-A Hub + U 盘，则符合日志。
- 已安装 `bolt` 包，后续接 Thunderbolt 坞可用 `boltctl list/authorize` 排查。
- 唤醒后桌面有少量 transient 错误（`xdg-desktop-portal-gtk` 一次失败、wingpanel
  assertion、portal fallback），当前 portal 已 active，暂未发现功能性问题。

## 6. 参考

- [Dunedan/mbp-2016-linux — State of Linux on the MacBook Pro 2016 & 2017](https://github.com/Dunedan/mbp-2016-linux)
- [bgausden — MacBookPro13,2 Ubuntu 26.04/7.3 fixes (Wi-Fi, suspend, TB, NVMe, T1 Touch Bar)](https://gist.github.com/bgausden/c7f8a3737c1e52a260dfcdb1fb2e90b2)
- [kernel bug 193121 — BCM43602 regulatory/NVRAM](https://bugzilla.kernel.org/show_bug.cgi?id=193121)
- [Omarchy BCM43602 NVRAM helper](https://github.com/omacom/omarchy/blob/d5b8b69cc4bd5e78a9f67e83f7b30cd441f26c04/install/hardware/apple/brcmfmac-43602.sh)
- [Arch Wiki: MacBookPro13,x](https://wiki.archlinux.org/title/MacBookPro13,x)
- [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro)
- [bgausden/mbp-t1-touchbar-driver](https://github.com/bgausden/mbp-t1-touchbar-driver)
