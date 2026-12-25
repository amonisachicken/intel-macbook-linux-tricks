# nvim-lazy — LazyVim/lazy.nvim 插件缓存

- `lazy.tar.zst`：源项目 `~/.local/share/nvim/lazy` 的打包（2026-12-07，Neovim 0.12.7）
- 内容：`lazy/` 下 7 个插件（lazy.nvim、tokyonight、lualine、nvim-tree、
  nvim-web-devicons、indent-blankline、seoul256），保留 `.git`
- SHA256：`986fb3ceb383e6ecaef8e8434ab31d785b5948f348ff3180fba68abd2c0a1e2f`
- 解压目标：`~/.local/share/nvim/`（归档顶层是 `lazy/`）
- 目标机 Neovim：Debian 13 的 **0.10.4**；**实测 0.10.4 可直接加载这份缓存**，
  `PLUGINS=7`、`checkhealth` 无致命错误。若以后升级出现不兼容，按计划重建离线缓存，
  不默认联网 sync。
