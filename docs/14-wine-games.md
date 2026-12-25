# 更多 Wine 游戏：PvZ / 愤怒的小鸟 / 季节版 / 水果忍者

四个自包含的 Wine 免安装包，每个使用独立前缀，互不干扰。

| 游戏 | 前缀 | 体积（前缀） | 依赖 |
|---|---|---|---|
| 植物大战僵尸 3.23 特别版 | `~/.wine-pvz` | ~570 MB | wine |
| 愤怒的小鸟（中文版） | `~/.wine-angrybirds` | ~500 MB | wine + `xrandr` |
| 愤怒的小鸟 季节版（r4） | `~/.wine-angrybirds-seasons` | ~500 MB | wine + `xrandr` |
| 水果忍者 HD | `~/.wine-fruitninja` | ~600 MB | wine + DXVK（32 位 Vulkan） |

## 各包的特别之处

- **PvZ**：纯 GDI 32 位程序，依赖都随包；安装时恢复 `HKCU\Software\PopCap\PlantsVsZombies` 设置和菜单项。
- **愤怒的小鸟**：游戏会自我最小化，包内用 `wine explorer /desktop=AngryBirds,<分辨率>` 虚拟桌面稳住；启动器在 `~/.local/bin/angrybirds`。
- **愤怒的小鸟 季节版 r4**：默认**不还原存档**，首次启动在游戏内按激活提示输入 `key.txt` 的码（`install.sh` 也会打印）；激活与机器绑定，换机不要拷 `settings.lua`。启动器在 `~/.local/bin/angrybirds-seasons`。
- **水果忍者**：需要虚拟桌面 + DXVK（d3d9→Vulkan），否则背景黑屏/布局错位；包内自带 32 位 DXVK，并写入仅对 `FruitNinja.exe` 生效的 DllOverrides。启动器在 `~/.local/bin/fruitninja`。

## 安装

```bash
# 随整机配置（默认四个都装）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 跳过全部
sudo ./scripts/cachyos/bootstrap.sh --no-wine-games

# 单独安装
sudo ./scripts/cachyos/install-wine-games.sh
sudo ./scripts/cachyos/install-wine-games.sh --game pvz
sudo ./scripts/cachyos/install-wine-games.sh --game pvz --game angrybirds --game angrybirds-seasons
sudo ./scripts/cachyos/install-wine-games.sh --no-theme
sudo ./scripts/cachyos/install-wine-games.sh --dry-run
```

`--game` 可重复；不指定则四个都装。脚本安装 `wine`、`xorg-xrandr`；
**只有选中 `fruitninja` 时才安装 Vulkan 依赖**（`vulkan-intel`、`lib32-vulkan-intel`、32 位 ICD loader），
因为只有水果忍者的 DXVK 需要 Vulkan。然后逐个解包、以目标用户身份运行包内
`install.sh --prefix ...`，最后套用 Wine **Embedded** 主题。

### 按机型选择（`model.conf` 的 `WINE_GAMES`）

机型可以在 `model.conf` 里用空格分隔的 `WINE_GAMES` 限定要安装的游戏；未设置时仍装全部四个。
例如没有 Vulkan 的 Intel HD 4000（MacBookAir5,1）只装另外三个：

```bash
WINE_GAMES="pvz angrybirds angrybirds-seasons"
```

`bootstrap.sh` 会把这些名字转成多个 `--game` 传给 `install-wine-games.sh`，因此重新跑整机配置
也不会把水果忍者装回来。

## 验证

```bash
# 默认全装时
ls -d ~/.wine-pvz ~/.wine-angrybirds ~/.wine-angrybirds-seasons ~/.wine-fruitninja
ls ~/.local/bin/angrybirds ~/.local/bin/angrybirds-seasons ~/.local/bin/fruitninja
ls ~/.local/share/applications | grep -E '僵尸|小鸟|忍者'

# 限定子集时只会有对应前缀/启动器；例如没有 Vulkan 的机型不应出现 .wine-fruitninja
```

启动：

- 应用菜单：植物大战僵尸 / 愤怒的小鸟 / 愤怒的小鸟 季节版 / 水果忍者
- 或 `~/.local/bin/angrybirds`、`~/.local/bin/angrybirds-seasons`、`~/.local/bin/fruitninja`

水果忍者若黑屏，先确认 32 位 Vulkan 已装：`pacman -Q lib32-vulkan-intel lib32-vulkan-icd-loader`。

## 缓存与版权

压缩包在 `cache/wine-games/`，已 `.gitignore`；换机器 `rsync` 该目录。
游戏版权归 PopCap / Rovio / Halfbrick，仅限个人合法授权使用，不要公开分发。
