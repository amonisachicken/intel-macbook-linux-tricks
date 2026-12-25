# 兼容性与验收 — MacBookPro5,1

> **状态（2026-12-24）：Debian 13.8 XFCE 已安装；系统基线、CLI P0–P3、
> legacy-fruit-shell `8bce312`、appmenu 双补丁、项目跨机型默认已完成并重启验证。**
> Podium X11 已修复 Xfce 壁纸识别。
> 实测细节见 [`docs/34`](../../docs/debian/34-macbookpro5-1-baseline.md)；
> 入库记录见 [`docs/33`](../../docs/debian/33-macbookpro5-1-intake.md)；
> 硬件见 [`hardware.md`](hardware.md)、固件见 [`firmware/README.md`](firmware/README.md)。

## 0. 发行版选择

**实际采用 Debian 13 XFCE**。理由与入库时一致：

| 维度 | 本机情况 | 结论 |
|---|---|---|
| CPU | Core 2 Duo P8600，64-bit，SSE4.1，无 AVX | 只到 x86-64-v1；CachyOS 优化包用不上 |
| 内存 | 2 GB（可升 8 GB） | Debian 13 XFCE + zram/earlyoom 更稳 |
| GPU | NVIDIA 9400M + 9600M GT | `nouveau` 实测可用；项目已有 3,1 经验可参考 |
| 无线 | BCM4322（brcmsmac 不支持） | 用 Debian `b43` + `firmware-b43-installer` 实测可行 |
| 项目基线 | 脚本、`model.conf`、legacy-fruit-shell 都按 Debian | 沿用 Debian |

## 1. 兼容性总表（实测）

| 部件 | 状态 | 驱动 / 包 | 实测与待验点 |
|---|---|---|---|
| CPU / 平台 | ✅ | acpi-cpufreq + TLP | P8600 双核；AC `performance`，BAT `ondemand` |
| 内存 | ✅ / 2 GB | zram-tools + earlyoom | zram0 859 MiB（lz4）；2 GB 下未装重型可选层 |
| GPU / 显示 | ✅ | `nouveau`（9400M NVAC + 9600M G96） | 桌面在 9400M；Mesa 25.0.7；direct rendering；1440×900 |
| 背光 | ✅ | `gmux_backlight` | 0–77978，GMUX 1.7.3；nouveau 不注册自身背光 |
| 双 GPU / 切换 | ⚠️ 未定 | GMUX | 9600M 仅绑定未使用；切换策略与 VA-API/VDPAU 未测 |
| Wi-Fi | ✅ 驱动 / ⏳ 关联 | `b43` + `firmware-b43-installer 1:019-14` | `wlan0` 扫描 2.4G/5G（Home_5G 信道149）；无 PSK，未关联/未测吞吐 |
| 蓝牙 | ✅ 驱动 / ⏳ 配对 | `btusb` + `btbcm` | `hci0` UP RUNNING（05ac:8213）；无需 `.hcd`；配对/音频待测 |
| 音频 | ✅ 部分 | `snd_hda_codec_realtek` + `model=mb5` | 880 Hz 播放可被内置麦克风检出（RMS 1.4k→20k）；耳机/外接麦/S-PDIF 待测 |
| 摄像头 | ✅ | `uvcvideo` | 05ac:8507 抓 5 帧 640×480 YUYV，非黑；不要 `facetimehd` |
| 键盘 / 触控板 | ✅ 驱动 / ⏳ 物理键 | `hid_apple` + `bcm5974` + keyd | bcm5974 tapping/自然滚动；keyd 匹配 05ac:0236；F 键/CapsLock 待人工 |
| 风扇 / 温度 | ✅ | applesmc + mbpfan 2.4.0 | 双风扇 2001/2001 RPM；CPU ~56.5 °C、GPU ~69.5 °C |
| 电池 | ⚠️ 读数异常 | upower | Linux `charge_full` 65.259 Ah（设计 4.6 Ah）、capacity 1419%；macOS ~22%/Check Battery；按插电使用 |
| 存储 | ✅ | ahci + smartmontools | HTS543225L9SA02 PASSED，2228 h，26 °C，5400 rpm |
| 睡眠 | ⚠️ 待实测 | S3 deep | 配置已验证（`[deep]`、logind 合盖）；实际挂起/唤醒待人工 |
| EFI / 双系统 | ✅ | GRUB/shim + Apple ESP | `debian` + `Mac OS X`；`Firmware.scap` 哈希未变；MBP51 capsule 已不在 ESP（仓库有归档） |
| 桌面 / 全局菜单 | ✅ / ⏳ 目视 | legacy-fruit-shell `8bce312` + 双补丁插件 | 面板 `27,1,21,22,23,24,25,29,26`；时钟 dual；`expand=false`；桌面菜单目视待确认 |
| 主题 / 壁纸解耦 | ✅ | `8bce312` | light→dark→light 壁纸 `last-image` 不变 |
| Podium X11 壁纸 | ✅ | 修复版 `2b05184` + `30e5a42`（v0.1.2） | 优先 `xfconf-query` 读 Xfce 壁纸；workspace 级 `last-image` → `image-path` → 普通 `last-image`；`doctor` 显示用户壁纸 10-6.png；跨机型脚本待其余机型执行（[`docs/37`](../../docs/debian/37-podium-x11-xfce-wallpaper.md)） |
| HDD/2 GB 性能调优 | ✅ | zram/BFQ/noatime/服务停用/Chromium 参数 | 运行时已验证；启动时间收益需下次重启确认；详见 [`docs/38`](../../docs/debian/38-macbookpro5-1-hdd-performance.md) |

## 2. 实际安装与分区

```text
sda1  200 MiB   vfat    EFI            Apple ESP / /boot/efi（未格式化）
sda2   29.3 GiB hfsplus Hackintosh HD  macOS 10.5.8 保留
sda3  619.9 MiB hfsplus Recovery HD
sda4    5.3 GiB swap
sda5  197.3 GiB ext4    /              约用 5.5 GiB / 可用约 178 GiB
```

- **Windows XP / Boot Camp 已被移除**（安装时选择），混合 MBR 不再存在；
  当前是纯 GPT。
- `owner` 安装后原本不在 sudo 组，本轮已加入（仍密码 sudo）。
- autologin 已禁用；greeter `greeter-hide-users=false`，显示并默认选中 `owner`。
- `/tmp` bind `/var/tmp` 已重启验证。
- APT：USTC，启用 `contrib non-free`（b43 固件需要）。

## 3. 重点结论与坑

### 3.1 双 NVIDIA GPU：9400M 渲染可用，无需 noaccel

- 两块 GPU 都由 `nouveau` 绑定；桌面渲染在 9400M（NVAC），Mesa 25.0.7 直接渲染。
- **不要**照搬 3,1 的 `nouveau.noaccel=1`；本机未使用也未需要。
- 背光由 **`gmux_backlight`** 处理（Apple GMUX 1.7.3）；nouveau 按设计不注册自己的
  背光接口，这属于正常行为，不是缺陷。
- 9600M GT（G96）仅被绑定，未参与桌面；双 GPU 切换/禁用和 VA-API/VDPAU 未测。

### 3.2 BCM4322：b43 + Debian 固件，而非 brcmsmac/wl

- `brcmsmac` 不支持 `14e4:432b`；首次启动 `b43` 因缺固件失败。
- 安装 `firmware-b43-installer`（来自 `contrib`）后，`wlan0` 出现，
  `b43-phy: Loading firmware version 784.2`。
- 5 GHz 信道 149 可见；**尚未关联**（无 PSK），吞吐/稳定性待测。
- 当前**不需要** `broadcom-sta-dkms`（`wl`）或 DKMS；若以后 b43 吞吐不可接受，
  再评估 `wl`，并按 4,2 的 blacklist 规则切换（不要同时加载）。

### 3.3 音频 ALC889A：`model=mb5`

- codec `0x10ec0885`，SSID `0x106b:4000`；写
  `/etc/modprobe.d/51-snd-hda-mb5.conf`（`options snd-hda-intel model=mb5`）。
- 880 Hz 播放时内置麦克风能检出同频（RMS 1.4k→20k，能量升约 6 个数量级），
  扬声器与内置麦克风链路可用。
- 耳机、外接麦克风、Line In、S/PDIF 尚未人工验收；MB5 的耳机 JACK sense
  在内核注释里已知不完美。
- 不要套用 CS4206 的 `model=mbp55` 或 `CS420X_MBA42`。

### 3.4 蓝牙 BCM2046B1

- USB `05ac:8213`，`btusb` + `btbcm`；`hci0` UP RUNNING；无需 `.hcd`。
- 配对、蓝牙音频待测。

### 3.5 电池读数异常、内存与 HDD

- **电池**：Linux 下 `charge_full=65,259,000 µAh`（设计 4,600,000 µAh）、
  `capacity=1419%`、upower `714.586 Wh`；macOS 安装前为 1019/4600 mAh、
  ~22%、Check Battery。**不要相信 Linux 的电池百分比/剩余时间**；按插电使用，
  更换电池或校准需要单独评估。
- **内存**：2 GB（2×1 GB DDR3 1067）；已装 zram 859 MiB + earlyoom；
- **存储**：5400 rpm HDD，SMART PASSED；换 2.5" SATA SSD 是可选的体验升级。

### 3.6 EFI 与固件

- Apple ESP 未格式化，`Firmware.scap`（`ee783355…`）与安装前一致。
- 机型专属 `MBP51_007E_06B_LOCKED.scap` 在当前 ESP 中已不存在（安装/重分区后
  没有保留）；仓库 `firmware/macos-only/` 中有归档，需要时可回拷，**但不要刷写**。
- 引导项：`debian`（shimx64）+ `Mac OS X`；macOS 10.5.8 与 Recovery 保留。

### 3.7 macOS 10.5.8

- 保留作回滚；本轮未升级 macOS、未刷固件、未改 NVRAM。
- 日常联网与浏览器使用应走 Debian；10.5.8 不适合现代网页。

## 4. 验收清单

### 安装与引导

- [x] Debian 13.8 XFCE 启动，1440×900
- [x] `debian` + `Mac OS X` 引导项；macOS / Recovery 保留
- [x] Apple ESP `Firmware.scap` 哈希未变
- [x] USTC 源、`apt update` 正常
- [x] autologin 禁用；greeter 显示并默认选中 `owner`
- [x] `/tmp` bind `/var/tmp`（重启验证）
- [x] NTP、S3 配置、Wi-Fi 省电关闭、nm-applet 延迟启动、`fstrim.timer`
- [x] XFWM4 居中（`placement_mode=center`、`placement_ratio=100`）

### 硬件

- [x] GPU `nouveau` 9400M 渲染，Mesa 25.0.7，direct rendering
- [x] 背光 `gmux_backlight` 节点与可调性
- [ ] 9600M GT 使用/禁用策略、VA-API/VDPAU
- [x] Wi-Fi `b43` 固件、`wlan0`、2.4G/5G 扫描
- [ ] Wi-Fi 关联/吞吐（需 PSK）
- [x] 蓝牙 `hci0` UP RUNNING
- [ ] 蓝牙配对/音频
- [x] 音频 `model=mb5`；扬声器 + 内置麦克风 880 Hz 链路
- [ ] 耳机、外接麦克风、Line In、S/PDIF
- [x] 摄像头 05ac:8507 抓 5 帧非黑
- [x] 触控板 bcm5974 tapping/自然滚动；keyd 匹配键盘
- [ ] F3/F4/F9–F11、左 Command、CapsLock、触控板手势
- [x] 风扇/温度读数；mbpfan active
- [x] SMART PASSED、HDD 型号/转速
- [ ] 电池校准或更换评估（Linux 读数不可信）
- [ ] S3 实际挂起/唤醒

### 桌面与内容

- [x] CLI P0–P3（30 包、zsh 5.9、Neovim 0.10.4 + 7 插件、terminal wrapper）
- [x] legacy-fruit-shell `8bce312`：EasySur-Light / WhiteSur-light / Fruit Plank /
      Plank Reloaded 0.11.179 / Podium / fcitx5 pinyin
- [x] 面板 `27,1,21,22,23,24,25,29,26`；时钟 `digital-layout=0`
- [x] appmenu 双补丁构建；`expand=false`；profile.d 禁用；XSettings `/Gtk/Modules` 删除
- [x] 主题/壁纸解耦（切换主题不改壁纸）
- [x] 壁纸资产注册（只注册，不设默认）
- [ ] 桌面全局菜单目视确认（本轮仅程序化验证）
- [x] Chromium + Wine 游戏已装（`~/Games` 8 个，Podium 99/11 游戏）；水果忍者未装
- [x] PWA 5 个、Windows 字体 151 个、macOS 壁纸 53 个、DNS 锁定；greeter 背景
- [x] Podium X11 修复 Xfce 壁纸识别（`doctor` 显示真实壁纸）
- [ ] Wine 游戏声音/存档、季节版激活码、全部 Win7 小游戏逐一启动
- [ ] Chromium 首次 Keyring 解锁与 PWA 页面/内存长测
- [ ] 下次 LightDM 启动目视确认 greeter 背景 10.7/10-7.png
- [ ] 其余三台（3,1/4,2/5,1）运行 `install-podium-x11.sh` 更新 Podium
- [x] HDD/2 GB 性能调优（zram 1.3 GiB、BFQ/read_ahead、noatime、停用后台服务、Chromium 低内存参数）
- [ ] 下次重启确认 `systemd-analyze` 启动耗时下降与 fstab/udev 规则生效

## 5. 明确不要做

- ❌ 不要重排整盘或覆盖 macOS / Recovery / Apple ESP；Windows 分区已删除，不要再“恢复”。
- ❌ 不要格式化 Apple ESP；不要刷写 `Firmware.scap` 或 `MBP51` capsule。
- ❌ 不要照抄 3,1 的 `nouveau.noaccel=1`；本机 9400M 渲染正常。
- ❌ 不要用 `brcmsmac` 驱动 BCM4322；当前 b43 可用，切换 `wl` 需按 4,2 规则做并回归。
- ❌ 不要套用 CS4206 的音频 quirk；本机是 ALC885/MB5。
- ❌ 不要安装 `facetimehd`（05ac:8507 是 UVC）。
- ❌ 不要相信 Linux 电池百分比；不要用它判断续航。
- ❌ 不要只读 `xfce4-desktop.xml` 判定 Podium 壁纸，也不要把 `monitor0/last-image` 当当前壁纸；`podium-x11` 必须包含 `2b05184` + `30e5a42`（v0.1.2）修复。
- ❌ 不要重新引入“明暗主题联动壁纸”；上游 `8bce312` 已彻底解耦。
- ❌ 不要安装水果忍者（默认）；不要升级 WineHQ 到 12.x。
