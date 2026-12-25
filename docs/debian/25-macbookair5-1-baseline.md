# MacBookAir5,1：按第 1 号基线补齐（2026-12-16 晚）

> 状态：**Debian 13.8 XFCE 已安装，核心系统基线 + CLI P0–P3 + legacy-fruit-shell 已补齐；
> 项目默认 `/tmp` bind `/var/tmp` 已应用并重启验证（2026-12-17）。**
> 发起人决定：空的 CACHY_* 分区**先保留**；`apple` **已加入 `sudo` 组**。
> 相关：[机型 README](../../models/macbookair5-1/distros/debian/README.md)、
> [兼容性实录](../../models/macbookair5-1/distros/debian/compatibility.md)、
> [CLI 移植计划](02-cli-port-plan.md)。

## 1. 系统与磁盘

- Debian 13.8 (trixie)，kernel `6.12.117+deb13-amd64`，XFCE 4.20.1，LightDM。
- 分区：Debian 的 `/boot/efi` 是 sda1 Apple ESP；sda5 64 GB ext4 `/`、sda6 16 GB swap；
  sda2 macOS 10.8.5、sda3 Recovery 保留；sda4/sda7 空 ESP、sda8/sda9 空 btrfs
  （CACHY_ROOT/CACHY_HOME）**保留**，没有 CachyOS 的 EFI/GRUB 条目。
- Apple ESP 中 `EFI/APPLE` 下两个固件胶囊哈希与安装前一致；只多了 Debian 启动文件。
- APT 源：**USTC**，`/etc/apt/sources.list` 与仓库模板 diff 为空。
- `apple` 已加入 `sudo` 组（仍使用密码登录）；项目脚本可按 `sudo` 运行。

## 2. 系统/硬件基线

- 已装：`mbpfan 2.4.0`、`tlp 1.8.0`、`keyd 2.5.0`、`xbindkeys`、`xinput`、`rofi`、
  `blueman 2.4.4`、`libinput-tools`、`upower`、`rfkill`、`smartmontools`、
  `xfce4-appmenu-plugin`、`appmenu-gtk3-module` 等。
- 配置文件：
  - `models/macbookair5-1/config/mbpfan.conf` → `/etc/mbpfan.conf`（58/74/86，polling 2）
  - `models/macbookair5-1/config/tlp.d/50-macbookair5-1.conf` → `/etc/tlp.d/`
  - `models/macbookair5-1/config/keyd/default.conf` → `/etc/keyd/default.conf`
  - `models/macbookair5-1/config/X11/xorg.conf.d/30-bcm5974-tapping.conf` → `/etc/X11/xorg.conf.d/`
  - `models/macbookair5-1/config/xbindkeys/xbindkeysrc` → `~/.xbindkeysrc`
  - `models/macbookair5-1/config/autostart/xbindkeys.desktop` → `~/.config/autostart/`
  - `models/macbookair5-1/config/appmenu/90-appmenu.conf` → `~/.config/environment.d/`
  - `models/macbookair5-1/config/gtk-3.0/settings.ini` → `~/.config/gtk-3.0/`
- 已应用：NetworkManager Wi-Fi 省电关闭、国内 NTP、logind 合盖 S3、延迟 nm-applet
  自启动、`fstrim.timer`、XFWM4 Mint 风格窗口行为、触控板 tap-to-click（Xorg + 当前会话）。
- 验证：`keyd` 解析并匹配 Apple Internal Keyboard/Trackpad；`mbpfan`/`tlp` active；
  `xbindkeys`、`blueman-applet`、`fcitx5`、`plank`、`podium-x11` 运行中。

## 3. CLI P0–P3

- `scripts/debian/install-cli-tools.sh`：30 个包安装，验收 30/30 通过；
  `bat`→`batcat`、`fd`→`fdfind` 链接已建。
- `scripts/debian/install-shell.sh`：zsh 配置 + 插件 + 默认 shell → `/usr/bin/zsh`。
- `scripts/debian/install-nvim.sh`：Neovim 0.10.4，7 个 Lazy 插件离线树，
  `checkhealth` 无致命错误。
- `scripts/debian/install-terminal-wrapper.sh`：安装 `macbook-terminal-run`；
  desktop 覆盖默认关闭（Podium 验收时再加 `--with-desktop`）。

## 4. legacy-fruit-shell

- 使用本地 `legacy-fruit-shell` 仓库（`2bbb2af`，另有本次 `fdf9e9a` 时钟/按钮/菜单修复）安装到
  `~/.local/share/legacy-fruit-shell`；主题/Plank/Podium 用本地缓存，不依赖 GitHub 下载。
- 安装器已知坑：面板插件编译需要额外的 `libxfce4ui-2-dev`（已装）；
  `install-dock.sh`/`install-fcitx5.sh` 写 `~/.config/autostart` 前目录可能不存在
  （先手动 `mkdir -p`）；`apply-xfce.sh` 的面板写回竞态见下文。
- 已完成：`install-apps`、主题（EasySur-Light / WhiteSur-light）、六张自由壁纸、
  面板主题切换插件、Plank Reloaded `0.11.179` + Podium、fcitx5 拼音、全局菜单。
- 面板插件列表：`27,1,21,22,23,24,25,29,26`；
  主题 `EasySur-Light`，图标 `WhiteSur-light`。
- 首次 `apply-xfce.sh` 遇到旧面板/旧 xfconfd 写回默认插件列表的竞态：最终通过
  **暂停 xfce4-session → 杀旧 panel/xfconfd → 安装模板 XML → 启动 panel → 恢复 session**
  修复，当前面板插件列表正确。
- 全局菜单：Mousepad、新启动的 Thunar / xfce4-terminal 均显示完整菜单；
  Chromium 使用专用 wrapper（`GTK_MODULES` + 隔离 `XDG_CONFIG_HOME`），也已显示完整菜单并
  不再段错误。旧的已运行应用需要关闭重开才加载模块。
- 普通 GTK 应用的全局菜单模块只从 `~/.config/gtk-3.0/settings.ini` 加载一次；
  `/etc/profile.d/vala-panel-appmenu.sh` 已禁用，XSettings `/Gtk/Modules` 已**删除**
  （2026-12-16 修复：空字符串会覆盖 settings.ini，导致新应用不加载模块）。
  Chromium 例外：由 `/usr/local/bin/chromium` wrapper 通过 `GTK_MODULES` + 私有
  `XDG_CONFIG_HOME` 加载模块，避免从 GTK settings 加载时段错误。
- 窗口按钮：XFWM4 `button_layout=CHM|`（左：关/最小化/最大化）；
  `Gtk/DecorationLayout=close,minimize,maximize:`，并已替换一次 xfwm4 使布局立即生效。

![Fruit Shell 桌面](assets/macbookair5-1-desktop.png)

![顶部全局菜单（xfce4-terminal）](assets/macbookair5-1-global-menu.png)

## 5. 建议的下一步

1. ~~注销并重新登录一次~~：已完成（2026-12-16 23:37）；面板已由 xfce4-session 管理，
   环境变量与自启动生效。
2. 剩余验收：耳机/外接麦克风/HDMI 音频、3D/VA-API、Thunderbolt 外设、
   Option 菜单进 macOS、重启双入口；S3 长睡眠已实测（[`docs/28`](28-macbookair5-1-s3-long-sleep.md)）。
3. ~~可选内容层（第 1 号有、本机暂未装）~~：已装（2026-12-17）——Chromium/
   （桌面快捷方式统一在 `~/Games/`）、Windows 字体 151 个、PWA 5 个、macOS 壁纸 53 个、
   全局 DNS 锁定；水果忍者 2026-12-17 已卸载，项目默认不再安装（仅显式要求时安装）；
   xfdesktop 桌面菜单补丁已作为项目默认安装并验证；
   详见 [`docs/27-macbookair5-1-optional-layer.md`](27-macbookair5-1-optional-layer.md)。
4. 空 sda4/sda7/sda8/sda9 暂按决定保留；如需回收，先确认没有数据再改动。

> 本记录与机型档案、兼容性实录一起作为第 2 号机的基线快照。
