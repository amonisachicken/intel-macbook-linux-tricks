# 兼容性矩阵与已知坑 — MacBookPro11,5

> 针对 `MacBookPro11,5`（MacBook Pro Retina 15" Mid 2015，A1398，i7-4870HQ + R9 M370X）。
> 2026-12-18 从 macOS 11.6 采集；同日已在 `owner@mb-pro-04.local` 安装
> **CachyOS 7.3.9-1-cachyos + Pantheon**，执行
> `bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 和 `verify.sh`。
> 下表为**真机实测**；⏳ 表示仍需人工/物理验证。

## 1. 总表

| 部件 | 状态 | 驱动/组件 | 实测备注 |
|---|---|---|---|
| CPU / 调度 | ✅ | `intel_pstate` / PPD | i7-4870HQ，4C/8T；PPD `balanced`；`thermald` 已装未启用 ⏳ |
| 核显 | ⚠️ 未暴露 | 需要 `apple_set_os` 类方案 | Linux `lspci` 只有 dGPU；`i915` 未加载；见 §2.7 |
| 独显 | ✅ 显示可用 | `amdgpu` | R9 M370X；`/dev/dri/card1`、LightDM/Gala Wayland 正常；Vulkan/PRIME 未测 ⏳ |
| 屏幕/亮度 | ✅ 基本 | `gmux_backlight` | max 1023；`brightnessctl` 可见；亮度按键/Fn 待测 ⏳ |
| Wi-Fi | ✅ **可用** | `brcmfmac` + linux-firmware | **无需板级 NVRAM**；5 GHz 5745 MHz，400 Mbit/s，约 -44 dBm；见 §2.1 |
| 蓝牙 | ✅（有温重启坑） | `btusb` + `apple-bt-recover` | 冷启动正常；温重启后 btusb reset 超时，service 用端口断电 + `usbreset` 恢复成功；配对未测 ⏳；见 §2.2 |
| 音频 | ⚠️ 部分 | `snd-hda-codec-cs420x` | 440 Hz 回环通过；100 Hz 低音弱/异常，woofer 未解决；见 §2.3 |
| 摄像头 | ✅ | `facetimehd` 0.7.2 + 5.60.0 | `/dev/video0`，1280×720 YUYV 抓帧成功；见 §2.5 |
| 键盘/触控板 | ✅ 基本 | **USB `bcm5974` + `hid_apple`** | 不是 applespi/SPI；手势/Force 按压未测 ⏳；见 §2.6 |
| 电池/温度 | ✅ | `applesmc` + upower | capacity 78.48%，256 循环；长期/续航未测 ⏳ |
| 风扇 | ✅ | `applesmc` + `mbpfan` | 双风扇 active，空闲约 2210/2028 RPM |
| 睡眠 | ✅ **deep** | deep S3 | LID0 enabled 不立即唤醒；RTC +120 s 测试通过；不用 hook；见 §2.4 |
| 雷电 2 | ⚠️ 未验证 | `thunderbolt` | 驱动/NHI 已加载；无外接设备 ⏳ |
| 存储 | ✅ | `ahci` + btrfs | Apple SSD SM0512G **PCIe AHCI**；另建 4 GB ESP；见 §2.8 |
| 读卡器 | ⚠️ 未验证 | SDXC | 未插卡 ⏳ |
| T2 / T1 | 不适用 | — | 无 T2、无 T1 |

项目验收：`bootstrap.sh` 完成（日志结尾“完成”，无致命失败）；`verify.sh --model macbookpro11-5`
**0 FAIL / 0 WARN**；`systemctl --failed` 为空；NTP 同步完成（最终由 `time.apple.com` 同步）；
`/var/tmp/intel-macbook-linux-tricks` 已删除，`~/intel-macbook-linux-tricks` 不存在；

## 2. 已知坑与修复

### 2.1 Wi-Fi BCM43602：本机实测**不需要** NVRAM

- 设备：BCM43602 `14e4:43ba`，`boardid 0x152`，`boardrev 0x1315`，子系统 `106b:0152`，
  驱动 `brcmfmac`。
- Linux 本机 `/lib/firmware/brcm/` **没有** `brcmfmac43602-pcie.txt`，只有
  `brcmfmac43602-pcie.bin` / `.ap.bin`；实测连接 Home_5G（5745 MHz，40 MHz，400 Mbit/s，
  约 -44 dBm），深度睡眠后仍连接。
- 结论：项目 `MacBookPro13,2`（`boardid 0x157 / boardrev 0x1108`）的“BCM43602 必须 NVRAM”
  经验**不能直接套到 11,5**；12,1 与 11,5 均实测免 NVRAM。不要把 kernel bug 193121 的
  NVRAM 当成安装前置步骤。
- 仍需注意：
  - 不要装 `broadcom-wl`/`bcmwl`，只能用内核 `brcmfmac`；
  - 监管域当前为 global `country CN`；若后续出现频段/功率异常，再考虑
    `cfg80211.ieee80211_regdom=CN` 或补 `clm_blob`；
  - 若 probe 报 `chip backplane type 15 is not supported` / `failed 14e4:43ba`，
    再检查该 PCI 设备的 runtime PM；
  - 回退参考：kernel bug 193121 / [omarchy#11616](https://github.com/omacom/omarchy/pull/11616)
    的 NVRAM 路径仍然有效，但只作为排查手段。

### 2.2 Apple USB 蓝牙温重启问题（BCM20703A1 / 05ac:8290）

- 本机 05ac:8290，macOS 固件 v169 c4825；Linux `btusb`，无 05ac:8290 的 `.hcd`。
- 冷启动后 `hci0` 和 BlueZ 控制器正常；**温重启后** `btusb` 首条 HCI reset 超时
  （`BCM: Reset failed (-110)` / `No default controller available`）。
- 11,5 实测：只做 `usb1-port8/disable` 断电再上电**不足以**恢复；本机内核没有
  `/sys/bus/usb/devices/1-8/reset`，随后用 usbutils 的 `usbreset 05ac:8290`
  （USBDEVFS_RESET）才恢复（`BCM: chip id 102 build 0729` / `product 05ac:8290`）。
- 已更新 `apple-bt-recover.service`：首轮检测失败后先端口断电；仍失败则用
  `usbreset VVVV:PPPP` 做设备级 reset（最多重试 2 次）。2026-12-18 17:07 温重启实测：
  service 自动完成并 `active (exited)`，BlueZ 控制器恢复，`systemctl --failed` 为空。
  无匹配芯片时自动 no-op；`usbreset` 来自 `usbutils`（bootstrap 已装）。
- 12,1 上已观察到同样的 05ac:8290 温重启 reset 超时；该 service 的 usbreset 回退对
  12,1/11,5 共用。**配对、蓝牙音频、键鼠未自动测试**。
- 不要转换/使用 macOS 的 `20703_8290.dfu` 作为 `.hcd`。
- 原始记录：[`hardware/bluetooth-recover-2026-12-18.log`](hardware/bluetooth-recover-2026-12-18.log)。

### 2.3 音频 CS4208：440 Hz 链路通过，woofer 仍未解决

- 硬件：CS4208（`0x10134208`），SSID `0x106b8000`，layout-id 128；`snd_hda_codec_cs420x` 生效。
- 混音测试：Master 45%，Speaker/Bass Speaker 100% on，Headphone off，Capture 80%，
  Internal Mic Boost 100%。440 Hz 扬声器→内置麦回环：440 Hz 幅度 45.9（邻近频点 ≤11.5）；
  100 Hz 测试：100 Hz 幅度 5.6，45 Hz 噪声 23.5，低频段弱/异常。
- **woofer 与 12,1 一样未解决**；只证明 440 Hz 链路可用，不能证明低音单元正常。
- 上游 `cs4208_mac_fixup_tbl`（Linux 6.17 / 2026-12 树）仍没有 `106b:8000`，默认落到
  `CS4208_GPIO0`；可试 `snd_hda_intel model=mbp11`，但那不是 woofer 修复。
- **不要**运行 `scripts/cachyos/install-cs4208-speaker.sh` 或设置
  `AUDIO_DRIVER="macbook12-audio-driver"`：该驱动只支持 MacBook9,1/MacBook10,1（12 英寸）。
- 原始记录：[`hardware/audio-loopback-2026-12-18.log`](hardware/audio-loopback-2026-12-18.log)。

### 2.4 睡眠：deep 可用，**LID0 无需关闭**

- 当前：`mem_sleep=s2idle [deep]`；`model.conf`：`SLEEP_MODE="deep"`、`SLEEP_HOOKS="0"`；
  **不设置** `SLEEP_LID_WAKE="off"`（LID0 保持 enabled）。
- 2026-12-18 实测：`rtcwake -m no -s 120` + `systemctl suspend`，单次、无重启；
  `PM: suspend entry (deep) 16:57:04` → `PM: suspend exit 16:59:03`（1m59s，RTC 闹钟
  16:58:59，实际 16:59:03 唤醒）。
- 唤醒后 Wi-Fi 5GHz、蓝牙 `hci0`、`/dev/video0`、LightDM/greeter、`bcm5974`、`amdgpu` 均恢复；
  `systemctl --failed` 为空。
- 与 12,1 不同：12,1 的 LID0 enabled 会让 deep 在约 8–11 秒被立刻唤醒，必须
  `lid0-wakeoff`；**本机 11,5 不出现该问题，不要套用 lid0-wakeoff**。
- 未安装 thunderbolt/brcmfmac/applespi 睡眠 hook；`apple-bt-recover` 的 system-sleep hook 已装。
- 未完成：长时间睡眠、合盖行为、s2idle 对比、电量消耗结论。
- 原始记录：[`hardware/sleep-test-deep-2026-12-18.log`](hardware/sleep-test-deep-2026-12-18.log)。

### 2.5 摄像头（BCM1570）

- `facetimehd-dkms 0.7.2` + `facetimehd-data 5.1.5769-2` 已安装，固件 5.60.0。
- `/dev/video0`：1280×720 YUYV/YVYU @ 30fps；`v4l2-ctl` 抓一帧 1,843,200 字节，
  Y 平面均值 105.6、std 40.8、min 7 / max 248，不是黑帧。
- 模型 `CAMERA_IO_MODE="rw"`，Pantheon Camera 使用 `pantheon-camera-v4l2`；应用内画面待人工确认。
- 原始记录：[`hardware/camera-test-2026-12-18.log`](hardware/camera-test-2026-12-18.log)。

### 2.6 键盘/触控板：USB bcm5974，不是 applespi

- Linux `lsusb`：USB `05ac:0274`（Apple Internal Keyboard / Trackpad）；`hid_apple` + `bcm5974`；
  `/proc/bus/input/devices` 同时有 `Apple Inc. Apple Internal Keyboard / Trackpad` 与 `bcm5974`。
- 不是 SPI/applespi；不要装 applespi 睡眠 hook。12,1 在 Linux 下也是 USB bcm5974（`05ac:0273`），
  macOS 的 `AppleHSSPI` 条目不代表 Linux 需要 applespi。
- Fn 模式在 `hid_apple`（默认媒体键优先）；要 F1–F12 可写
  `/etc/modprobe.d/hid_apple.conf` 的 `options hid_apple fnmode=2` 并重建 initramfs。
- 触控板 Force 压感、手势、Fn/快捷键、外接 USB 键鼠待人工验证。

### 2.7 GPU、显示与混合显卡

- **当前 Linux 只暴露 AMD R9 M370X**（`1002:6821`，Venus XT，2 GB）；
  `lspci` 没有 Intel Iris Pro 5200（`8086:0d26`），`i915` 未加载。
  `amdgpu` 驱动并点亮显示器（`/dev/dri/card1`），LightDM/Gala Wayland 正常。
- 背光为 `gmux_backlight`（max 1023）；`brightnessctl` 可识别。
- Arch Wiki 11,4+ 条目提到 `apple_set_os` 可启用核显、混合显卡用 PRIME；本机未启用 iGPU。
  需要时研究 `apple_set_os`/EFI 变量或 Limine 链式加载方案；当前显示/GPU 栈可用，但只有 dGPU，
  可能影响功耗/续航。**Vulkan/PRIME、长续航未测**。
- dGPU 的 VBIOS/ROM 在 EFI/硬件中，不是 Linux 可替换文件；macOS 的 AGX/AMD 容器只作研究。
- 内核日志显示 `amdgpu` 初始化 VERDE、UVD/VCE、Display Core 成功；`apple_gmux` 找到 gmux 4.0.20。
- `i915.enable_rc6=0` 等 Arch Wiki 笔记针对核显，当前 iGPU 未暴露，不适用。

### 2.8 存储与双系统分区

- `lsblk`：`sda1` 200M Apple EFI（未动）；`sda2` 28G APFS/macOS；`sda3` 8G swap；
  `sda4` 4G vfat ESP `/boot`（Limine）；`sda5` 100G btrfs CACHY_ROOT（含 `/var/tmp` 子卷）；
  `sda6` 325.7G btrfs CACHY_HOME `/home`。
- 原 Apple ESP 209.7 MB 不足 Limine/GRUB；已新建 4 GB ESP，`sda1` 的 `EFI/APPLE` 未格式化。
- Limine 默认启动 CachyOS；macOS 与原 APFS 保留在 `sda2`。
- Apple SSD SM0512G 是 PCIe AHCI（`144d:a801`），**不要**套 10,1/13,2 的 NVMe D3cold 规则。
- FileVault Off、macOS SIP enabled；Linux 未启用 Secure Boot（Mac 不支持）。
- 机身无 USB-C、无 RJ45；安装盘用 USB-A，首次网络用 USB 以太网/手机共享。

### 2.9 AMD 独显机型安装 Pantheon 的 Xorg 冲突（重要）

- 现象：CachyOS 安装器/chwd 在 AMD 独显机器上显式安装了 `xf86-video-amdgpu`
  （本机当时 25.0.0-2.1），而 Pantheon 包组要从 `cachyos-extra-v3` 安装
  `xorg-server 21.1.26-1.1`（提供 X-ABI-VIDEODRV_VERSION=25.2）。pacman 报：
  `xorg-server-21.1.26-1.1 and xf86-video-amdgpu-25.0.0-2.1 are in conflict
  (X-ABI-VIDEODRV_VERSION<28)`，`bootstrap.sh --desktop pantheon` 在 `desktop-pantheon.sh` 内退出。
- 修复：移除可选的 `xf86-video-amdgpu`（`sudo pacman -R xf86-video-amdgpu`），
  Xorg 走内核 `amdgpu` + `modesetting`，Pantheon 的 Wayland 会话不受影响。
  本机已移除并完成安装。
- 仓库已在 `scripts/cachyos/desktop-pantheon.sh` 加入保护：在 `xorg-server` 尚未安装的
  机器上，若检测到 `xf86-video-amdgpu` 则先移除它。该修复对 11,5 等 AMD 独显机型可复现；
  已有 Xorg 配置的机器不会被无条件改动。
- 注意：`pantheon-camera-v4l2` 与包组里的 `pantheon-camera` 冲突也由脚本临时移除处理；
  摄像头步骤随后重新装回 v4l2 版本。

### 2.10 未完成 / 待人工验收

- [ ] 听感确认：内置扬声器低音（woofer）、高音单元、耳机插拔、内置麦克风录音。
- [ ] 蓝牙：配对、蓝牙音频/键鼠、温重启后控制器恢复（看 `journalctl -u apple-bt-recover`）。
- [ ] 雷电 2：接设备、热插拔、睡眠恢复。
- [ ] SD 读卡器、键盘 F1–F12/Fn、快捷键、触控板多手势与 Force 按压。
- [ ] Pantheon Camera 应用内画面。
- [ ] 合盖/长时间睡眠、电量与 s2idle 对比（当前仅 RTC 2 分钟 deep 测试）。
- [ ] 屏幕/显示流畅度、Vulkan/PRIME、Wine 游戏实际启动（dGPU 当前为唯一显示 GPU）。
- [ ] 如需省电：研究启用 Iris Pro 5200（`apple_set_os` 等）并验证混合显卡。
- [ ] TLP/thermald/mbpfan 长期调优（当前 PPD balanced；thermald 未启用）。

## 3. 验收命令

```bash
sudo ./scripts/cachyos/verify.sh --model macbookpro11-5

lspci -nnk -d 14e4:43ba        # Wi-Fi 驱动
iw dev wlan0 link              # 5 GHz / 速率 / 信号
bluetoothctl show              # 蓝牙控制器
ls /dev/video0                 # 摄像头
cat /sys/power/mem_sleep       # s2idle [deep]
grep LID0 /proc/acpi/wakeup    # 本机应保持 enabled
systemctl is-active lightdm apple-bt-recover mbpfan keyd power-profiles-daemon
systemctl --failed --no-pager
sensors                        # 温度/双风扇
```

## 4. 参考

- [Arch Wiki Laptop/Apple](https://wiki.archlinux.org/title/Laptop/Apple)（12,1/11,4+ 条目）
- [Arch Wiki Broadcom wireless](https://wiki.archlinux.org/title/Broadcom_wireless#BCM43602_802.11ac_Wireless_LAN_SoC)（BCM43602 的 `brcmfmac.feature_disable=0x82000`）
- [kernel bug 193121](https://bugzilla.kernel.org/show_bug.cgi?id=193121)（BCM43602 NVRAM，本机未使用）
- [omarchy PR #11616](https://github.com/omacom/omarchy/pull/11616)（2015–2017 BCM43602 弱信号 NVRAM 基线）
- [omarchy #12217](https://github.com/omacom/omarchy/issues/12217)（12,1 CS4208 woofer）
- [omarchy #12120](https://github.com/omacom/omarchy/issues/12120) /
  [PR #15413](https://github.com/omacom/omarchy/pull/15413)（Apple USB Broadcom 蓝牙温重启 reset）
- 项目同芯参考：[13,2 compatibility](../macbookpro13-2/compatibility.md)、
  [12,1 compatibility](../macbookpro12-1/compatibility.md)
