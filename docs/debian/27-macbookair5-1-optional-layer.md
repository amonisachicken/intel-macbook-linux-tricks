# MacBookAir5,1 可选层完成记录（2026-12-17）

> Windows 字体、PWA、macOS 壁纸和 DNS 锁定**均已安装**；水果忍者已卸载，项目默认不再安装。
> Wine 栈按上一机型固定为 **WineHQ 11.23 + Debian Wine 10.0**。
> 机型档案：[`models/macbookair5-1/README.md`](../../models/macbookair5-1/distros/debian/README.md)。
> 后续 MacBookAir4,2 的同类记录见 [`docs/31`](31-macbookair4-2-optional-layer.md)
> （4,2 因 `brcmsmac` 降速改用 `wl`；5,1 仍用 `brcmsmac`）。

## 1. GUI 应用、Chromium 与浏览器

- 已装：Chromium 156.0.8078.149、VLC、Remmina + 协议插件、FocusWriter、KCalc、
  Noto CJK、Liberation；全局菜单/窗口按钮/双排时钟已按 `docs/26` 修复。
- Chromium 使用 `/usr/local/bin/chromium` wrapper（`GTK_MODULES=appmenu-gtk-module`
  + 不含 settings.ini 的私有 `XDG_CONFIG_HOME`），否则从 settings.ini/XSettings
  加载 appmenu 模块会段错误；已经验证可启动且顶部菜单完整。
- 默认浏览器 `chromium.desktop`；浏览器策略已下发（主页/搜索 268/Baidu、关闭 DoH）；
  Chromium profile 已种 GTK 外观 `extensions.theme.system_theme=1`。
- 相关：[`docs/04-global-menu.md`](04-global-menu.md)、
  [`docs/11-chromium.md`](11-chromium.md)、
  [`docs/13-locale-and-dns.md`](13-locale-and-dns.md)、
  [`docs/14-chromium-appearance.md`](14-chromium-appearance.md)。

## 2. zram / earlyoom

- 已装 `zram-tools` + `earlyoom`，`zram0` 为 lz4、50%（约 3.8 GB）、PRIO 100；
  earlyoom 使用默认参数（未额外调成第 1 号的 5%/2.5%）。
- 8 GB 内存不需要像 2 GB 的 MacBookAir3,1 那样强制激进调优；当前为系统默认可用值。
- `model.conf` 的 `MEMORY_TUNING` 已记录为 `zram-tools (lz4, 50%); earlyoom (default)`。

## 3. Maple Mono NF CN 字体

- 缓存源：`cache/fonts/maple-mono`（自取，见 [../../NON-FREE.md](../../NON-FREE.md)）（16 个字重，
  314 MB，SHA256 校验通过）；安装到 `/usr/local/share/fonts/maple-mono/`。
- 已运行 `set-terminal-font.sh`，`xfce4-terminal` 默认字体：
  `Maple Mono NF CN 10`（`~/.config/xfce4/terminal/terminalrc`）。
- 当前已打开的终端需新开一个才会使用新字体。

## 4. 第三方专有应用层（本仓库不收录）

> 本节原有的专有桌面应用 / CLI agent 及其分发细则不在本仓库范围内；自有介质与可再分发边界见 [NON-FREE.md](../../NON-FREE.md)。

## 5. Wine 栈（版本固定）

按发起人要求，与上一机型保持一致，**不得安装 WineHQ 12.x 等更新版本**：

- Debian Wine **10.0**：`wine64` / `wine32:i386` / `libwine`（`10.0~repack-6`）。
- WineHQ **11.23**：`winehq-devel` / `wine-devel` / `wine-devel-amd64` /
  `wine-devel-i386`（`11.23~trixie-1`，`/opt/wine-devel/bin/wine`）。
  `/usr/bin/wine` 指向 `/opt/wine-devel/bin/wine`，实测 `wine-11.23`。
- 11.23 包从清华镜像的 `wine-builds/debian/pool/main/w/wine/` 取固定 .deb；
  WineHQ 12.0 的 apt 源已禁用；`/etc/apt/preferences.d/90-wine-pin` 固定版本，
  相关包已 `apt-mark hold`。仓库规范见 [`AGENTS.md`](../../MAINTAINING.md) 与
  [`docs/26-cross-model-conventions.md`](26-cross-model-conventions.md)。
- 32 位图形/声音库已装：`libgl1:i386`、`libglx-mesa0:i386`、`libgl1-mesa-dri:i386`、
  `libasound2-plugins:i386`。

## 6. 游戏

- Windows 7 小游戏 8 款：Chess / FreeCell / Hearts / Mahjong / MineSweeper /
  Purble Place / Solitaire / Spider Solitaire，前缀 `~/.wine-win7games11`。
- Wine 游戏 3 款：植物大战僵尸（`~/.wine-pvz`）、愤怒的小鸟（`~/.wine-angrybirds`）、
  愤怒的小鸟季节版（`~/.wine-angrybirds-seasons`）。水果忍者已卸载，
  `~/.wine-fruitninja` 已删除；项目默认不装，只有显式请求才安装。
- 已将 `Embedded.msstyles` 注入 5 个游戏前缀；`install-wine-games.sh` 现在会把
  直接启动器的默认 `WINEPREFIX` 修正到对应游戏前缀（桌面项本来就传 WINEPREFIX）。
- 8 款 Win7 游戏桌面快捷方式已从 `~/桌面` 移到 **`~/Games/`**；应用菜单项保留，
  Podium 仍能扫描到。`podium-x11 doctor`：水果忍者卸载后 101 个应用、布局 101 项；
  8 款 Win7 游戏、PvZ、愤怒的小鸟、季节版都在扫描结果中。Wine 游戏本身
  只生成应用菜单项，没有桌面图标；`~/Games` 里当前是 8 款 Win7 游戏。
- 启动验证：PvZ、Win7 Solitaire、愤怒的小鸟都成功打开窗口并正常关闭。
  **Fruit Ninja 已卸载并默认不装**：HD 4000 不满足 DXVK 3.2 的 Vulkan 1.3，曾因此
  无法启动；用户随后明确要求项目默认不再安装。已删除前缀、启动器、菜单项、图标、
  DXVK、缓存与 Podium 布局残留项；详见 `docs/18` §9。
- 相关：[`docs/18-win7-wine-games.md`](18-win7-wine-games.md)。

## 7. Windows 字体、PWA、macOS 壁纸、DNS 锁定（2026-12-17 补装）

- **Windows 字体**：151 个文件/398 MB，SHA256 151/151 通过，安装到
  `/usr/share/fonts/windows/`，`fc-cache` 完成；Arial、Times New Roman、Calibri、
  Cambria、Segoe UI、Microsoft YaHei/微软雅黑、SimSun/宋体、SimHei/黑体等均可识别。
- **PWA**：5 个（网易云音乐、元宝、豆包、小红书、爱奇艺）安装到
  `/usr/share/applications/`，图标安装到 hicolor；`/usr/local/bin/webapp-launch`
  已存在；已实测 `网易云音乐` 独立窗口；PWA 补装后为 102 个应用，卸载水果忍者后
  当前为 101 个应用、布局 101 项。
- **macOS 壁纸**：53 个文件/676 MB，SHA256 53/53 通过，安装到
  `/usr/share/backgrounds/macos/`；53 个顶层 `macos-*` 符号链接；GTK 书签已加入
  `macOS 壁纸`；未修改当前桌面壁纸。
- **DNS 锁定**：`/etc/resolv.conf` 已改为 `180.76.76.76` + `8.8.8.8` 并
  `chattr +i`，备份为 `/etc/resolv.conf.bak.dns-lock.20261217-004554`；
  `/etc/NetworkManager/conf.d/90-dns-lock.conf` 已写入 `dns=none` /
  `rc-manager=unmanaged`。Chromium 与 Firefox 的 DoH 均已在策略中关闭；
  `getent`/`curl` 解析和 HTTPS 访问验证通过。NetworkManager 配置在下次重启后完全生效。
- 非自由资产来自部署主机缓存，未提交进仓库；清单与安装脚本在
  `configs/fonts/`、`configs/pwas/`、`configs/wallpapers/` 和 `scripts/debian/`。

## 8. 硬件验收仍待（不属于可选内容安装）

- 耳机/外接麦克风/HDMI 音频、触控板手势、3D/VA-API、Thunderbolt 外设、
  Option 菜单进 macOS、重启双入口。蓝牙与 S3 长睡眠已由发起人实测通过，
  S3 记录见 [`docs/28`](28-macbookair5-1-s3-long-sleep.md)。

## 9. 项目默认：`/tmp` bind 到 `/var/tmp`（2026-12-17）

- 运行 `scripts/debian/redirect-tmp.sh`，fstab 片段来自
  `configs/fstab.d/10-tmp-var-tmp.conf`；`/etc/fstab` 新增：
  ```
  /var/tmp /tmp none bind,nosuid,nodev,nofail,x-systemd.requires-mounts-for=/var/tmp 0 0
  ```
- 备份 `/etc/fstab.bak.20261217-005121`；`findmnt --verify` 通过后重启。
- 重启后验证：`findmnt /tmp` 显示 `/dev/sda5[/var/tmp]`、`ext4`；`/tmp` 权限
  `drwxrwxrwt root:root`；`tmp.mount` 由 `/etc/fstab` 生成，systemd 状态 running，
  无 failed unit。当时 Podium 102 个应用（水果忍者卸载后为 101）；字体/壁纸/PWA/DNS 锁定等状态保持。
- 此改动是**跨机型项目默认**，规则见 [`AGENTS.md`](../../MAINTAINING.md) §7 和
  [`docs/26`](26-cross-model-conventions.md#L103)。
- 因为 `/tmp` 现在是磁盘，部署克隆仍必须验收后手工删除；重启不再清空它。

## 10. xfdesktop 桌面全局菜单补丁（2026-12-17）

- 修复前：桌面激活时顶部全局菜单只显示单个 `Xfdesktop`。
- 已运行 `scripts/debian/install-appmenu-desktop-menu.sh`，从 Debian 源码
  `vala-panel-appmenu=25.04+dfsg-1` 构建并应用
  `patches/vala-panel-appmenu-desktop-menu.patch`。
- 原版插件备份：
  `/usr/lib/x86_64-linux-gnu/xfce4/panel/plugins/libappmenu-xfce.so.orig-25.04+dfsg-1.bak`。
- 重启面板后验证：桌面菜单恢复为 `桌面 文件 文档 音乐 图片 视频`
  （中文；不再是 `Xfdesktop`）；xfce4-terminal 的全局菜单仍为
  `Xfce 终端 文件(F) ...`，普通应用菜单未受影响。详见
  [`docs/10-desktop-global-menu.md`](10-desktop-global-menu.md) 与
  [`AGENTS.md`](../../MAINTAINING.md) §9。
- 当前面板为安装后手动重启的进程；重新登录后由 xfce4-session 正常拉起。
- 截图：[`docs/assets/macbookair5-1-desktop-menu.png`](assets/macbookair5-1-desktop-menu.png)。
