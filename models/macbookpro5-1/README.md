# MacBookPro5,1 — MacBook Pro (15-inch, Late 2008)

> 机型库第 4 号。2026-12-22 完成 SSH 硬件采集与全量固件转储（`--all-kexts`）；
> **2026-12-24 已安装 Debian 13.8 XFCE 并完成项目基线**；当晚补装 Chromium、Wine 游戏、
> Xfce 壁纸识别。
> 入库记录见 [`docs/33`](../../docs/debian/33-macbookpro5-1-intake.md)，
> 安装/基线见 [`docs/34`](../../docs/debian/34-macbookpro5-1-baseline.md)，
> Chromium/Wine 见 [`docs/35`](../../docs/debian/35-macbookpro5-1-chromium-wine.md)，
> PWA/字体/壁纸/DNS 见 [`docs/36`](../../docs/debian/36-macbookpro5-1-pwa-fonts-wallpapers.md)，
> Podium 壁纸修复见 [`docs/37`](../../docs/debian/37-podium-x11-xfce-wallpaper.md)。
> 相关：[硬件档案](hardware.md)、[兼容性](compatibility.md)、
> [固件结论](firmware/README.md)。

## 速览

| 项 | 值 |
|---|---|
| 机型标识 | `MacBookPro5,1`（A1286，15.4 英寸） |
| 上市 | Late 2008 |
| CPU | Intel Core 2 Duo **P8600** @ 2.40 GHz（2 核 / 3 MB L2；64-bit、VT-x、SSE4.1；无 AVX） |
| 内存 | **2 GB**（2×1 GB DDR3 1067）；官方最大 4 GB，当前 Boot ROM 下非官方可到 **8 GB** |
| GPU | NVIDIA **GeForce 9400M**（`10de:0863`）+ **9600M GT**（`10de:0647`），双 GPU |
| 屏幕 | **1440×900**（15.4 英寸） |
| 存储 | **250 GB 5400 RPM SATA HDD**（Hitachi HTS543225L9SA02） |
| 光驱 | **MATSHITA DVD-R UJ-868 SuperDrive**；`/dev/sr0`（`root:cdrom 0660`），`owner` 在 `cdrom` 组；Brasero/wodim 需 `@cdrom memlock 64M`（已配置） |
| Wi-Fi | Broadcom **BCM4322**，`14e4:432b`；`brcmsmac` 不支持；实际用 **`b43`** + `firmware-b43-installer` |
| 蓝牙 | Broadcom **BCM2046B1**，USB `05ac:8213`；BRCM2046 Hub 下 |
| 音频 | Realtek **ALC885**（`0x10ec0885`，SSID `0x106b:4000`，layout **64**） |
| 摄像头 | Built-in iSight，USB **`05ac:8507`**，UVC |
| 键盘/触控板 | Apple Internal Keyboard / Trackpad，USB **`05ac:0236`** |
| 电池 | SMP bq20z951，**4600 mAh 设计 / 1019 mAh 满充（约 22.2%）**，106 循环，macOS **Check Battery** |
| 固件 | Boot ROM **`MBP51.007E.B06`**，SMC **`1.33f8`** |
| 原系统 | macOS **10.5.8（9L31a）**（sda2 保留）；最高可到 OS X El Capitan（10.11） |
| 现系统 | **Debian 13.8 (trixie) XFCE 4.20.2**，kernel `6.12.117+deb13-amd64`；LightDM |
| 用户 | `owner`（已加入 sudo，密码登录；autologin 已禁用） |
| 引导 | 64-bit EFI；Apple ESP 200 MiB（沿用）；`debian` + `Mac OS X` 两个引导项 |
| 磁盘 | sda5 ext4 **197.3 GiB** `/`（约用 5.5 GiB）；sda4 5.3 GiB swap；**Windows XP/Boot Camp 已被移除** |

## 这台机器的关键结论

1. **第一台 15" MacBook Pro，也是第一台 NVIDIA 双 GPU 机器。**
   9400M 为主显示 GPU，9600M GT 为独立 GPU，ACPI 有 `GMUX` 1.7.3。
   Linux 预计 `nouveau`，但 3,1 的 MCP89/320M 黑屏修复
   （`nouveau.noaccel=1` + Xorg `AccelMethod none`）**不能直接套用**；
   装机先验证 9400M 的 2D 点亮/背光，再决定加速和双 GPU 策略。

2. **电池读数严重老化，按插电规划。**
   设计 4600 mAh / 满充 1019 mAh（约 22.2%）、106 循环，macOS 报 **Check Battery**；
   续航需实测，建议校准或更换电池。2 GB 内存 + 5400 RPM HDD 是另外两处明显瓶颈；
   可升级到 8 GB（非官方）和 2.5" SSD。

3. **安装后的磁盘：Windows XP / Boot Camp 已移除，macOS 缩到 29.3 GiB。**
   现在是 sda5 ext4 197.3 GiB `/` + sda4 5.3 GiB swap；sda2 macOS、sda3 Recovery 保留；
   Apple ESP 未格式化，`Firmware.scap` 哈希未变。机型专属 `MBP51…scap` 已不在 ESP 中
   （仓库有归档）。详见 [`docs/34`](../../docs/debian/34-macbookpro5-1-baseline.md)。

4. **Wi-Fi 是 BCM4322，最终采用 `b43` + Debian 固件包。**
   `brcmsmac` 不支持它；2026-12-24 安装 `firmware-b43-installer 1:019-14` 后
   `wlan0` 正常出现，可扫描 2.4G/5G（`Home_5G` 信道 149）。
   目前**尚未关联**（机器上没有 PSK），吞吐/稳定性待测。

5. **音频、摄像头、蓝牙都换了组合，并已在 Debian 下实测。**
   音频 ALC885 用 `model=mb5`，880 Hz 播放可被内置麦克风检出（RMS 1.4k→20k），
   扬声器+麦克风链路可用；耳机/JACK sense 待测。摄像头 05ac:8507（UVC）抓 5 帧非黑。
   蓝牙 `hci0` UP RUNNING（05ac:8213，无需 `.hcd`）；配对待测。
   触控板 05ac:0236 由 `bcm5974` 驱动，tap-to-click/自然滚动已开。

6. **本次固件转储新增了机型专属 capsule。**
   全量转储 **342 MB / 5,224 常规文件 + 1,665 符号链接**，tar.gz 149,286,956 B，
   SHA256 `02543874…`；`SHA256SUMS` 5,222/5,222 通过。
   EFI 中除通用 `Firmware.scap`（`ee783355…`，与 3,1/4,2/5,1 相同）外，还有
   **`MBP51_007E_06B_LOCKED.scap`**（`b244ba90…`，4,260,464 B）；
   `/System/Library/CoreServices/Firmware Updates/MacBookProEFIUpdateTwo-2.8/`
   里还有一份同哈希的更新包。3,1/4,2/5,1 都没有这个 `MBP51` capsule。
   本机 10.5 转储没有 `.dfu/.hcd`；`AppleAirPortBrcm4311` 与 10.5 ALC885 资源是相对旧转储
   的新容器，但都不构成“Linux 必须从 macOS 搬”的固件。详见 [`firmware/README.md`](firmware/README.md)。

7. **GPU/背光与电池。**
   双 NVIDIA GPU 都被 `nouveau` 绑定，桌面渲染落在 **9400M（NVAC）**，Mesa 25.0.7
   直接渲染；背光由 **`gmux_backlight`** 管理（0–77978）。电池在 Linux 下电量计读数
   明显异常（`charge_full` 65.259 Ah vs 设计 4.6 Ah、capacity 1419%、upower 714 Wh），
   macOS 安装前为 ~22%（Check Battery）；**按插电使用，不要相信 Linux 百分比**。

## 待办 / 下一步

1. **Wi-Fi 关联与吞吐**：需要目标 SSID 的 PSK（机器上目前没有）；
   `b43` 驱动与扫描已就绪，关联后测 2.4G/5G 吞吐与断连。
2. **S3 实际挂起/唤醒**：配置已就绪，需人工 `systemctl suspend`/合盖后物理唤醒验证。
3. **蓝牙配对**（鼠标/耳机）与蓝牙音频。
4. **音频人工听感**：耳机、外接麦克风、Line In、S/PDIF；MB5 的 JACK sense 已知不完美。
5. **物理按键**：F3/F4/F9–F11、左 Command、CapsLock 中文切换、触控板手势。
6. **9600M GT / GMUX 策略**与 VA-API/VDPAU（当前 9400M 渲染，先保持稳定）。
7. **电池**：Linux 电量计读数异常（1419%、714 Wh），macOS 基线 ~22%；
   按插电使用，换电池/校准另议。
8. Chromium 与 Wine 游戏已装；2 GB 内存下同时运行吃紧，建议先升级到 8 GB
9. 水果忍者仍默认不装，Wine 不升级到 12.x。

## Debian 安装与基线（2026-12-24）

- 系统：Debian 13.8 (trixie)，kernel `6.12.117+deb13-amd64`，XFCE 4.20.2，LightDM；
  用户 `owner` 已加入 sudo；autologin 禁用，greeter 显示并默认选中本地用户。
- 项目默认：USTC 源（启用 `contrib non-free` 供 b43）、NTP、S3 deep、`/tmp` bind
  `/var/tmp`（重启已验证）、Wi-Fi 省电关闭、nm-applet 延迟启动、`fstrim.timer`、
  XFWM4 新窗口居中（`placement_mode=center` + `placement_ratio=100`）。
- 硬件栈：mbpfan 2.4.0（双风扇）、TLP 1.8.0、keyd 2.5.0、xbindkeys/rofi、blueman、
  zram-tools（lz4 50%，859 MiB）+ earlyoom、smartmontools、v4l-utils、blueman。
- CLI P0–P3：30 个包、zsh 5.9（默认 shell）、Neovim 0.10.4 + 7 插件、
  `macbook-terminal-run`（desktop 覆盖默认关闭）。
- legacy-fruit-shell **`8bce312`**：EasySur-Light / WhiteSur-light / Fruit Plank /
  Plank Reloaded 0.11.179 / Podium X11 / fcitx5 pinyin / `fruit-theme-toggle`；
  面板 `27,1,21,22,23,24,25,29,26`，时钟 `digital-layout=0`（上日期下时间）。
- AppMenu：appmenu 插件用
  `patches/vala-panel-appmenu-desktop-menu.patch` + no-forced-expand 补丁重建，
  `expand=false`；`/etc/profile.d/vala-panel-appmenu.sh` 已禁用，XSettings
  `/Gtk/Modules` 已删除。
- **主题与壁纸已解耦**：实际 light→dark→light 切换中，`xfce4-desktop` 的
  `last-image` 保持 Debian 默认壁纸不变；六张 Legacy 壁纸只注册目录/书签，不设默认。
- 已补装 **Chromium 156**（wrapper/策略/默认浏览器）与 **Wine 游戏**
  （WineHQ 11.23 + Debian Wine 10.0 固定；8 款 Win7 小游戏、PvZ、愤怒的小鸟、
  季节版；msstyles 注入；`~/Games` 8 个；Podium 99 个应用/11 游戏）。
  [`docs/35`](../../docs/debian/35-macbookpro5-1-chromium-wine.md)。
- 已补装 **PWA 5 个**（网易云音乐/元宝/豆包/小红书/爱奇艺，图标在 hicolor，
  `webapp-launch` 经 Chromium app 模式启动，实测网易云音乐窗口）、**Windows 字体 151 个**
  （`/usr/share/fonts/windows`，Arial/YaHei/SimSun/SimHei/Segoe UI 等）、
  **macOS 壁纸 53 个**（`/usr/share/backgrounds/macos`、53 个顶层链接、GTK 书签、
  greeter 背景 `10.7/10-7.png`）、**DNS 锁定**（`180.76.76.76` + `8.8.8.8`，
  `chattr +i`，NM `dns=none`）。未修改当前桌面壁纸（仍为 Debian 默认）。详见
  [`docs/36`](../../docs/debian/36-macbookpro5-1-pwa-fonts-wallpapers.md)。
- **机械硬盘/2 GB 性能调优（2026-12-24）**：zram 75%（1.3 GiB），
  `vm.swappiness=100` + `vm.page-cluster=0`；BFQ + `read_ahead_kb=256`；
  `/` 与 `/tmp` `noatime`；停用 `localsearch-3`、`NetworkManager-wait-online`、
  `ModemManager`、`cups*`、`iio-sensor-proxy`、`e2scrub_reap`，`blueman-mechanism`
  改为 D-Bus 按需；Chromium 在 <2.5 GiB 内存时限制渲染进程并禁用 BackForwardCache。
  第二轮：`localsearch` XDG autostart 覆盖、停用 `lircd*`/`networking`/
  `e2scrub_all.timer`/`fstrim.timer`、journald `Storage=volatile`、后台任务
  IO idle 优先级、tumbler 大文件缩略图上限。详见
  [`docs/38`](../../docs/debian/38-macbookpro5-1-hdd-performance.md)。
- **Podium X11 壁纸修复**：上游 `podium-x11` 提交 `2b05184` + `30e5a42`
  （已发布 `v0.1.2`，`legacy-fruit-shell 925a9ad` 同步）先用 `xfconf-query` 读 Xfce
  当前壁纸、XML 仅作回退，并按 workspace 级 `last-image` → `image-path` → 普通
  `last-image` 排序；本机已更新，`doctor` 显示用户壁纸
  `wallpaper: /usr/share/backgrounds/macos/10.6/10-6.png`。跨机型脚本
  `scripts/debian/install-podium-x11.sh` 已入库；其余机型待可达时执行。详见
  [`docs/37`](../../docs/debian/37-podium-x11-xfce-wallpaper.md)。

## 目录

```text
models/macbookpro5-1/
├── model.conf                 # 机型元数据（shell 可 source；含待验证字段）
├── README.md                  # 本文件
├── hardware.md                # 硬件实测 + Linux 预判
├── compatibility.md           # 兼容性矩阵、安装前决定、风险与验收清单
├── firmware/
│   ├── manifest.tsv           # 逐组件清单
│   ├── README.md              # 固件结论
│   └── macos-only/            # 全量转储（Apple 版权，.gitignore；仅本地）
└── hardware/
    ├── summary.md             # collect.sh 摘要
    └── raw/                   # 原始采集（含序列号/UUID，.gitignore）
```

> `config/` 已按 Debian 实测建立；安装/验收记录见
> [`docs/34`](../../docs/debian/34-macbookpro5-1-baseline.md)。
