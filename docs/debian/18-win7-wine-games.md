# Windows 7 小游戏 + Wine 游戏 + msstyles（2026-12-12）

> **2026-12-17 版本固定：** 与上一机型一致，固定使用 **Debian Wine 10.0** +
> **WineHQ 11.23**（`/opt/wine-devel/bin/wine`，`11.23~trixie-1`）。
> **不要安装 WineHQ 12.0-rc2 或更新版本**；新版 WineHQ 会导致已知游戏兼容问题。
> 用 WineHQ 仓库时必须从 pool 取 11.23 的固定 .deb，安装后 hold。
> 详见仓库根 [`AGENTS.md`](../../MAINTAINING.md) 与
> [`docs/26-cross-model-conventions.md`](26-cross-model-conventions.md)。
>
> **2026-12-17 起水果忍者全项目默认不安装；MacBookAir5,1 已卸载。**
> 只有用户显式要求时才安装（`--include-fruitninja` 或 `--game fruitninja`）。
>
> MacBookAir3,1 / Debian 13 / Wine 10.0 / 2 GB。  
> 游戏本体与 msstyles 均为 non-free，不进入仓库。

## 1. Wine

```text
Wine 10.0（Debian，PvZ）
WineHQ 11.23（/opt/wine-devel/bin/wine，Win7 小游戏 + 愤怒的小鸟）
wine64 / wine32:i386
libasound2-plugins:i386
libgl1:i386 / libglx-mesa0:i386 / libgl1-mesa-dri:i386
```

- 已启用 i386 架构。
- 补装 32 位 ALSA pulse 插件后，PvZ 声音正常。

## 2. Windows 7 小游戏

安装位置：`~/.wine-win7games11`（WineHQ 11.23）

包含 8 款：

- Chess Titans / 国际象棋
- Solitaire / 接龙
- Spider Solitaire / 蜘蛛纸牌
- FreeCell / 空当接龙
- Hearts / 红心大战
- Minesweeper / 扫雷
- Mahjong Titans / 麻将
- Purble Place

Wine 10 的 wmvcore 是 stub，只有 Chess/Purble 能启动；升级到 WineHQ 11.23 后
wmvcore 工作，Solitaire/FreeCell 均已验证能进入窗口。所有 8 款都使用新前缀。

桌面快捷方式已统一移入 `~/Games/`；应用菜单 `wine-*.desktop` 保留，Podium 从
`~/.local/share/applications` 扫描，`podium-x11 scan` 已列出全部 8 款。

## 3. Wine 游戏（水果忍者全项目默认不装；Air 本机型也排除）

| 游戏 | 前缀 | 状态 |
|---|---|---|
| 植物大战僵尸 3.23 | `~/.wine-pvz` | ✅ 已启动，声音正常 |
| 愤怒的小鸟 | `~/.wine-angrybirds` | ✅ 已启动（Wine11 + 32-bit GL） |
| 愤怒的小鸟 季节版 | `~/.wine-angrybirds-seasons` | ✅ 已安装 |
| 水果忍者 HD | `~/.wine-fruitninja` | ❌ **默认不装，已卸载** |

2026-12-17 起水果忍者改为**全项目默认不安装**，不再只针对 MacBookAir3,1；
MacBookAir5,1 上已卸载。只有用户显式要求时才通过 `--include-fruitninja` 或
`--game fruitninja` 安装。Air 本身仍有 2 GB / 无 3D 加速的限制，其机型排除清单：

```text
models/macbookair3-1/config/wine-games/exclude.txt
```

排除。验收确认：

```text
fruit prefix absent
fruit launcher absent
fruit desktop absent
```

## 4. Embedded msstyles

`Embedded.msstyles` + 四个注册表已注入：

```text
~/.wine-win7games11
~/.wine-pvz
~/.wine-angrybirds
~/.wine-angrybirds-seasons
```

每个前缀的验证：

```text
ThemeActive = 1
Resources/Themes/Embedded/Embedded.msstyles 存在
```

## 5. 体积

```text
~/.wine-win7games11        2.2G
~/.wine-pvz                1.6G
~/.wine-angrybirds         1.5G
~/.wine-angrybirds-seasons 1.5G
合计                       约 6.8G
```

Air 根分区当前约 23G 已用 / 41G 可用。

## 6. 安装脚本

```bash
sudo ./scripts/debian/install-win7games.sh \
  --tarball /path/win7games-wine-20261205.tar.xz --user apple

# Win7 小游戏使用 WineHQ 11.23；PvZ 等仍使用 Debian Wine 10。
# 桌面快捷方式在 ~/Games/，Podium 从应用菜单扫描，不依赖桌面目录。

sudo ./scripts/debian/install-wine-games.sh \
  --cache /path/wine-games --user apple \
  --exclude ./models/macbookair3-1/config/wine-games/exclude.txt

sudo ./scripts/debian/install-wine-theme.sh \
  --theme-dir /path/wine-theme --prefix ~/.wine-pvz --user apple
```

分类清单：`configs/games/wine-games-exclude.txt`。

## 7. 注意

- PvZ 必须从游戏目录启动，否则会报
  `Unable to open properties file properties/default.xml`。
  菜单项已带 `Path`，正常入口不会踩到。
- 首次运行 Wine 会初始化前缀；已初始化完成。
- 游戏和 msstyles 的版权归各自厂商，仅个人合法授权场景使用。

## 9. MacBookAir5,1 安装记录（2026-12-17）

- **Wine 栈与上一机型一致并固定**：Debian Wine 10.0（`wine64` / `wine32:i386`）+
  WineHQ 11.23（`winehq-devel` / `wine-devel` / `wine-devel-amd64` /
  `wine-devel-i386`，版本 `11.23~trixie-1`，`/opt/wine-devel/bin/wine`）。
- WineHQ 12.0 的 apt 源已禁用；`/etc/apt/preferences.d/90-wine-pin` 把版本钉在
  WineHQ 11.23* / Debian Wine 10.0*，并对已装 Wine 包做了 `apt-mark hold`。
  11.23 的 .deb 可从清华/南京镜像的 `wine-builds/debian/pool/main/w/wine/` 取。
- 已装游戏：Windows 7 小游戏 8 款（`~/.wine-win7games11`）、PvZ（`~/.wine-pvz`）、
  愤怒的小鸟（`~/.wine-angrybirds`）、季节版（`~/.wine-angrybirds-seasons`）；
  `install-win7games.sh` / `install-wine-games.sh` / `install-wine-theme.sh` 均执行成功。
  水果忍者 2026-12-17 安装后又按用户要求卸载；当前 Podium 为 101 个应用。
- Win7 桌面快捷方式已统一移到 `~/Games/`；`~/.local/share/applications` 的应用菜单项
  保留，`podium-x11 scan` 仍列出 11 款 Win7/Wine 游戏。
- 启动验证：PvZ（`Plants vs. Zombies`）、Win7 Solitaire、愤怒的小鸟
  （`AngryBirds - Wine 桌面`）都能出窗口并正常关闭。
- **Fruit Ninja 已卸载并默认不装**：2026-12-17 曾安装，但因 DXVK 3.2 要求
  Vulkan 1.3、Intel HD 4000（Ivy Bridge，Mesa 25.0.7）不满足而无法启动
  （`Device does not support Vulkan 1.3` / `No adapters found`；32 位 Vulkan 库已装，
  不是缺库）。用户先选择暂不修，随后明确要求项目默认不再安装，已运行游戏卸载器并
  删除 `~/.wine-fruitninja`、启动器、菜单项、图标、DXVK、缓存和 Podium 布局中的
  残留项。`~/Games` 无水果忍者。后续只有 `--include-fruitninja` 或
  `--game fruitninja` 才装。
- `install-wine-games.sh` 默认跳过 fruitninja，并会把
  `~/.local/bin/<launcher>` 的默认 `WINEPREFIX` 修正到对应游戏前缀。


## 8. 愤怒的小鸟修复（2026-12-12）

最初启动失败有两个原因：

1. 启动器直接运行时默认前缀是 `~/.wine`，不是 `.wine-angrybirds`；
2. Wine 10 的 `explorer /desktop` 触发 XF86VidMode 断言，且缺少 32 位 `libGL`。

处理：

- 启动器默认前缀改为 `~/.wine-angrybirds`；
- 改用 `wine11`（WineHQ 11.23）；
- 设置 `WINEDLLOVERRIDES=mscoree,mshtml=`；
- 安装 `libgl1:i386`、`libglx-mesa0:i386`、`libgl1-mesa-dri:i386`。

现在启动器可直接打开游戏：

![愤怒的小鸟](assets/angry-birds.png)

## 10. MacBookAir4,2 安装记录（2026-12-20）

- 版本组合与 5,1 一致：Debian Wine **10.0~repack-6**（`wine64` / `wine32:i386` /
  `libwine`）+ WineHQ **11.23~trixie-1**（`winehq-devel` / `wine-devel` /
  `wine-devel-amd64` / `wine-devel-i386`）。WineHQ .deb 从清华镜像固定文件取用；
  pin 写入 `/etc/apt/preferences.d/90-wine-pin`，安装后 hold。
- Debian Wine 二进制在 `/usr/lib/wine/wine64`（`wine-10.0`）；`/usr/bin/wine`
  指向 `/opt/wine-devel/bin/wine`（`wine-11.23`）。本轮游戏安装器实际都调用
  WineHQ 11.23；固定双栈仍然保留。
- 已装前缀：`.wine-win7games11`（2.2 GiB，8 款 Win7 小游戏）、`.wine-pvz`
  （1.8 GiB）、`.wine-angrybirds`（1.7 GiB）、`.wine-angrybirds-seasons`
  （1.7 GiB）。水果忍者未装，`~/.wine-fruitninja` 不存在。
- `install-win7games.sh` 第一次执行时，4,2 首次 Wine 前缀初始化较慢，报
  `wineboot boot event wait timed out` / `could not load kernel32.dll`；
  同时 `owner` 不在 `render` 组，`/dev/dri/renderD128` 报权限不足。
  将 `owner` 加入 `render`、手动 `wineboot -i` 后重跑安装器成功。
- `install-wine-theme.sh` 在 root 下原来把 `HOME` 取成 `/root`，`wine reg import`
  会产生大量 `Fontconfig error: No writable cache directories`。脚本已改为
  root 时使用 `TARGET_USER` 的 home；4 个前缀重跑后无该错误。已确认每个前缀：
  `Resources/Themes/Embedded/Embedded.msstyles` 存在、`ThemeActive=REG_SZ 1`。
- 启动验证：Win7 Solitaire（窗口 `Solitaire`）、PvZ（`Plants vs. Zombies`）、
  愤怒的小鸟（`AngryBirds - Wine 桌面`）均可打开并关闭。Podium 扫描到 103 个
  应用，`~/Games/` 有 8 个 Win7 快捷方式。
- 详细安装/网络前置/fonts/PWA/DNS 记录见
  [`docs/31`](31-macbookair4-2-optional-layer.md)。

## 11. MacBookPro5,1 安装记录（2026-12-24）

  macOS 壁纸/DNS 锁定未装；水果忍者按默认不装（`~/.wine-fruitninja` 不存在）。
- Wine 栈与基线一致：Debian Wine **10.0~repack-6**（`wine` / `wine64` /
  `wine32:i386`）+ WineHQ **11.23~trixie-1**（`wine-devel*` / `winehq-devel`，
  `/opt/wine-devel/bin/wine`）。WineHQ .deb 从清华镜像 pool 取固定文件安装，
  未启用 WineHQ apt 源；`90-wine-pin` 写入 `/etc/apt/preferences.d/`，上述包均
  `apt-mark hold`。`/usr/bin/wine` 链接到 `/opt/wine-devel/bin/wine`（wine-11.23）。
- 32 位库：`libasound2-plugins:i386`、`libgl1:i386`、`libglx-mesa0:i386`、
  `libgl1-mesa-dri:i386`；`owner` 已加入 `render` 组（需重新登录生效）。
- 已装前缀：`.wine-win7games11`、`.wine-pvz`、`.wine-angrybirds`、
  `.wine-angrybirds-seasons`（各约 1.7–1.8 GiB）；`Embedded.msstyles` 已注入 4 个前缀。
- 首次 `install-win7games.sh` 因 HDD + 2 GB 初始化超时
  （`boot event wait timed out` / `could not load kernel32.dll`）；
  手动 `wineboot -u` 后重跑成功（同 4,2 的处理方式）。
- 启动验证：Win7 Solitaire（窗口 `Solitaire`）、PvZ（`Plants vs. Zombies`）、
  愤怒的小鸟（`AngryBirds - Wine 桌面`）、季节版（`AngryBirdsSeasons - Wine 桌面`）
  均可打开窗口。
- `~/Games/` 8 个 Win7 快捷方式；`~/桌面` 无游戏 `.desktop`；应用菜单项保留；
  `podium-x11 scan` 92 个应用，其中 11 个游戏（8 Win7 + 2 愤怒的小鸟 + PvZ）；
  随后补装 PWA 等后为 99 个（见 [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)）。
