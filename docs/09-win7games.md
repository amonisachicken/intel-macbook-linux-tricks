# Windows 7 小游戏（Wine）

## 1. 来源与内容

来自 `~/inbox/win7games-wine-20261205.tar.xz`：

| 项 | 值 |
|---|---|
| 压缩包 | 92 MB |
| 解包后游戏 | 139 MB |
| SHA256 | `7b69a2c36120d9be304575fd335ee9bf88af2662fb1f3947b7b3381e87e0b961` |
| 游戏 | Chess Titans、Solitaire、Spider Solitaire、FreeCell、Hearts、Minesweeper、Mahjong Titans、Purble Place |
| 依赖 | `wine`（已验证 11.23）、`xdg-utils`；不需要 winetricks/.NET/DirectX |

包内 exe 已把 `.mui` 资源（菜单/字符串/对话框，约 1150 条）注入，解决了 Wine 下文字显示成
`|49692|BAR_UI|...` 资源键的问题。

## 2. 缓存

```text
cache/win7games/
├── win7games-wine-20261205.tar.xz   92 MB（.gitignore，不入 Git）
└── README.md
```

游戏文件版权归 Microsoft，属非自由内容；换机器请 `rsync` 本目录：

```bash
rsync -a cache/win7games/ newhost:~/intel-macbook-linux-tricks/cache/win7games/
```

## 3. 安装

```bash
# 随整机配置（默认）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 跳过
sudo ./scripts/cachyos/bootstrap.sh --no-win7games

# 单独安装
sudo ./scripts/cachyos/install-win7games.sh
sudo ./scripts/cachyos/install-win7games.sh --dry-run
sudo ./scripts/cachyos/install-win7games.sh --with-fonts   # 把 Windows 字体也拷进前缀
sudo ./scripts/cachyos/install-win7games.sh --no-desktop   # 只建应用菜单
```

脚本会：

1. `pacman -S wine xdg-utils`；
2. 解包到临时目录，`chown` 给目标用户；
3. 以目标用户身份运行包内 `install.sh --prefix ~/.wine-win7games`；
4. 无图形会话也能用：`wineboot -i` 在 `$HOME` 下可无头创建前缀（已实测）。

装完生成：

- `~/.wine-win7games/drive_c/Program Files/Microsoft Games/`（8 个游戏目录）
- `~/.local/share/applications/wine-*.desktop`（应用菜单 8 项）
- `~/Desktop/wine-*.desktop`（桌面图标 8 个，按 xdg-user-dir）

> 整个前缀（含 Wine 自带 `drive_c/windows`）约 **830 MB**，预留空间。

## 4. 验证

```bash
ls ~/.wine-win7games/drive_c/'Program Files'/'Microsoft Games'
ls ~/.local/share/applications/wine-*.desktop | wc -l    # 8
```

点桌面图标即可启动；若图标显示为文本文件，右键「允许启动 / Allow Launching」。

## 5. 卸载

```bash
rm -rf ~/.wine-win7games
rm -f ~/.local/share/applications/wine-*.desktop
rm -f ~/Desktop/wine-*.desktop
```

## 6. 版权

游戏来自社区整合包 *Windows 7 Games for Windows 8/10/11*（Winaero），版权归 Microsoft。
仅在自己拥有合法授权的场景下使用；压缩包已 `.gitignore`，不要公开分发。
