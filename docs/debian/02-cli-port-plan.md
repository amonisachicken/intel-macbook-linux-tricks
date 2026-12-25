# CLI 应用移植计划

> 状态：**P0–P3 已执行（2026-12-11）；P4 未执行**。目标基线：Debian 13 (trixie) / XFCE / 2 GB MacBookAir3,1。
> 对应 CachyOS 侧的总览见 [../../README.md](../../README.md)。
> 本文只编排“把源项目的 CLI 应用与 shell/编辑器环境搬到本仓库”，不包含 GUI 应用、
> 游戏、PWA、星火商店、Pantheon 桌面等。

## 0. 结论先行

- 源项目 `install-cli-tools.sh` 的 **31 个包**里，本阶段剔除 `nvme-cli`、`btrfs-progs`，
  实际安装 **30 个**（另加 `fastfetch`）；`bottom` 在 Debian 13 没有，用 `btop` 替代。其余 29 个有对应包。
- 真正需要改造的不是包名，而是：
  1. `bat` → `batcat`、`fd` → `fdfind` 的**命令名**；
  2. zsh 两个插件的**安装路径**与 Arch 不同；
  3. Neovim 插件缓存是在 **Neovim 0.12.7** 上打的，Debian 是 **0.10.4**，需要兼容性门禁；
  4. `macbook-terminal-run` 是 Pantheon/Podium 专用，XFCE 要改 `xfce4-terminal`，且应默认关闭；

## 1. 范围

**在范围内**（源项目的 CLI 面）：

- `install-cli-tools.sh` 的 Tier A 维护工具包；
- zsh + `zsh-autosuggestions` + `zsh-syntax-highlighting` + `~/.zshrc`；
- Neovim 配置 + `lazy-lock.json` + `cache/nvim-lazy/lazy.tar.zst`（7 个插件）；
- `configs/desktop/macbook-terminal-run` 与 `Terminal=true` 的 desktop 覆盖；

**不在范围内**（GUI/内容层）：

- `install-apps.sh`、Pantheon/LightDM/wingpanel、星火商店、PWA、Win7/Wine 游戏、
- 已经在本仓库另行完成的 `mbpfan`、`tlp`、`zram-tools`、`earlyoom`、Xorg/noaccel、
  USTC 源等系统调优。

## 2. 源清单

| 源路径 | 内容 |
|---|---|
| [`scripts/cachyos/install-cli-tools.sh`](../../scripts/cachyos/install-cli-tools.sh) | 31 个包 + nvim/zsh 注入 + `macbook-terminal-run` |
| [`configs/zsh/zshrc`](../../configs/zsh/zshrc) | 20 行 zsh 配置 |
| [`configs/zsh/README.md`](../../configs/zsh/README.md) | zsh 约定 |
| [`configs/nvim/init.lua`](../../configs/nvim/init.lua) | lazy.nvim 引导 + lualine/nvim-tree/ibl |
| [`configs/nvim/lua/plugins/init.lua`](../../configs/nvim/lua/plugins/init.lua) | 7 个插件清单 |
| [`configs/nvim/lazy-lock.json`](../../configs/nvim/lazy-lock.json) | 7 个插件 commit 锁定 |
| `cache/nvim-lazy/lazy.tar.zst`（自取，见 [../../NON-FREE.md](../../NON-FREE.md)） | 7.1 MB 插件树（含 `.git`），SHA256 `986fb3ceb383e6ecaef8e8434ab31d785b5948f348ff3180fba68abd2c0a1e2f` |
| [`configs/desktop/macbook-terminal-run`](../../configs/desktop/macbook-terminal-run) | CLI 桌面项终端包装 |

源包清单（31 个；本阶段实际安装 **30 个**：剔除 `nvme-cli`、`btrfs-progs`，`bottom`→`btop`，另加 `fastfetch`）：

```text
htop bottom neovim nethogs tmux bat 7zip
ripgrep fd fzf jq eza duf lsof sysstat
pciutils usbutils lm_sensors smartmontools nvme-cli btrfs-progs
cpupower exfatprogs udisks2 ethtool bind github-cli powertop
zsh zsh-syntax-highlighting zsh-autosuggestions
fastfetch   # 本仓库新增，不在源 31 项内
```

> 前置（不在 31 项内）：`git`、`curl`、`ca-certificates`。Neovim 的 lazy 引导/联网回退
> 需要 `git`；Debian 最小安装不一定带，安装脚本先补。

## 3. Debian 映射

| 源包 | Debian 包 | 命令 | 结论 |
|---|---|---|---|
| htop | `htop` | `htop` | 直接 |
| bottom | — | **`btop`** | Debian 13 无 `bottom`；用 `btop 1.3.2` 替代 |
| neovim | `neovim` | `nvim` | 0.10.4；插件缓存需门禁 |
| nethogs | `nethogs` | `nethogs` | 直接；需 root |
| tmux | `tmux` | `tmux` | 直接 |
| bat | `bat` | **`batcat`** | 装完做 `/usr/local/bin/bat -> /usr/bin/batcat` |
| 7zip | `7zip` | `7z`/`7zz` | Debian 的 `7zip` 已提供 `7z`（实测包含 `/usr/bin/7z`） |
| ripgrep | `ripgrep` | `rg` | 直接 |
| fd | `fd-find` | **`fdfind`** | 做 `/usr/local/bin/fd -> /usr/bin/fdfind` |
| fzf | `fzf` | `fzf` | 直接 |
| jq | `jq` | `jq` | 直接 |
| eza | `eza` | `eza` | 直接 |
| duf | `duf` | `duf` | 直接 |
| lsof | `lsof` | `lsof` | 直接 |
| sysstat | `sysstat` | `iostat`/`mpstat`/`sar` | 直接 |
| pciutils | `pciutils` | `lspci` | 直接 |
| usbutils | `usbutils` | `lsusb` | 直接 |
| lm_sensors | `lm-sensors` | `sensors` | 直接 |
| smartmontools | `smartmontools` | `smartctl` | 直接 |
| nvme-cli | — | — | **本阶段剔除**：本机 SATA，无 NVMe |
| btrfs-progs | — | — | **本阶段剔除**：本机 ext4，不用 btrfs |
| cpupower | **`linux-cpupower`** | `cpupower` | Debian 包名不同 |
| exfatprogs | `exfatprogs` | `mkfs.exfat` | 直接 |
| udisks2 | `udisks2` | `udisksctl` | 通常已装 |
| ethtool | `ethtool` | `ethtool` | 直接 |
| bind | **`bind9-dnsutils`** | `dig`/`nslookup` | 包名不同 |
| github-cli | **`gh`** | `gh` | 包名不同；需登录 |
| powertop | `powertop` | `powertop` | 直接；需 root |
| zsh | `zsh` | `zsh` | 直接 |
| zsh-syntax-highlighting | `zsh-syntax-highlighting` | 插件 | 路径与 Arch 不同 |
| zsh-autosuggestions | `zsh-autosuggestions` | 插件 | 路径与 Arch 不同 |
| fastfetch | `fastfetch` 2.40.4 | `fastfetch` | 本仓库新增的默认软件 |

> 以上包名/版本在 Debian 13 trixie + USTC 源上已用 `apt-cache policy` 核对。
> `bottom` 在 Debian 13 主仓与 backports 均无；`cargo install bottom` 需 Rust 工具链，
> 在 1.4 GHz / 2 GB 机器上不划算。

## 4. 关键改造点

### 4.1 `bat` / `fd` 命令名

Debian 为了避免与已有命令冲突，把二进制改名：

- `bat` 包 → `/usr/bin/batcat`
- `fd-find` 包 → `/usr/bin/fdfind`

安装脚本应创建幂等符号链接（`/usr/local/bin` 在 PATH 中优先）：

```bash
ln -sfn /usr/bin/batcat /usr/local/bin/bat
ln -sfn /usr/bin/fdfind /usr/local/bin/fd
```

这样源项目的 `verify`/文档里的 `bat`、`fd` 命令、以及用户肌肉记忆都能继续用。
zsh 补全可能仍叫 `_batcat`/`_fd`，不阻塞。

### 4.2 `bottom` → `btop`

Debian 13 无 `bottom`。`btop` 是同类 TUI 系统监视器，体积小、依赖少，适合 2 GB。
源项目文档中的 `btm` 需要改成 `btop`；不要假装 `btm` 还存在。
如果一定要 `btm`，只能 `cargo install bottom --locked`，需要 Rust 工具链和较长编译时间，
不建议在 Air 上做。

### 4.3 zsh 插件路径

源 `zshrc` 只认 Arch 的路径：

```text
/usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
/usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
```

Debian 实际路径是：

```text
/usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
```

改造：zshrc 里按“Debian 路径 → Arch 路径”顺序探测，syntax-highlighting 必须最后加载：

```zsh
for _plugin in \
  /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
  /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
  /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh \
  /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
do
  [ -r "$_plugin" ] && source "$_plugin"
done
unset _plugin
```

其余（`HISTSIZE`、`compinit`、Prompt）原样保留；`chsh -s /usr/bin/zsh` 只在当前 shell
不是 zsh 时执行，并备份旧 `.zshrc`。

### 4.4 Neovim：0.10.4 vs 0.12.7 缓存

- Debian 13 的 `neovim` 是 **0.10.4**；
- 源缓存 `lazy.tar.zst` 是在 **Neovim 0.12.7** 上打包的，内含 7 个插件并保留 `.git`；
- `init.lua` 使用 `vim.loop`（0.10 仍可用，但已弃用）。

门禁流程：

1. 先按原样注入配置 + 解压缓存；
2. 跑 `nvim --headless "+lua print(#require('lazy').plugins())" +qa`，期望输出 `7`；
3. 再跑一次 `nvim --headless "+checkhealth" +qa`，看插件是否有 0.10 不兼容；
4. 若有报错（按已拍板决定）：
   - **不默认联网 sync**；在 Debian 0.10.4 上重建兼容的离线缓存，再打包回
     `cache/nvim-lazy/` 并更新 SHA256；
   - 不默认升级 Neovim（Debian 13 无 backports 版本；AppImage 在 2 GB 上不优先）。

其他：

- 插件树解压到 `~/.local/share/nvim`（归档顶层是 `lazy/`），备份旧目录；
- `lazy-lock.json` 的 7 个插件：lazy.nvim、tokyonight、lualine、nvim-tree、
  nvim-web-devicons、indent-blankline、seoul256；
- 缓存保留各插件的 `LICENSE` 与 `.git`；插件许可为 MIT/Apache/GPL 等，随仓库分发时保留；
- lualine/nvim-tree 的 Nerd Font 图标在无 Nerd Font 时可能显示方框，功能不受影响；
- `vim.loop` 可顺手改成 `vim.uv`（0.10 有），但不是必须。

### 4.5 `macbook-terminal-run` 与 desktop 覆盖

源项目是 Pantheon/Podium：Podium 不处理 `Terminal=true`，所以用
`io.elementary.terminal -x` 包一层。Debian XFCE 的情况不同：

- XFCE 原生应用菜单**能处理** `Terminal=true`，不需要覆盖；
- `legacy-fruit-shell` 用 **Podium X11**，仍可能不处理 `Terminal=true`；
- 因此把这个功能做成 **opt-in**（`--with-terminal-wrapper`），默认关闭；
- 终端候选改成：`xfce4-terminal` → `x-terminal-emulator` → `io.elementary.terminal`
  → `alacritty`/`foot`/`kitty`/`xterm`；
- `xfce4-terminal` 用 `-x`（或 `--command`），其他终端用 `-e`；
- 覆盖 desktop 时先备份、只处理明确需要 `Terminal=true` 的条目，不要全量扫描后
  把 XFCE 原生菜单弄乱；测试一个条目（如 `htop`/`nvim`）即可。

### 4. 第三方专有应用层（本仓库不收录）

> 本节原有的专有桌面应用 / CLI agent 及其分发细则不在本仓库范围内；自有介质与可再分发边界见 [NON-FREE.md](../../NON-FREE.md)。

### 4.7 硬件相关工具

- **`nvme-cli`、`btrfs-progs` 已剔除**：本机 SATA SSD + ext4，没有 NVMe/Btrfs；
  装了只会多两个用不上的命令。
- `cpupower` 保留：Core 2 Duo 上可查 governor（TLP 已接管，手动排障用）。

## 5. 目标仓库布局

```text
docs/02-cli-port-plan.md              # 本计划

configs/
├── cli/packages.txt                  # Debian 包清单（声明式，installer 读取）
├── zsh/zshrc                         # 适配 Debian 插件路径
├── nvim/{init.lua,lazy-lock.json,lua/plugins/init.lua}
└── desktop/macbook-terminal-run      # opt-in

cache/
└── nvim-lazy/
    ├── lazy.tar.zst                  # 7.1 MB；SHA256 固定
    ├── lazy.tar.zst.sha256
    └── README.md

scripts/debian/
├── install-cli-tools.sh              # 包 + bat/fd 链接 + 总入口
├── install-shell.sh                  # zsh 配置 + chsh
├── install-nvim.sh                   # nvim 配置 + lazy 缓存 + 门禁
└── install-terminal-wrapper.sh       # 可选：Podium 的 Terminal=true 包装
```

> 建议拆成 3–4 个小脚本，而不是把源项目 134 行脚本原样改成 apt；这样 `bootstrap` 可以选择性调用，
> 也便于在 2 GB 机器上单独跳过 nvim/terminal wrapper。

## 6. 分阶段实施

### P0 — 包与命令名（1.5–2 h）

- 写 `configs/cli/packages.txt`（30 项，`btop` 替代 `bottom`，剔除 `nvme-cli`/`btrfs-progs`，新增 `fastfetch`）；
- 写 `scripts/debian/install-cli-tools.sh`：
  - 先补 `git`、`curl`、`ca-certificates`；
  - `apt-get update` + `apt-get install -y --no-install-recommends`；
  - `bat`/`fd` 符号链接；
  - `command -v` 验收；
- 先在 Air 上跑 `--dry-run`，再实装；注意 `bottom` 不存在，脚本不要写死；
- 把 `lm-sensors`、`usbutils`、`brightnessctl` 等已装项做成幂等。

**完成标准**：30 个命令（`btop` 替代 `btm`）全部可用；`bat`/`fd` 名称正确。

### P1 — zsh（1 h）

- 适配 `zshrc` 的 Debian 插件路径；
- 备份旧 `.zshrc`，`chsh` 到 `/usr/bin/zsh`；
- 验收：新 shell 是 zsh、Prompt 正确、两个插件都加载。

### P2 — Neovim（2–3 h）

- 复制 `configs/nvim`；复制 7.1 MB `lazy.tar.zst` + SHA256；
- 写 `install-nvim.sh`：备份、解压、`chown`、门禁；
- 验收：插件数 7、`checkhealth` 无致命错误；打开 nvim 看 lualine/nvim-tree/ibl；
- 若不兼容 0.10.4：记录错误，选择“联网 Lazy sync”或“重建缓存”，不要静默失败。

### P3 — terminal wrapper（1–1.5 h，可选）

- 写 `install-terminal-wrapper.sh`，默认不启用（已拍板）；
- 仅在 Podium X11 验收时打开，测试一个 `Terminal=true` 条目；
- 不影响 XFCE 原生菜单。

### 第三方专有应用层（本仓库不收录）

> 本节原有的专有桌面应用 / CLI agent 及其分发细则不在本仓库范围内；自有介质与可再分发边界见 [NON-FREE.md](../../NON-FREE.md)。

## 7. 验收清单

```bash
for c in htop btop nvim nethogs tmux bat 7z rg fd fzf jq eza duf lsof \
         iostat mpstat lspci lsusb sensors smartctl cpupower \
         mkfs.exfat udisksctl ethtool dig gh powertop zsh; do
  command -v "$c" || echo "MISSING $c"
done
```

- `bat --version`、`fd --version`、`btop --version`；
- `zsh -lic 'echo $ZSH_VERSION; echo $PROMPT'`；
- `nvim --headless "+lua print(#require('lazy').plugins())" +qa` → `7`；
- `nvim --headless "+checkhealth" +qa` 无致命错误；
- `macbook-terminal-run htop`（若启用）能打开终端；
- 2 GB 压力：btop + nvim + 浏览器 3 标签不 OOM；`earlyoom` 未触发；
- `apt-get install` 可重复执行，不破坏现有配置。

## 8. 风险与对策

| 风险 | 对策 |
|---|---|
| `bottom` 缺失 | 用 `btop`，文档同步改；不要 cargo 编译 |
| `bat`/`fd` 命令名不同 | `/usr/local/bin` 符号链接 |
| zsh 插件不加载 | 双路径探测；syntax-highlighting 最后 |
| Neovim 0.10.4 与缓存不兼容 | 先门禁；失败则 Lazy sync/重建缓存 |
| nvim 图标显示方框 | 可选装 Nerd Font；不影响功能 |
| Podium `Terminal=true` | wrapper opt-in；XFCE 原生菜单不动 |
| 2 GB 内存 | 不装 Electron/AI；nvim/btop 轻量；earlyoom 已就位 |

## 9. 已拍板

1. `bottom` 用 **`btop`** 替代。
2. `nvme-cli` / `btrfs-progs` **剔除**（本机 SATA + ext4，没有意义）。
3. terminal wrapper **默认关闭**，Podium 验收时再开。
5. Neovim 0.10.4 跑不动缓存时，**重建离线缓存**，不默认联网 sync。

## 10. 工作量

| 阶段 | 估计 |
|---|---|
| P0 包/命令名 | 1.5–2 h |
| P1 zsh | 1 h |
| P2 nvim | 2–3 h |
| P3 terminal wrapper | 1–1.5 h |
| **合计（不含 P4）** | **6–8 h** |


## 11. P0 实施记录（2026-12-11）

- 执行：`sudo ./scripts/debian/install-cli-tools.sh --no-update`（APT 源 USTC）。
- 安装 **30 个包**；`bottom` 用 `btop 1.3.2` 替代；剔除 `nvme-cli`/`btrfs-progs`。
- 命令名修正：`/usr/local/bin/bat -> /usr/bin/batcat`、
  `/usr/local/bin/fd -> /usr/bin/fdfind`。
- 验收：30 个命令/文件全部就绪；版本示例：
  `bat 0.25.0`、`fd 10.2.0`、`btop 1.3.2`、`7z 25.01`、`nvim 0.10.4`、
  `zsh 5.9`、`gh 2.46.0`、`cpupower 6.12`。
- 附带服务：`smartd` active、`sysstat` timers 已启用；默认 shell 仍是 `/bin/bash`（P1 未做）。
- 未做：zsh 配置（P1）、Neovim 配置/缓存（P2）、terminal wrapper（P3，默认关）、


## 12. P1–P3 实施记录（2026-12-11）

### P1 — zsh

- `configs/zsh/zshrc` 注入 `$HOME/.zshrc`；旧文件已备份。
- 默认 shell 已切到 `/usr/bin/zsh`；`/usr/bin/zsh` 已在 `/etc/shells`。
- Debian 插件路径已适配；`zsh -lic` 输出 `ZSH=5.9`，`auto=yes hl=yes`，Prompt 正常。

### P2 — Neovim

- `configs/nvim` 注入 `~/.config/nvim`；
- `cache/nvim-lazy/lazy.tar.zst`（SHA256 `986fb3ce…a1e2f`）解压到
  `~/.local/share/nvim/lazy`；
- Neovim **0.10.4** 实测：`NVIM=0.10.4`、`PLUGINS=7`，`checkhealth` 无致命错误；
- **不需要重建离线缓存**；若以后版本变化再按计划重建。

### P3 — terminal wrapper

- `/usr/local/bin/macbook-terminal-run` 已安装；`xfce4-terminal` 可用；
- **desktop 覆盖默认关闭**：`~/.local/share/applications` 不存在，未生成任何覆盖；
- legacy-fruit-shell 已装 Podium X11；Podium 对 `Terminal=true` 的验收留到桌面层测试。
- Podium 验收时再执行：
  ```bash
  sudo ./scripts/debian/install-terminal-wrapper.sh --user apple --with-desktop
  ```
