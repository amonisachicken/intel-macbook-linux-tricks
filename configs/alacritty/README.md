# Alacritty 配置（跨机型通用）

从本机 `~/.config/alacritty/` 同步过来的完整配置，由
`scripts/cachyos/install-terminal.sh` 装到目标用户的 `~/.config/alacritty/`。

| 文件 | 作用 |
|---|---|
| `alacritty.toml` | 主配置：字体 `Maple Mono NF CN` 12pt、100×30、0.995 透明、Vi 模式键位、Ctrl+Shift 复制粘贴 |
| `themes/pantheon-wave.toml` | 默认配色（当前 `import` 的就是它） |
| `themes/noctalia.toml` | 备选配色 |

换配色：改 `alacritty.toml` 里的 `general.import` 指向另一个主题即可（`live_config_reload = true`，保存即生效）。

字体依赖 `cache/fonts/maple-mono/`（16 字重，装到 `/usr/share/fonts/truetype/maple-mono/`）。
**Pantheon 终端（`pantheon-terminal`）不受影响**——本配置只作用于 Alacritty。
