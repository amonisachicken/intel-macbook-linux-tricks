# 桌面：Pantheon

> 已在 CachyOS（Wayland 会话）上验证组件可用；目标 Mac 装完后按本文执行。
> 所有安装物来自本地 [`cache/`](../cache/MANIFEST.md)，可离线。

## 1. 装什么

| 组件 | 版本 | 形态 | 默认 |
|---|---|---|---|
| Pantheon 桌面 | CachyOS `pantheon` 包组 | 系统包 | 会话 `pantheon-wayland` |
| LightDM + Pantheon greeter | 仓库包 | 系统服务 | 默认显示管理器 |
| pantheon-tweaks | 2.6.0 | 本地编译 `.pkg.tar.zst` | 应用菜单可启动 |
| WhiteSur 图标 | tag 2026-09-10 | 源码包 → `/usr/share/icons` | 启用 `WhiteSur-light` |
| EasySur GTK | v1.1.0 | 预编译 → `/usr/share/themes` | 启用 `EasySur-Light` |
| Podium | v0.1.3 | 预编译二进制 | 系统级安装 + 登录自启；核显更顺滑 |
| Salayatana | v0.2.0 | 本地编译 | SNI 托盘图标（wingpanel-9） |
| EasySur-Qt | v0.8.0 | 本地安装（用户级） | Kvantum/qt6ct + 全局 X11 标题栏 |
| 托盘入口 | `blueman` + `network-manager-applet` | 系统包 | 顶栏只用 blueman-applet + nm-applet；默认隐藏 wingpanel 网络/蓝牙插件 |

版本、来源、SHA256、编译环境见 [`cache/MANIFEST.md`](../cache/MANIFEST.md)。

## 2. 安装

```bash
# 单独执行
sudo ./scripts/cachyos/desktop-pantheon.sh

# 或跟整机配置一起
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --power ppd --keyd
```

先看会改什么：

```bash
sudo ./scripts/cachyos/desktop-pantheon.sh --dry-run
```

可选参数：

```text
--user <name>   指定写默认主题的用户（默认取 SUDO_USER）
--no-dm         不启用/切换 LightDM
--no-tweaks     不装 pantheon-tweaks
--no-podium     不装 Podium
--no-salayatana 不装 Salayatana SNI 指示器
--with-pantheon-indicators  保留 Pantheon 自带网络/蓝牙指示器（默认隐藏，只留 blueman/nm-applet）
--dry-run       只打印
```

脚本做的事：

1. `pacman -S pantheon lightdm lightdm-pantheon-greeter network-manager-applet blueman`
2. WhiteSur：解包并 `install.sh -d /usr/share/icons`（生成 `WhiteSur`、`WhiteSur-light`、`WhiteSur-dark`）
3. EasySur：解包到 `/usr/share/themes`（`EasySur-Light/Dark` + hdpi/xhdpi）
4. `pacman -U` 本地编译的 pantheon-tweaks
5. Podium：二进制 → `/usr/bin`，图标/metainfo/desktop → 系统目录，autostart → `/etc/xdg/autostart`
6. Salayatana：源码构建 → `/usr/lib/wingpanel-9/libsalayatana.so`（SNI/托盘图标）
7. 托盘入口：安装 blueman / network-manager-applet，保证 blueman-applet 与 nm-applet 登录自启
8. EasySur-Qt：为用户安装 Kvantum/qt6ct/qt5ct 主题（Qt 内容主题）
9. LightDM 配置（`greeter-session=io.elementary.greeter`，`user-session=pantheon-wayland`），停用旧 DM
10. dconf 系统默认值：`gtk-theme=EasySur-Light`、`icon-theme=WhiteSur-light`
11. 若目标用户当前有图形会话，立即 `gsettings set` 同步
12. fcitx5 输入法（默认开启，复用捕捉配置）：见 [05-fcitx5.md](05-fcitx5.md)；`--no-fcitx` 可跳过
13. 顶部 panel 入口：默认把 `/usr/lib/wingpanel-9/libnetwork.so`、`libbluetooth.so` 移出（包保留），保留 blueman-applet + nm-applet；`--with-pantheon-indicators` 可保留原插件

> **显示管理器切换在下次重启后生效**，不会中断当前会话。

## 3. 默认值与验证

```bash
gsettings get org.gnome.desktop.interface gtk-theme    # 'EasySur-Light'
gsettings get org.gnome.desktop.interface icon-theme   # 'WhiteSur-light'
command -v pantheon-tweaks podium-launcher
ls -l /usr/lib/wingpanel-9/libsalayatana.so
ls ~/.config/Kvantum/EasySur ~/.config/qt6ct/easysur-light.conf 2>/dev/null
systemctl is-enabled lightdm
ls /usr/share/themes/EasySur-Light /usr/share/icons/WhiteSur-light

# 顶部时钟/窗口按钮/触摸板/Dock/文件管理器
gsettings get io.elementary.desktop.wingpanel.datetime clock-format      # '12h'
gsettings get io.elementary.desktop.wingpanel.datetime clock-show-date   # false
gsettings get org.gnome.desktop.wm.preferences button-layout             # 'close,minimize,maximize:'
gsettings get org.gnome.desktop.peripherals.touchpad natural-scroll      # true
gsettings get io.elementary.dock autohide-mode                            # 'never'
gsettings get io.elementary.dock launchers                                # Files→Podium→Chromium→...
gsettings get io.elementary.files.preferences singleclick-select          # true（单击只选中，双击打开）
xdg-settings get default-web-browser                                      # chromium.desktop
cat /etc/firefox/policies/policies.json
cat /etc/chromium/policies/managed/00-homepage.json
cat /etc/xdg/gtk-3.0/pantheon-files.css
grep -A2 "Pantheon Files pathbar" /etc/xdg/gtk-3.0/gtk.css
```

顶部 panel 的默认入口（网络/蓝牙插件已隐藏）验证：

```bash
sudo ./scripts/cachyos/wingpanel-indicators.sh status
ls /usr/lib/wingpanel-9                      # 应无 libnetwork.so / libbluetooth.so
pgrep -a -u "$USER" -f 'blueman-applet|nm-applet'
```

上述偏好由 `scripts/cachyos/apply-desktop-prefs.sh --user <name>` 写入；
其中 Files 使用 `singleclick-select=true`（单击只选中、双击打开），Dock 默认顺序为
`Files / Podium / Chromium / Mail / Tasks / Calendar / Music / Videos / Photos`
（不再固定 AppCenter）；Chromium 已安装时，`apply-desktop-prefs.sh` 与
`install-apps.sh` 都会把该用户的默认浏览器设为 Chromium。

> **Dock 生效时机（2026-12-20 实测）**：`pantheon-dock` 只在启动时读取
> `io.elementary.dock launchers`，运行中的 dock 不会监听该键变化；它自身的列表一旦变化，
> 还会把内存中的旧列表写回 GSettings。因此在**已登录**的系统中改固定顺序后，需要重启
> dock（或注销重登）才能让新顺序生效。新装/首次登录直接读取系统 dconf 默认值，不受此影响。
> 应用 `apply-desktop-prefs.sh` 时脚本会检测运行中的 dock 并给出提示。
GTK3 系统级 CSS 写 `/etc/xdg/gtk-3.0/gtk.css`，同时给目标用户写
`~/.config/gtk-3.0/gtk.css`（CachyOS 的 GTK3 构建实测只读用户级 CSS）。

### 顶部面板：默认用 blueman / nm-applet，隐藏 Pantheon 网络/蓝牙插件

这是项目**跨机型默认设置**（2026-12-18 起）：

- `desktop-pantheon.sh` / `apply-desktop-prefs.sh` 默认调用
  `scripts/cachyos/wingpanel-indicators.sh disable`；
- 只把 `/usr/lib/wingpanel-9/libnetwork.so` 与 `libbluetooth.so` 移到
  `/var/backups/macbook-revived/wingpanel-9-network-bluetooth/`，**不卸载**
  `wingpanel-indicator-network` / `wingpanel-indicator-bluetooth` 软件包；
- 顶部 panel 的网络/蓝牙入口改用 `blueman-applet` 与 `nm-applet`（经 `libsalayatana` SNI）；
- 若系统里找不到这两个 applet，脚本会跳过隐藏，避免把网络和蓝牙入口全部拿掉；
- 需要恢复 Pantheon 自带指示器时：

```bash
# 单次恢复（会杀掉 wingpanel，由 gala 自动重启）
sudo ./scripts/cachyos/wingpanel-indicators.sh enable

# 重装/重跑时保留：bootstrap 与 desktop-pantheon 都接受该开关
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --with-pantheon-indicators
sudo ./scripts/cachyos/desktop-pantheon.sh --with-pantheon-indicators
```

恢复后再次隐藏用 `wingpanel-indicators.sh disable`。备份目录中有脚本副本与 README；
`wingpanel-indicators.sh status` 会列出包是否安装、插件文件位置以及 wingpanel 当前加载的插件。
软件包升级可能重新写入 `.so`；若图标回来，再运行一次 `disable` 即可。

WhiteSur 只有 `bluetooth-*.svg`，而 wingpanel 插件查找
`indicator-bluetooth-*-symbolic`，`apply-desktop-prefs.sh` 会自动补同目录符号链接，
否则保留 Pantheon 蓝牙指示器时右上角图标会空白（功能正常）。默认隐藏时不显示该图标，
但补丁仍会安装，供 `--with-pantheon-indicators` 使用。

CachyOS 的 `wingpanel 8.0.4 + wingpanel-indicator-bluetooth 8.0.0` 还存在启动竞态，
indicator 可能整体 `visible=false`。仓库缓存了最小补丁版 `libbluetooth.so`：

```bash
sudo ./scripts/cachyos/install-bluetooth-indicator.sh
```

它会把旧插件和误放在 `/usr/lib/wingpanel-9/` 的 `.so.*` 备份移出，避免 wingpanel
把它们当插件重复加载导致崩溃。
Firefox / Chromium / Chrome 主页均为 `https://www.hao268.com/`；
默认搜索引擎为 **百度**，默认界面语言为 **zh-CN**。Firefox 由系统策略
`/etc/firefox/policies/policies.json` + `firefox-i18n-zh-cn` 提供，Chromium/Chrome
由 `/etc/chromium/policies/managed/` 与 `/etc/opt/chrome/policies/managed/` 提供。
Firefox 还默认开启 **标题栏**（`browser.tabs.inTitlebar=0`）和 **垂直标签页**
（`sidebar.revamp`/`sidebar.verticalTabs=true`），全机型共用同一份策略；
浏览器需完全退出再启动。

Podium 是 Wayland 启动器：Pantheon 会话是 `pantheon-wayland`，正常可用；
若手动选了 X11 会话，Podium 不会工作。

### EasySur-Qt 主题

`install-easysur-qt.sh` 安装 EasySur-Qt v0.8.0。上游从 v0.8.0 起默认启用
**全局 X11**：写入 `QT_QPA_PLATFORM=xcb`，所有 Qt6/Qt5/KDE 应用都由 Gala
用 EasySur 的 GTK/Metacity 资产绘制标题栏，不再需要逐应用 override。

安装后注销重登生效；想保留原生 Wayland（标题栏仍是 Adwaita）：

```bash
sudo ./scripts/cachyos/install-easysur-qt.sh --user apple --native-wayland
```

或运行时：

```bash
~/.local/bin/easysur-qt x11-global disable
```

X11 模式下双击标题栏由 Gala 负责，行为和 GTK 窗口一致；代价是失去原生 Wayland
的分数缩放、部分手势/屏幕共享能力。多显示器/分数缩放场景建议 `--native-wayland`。
Qt5 应用由同一全局 X11 和 qt5ct/Kvantum 覆盖。

安装默认同时启用 Gala X11 blur，并写入
`~/.config/autostart/easysur-qt-blur.desktop`。不需要模糊可加 `--no-blur`。

### F1/F2 调屏幕亮度

Pantheon 当前没有 `gsd-backlight`，F1/F2 虽然发出 `KEY_BRIGHTNESSDOWN/UP`，但无人处理。
`configs/keyd/macbook.conf` 里已把这两个键绑到 `brightnessctl`：

```ini
brightnessdown = command(/usr/bin/brightnessctl set 5%-)
brightnessup   = command(/usr/bin/brightnessctl set 5%+)
```

前提是安装了 `brightnessctl`（bootstrap 会装）。修改后执行：

```bash
sudo keyd reload
```

### 给 Podium 绑快捷键（可选）

Podium 默认只放进应用菜单 + 登录自启，不抢快捷键。想用 `Super+Space` 呼出：

```bash
gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings \
  "['/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/']"
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/ name 'Podium'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/ command 'podium-launcher toggle'
gsettings set org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/ binding '<Super>space'
```

若 `Super+Space` 与工作区切换冲突，换成 `<Super>a` 或 `<Super>F4`。

## 4. 卸载 / 回滚

```bash
# Podium
sudo rm -f /usr/bin/podium-launcher \
  /usr/share/applications/dev.podium.Podium.desktop \
  /etc/xdg/autostart/dev.podium.Podium.desktop \
  /usr/share/metainfo/dev.podium.Podium.metainfo.xml
sudo rm -rf /usr/share/icons/hicolor/*/apps/dev.podium.Podium.*

# 主题
sudo rm -rf /usr/share/themes/EasySur-* /usr/share/icons/WhiteSur*

# pantheon-tweaks
sudo pacman -Rns pantheon-tweaks

# 整个桌面（危险，确认不需要再执行）
sudo pacman -Rns pantheon lightdm-pantheon-greeter
```

配置回滚点：`bootstrap.sh` 会在改动前打 btrfs 快照（若启用了 snapper）。

## 5. 已知问题

| 现象 | 原因/处理 |
|---|---|
| 2560×1600 屏只有 1×/2× 两档缩放 | Pantheon 不支持分数缩放；2× 等效 1280×800（字大但清晰），1× 字太小。可用 `gsettings set org.gnome.desktop.interface text-scaling-factor 1.1` 微调 |
| 主题对某些 GTK4/libadwaita 应用无效 | libadwaita 设计上忽略 GTK 主题；如需一致外观用 EasySur 的 `tweaks.sh` 或 WhiteSur 的 `-l` 方案 |
| 重启后还是旧桌面 | `lightdm` 未启用或被其他 DM 抢占：`systemctl status display-manager`，确认 `lightdm` |
| Podium 呼不出 | 确认会话是 Wayland（`echo $XDG_SESSION_TYPE`），且 `podium-launcher service` 在跑 |
| 图标主题名不对 | WhiteSur 生成的是 `WhiteSur`/`WhiteSur-light`/`WhiteSur-dark`，不是 `WhiteSur-Light` |
| pantheon-tweaks 打不开 | 确认 `granite7`、`switchboard`、`gtk4` 已安装；查看 `journalctl -b | grep pantheon-tweaks` |
| 升级 GTK 后 tweaks 崩 | `cd cache/pantheon-tweaks && ./build.sh` 一键重编（缺依赖先 `sudo ./build.sh --install-deps`） |

## 6. 缓存与离线

```bash
cd cache && sha256sum -c checksums.sha256
```

`pantheon-tweaks` 的二进制包已入库（约 105 KB）。若 CachyOS 升级 GTK/Granite/Switchboard 导致 ABI 变化：

```bash
cd cache/pantheon-tweaks
./build.sh --check-only      # 会提示 GTK4/Granite/Switchboard 版本变化
./build.sh                   # 重编并更新缓存与 checksums
sudo pacman -U pantheon-tweaks-*.pkg.tar.zst
```

不需要联网取源码；依赖缺失时 `sudo ./build.sh --install-deps`。


## Switchboard 显示器/电源闪退

两个插件的修复由 `fix-pantheon-settings.sh` 自动处理：

- `wingpanel-indicator-power` 提供的是 `io.elementary.panel.power`，而
  `switchboard-plug-power` 期望 `io.elementary.desktop.wingpanel.power`；
  脚本补一个共享 dconf 路径的兼容 schema。
- EasySur GTK4 CSS 的 `currentColor` 在 GTK 4.24 的显示器页快照路径会触发
  `gtk_css_color_value_get_rgba` 断言；脚本替换为 `@window_fg_color`。

脚本由 `apply-desktop-prefs.sh` 自动调用，通常无需手动执行。
