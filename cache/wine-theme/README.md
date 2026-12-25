# Wine 主题的注册表部分（自由配置）

本目录只保留 4 个 `.reg`：

| 文件 | 内容 |
|---|---|
| `ThemeManager.reg` | `DllName` / 字体 / 非客户区度量 |
| `ThemeManager-Colors.reg` | 标题栏、按钮、菜单等颜色 |
| `Personalize.reg` | `AppsUseLightTheme=1` / `SystemUsesLightTheme=1` |
| `ControlPanel-Colors.reg` | 经典 `Control Panel\Colors` |

它们是用 `wine reg export` 从 Wine 前缀导出的普通注册表配置，**与具体主题文件无关**：
把 `DllName` 里的 `Embedded.msstyles` 换成你自己那套主题的路径，
这些 `.reg` 就可以用来导入**任何你喜欢的 msstyles**（不只是 Embedded）。

主题本体（`Embedded.msstyles` 等）是微软的版权资产，本仓库**不发布**：
请从你自己的 Windows 安装介质提取后放进本目录，再用 `scripts/cachyos/install-wine-theme.sh`
注入。做法与合规说明见 [../../NON-FREE.md](../../NON-FREE.md)。
