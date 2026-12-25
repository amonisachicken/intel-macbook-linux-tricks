# Legacy MacBook Revived

复活 **2012 年及以前**的 MacBook：Debian 系 Linux（不是 Ubuntu，不用 snap）+
[legacy-fruit-shell](https://github.com/amonisachicken/legacy-fruit-shell) 的经典 macOS 桌面，
面向日常上网、办公、经典小游戏、儿童计算机启蒙。

> 本仓库负责“跑得起来、跑得稳”：发行版基线、机型档案、硬件驱动/固件、内核参数、验收、
> 应用/游戏/儿童内容。主题/面板/Dock/全局菜单由 `legacy-fruit-shell` 负责；
> 壁纸由 XFCE 桌面设置独立决定（上游 `8bce312` 起与明暗模式彻底解耦），不在这里重复维护。

## 当前状态

- 机型库第 1 号：[`models/macbookair3-1/`](../../models/macbookair3-1/README.md)
  — MacBook Air 11" Late 2010（MacBookAir3,1，2 GB / 320M / BCM43224 / CS4206）。
- 机型库第 2 号：[`models/macbookair5-1/`](../../models/macbookair5-1/distros/debian/README.md)
  — MacBook Air 11" Mid 2012（MacBookAir5,1，8 GB / HD 4000 / BCM43224 / CS4206）。
- 机型库第 3 号：[`models/macbookair4-2/`](../../models/macbookair4-2/distros/debian/README.md)
  — MacBook Air 13" Mid 2011（MacBookAir4,2，4 GB / HD 3000 / BCM43224 / CS4206）；
  2026-12-19 晚安装 **Debian 13.8 XFCE**，完成项目基线；2026-12-20 已补装完整可选内容层。
- 机型库第 4 号：[`models/macbookpro5-1/`](../../models/macbookpro5-1/README.md)
  — MacBook Pro 15" Late 2008（MacBookPro5,1，2 GB / NVIDIA 9400M+9600M GT / BCM4322 / ALC885）；
  2026-12-22 完成 SSH 硬件采集与全量固件转储；**2026-12-24 已安装 Debian 13.8 XFCE
  并完成项目基线**（Wi-Fi `b43`、音频 `model=mb5`、legacy-fruit-shell `8bce312`）。
- 已完成（2026-12-19）：第 3 号 SSH 硬件采集与全量固件转储（425 MB / 5,016 文件，
  `--all-kexts`；`SHA256SUMS` 5,014/5,014 通过）。4,989 个文件与第 2 号逐字节一致
  （固件/驱动/kext/HDA 全部相同），**没有新增独有的二进制固件载荷**；EFI 中只有通用 `Firmware.scap`，
  没有 `MBA41*.scap`。入库时保留 macOS 10.8.5，另有空的 220.7 GB exFAT `Linux`
  分区；电池 4,816/6,700 mAh、473 循环，macOS 报 **Service Battery**。详见
  [`docs/29-macbookair4-2-intake.md`](29-macbookair4-2-intake.md)。
- 已完成（2026-12-22）：第 4 号 SSH 硬件采集与全量固件转储（342 MB / 5,224 文件 +
  1,665 符号链接，`--all-kexts`；`SHA256SUMS` 5,222/5,222 通过）。新增机型专属
  `MBP51_007E_06B_LOCKED.scap`（EFI 与 Firmware Updates 中同哈希）；通用 `Firmware.scap`
  与既有三台同哈希 `ee783355…`。发现 2 GB 内存、电池仅约 22%（Check Battery）、
  混合 MBR 下的 Boot Camp Windows XP Home、以及 `brcmsmac` 不支持 BCM4322；
  尚未安装 Debian。详见 [`docs/33-macbookpro5-1-intake.md`](33-macbookpro5-1-intake.md)。
- 已完成（2026-12-24 晚）：第 4 号 **HDD/2 GB 性能调优**——zram 75%（1.3 GiB）、
  swappiness=100/page-cluster=0、BFQ+read_ahead=256、`/` 与 `/tmp` noatime；
  停用 localsearch、NetworkManager-wait-online、cups*、ModemManager、
  iio-sensor-proxy、e2scrub_reap，blueman-mechanism 改为按需；Chromium 低内存参数。
  详见 [`docs/38`](38-macbookpro5-1-hdd-performance.md)。
- 已完成（2026-12-24 晚）：第 4 号补装 **PWA 5 个、Windows 字体 151 个、macOS 壁纸 53 个、
  DNS 锁定（180.76.76.76 + 8.8.8.8）**与 LightDM greeter 背景；修复 **Podium X11**
  识别 Xfce 壁纸（上游 `podium-x11` 提交 `2b05184` + `30e5a42`，已发布 `v0.1.2`；
  `legacy-fruit-shell` 提交 `925a9ad` 已切到 v0.1.2），跨机型脚本
  `scripts/debian/install-podium-x11.sh` 与缓存 `cache/podium-x11/` 已入库。
  详见 [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)、
  [`docs/37`](37-podium-x11-xfce-wallpaper.md)。
- 已完成（2026-12-24 晚）：第 4 号按发起人要求补装 **Chromium 156**（wrapper/策略/
  默认浏览器）与 **Wine 游戏**（WineHQ 11.23 + Debian Wine 10.0 固定并 hold；
  8 款 Win7 小游戏、PvZ、愤怒的小鸟、季节版；msstyles 注入；`~/Games` 8 个；
  DNS 锁定未装；水果忍者不装。详见 [`docs/35`](35-macbookpro5-1-chromium-wine.md)。
- 已完成（2026-12-24）：第 4 号 **Debian 13.8 XFCE 安装与项目基线**。实际分区
  `sda5` 197.3 GiB `/` + `sda4` 5.3 GiB swap，macOS/Recovery 保留，**Windows XP/Boot Camp
  已移除**；`owner` 加入 sudo。Wi-Fi 用 Debian `b43` + `firmware-b43-installer`
  （`wlan0` 可见 2.4G/5G，关联待 PSK）；音频 ALC885 `model=mb5`（扬声器+内置麦
  880 Hz 链路通过）；9400M `nouveau` 渲染、背光 `gmux_backlight`；摄像头抓帧非黑；
  zram/earlyoom、mbpfan/TLP/keyd、CLI P0–P3、legacy-fruit-shell `8bce312`、
  appmenu 双补丁与主题/壁纸解耦均完成；电池 Linux 读数异常按插电使用。
  详见 [`docs/34`](34-macbookpro5-1-baseline.md)。
- 已完成（2026-12-23）：同步上游 **`legacy-fruit-shell 8bce312`**：明暗主题与壁纸彻底解耦。
  `install-wallpapers.sh` 只安装六张资产、不设默认；`apply-xfce.sh`/主题部件不再读写壁纸，
  主题部件右键只打开外观设置，`theme-ctl.sh` 只保留 `toggle`/`status`。本仓库
  `register-wallpapers.sh` 仅注册目录/书签，文档见 [`docs/05`](05-wallpapers.md)、
  [`docs/26`](26-cross-model-conventions.md) §14 与 [`AGENTS.md`](../../MAINTAINING.md) §13。
  本次只同步仓库，未在目标机上重跑；3,1/4,2/5,1 需逐台升级并重编译面板插件，
  新机安装时直接使用新版本。
- 已完成（2026-12-20 凌晨）：第 3 号 **Debian 13.8 XFCE 安装与项目基线**。
  实际分为 `sda5` 32 GiB `/` + `sda8` swap，`sda4`/`sda6`/`sda7` 空分区保留；
  USTC、NTP、S3 默认、`/tmp` bind、mbpfan/TLP/keyd/xbindkeys/触控板、
  CLI P0–P3、legacy-fruit-shell、全局菜单（含 AppMenu 位置修复）、xfdesktop 补丁已完成；首轮
  GPU/VA-API、5 GHz Wi-Fi（226 MB apt 下载无断连）、摄像头、音频链路、背光、
  风扇、电池、SMART、EFI 固件哈希已验收。音频听感、S3 实际挂起、蓝牙配对仍待办；
  可选层于同日补装，见下。基线详见
  [`docs/30-macbookair4-2-baseline.md`](30-macbookair4-2-baseline.md)。
- 已完成（2026-12-20）：第 3 号**完整可选内容层**——Chromium/精选应用/浏览器策略、
  macOS 壁纸 53、DNS 锁定；水果忍者仍默认不装。Podium 103 个应用，
  `~/Games/` 8 个 Win7 快捷方式；根分区余约 10 GiB。
  因 4,2 `brcmsmac` 负载下仅约 0.2 MB/s，Wi-Fi 已改用 `broadcom-sta-dkms`（`wl`；
  5 GHz 300 Mbit/s），`owner` 加入 `render` 组；详情见
  [`docs/31-macbookair4-2-optional-layer.md`](31-macbookair4-2-optional-layer.md)。
- 已完成（2026-12-16）：第 2 号 SSH 硬件采集、**全量固件转储（433 MB / 5017 文件，
  `--all-kexts`，含无关/不可用容器；`SHA256SUMS` 校验通过）**、第一版 `model.conf`、
  硬件档案、固件结论、兼容性档案。
- 已完成（2026-12-16 晚）：第 2 号 **Debian 13.8 XFCE 真机安装**（kernel 6.12.117；
  Debian 与 Apple ESP 共用，APPLE 固件哈希未变；macOS 10.8.5 与 Recovery 保留）。
  USTC 源已切；Wi-Fi 5GHz、蓝牙 `hci0`、扬声器/内置麦克风、摄像头、背光、
  键盘背光、风扇/电池、SMART 已实测。CachyOS 未安装；磁盘遗留约 366 GB 空分区
  （sda4/sda7/sda8/sda9，含空的 CACHY_ROOT/CACHY_HOME），发起人决定**先保留**。
- 已完成（2026-12-16 晚）：第 2 号按第 1 号基线补齐 mbpfan/TLP、keyd/xbindkeys、
  tap-to-click、CLI P0–P3、legacy-fruit-shell（EasySur/WhiteSur/Fruit Plank/Podium/
  fcitx5）、全局菜单、NTP；`apple` 已加入 `sudo` 组。详见
  [`docs/25-macbookair5-1-baseline.md`](25-macbookair5-1-baseline.md)。
- 已完成（2026-12-17 凌晨）：第 2 号修复顶部时钟双排（上日期下时间）、窗口按钮布局、
  XSettings `/Gtk/Modules` 空属性覆盖 settings.ini 的问题，以及 Chromium wrapper 的
  全局菜单（`legacy-fruit-shell` `fdf9e9a`）；详见
  [`docs/26-cross-model-conventions.md`](26-cross-model-conventions.md)。
- 已完成：第 1 号 SSH 硬件采集、全量固件转储（79 MB，`SHA256SUMS` 校验通过）、
  第一版 `model.conf`、音频 quirk、兼容性档案。
- 已完成：**Debian 13 XFCE 真机安装**（512 MB 独立 ESP，Apple ESP 未动）；
  桌面点亮 1366×768；黑屏修复（`nouveau.noaccel=1` + Xorg `AccelMethod none`）；
  Wi-Fi 5GHz 已连；CS4206 已枚举；电池 93% / 健康 95.76% / 1 循环。
- 已完成：**mbpfan + tlp + zram-tools + earlyoom** 安装与调优；
  zram 1.3 GB（75% lz4）、earlyoom 5%/2.5%、TLP AC/BAT、风扇 58/74/86。
- 已完成：**USTC 源固化为全仓默认**（`configs/apt/` + `scripts/debian/use-ustc-mirrors.sh`）；
  本机 `deb` 行与模板 diff 为空。
- 进行中：扬声器/耳机/麦克风、蓝牙配对、摄像头、触控板、S3 睡眠逐项验收。
- 已编排：[`docs/02-cli-port-plan.md`](02-cli-port-plan.md)。
- 已完成 **CLI P0（apt）**：30 个包（`btop` 替代 `bottom`，剔除 `nvme-cli`/`btrfs-progs`，新增 `fastfetch`），
  `bat`/`fd` 命令名已修正。
- 已完成 **CLI P1–P3**：zsh 配置 + 默认 shell、Neovim 0.10.4 + 7 插件离线缓存、
- 已完成 **legacy-fruit-shell 安装**：EasySur-Light + WhiteSur-light + Fruit Plank +
  Podium X11 + fcitx5 pinyin；顶部面板已按模板重载（plugin-ids 27,1,21–26,29）。
- 已完成 **全局菜单**：`vala-panel-appmenu` + `appmenu-gtk3-module`；Mousepad/Thunar
  等 GTK3 菜单应用在顶部面板显示菜单，截图见 `docs/04-global-menu.md`。
- 已同步上游 **legacy-fruit-shell `2bbb2af`** 设置管理器图标修复；Plank 固定/运行图标
  统一为 WhiteSur 齿轮。
- 已把 **legacy-fruit-shell 壁纸目录**加入 XFCE 桌面设置：系统壁纸目录软链 + GTK 书签，
  桌面设置可见六张壁纸（只注册资产，不设置当前/默认壁纸）；见 `docs/05-wallpapers.md`。
- 已配置 **键盘映射/触控板**：keyd（F9-F11、左 Command→Ctrl）+ xbindkeys
  （F3/F4/CapsLock），tap-to-click 已开；见 `docs/06-keyboard-mappings.md`。
- 已安装 **Blueman**（蓝牙管理器）与 **guvcview**（摄像头）；摄像头抓帧/预览已验收，
  蓝牙尚未配对；见 `docs/07-bluetooth-camera.md`。
- 已按本机 Mint XFCE 4.18 的实际值对齐窗口贴靠/最大化行为（关键：`wrap_windows=false`）；
  见 `docs/08-window-behavior.md`。
- 已按 legacy 决定缩减并安装精选应用：Chromium/VLC/Remmina(+协议插件)/
  FocusWriter/KCalc/Noto CJK/Liberation/浏览器策略/NTP//tmp 重定向；
  见 `docs/09-selected-apps.md`。自由缓存已全部进入 `cache/`（37 个文件，约 26 MB）。
- 已修复桌面全局菜单：点击桌面后保持 `桌面/文件/文档/音乐/图片/视频`
  菜单，不再退化成 Xfdesktop；见 `docs/10-desktop-global-menu.md`。
- Chromium 156 已验证可用（普通窗口 + PWA runtime + 全局菜单）；修复了
  appmenu-gtk-module 重复加载导致的启动段错误，见 `docs/11-chromium.md`。
- 已实测 Chromium vs Firefox 的 CPU/内存，并研究 Firefox PWA：
  **Chromium 作为默认浏览器 + PWA runtime**，Firefox 仅保留为兼容备用；
  默认浏览器已设为 `chromium.desktop`，见 `docs/12-browser-selection.md`。
- Chromium 已启用中文界面（`chromium-l10n` + `--lang=zh-CN`）；
  全局 DNS 锁定为 `180.76.76.76` / `8.8.8.8`，并关闭浏览器 DoH；
  见 `docs/13-locale-and-dns.md`。
- 已探测 Chromium 当前外观为 **GTK**（非 Classic、非 Qt），结果写入
  `configs/chromium/appearance.conf`；见 `docs/14-chromium-appearance.md`。
- 已完成 non-free 资产统计：源仓库约 1.54 GB 缓存 + 183.6 MB 固件，
  Air 系统 798.2 MB non-free-firmware；见 `docs/15-nonfree-inventory.md`。
- 已加入默认字体 **Maple Mono NF CN**（本地 Python 构建缓存），并把
  xfce4-terminal 默认字体设为 `Maple Mono NF CN 10`；
  见 `docs/19-maple-font-terminal.md`。
- 合盖/系统挂起默认 S3（deep；`SuspendState=mem` + `MemorySleepMode=deep`），XFCE 已释放 lid 抑制，由 logind 处理；见 `docs/20-lid-s3-suspend.md`。
- 已移植 PWA（5 个）、Windows 字体（151 个/398 MB）、macOS 壁纸（53 个/676 MB）
  到 Air 本机，资产不进仓库；见 `docs/16-pwa-fonts-wallpapers.md`。
- 已移植 Windows 7 小游戏（8 款，WineHQ 11.23）、Wine 游戏
  （PvZ/愤怒的小鸟/季节版）和 Embedded msstyles；水果忍者 2026-12-17 起全项目默认不装，
  本机型也排除；
  游戏快捷方式在 `~/Games/`，Podium 仍可扫描；见 `docs/18-win7-wine-games.md`。
- 已修复愤怒的小鸟：Wine11 + 32 位 OpenGL + 正确前缀。
- 已完成跨机型默认配置：所有 Debian 机型 `/tmp` bind 到 `/var/tmp`；第 2 号已在
  2026-12-17 改 `/etc/fstab` 并重启验证（路径仍为 `/tmp`，用完必须手工清理部署副本）。
- 已完成第 2 号 MacBookAir5,1 可选层（2026-12-17）：Chromium/精选应用/浏览器策略、
  PWA 5 个、macOS 壁纸 53 个、全局 DNS 锁定；游戏快捷方式统一在 `~/Games/`，
  Podium 仍可扫描；Wine 按上一机型固定，**不得安装 WineHQ 12.x**。
  水果忍者已卸载，项目默认不再安装（仅显式要求时安装）；见
  [`docs/27`](27-macbookair5-1-optional-layer.md)。
- 已完成 xfdesktop 桌面菜单修复（2026-12-17）：所有 Debian 机型默认使用打过
  `patches/vala-panel-appmenu-desktop-menu.patch` 的 appmenu 插件；第 2 号已构建、
  重启面板并验证中文桌面菜单恢复（桌面/文件/文档/音乐/图片/视频；详见
  [`docs/10`](10-desktop-global-menu.md)）。

## 目录

```text
models/<slug>/        # 一台机器一个目录：model.conf + 硬件/固件/兼容性
scripts/macos/        # 在 Mac 上采集硬件、转储固件
scripts/debian/       # Debian 源/系统脚本（USTC 默认）
configs/apt/          # USTC APT 源模板
configs/NetworkManager/  # Wi-Fi 省电等跨机型配置
configs/cli/          # 30 个 CLI 包清单
configs/zsh/          # zsh 配置
configs/nvim/         # Neovim 配置
configs/desktop/      # CLI 终端包装（默认关）
configs/apps/         # 精选 GUI 应用/PWA runtime
configs/browsers/     # Chromium/Chrome/Firefox 策略
configs/systemd/      # NTP 等 systemd 配置
cache/                # 全部自由缓存，含 nvim-lazy（见 cache/README.md）
docs/                 # 安装、调优、CLI 移植、桌面层/全局菜单记录
```

## 边界与原则

- 不用 Ubuntu（snap/偏重）；Debian 13 XFCE 是当前基线，32 位机器另议。
- 不把 Apple 壁纸、Windows 字体、Win7 游戏、Wine 主题等非自由内容提交进仓库；
  只保留“用户自备 + 本地缓存”的安装器。
- 每款机型必须有：可复现的硬件采集、固件结论、兼容性矩阵、验收清单；
  “能用但有坑”也要写清楚，不能只写“测试通过”。

## 目标机部署规范

- **部署仓库不留在目标机用户目录**：bootstrap/配置/验收用克隆放 `/tmp/`，用完删除；
- **项目默认把 `/tmp` bind 到 `/var/tmp`**（`redirect-tmp.sh`，所有 Debian 机型，
  需重启生效）；路径仍用 `/tmp`。因为现在 `/tmp` 在磁盘上，重启不会清空副本，
  用完必须手工删除。
  更新时二进制与源码一起换，已有源码先备份。
- **顶部面板时钟固定双排**：上日期、下时间（XFCE clock `digital-layout=0`）；
  修改在 `legacy-fruit-shell` 的模板/`apply-xfce.sh`，所有机型一致。
- **xfdesktop 桌面菜单**：所有 Debian 机型默认使用打
  `patches/vala-panel-appmenu-desktop-menu.patch` 的 `xfce4-appmenu-plugin`；
  安装/升级插件后运行 `scripts/debian/install-appmenu-desktop-menu.sh`。
- **水果忍者默认不装**：除非用户显式要求，默认流程不安装 fruitninja；
  `install-wine-games.sh` 默认跳过（显式 `--include-fruitninja` / `--game fruitninja` 才装）。

详见 [`docs/26-cross-model-conventions.md`](26-cross-model-conventions.md) 和
[`AGENTS.md`](../../MAINTAINING.md)。

## 下一步

1. 第 4 号 MacBookPro5,1：继续完成剩余人工验收——Wi-Fi 关联/吞吐（需 PSK）、
   蓝牙配对、耳机/外接麦克风、S3 挂起唤醒、F3/F4/F9–F11/CapsLock/触控板手势、
   桌面全局菜单目视确认；Chromium、Wine 游戏、PWA、字体、壁纸、DNS 锁定均已装
   [`docs/34`](34-macbookpro5-1-baseline.md)、
   [`docs/35`](35-macbookpro5-1-chromium-wine.md)、
   [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)、
   [`docs/37`](37-podium-x11-xfce-wallpaper.md) 与
   [`compatibility.md`](../../models/macbookpro5-1/compatibility.md)。
2. 在 3,1 / 4,2 / 5,1 上运行 `sudo ./scripts/debian/install-podium-x11.sh --user <用户>`
   更新 Podium X11，修复 Xfce 壁纸识别；验收 `podium-x11 doctor` 的 `wallpaper:`。
3. 将现有 3,1 / 4,2 / 5,1 的 `legacy-fruit-shell` 同步到 `8bce312` 或更新版本：
   更新 `~/.local/share/legacy-fruit-shell`，以桌面用户重跑 `install-panel-plugin.sh`
   与 `apply-xfce.sh`，验证主题部件右键只剩“打开外观设置…”，切换明暗后当前壁纸不变。
   步骤见 [`docs/26`](26-cross-model-conventions.md) §14。
4. 第 3 号 MacBookAir4,2：完成 S3 实际挂起/唤醒（重点看 4,2 合盖显示熄灭）、
   音频人工听感/耳机/HDMI、蓝牙配对与物理键验收；下次重启确认 `wl` 自动加载，
   重新登录使 `render` 组在桌面会话生效，并处理首次 Chromium/PWA 的钥匙环提示；
   再决定是否复用 156.3 GiB 的 `sda7` 空分区。可选层已装（Podium 103、根余约 10 GiB），
   详见 [`docs/31`](31-macbookair4-2-optional-layer.md)、
   [`docs/30`](30-macbookair4-2-baseline.md) 与
   [`compatibility.md`](../../models/macbookair4-2/distros/debian/compatibility.md)。
5. 完成第 1 号 MacBookAir3,1 的剩余验收项（音频、蓝牙、摄像头、触控板、S3），
   并重跑共享 LightDM greeter 设置（[`docs/32`](32-lightdm-greeter-default-user.md)）
   与 `legacy-fruit-shell` 的 xfwm4 居中设置。
6. 完成第 2 号 MacBookAir5,1 的剩余验收（耳机/麦克风、HDMI 音频、触控板手势、
   3D/VA-API、Option 进 macOS），并重跑共享 LightDM greeter 设置
   （[`docs/32`](32-lightdm-greeter-default-user.md)）与 xfwm4 居中设置。蓝牙与 S3 已实测通过
   （S3 见 [`docs/28`](28-macbookair5-1-s3-long-sleep.md)）。第 2 号可选内容已装齐
   Windows 字体、PWA、macOS 壁纸、DNS 锁定；水果忍者按项目默认不装并已卸载）；详见
   [`docs/27`](27-macbookair5-1-optional-layer.md)。
7. 搭 Debian `bootstrap`/`verify` 骨架，消费 `model.conf`；把 USTC、TLP、zram、
   mbpfan、GPU 修复等写进自动化。
8. 按 [`docs/02-cli-port-plan.md`](02-cli-port-plan.md) 做 P0–P3（包名/zsh/nvim/wrapper）。
9. 继续核对第 2 号 legacy-fruit-shell 的应用覆盖（部分 GTK 应用全局菜单导出不完整）。

- NetworkManager Applet 登录时曾崩溃；已加入延迟启动/重试 autostart，见 `docs/21-nm-applet-autostart.md`。

- 百度网盘客户端已修复：`dpkg -i` 时缺少 GTKmm 依赖导致未配置，`apt-get -f install` 后正常；见 `docs/22-baidunetdisk.md`。

- 已禁用 LightDM autologin，下次开机需要密码登录；登录界面默认显示并选中本地账号
  （只需密码）；可选 macOS 壁纸层启用时 greeter 背景为 `10.7/10-7.png`。见
  `docs/23-password-login.md` 与 `docs/32-lightdm-greeter-default-user.md`。

- XFWM4 新窗口默认居中：`placement_mode=center` + `placement_ratio=100`
  （默认 ratio=20 只让较小窗口居中）；修改源在 `legacy-fruit-shell`，见
  `docs/08-window-behavior.md`。
