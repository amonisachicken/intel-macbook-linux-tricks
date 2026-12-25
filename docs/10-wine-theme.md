# Wine 主题：Embedded（默认注入）

## 1. 来源

当前 `~/.wine` 前缀使用的主题是 Wine 的 **Embedded**：

```text
HKCU\Software\Microsoft\Windows\CurrentVersion\ThemeManager
  DllName    = C:\windows\Resources\Themes\Embedded\Embedded.msstyles
  ThemeActive = 1
```

| 项 | 值 |
|---|---|
| 主题文件 | `Embedded.msstyles`（1.35 MB，PE DLL） |
| SHA256 | `706b05d0d3d81cf31bf7cf625f5e31e68c37d7d9d3a4ecb4cfb1bfa12b327d4a` |
| 附带注册表 | ThemeManager、ThemeManager 颜色、Control Panel 颜色、Personalize |

## 2. 缓存

```text
cache/wine-theme/
├── Embedded.msstyles          主题本体（.gitignore，不入 Git）
├── ThemeManager.reg           DllName / 字体 / 非客户区度量
├── ThemeManager-Colors.reg    标题栏、按钮、菜单等颜色
├── Personalize.reg            AppsUseLightTheme=1 / SystemUsesLightTheme=1
└── ControlPanel-Colors.reg    经典 Control Panel\Colors
```

`.reg` 是用 `wine reg export` 从当前前缀导出的，路径都是 `C:\windows\...`，与具体用户无关。

**这 4 个 `.reg` 是自由配置，不绑定 Embedded**：它们只是 `ThemeManager` / 颜色 / 个性化项的
注册表值，把 `DllName` 指向你自己的 `.msstyles` 路径，就能用来导入**任何你喜欢的 msstyles**
（例如主题包里的其它风格），不限于 Embedded。主题本体（`*.msstyles`）是微软版权资产，
本仓库不发布，见 [../NON-FREE.md](../NON-FREE.md)。

## 3. 注入方式

`install-win7games.sh` 默认在装完游戏后调用 `install-wine-theme.sh`：

```bash
sudo ./scripts/cachyos/install-win7games.sh                 # 游戏 + 主题
sudo ./scripts/cachyos/install-win7games.sh --no-theme      # 只要游戏
```

单独给任意前缀换主题：

```bash
./scripts/cachyos/install-wine-theme.sh --prefix ~/.wine-win7games
sudo ./scripts/cachyos/install-wine-theme.sh --user amon --prefix ~/.wine-win7games
./scripts/cachyos/install-wine-theme.sh --dry-run
```

脚本做两件事：

1. 复制 `Embedded.msstyles` 到 `<prefix>/drive_c/windows/Resources/Themes/Embedded/`；
2. 以目标用户身份 `wine reg import` 四个 `.reg`，然后 `wineserver -k` 让新主题生效。

## 4. 验证

```bash
WINEPREFIX=~/.wine-win7games wine reg query \
  'HKCU\Software\Microsoft\Windows\CurrentVersion\ThemeManager' /v DllName
# 应输出 ...\Embedded\Embedded.msstyles

WINEPREFIX=~/.wine-win7games wine reg query \
  'HKCU\Software\Microsoft\Windows\CurrentVersion\ThemeManager' /v ThemeActive
# 1
```

之后启动任意游戏，窗口/按钮/菜单应使用 Embedded 主题；已运行的 Wine 程序需要重启。

## 5. 重新捕捉

如果以后在 `~/.wine` 换了主题：

```bash
cp ~/.wine/drive_c/windows/resources/themes/<名字>/<名字>.msstyles cache/wine-theme/Embedded.msstyles
WINEPREFIX=~/.wine wine reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\ThemeManager' cache/wine-theme/ThemeManager.reg
WINEPREFIX=~/.wine wine reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\ThemeManager\Control Panel\Colors' cache/wine-theme/ThemeManager-Colors.reg
WINEPREFIX=~/.wine wine reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' cache/wine-theme/Personalize.reg
WINEPREFIX=~/.wine wine reg export 'HKCU\Control Panel\Colors' cache/wine-theme/ControlPanel-Colors.reg
```

然后更新 `docs/10-wine-theme.md` 里的哈希。

## 6. 版权

`Embedded.msstyles` 来源/许可不明（随当前 Wine 前缀而来），仅作个人设备迁移使用，已 `.gitignore`。
换机器请 `rsync` 本目录。
