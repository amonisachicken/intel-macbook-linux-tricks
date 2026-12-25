# Neovim 配置（全机型）

来自本机 `~/.config/nvim`（2026-12-07）：

- `init.lua`：lazy.nvim 引导 + lualine/nvim-tree/indent-blankline 配置
- `lua/plugins/init.lua`：插件清单
- `lazy-lock.json`：7 个插件锁定版本

安装：`sudo ./scripts/cachyos/install-cli-tools.sh --user <name>`（`bootstrap.sh` 默认调用）。
插件树来自 `cache/nvim-lazy/lazy.tar.zst`；目标机已有配置/插件会备份为 `.bak.<时间戳>`。
