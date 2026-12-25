# MacBookPro5,1：Debian 13.8 安装与项目基线（2026-12-24）

> 状态：**Debian 13.8 XFCE 已安装；系统基线、CLI P0–P3、legacy-fruit-shell
> `8bce312`、全局菜单补丁与项目跨机型默认已完成并通过重启验证。**
> 2026-12-24 晚按发起人要求补装 **Chromium + Wine 游戏**（见 [`docs/35`](35-macbookpro5-1-chromium-wine.md)）；
> （见 [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)）；水果忍者默认不装。
> HDD/2 GB 性能调优见 [`docs/38`](38-macbookpro5-1-hdd-performance.md)。
> 相关：[机型 README](../../models/macbookpro5-1/README.md)、
> [硬件实测](../../models/macbookpro5-1/hardware.md)、
> [兼容性](../../models/macbookpro5-1/compatibility.md)、
> [入库记录](33-macbookpro5-1-intake.md)。

## 1. 系统与磁盘

- Debian **13.8 (trixie)**，kernel `6.12.117+deb13-amd64`，XFCE **4.20.2**，LightDM 1.32。
- 用户 `owner`（安装后原本**不在 sudo 组**，已由本轮加入，仍用密码 sudo）。
- 分区（安装器实际结果，**Windows XP / Boot Camp 分区已被移除**）：

```text
sda1  200 MiB   vfat    EFI         Apple ESP，/boot/efi（沿用，未格式化）
sda2   29.3 GiB hfsplus Hackintosh HD  macOS 保留
sda3  619.9 MiB hfsplus Recovery HD    macOS Recovery 保留
sda4    5.3 GiB swap
sda5  197.3 GiB ext4    /           已用约 5.5 GiB / 可用约 178 GiB
```

- EFI 引导项：`debian`（shimx64）+ `Mac OS X`；`/boot/efi/EFI/APPLE/EXTENSIONS/Firmware.scap`
  哈希仍为 `ee783355…`（与安装前一致）。
- **注意**：macOS 时期的机型专属 `EFI/APPLE/FIRMWARE/MBP51_007E_06B_LOCKED.scap`
  在当前 ESP 中已不存在（重新分区/安装后未保留）；该文件已归档在
  `models/macbookpro5-1/firmware/macos-only/`，需要时可回拷。
- APT：USTC 源；为 BCM4322 的 b43 驱动启用了 `contrib non-free`。
- `/tmp` 已按项目默认 bind 到 `/var/tmp`（`findmnt /tmp` =
  `/dev/sda5[/var/tmp] ext4`），重启后验证。

## 2. 硬件首轮实测

| 部件 | 结果 |
|---|---|
| CPU | P8600 2.40 GHz ×2；`acpi-cpufreq`，TLP AC `performance` |
| 内存 | 1.7 GiB 可用；zram0 859 MiB（lz4，swap）+ earlyoom active |
| GPU | `nouveau` 同时绑定 9400M（NVAC）与 9600M GT（G96）；**桌面渲染在 9400M**：`glxinfo -B` → NVAC、Mesa 25.0.7、direct rendering |
| 背光 | **`gmux_backlight`**（Apple GMUX 1.7.3），0–77978，当前 16083；nouveau 按设计不注册自己的背光 |
| Wi-Fi | **b43** + `firmware-b43-installer 1:019-14`；`wlan0` 出现并能扫描到 2.4G/5G（含 `Home_5G` 信道 149）；**尚未关联**（机器上没有 PSK） |
| 蓝牙 | `btusb`，`hci0` UP RUNNING；芯片 `05ac:8213`，需要的内核 reset quirk 已生效 |
| 音频 | ALC889A（`0x10ec0885` / SSID `0x106b:4000`）；`/etc/modprobe.d/51-snd-hda-mb5.conf` 写 `model=mb5`；880 Hz 播放时内置麦克风 RMS 1.4k→20k、880 Hz 能量升高约 6 个数量级，**扬声器+内置麦克风链路可用** |
| 摄像头 | Built-in iSight `05ac:8507`，UVC；`v4l2-ctl` 抓 5 帧 640×480 YUYV（3,072,000 B），亮度均值 99，**非黑帧** |
| 键盘/触控板 | `bcm5974`：Tapping=1、NaturalScrolling=1；keyd 匹配 `05ac:0236` Apple Internal Keyboard，忽略 bcm5974 |
| 风扇/温度 | 左右风扇 2001 / 2001 RPM；CPU ~56.5 °C、GPU ~69.5 °C（AC、空闲） |
| 电池 | **Linux 电量计读数异常**：`charge_full=65,259,000 µAh` vs 设计 4,600,000 µAh，`capacity=1419%`、upower 714 Wh；macOS 安装前读数为 ~22%（Check Battery）。**不要相信 Linux 百分比**，按插电使用 |
| 存储 | Hitachi HTS543225L9SA02 232.9 GB，5400 rpm；`smartctl` **PASSED**，通电 2228 h，温度 26 °C |

## 3. 项目跨机型默认

- NTP：`systemd-timesyncd` + `configs/systemd/timesyncd.conf.d/10-timesyncd.conf`，
  `System clock synchronized: yes`。
- S3 deep：`SuspendState=mem`、`MemorySleepMode=deep`、`/sys/power/mem_sleep` =
  `s2idle [deep]`；logind 合盖 suspend；XFCE 已释放 `handle-lid-switch`。
  **实际挂起/唤醒仍需人工测试**。
- LightDM：`greeter-hide-users=false`，autologin 已禁用（装机验证时曾临时开启
  autologin，验证后已移除）。
- XFWM4：`placement_mode=center`、`placement_ratio=100`、`wrap_windows=false`。
- NetworkManager：`wifi.powersave=2`（关闭省电）。
- `nm-applet` 延迟自启动；`fstrim.timer` active。
- mbpfan 2.4.0（58/74/86，双风扇）、TLP 1.8.0、keyd 2.5.0、blueman、zram-tools、
  earlyoom 全部 active，无 failed unit。

## 4. CLI P0–P3

- P0：`install-cli-tools.sh` 30 个包；`bat`/`fd` 通过 `/usr/local/bin` 链接可用。
- P1：zsh 5.9 + 配置，默认 shell → `/usr/bin/zsh`。
- P2：Neovim 0.10.4 + 7 个离线 Lazy 插件，`checkhealth` 无致命错误。
- P3：`macbook-terminal-run` 已安装；desktop 覆盖保持默认关闭。

## 5. legacy-fruit-shell（`8bce312`）

- 源码：`~/.local/share/legacy-fruit-shell`，与上游 `8bce312` 一致
  （Decouple theme switching from wallpaper entirely）。
- 安装内容：EasySur-Light / WhiteSur-light、Fruit-Light Plank、Plank Reloaded
  `0.11.179`、Podium X11、fcitx5 + pinyin、主题切换面板插件
  `fruit-theme-toggle`。
- 面板插件列表：`27,1,21,22,23,24,25,29,26`；时钟 `digital-layout=0`（上日期下时间）。
- AppMenu：已从 Debian 源码构建并应用
  `patches/vala-panel-appmenu-desktop-menu.patch` 与
  `patches/vala-panel-appmenu-no-forced-expand.patch`，原版备份
  `libappmenu-xfce.so.orig-25.04+dfsg-1.bak`；`/plugins/plugin-1/plugins/plugin-1/expand=false`。
- `/etc/profile.d/vala-panel-appmenu.sh` 已禁用（`.disabled`）；XSettings
  `/Gtk/Modules` 不存在；GTK 模块只由 `~/.config/gtk-3.0/settings.ini` 提供。
- 壁纸：六张资产安装到 `/usr/share/backgrounds/legacy-fruit-shell/`，
  `register-wallpapers.sh` 注册了系统目录软链、GTK 书签与用户目录链接；
  **当前壁纸仍是 Debian 默认 `desktop-base`，项目不强制默认壁纸**。

### 主题与壁纸解耦验收（本轮重点）

- `theme-ctl.sh status` 只输出 `mode=light`；`theme-ctl.sh dark-wallpaper/set-wallpaper`
  已不存在。
- 实际切换 light → dark → light：`Net/ThemeName` 变为 EasySur-Dark 再回到 EasySur-Light，
  **两次 `xfconf-query -c xfce4-desktop` 的 `last-image` 都保持
  `/usr/share/images/desktop-base/default` 不变**。
- 主题部件右键只有“打开外观设置…”，没有深色壁纸开关/选择器。

## 6. 验收清单

- [x] Debian 13.8 启动、X 会话、LightDM 显示用户、无 autologin
- [x] `/tmp` bind `/var/tmp`（重启验证）
- [x] USTC 源 + contrib/non-free；b43 固件安装
- [x] Wi-Fi 驱动与扫描（2.4G/5G）；关联/吞吐**待 PSK**
- [x] 蓝牙 `hci0`；配对/音频**待测**
- [x] 音频 `model=mb5` + 扬声器/内置麦克风链路
- [ ] 耳机/外接麦克风/Line In/S-PDIF 人工听感
- [x] 摄像头 5 帧非黑
- [x] GPU 9400M 渲染 + gmux 背光节点
- [ ] 9600M GT 使用/禁用策略；VA-API/VDPAU
- [x] 触控板 tapping/自然滚动；keyd 匹配键盘
- [ ] F3/F4/F9–F11/CapsLock 物理按键实测
- [x] 风扇/温度/SMART
- [ ] 电池健康（Linux 读数不可信，需按 macOS 基线评估更换）
- [ ] S3 实际挂起/唤醒
- [x] mbpfan/TLP/keyd/zram/earlyoom/nm-applet/fstrim
- [x] CLI P0–P3
- [x] legacy-fruit-shell 8bce312 + 面板插件 + 主题/壁纸解耦
- [x] appmenu 双补丁构建、expand=false、profile.d 禁用
- [ ] 桌面全局菜单目视确认（本轮只能程序化验证，未截图）
- [x] 壁纸资产注册，不设默认壁纸
- [x] PWA 5 个、Windows 字体 151 个、macOS 壁纸 53 个、DNS 锁定（180.76.76.76/8.8.8.8）
      与 LightDM greeter 背景；见 [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)
- [x] Podium X11 修复 Xfce 壁纸识别（`2b05184` + `30e5a42`，v0.1.2），`doctor` 显示真实壁纸；见
      [`docs/37`](37-podium-x11-xfce-wallpaper.md)

## 7. 明确未做 / 下一步

1. **Chromium 与 Wine 游戏已装**（见 [`docs/35`](35-macbookpro5-1-chromium-wine.md)）；
   （[`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)）。
2. Wi-Fi 关联与吞吐测试需要提供 `Home_5G`（或其它目标 SSID）的 PSK；
   当前只有驱动/扫描证据。
3. S3 挂起/唤醒需要人工合盖或 `systemctl suspend` 后物理唤醒验证。
4. 蓝牙配对（鼠标/耳机）与音频；耳机口/外接麦克风/JACK sense（MB5 已知不完美）。
5. 电池读数异常：Linux `charge_full` 明显放大；保持按插电使用，换电池另议。
6. 9600M GT / GMUX 切换策略未定；当前默认 9400M 渲染，先保持稳定。
7. `Firmware.scap` 未变；`MBP51` capsule 已从 ESP 消失（归档在仓库），不要刷写。
