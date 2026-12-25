# CLI 包清单（P0）

`packages.txt` 是 Debian 13 的 29 个 CLI 包，来自源项目
`install-cli-tools.sh`，但按本机情况做了裁剪：

- `bottom` 在 Debian 13 不存在 → 用 `btop`；
- 剔除 `nvme-cli`、`btrfs-progs`（本机 SATA + ext4，没有意义）；
- `bat` → `/usr/bin/batcat`，安装器建 `/usr/local/bin/bat`；
- `fd` → `/usr/bin/fdfind`，安装器建 `/usr/local/bin/fd`；
- `cpupower` → `linux-cpupower`；`bind` → `bind9-dnsutils`；`github-cli` → `gh`。

安装：

```bash
sudo ./scripts/debian/install-cli-tools.sh --dry-run
sudo ./scripts/debian/install-cli-tools.sh --no-update
```

本阶段只装包和命令名链接；zsh 配置、Neovim 配置/缓存、terminal wrapper、
