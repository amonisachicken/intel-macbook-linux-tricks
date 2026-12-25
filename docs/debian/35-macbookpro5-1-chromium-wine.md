# MacBookPro5,1：Chromium 与 Wine 游戏（2026-12-24）

> 按发起人要求，在 2 GB 内存阶段**只装 Chromium 与 Wine 游戏**；
> 见 [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)。
> 水果忍者按项目默认不装；Wine 栈固定 WineHQ 11.23 + Debian Wine 10.0。
> 基线见 [`docs/34`](34-macbookpro5-1-baseline.md)。

## 1. Chromium

- `chromium 156.0.8078.159-1~deb13u1` + `chromium-l10n`（Debian 13 官方源）。
- wrapper：`/usr/local/bin/chromium`（`scripts/debian/install-chromium-wrapper.sh`）：
  私有 `XDG_CONFIG_HOME`（不含 `settings.ini`）+ `GTK_MODULES=appmenu-gtk-module`，
  避免 Chromium 从 GTK settings 加载 appmenu 段错误；`--lang=zh-CN`，
  默认 profile 仍在 `~/.config/chromium`。
- 桌面覆盖：`/usr/local/share/applications/chromium.desktop`（Exec=
  `/usr/local/bin/chromium %U`）。
- 浏览器策略：`scripts/debian/install-browser-policies.sh` 写入
  `/etc/chromium/policies/managed/00-homepage.json` 等（主页/搜索/DNS-over-HTTPS off）。
- 默认浏览器：以 `owner` 运行 `scripts/debian/set-default-browser.sh`，
  `xdg-settings get default-web-browser` → `chromium.desktop`。
- 实测：`/usr/local/bin/chromium --new-window about:blank` 出窗口
  “无标题 - Chromium”；关闭后进程退出。首次启动曾出现一条
  `Network service crashed or was terminated, restarting service`（自动重启恢复）；
  2 GB 内存下后续使用仍需注意内存。
- 未做：首次 “Unlock Login Keyring” 人工确认、外观 probe 记录。PWA 已在
  [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md) 补装。

## 2. Wine 栈（固定版本）

- Debian Wine **10.0~repack-6**：`wine` / `wine64` / `wine32:i386` + `libwine`。
  已启用 i386 架构并装 32 位 ALSA/GL 库：
  `libasound2-plugins:i386`、`libgl1:i386`、`libglx-mesa0:i386`、`libgl1-mesa-dri:i386`。
- WineHQ **11.23~trixie-1**：`wine-devel`、`wine-devel-amd64`、`wine-devel-i386`、
  `winehq-devel`，从清华镜像 `wine-builds/debian/pool/main/w/wine/` 取固定 .deb 安装，
  未启用 WineHQ apt 源；`/opt/wine-devel/bin/wine --version` = `wine-11.23`。
- `/usr/bin/wine` → `/opt/wine-devel/bin/wine`（`wine-11.23`）；`/usr/local/bin/wine11`
  指向 WineHQ 11.23。
- apt pin：`configs/apt/preferences.d/90-wine-pin` → `/etc/apt/preferences.d/90-wine-pin`。
- `apt-mark hold`：`winehq-devel wine-devel wine-devel-amd64 wine-devel-i386:i386
  wine32:i386 wine64 libwine`。
- `owner` 已加入 **`render`** 组（`/dev/dri/renderD128/129` 为 `root:render 0660`）；
  当前已登录的桌面会话需重新登录后组才生效。

## 3. 游戏安装

使用仓库 `scripts/debian/install-win7games.sh` 与 `install-wine-games.sh`，
安装包来自本机缓存的发行 tarball（不入库）。

- 前缀（每个约 1.7–1.8 GiB，合计约 7 GiB）：
  - `~/.wine-win7games11`
  - `~/.wine-pvz`
  - `~/.wine-angrybirds`
  - `~/.wine-angrybirds-seasons`
- 首次 `install-win7games.sh` 在 HDD + 2 GB 上初始化前缀超时
  （`wineboot boot event wait timed out` / `could not load kernel32.dll`）。
  手动以 `owner` 运行 `wineboot -u` 完成初始化后重跑安装器成功
  （同 4,2 的处理方式）。
- Windows 7 小游戏 8 款：Chess Titans、Solitaire、Spider Solitaire、FreeCell、
  Hearts、Minesweeper、Mahjong Titans、Purble Place；菜单项 `wine-*.desktop`
  保留在 `~/.local/share/applications/`，桌面快捷方式统一在 `~/Games/`（8 个）。
- Wine 游戏：PvZ 3.23、愤怒的小鸟、愤怒的小鸟季节版；**水果忍者未安装**
  （`~/.wine-fruitninja` 不存在，`~/Games` 无对应项）。
  PvZ 菜单项在 `~/.local/share/applications/wine/Programs/植物大战僵尸3.23/`，
  `Path` 指向游戏目录（必须从该目录启动）。
- msstyles：`Embedded.msstyles` + 4 个 `.reg` 已注入 4 个前缀
  （`Resources/Themes/Embedded/Embedded.msstyles` 存在）。
- 启动实测（`wmctrl -l` 窗口标题）：
  - Win7 Solitaire → `Solitaire`
  - PvZ → `Plants vs. Zombies`
  - 愤怒的小鸟 → `AngryBirds - Wine 桌面`
  - 愤怒的小鸟季节版 → `AngryBirdsSeasons - Wine 桌面`
- `~/Games/` 共 8 个快捷方式；`~/桌面` 无游戏 `.desktop`。
- `podium-x11 scan` 共 **92** 个应用，其中 11 个游戏条目
  （8 个 Win7 + 2 个愤怒的小鸟 + 1 个 PvZ）。
- 未验证：季节版激活码流程、各游戏声音/存档、全部 8 款 Win7 小游戏逐一启动。

## 4. 未做 / 注意事项

- **PWA、Windows 字体、macOS 壁纸、DNS 锁定**已在 [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md) 补装。
- 2 GB 内存下同时开 Chromium + Wine 游戏会吃紧；已装 zram 859 MiB + earlyoom。
- 根分区安装前约 5.5 GiB 已用；Chromium + Wine 栈 + 4 个前缀后约 103 GiB 已用 /
  81 GiB 可用（其中约 94 GiB 是发起人自行传入的资料）；四个前缀约 7 GiB。
- 重新登录一次让 `render` 组在桌面会话生效；下次重启验证 Wine/b43 自动加载。
- 不要 `apt upgrade` 时放开 Wine hold / 删除 pin；不要升级 WineHQ 12.x。
- 首次 Chromium 若出现 “Unlock Login Keyring”，用登录密码解锁。
