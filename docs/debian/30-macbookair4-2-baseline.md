# MacBookAir4,2：Debian 13 安装、基线验收（2026-12-19 晚）

> 状态：**Debian 13.8 XFCE 已安装；首轮硬件验收、项目跨机型默认、CLI P0–P3、
> legacy-fruit-shell、全局菜单与 xfdesktop 补丁已完成。**
> 本文记录基线时点；基线时可选内容层尚未安装。**2026-12-20 已按发起人要求补装
> 完整可选层，并因 4,2 `brcmsmac` 降速改用 `wl`；见
> [`docs/31`](31-macbookair4-2-optional-layer.md)。**
> 相关：[入库记录](29-macbookair4-2-intake.md)、
> [机型 README](../../models/macbookair4-2/distros/debian/README.md)、
> [硬件档案](../../models/macbookair4-2/distros/debian/hardware.md)、
> [兼容性/验收清单](../../models/macbookair4-2/distros/debian/compatibility.md)。

## 1. 系统与磁盘

- Debian 13.8 (trixie)，kernel `6.12.117+deb13-amd64`，XFCE **4.20.1**，LightDM，X11。
- 用户：`owner`（uid 1000），**已加入 sudo 组**；仍为密码登录。
- APT：**USTC**；`/etc/apt/sources.list` 由项目脚本写入（原文件已备份）。
- 实际磁盘布局（`lsblk`）：

| 分区 | 大小 | 文件系统 / 标签 | 用途 |
|---|---|---|---|
| `sda1` | 209.7 MB | vfat `EFI` | Apple ESP；Debian `/boot/efi`，**Apple 固件哈希未变** |
| `sda2` | 27.5 GiB | HFS+ `Hackintosh HD` | macOS 10.8.5；保留 |
| `sda3` | 619.9 MiB | HFS+ `Recovery HD` | macOS Recovery；保留 |
| `sda4` | 512 MiB | vfat `ESP` | **空**；保留 |
| `sda5` | 32 GiB | ext4 `/` | Debian 根；验收完成时用 5.5 GiB、余 25 GiB |
| `sda6` | 4 GiB | vfat | **空**；保留 |
| `sda7` | 156.3 GiB | btrfs `CACHY` | **空**；保留，未回收 |
| `sda8` | 12.8 GiB | swap | swap |

- 安装时实际用了 **p5 32 GiB 根 + p8 swap**，而不是把入库时的 220.7 GB 分区整块
  格式化。p4/p6/p7 均为空，**没有删除/回收**；后续如需扩容或迁移 `/home`，需另确认。
- EFI：`EFI/APPLE/EXTENSIONS/Firmware.scap` 哈希仍为
  `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`；
  `EFI/APPLE` 下没有 `MBA41*.scap`。EFI 引导项：`debian`（当前）+ `Mac OS X`。
- `/tmp` 已按项目默认 bind 到 `/var/tmp`；重启后 `findmnt /tmp` 为
  `/dev/sda5[/var/tmp]`（ext4），`tmp.mount` active，无 failed unit。
- LightDM 不保留自动登录；验收期间临时启动过一次自动登录会话，结束后已删除该
  drop-in，并运行 `install-password-login.sh --user owner` 固化
  `/etc/lightdm/lightdm.conf.d/60-no-autologin.conf`。**当前会话仍保持登录，
  下次开机需要密码。**

## 2. 已应用的系统基线

### 2.1 跨机型默认

- USTC 源；`apt-get update` 通过。
- 国内 NTP（`ntp.aliyun.com`、`ntp.ntsc.ac.cn`；`time.apple.com` 仍可见），
  `systemd-timesyncd` 已同步。
- NetworkManager：`/etc/NetworkManager/conf.d/99-macbook-wifi-powersave.conf`
  关闭 Wi-Fi 省电；运行时 `iw` 显示 `Power save: off`。
- logind/S3：`HandleLidSwitch=suspend`、
  `HandleLidSwitchExternalPower=suspend`；sleep drop-in 为
  `SuspendState=mem` + `MemorySleepMode=deep`；`/sys/power/mem_sleep` =
  `s2idle [deep]`；XFCE 已释放 `handle-lid-switch` 抑制。
- `nm-applet` 延迟/重试自启动（`/usr/local/bin/nm-applet-delayed`）。
- `fstrim.timer` active/enabled。
- `/tmp` bind `/var/tmp`（见上）。
- LightDM 自动登录禁用（见上）。

### 2.2 机型专属配置

仓库副本在 ../models/macbookair4-2/config/：

| 源文件 | 安装到 | 说明 |
|---|---|---|
| `mbpfan.conf` | `/etc/mbpfan.conf` | 初始 58/74/86，polling 2 |
| `tlp.d/50-macbookair4-2.conf` | `/etc/tlp.d/` | AC performance / BAT schedutil；Wi-Fi 省电关闭 |
| `keyd/default.conf` | `/etc/keyd/default.conf` | F9–F11、左 Command、CapsLock；排除 `Video Bus` |
| `X11/xorg.conf.d/30-bcm5974-tapping.conf` | `/etc/X11/xorg.conf.d/` | bcm5974 tap-to-click / 自然滚动 |
| `xbindkeys/xbindkeysrc` | `~/.xbindkeysrc` | F3 rofi、F4 Podium、CapsLock 组合 |
| `autostart/xbindkeys.desktop` | `~/.config/autostart/` | xbindkeys 自启动 |
| `appmenu/90-appmenu.conf` | `~/.config/environment.d/` | 仅代理标志，不设 `GTK_MODULES` |
| `gtk-3.0/settings.ini` | `~/.config/gtk-3.0/` | GTK appmenu 模块只从这里加载 |

已安装的关键包（均为 Debian 13 仓库版本）：

- `mbpfan 2.4.0`、`tlp 1.8.0`、`keyd 2.5.0`、`xbindkeys 1.8.7`、
  `blueman 2.4.4`、`libinput-tools 1.28.1`、`v4l-utils 1.30.1`、
  `guvcview 2.2.1`、`brightnessctl 0.5.1`、`rofi 1.7.5`、
  `smartmontools 7.4`、`xfce4-appmenu-plugin 25.04+dfsg-1`、
  `appmenu-gtk3-module 25.04-1`、`fcitx5 5.1.12`、
  `plank-reloaded 0.11.179-1`。
- CLI P0–P3：30 个包验收通过；zsh 5.9、Neovim 0.10.4 + 7 个 Lazy 插件
  （`checkhealth` 无致命错误）、terminal wrapper 默认关闭 desktop 覆盖。
- 服务：`keyd`、`mbpfan`、`tlp`、`bluetooth`、`NetworkManager`、`lightdm`、
  `fstrim.timer`、`tmp.mount` 均 active；无 failed unit。

### 2.3 legacy-fruit-shell 与全局菜单

- 源码：`$HOME/.local/share/legacy-fruit-shell`（仓库 `fdf9e9a`；
  已应用 `ffa5c84` 的 AppMenu 位置修复）。
- 主题/图标/壁纸：EasySur-Light、WhiteSur-light、6 张自由壁纸；
  `xfwm4` 按钮布局 `CHM|`，GTK `DecorationLayout=close,minimize,maximize:`。
- 顶部面板插件列表：`27,1,21,22,23,24,25,29,26`；
  时钟 `digital-layout=0`（上日期、下时间），日期 `周%a %m月%d日`、时间 `%H:%M`。
- Plank Reloaded 0.11.179 + Podium X11（用户级，运行中）；
  fcitx5 + pinyin 运行中；xbindkeys 运行中；`nm-applet` 运行中。
- xfce4-appmenu-plugin 已从 Debian 源码（25.04+dfsg-1）构建并打两个补丁：
  `patches/vala-panel-appmenu-desktop-menu.patch`（桌面菜单）和
  `patches/vala-panel-appmenu-no-forced-expand.patch`（禁止启动时强制
  `set_expand(true)`）；原版备份为 `libappmenu-xfce.so.orig-25.04+dfsg-1.bak`。
- **AppMenu 位置**：菜单条必须紧贴左侧 Apple 图标。上游 25.04 的
  `AppmenuPlugin.construct()` 无条件 `set_expand(true)`，会把菜单推到面板中间；
  已把该行改为 `set_expand(false)` 并重建插件。此外，`legacy-fruit-shell`
  的面板模板和 `apply-xfce.sh` 也把 `/plugins/plugin-1/plugins/plugin-1/expand`
  固定为 `false`；对应本地提交 `ffa5c84`。重启面板后复查该属性仍为
  `false`，桌面/终端截图中的菜单都已紧贴 Apple 图标。
- `/etc/profile.d/vala-panel-appmenu.sh` 已禁用；
  XSettings `/Gtk/Modules` 已删除，未设置全局 `GTK_MODULES`。
- 桌面菜单已验证为“桌面 / 文件 / 文档 / 音乐 / 图片 / 视频”，不是单个
  `Xfdesktop`；终端等普通 GTK 应用的全局菜单正常。

![Fruit Shell 桌面](assets/macbookair4-2-desktop.png)

![终端全局菜单](assets/macbookair4-2-global-menu.png)

## 3. 首轮硬件验收

| 部件 | 结果 | 说明 |
|---|---|---|
| CPU / 内存 | ✅ | i5-2557M 2C/4T；4 GB 板载，系统可用约 3.7 GiB |
| GPU / 3D | ✅ | `i915`；Mesa 25.0.7 `Intel HD Graphics 3000 (SNB GT2)`；OpenGL 3.3，direct rendering |
| VA-API | ✅ | 默认先尝试 iHD（失败）后回退 `i965`；H.264/MPEG2/VC1 解码与 H.264 编码入口可用 |
| 显示 | ✅ | eDP-1 1440×900；X11 桌面正常 |
| 屏幕背光 | ⚠️ | `acpi_video0` 0–15；root 下 `brightnessctl` 实测 15→10→15。普通用户直接写 sysfs 无权限 |
| 键盘背光 | ⚠️ | `smc::kbd_backlight` 0–255；root 下实测 0→128→0。F5/F6 键与普通用户权限待确认 |
| Wi-Fi | ✅（需长期观察） | `brcmsmac` 5 GHz 信道149，power save off，rfkill 无阻塞；上一启动周期完成了约 226 MB apt 下载，无断连；前/当前启动日志未见 brcmsmac 报错。4,2 历史告警风险仍在 |
| 蓝牙 | ⚠️ | `hci0` UP/RUNNING，无需 `.hcd`；5 秒扫描未发现设备，配对/音频待测 |
| 音频 | ⚠️ 部分 | CS4206 专用 `CS420X_MBA42`（pin 0x0b speaker / 0x0d mic）；未设 `model=mbp55`；880 Hz 播放时内置麦克风能检出同频信号，但录到电平较低，音量/音质需人工确认；耳机、外接麦克风、HDMI/DP 未测 |
| 摄像头 | ✅ | `uvcvideo`；`v4l2-ctl` 抓取 5 帧 640×480 YUYV，帧非空/非全黑；仅 YUYV，无 MJPG；不要装 `facetimehd` |
| 键盘 / 触控板 | ⚠️ | `bcm5974` 与 `hid_apple`；tap-to-click、自然滚动已启用；keyd 日志确认匹配 Apple Internal Keyboard；xbindkeys F3 实测打开 rofi；F4/Podium 与 F9–F11、CapsLock 物理键、三指手势待人工确认 |
| 输入法 | ✅ / 待人工 | fcitx5 运行；`fcitx5-remote -t` 实测可从 `keyboard-us` 切到 `pinyin`；CapsLock 物理切换和中文输入待人工确认 |
| 风扇 / 温度 | ✅ | applesmc + `mbpfan` active；风扇约 2001 RPM；实测 CPU 约 67 °C（室内/充电状态，非满载） |
| 电池 | ⚠️ 已确认降级 | upower：满充 36.12 Wh / 设计 50.25 Wh，capacity **71.88%**，473 循环；充电中 |
| 存储 | ✅ | SMART overall-health **PASSED**；根 ext4 用 5.5 GiB / 余 25 GiB |
| 睡眠 | ⚠️ 待实测 | S3 deep 配置与 `mem_sleep=[deep]` 已生效；**尚未实际挂起/唤醒**；4,2 历史合盖显示不灭问题需重点验证 |
| EFI / 双系统 | ✅ | Debian + Mac OS X 引导项；Apple `Firmware.scap` 哈希未变；macOS 10.8.5 与 Recovery 保留 |

补充：

- 当前启动仅见 2 条无害 `obexd`/`evolution-source-registry` 集成错误；
  `systemctl --failed` 为空。
- 音频测试用的 880 Hz WAV、录音、屏幕截图等临时文件均已清理。
- 测试期间临时启动过 LightDM 自动登录，验收后已移除并改为密码登录；
  当前会话不中断。

## 4. 尚未完成 / 下一步

1. **S3 实际睡眠/唤醒**：请合盖（或 `systemctl suspend`）后唤醒，确认进入
   `deep`、屏幕熄灭、Wi-Fi/蓝牙/音频/触控板恢复；4,2 的“合盖显示不灭”需重点看。
2. **音频人工验收**：内置扬声器音量/音质、耳机、外接麦克风、HDMI/DP；
   880 Hz 链路检测已通过但录到电平低，不能替代听感验收。
3. **键盘物理验收**：F4 → Podium、F9–F11 音量、左 Command → Ctrl、
   CapsLock 中英文切换；F3 已实测。
4. **触控板手势 / Bluetooth 配对**：三指手势、蓝牙耳机/键鼠配对与音频待测。
5. **背光权限**：目前 `brightnessctl` 改屏幕/键盘背光需 root；如要让普通用户
   直接调用，需另加 udev 权限规则，不在本次基线中擅自改。
6. **可选内容层**：2026-12-20 已按发起人要求补装（Chromium/精选应用、zram/earlyoom、
   [`docs/31`](31-macbookair4-2-optional-layer.md)；水果忍者仍默认不装。
   4,2 的 Wi-Fi 已因 `brcmsmac` 降速改用 `wl`，`owner` 加入 `render` 组。
7. **容量决定**：根分区 32 GiB，可选层并清理后约余 10 GiB；156.3 GiB 的 `sda7`
   （btrfs CACHY）和 p4/p6 仍然空。若迁移 `/home` 或增装内容，需先确认是否回收/复用。
8. **电池**：健康约 72%，macOS 曾报 Service Battery；建议规划换电池，至少做真实续航测试。
