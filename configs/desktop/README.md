# CLI 启动器

- `macbook-terminal-run`：包装 CLI 命令，交给 `io.elementary.terminal -x`（无则 alacritty/foot/xterm）。
- 安装脚本会扫描 `/usr/share/applications/*.desktop` 里 `Terminal=true` 的条目，
  在目标用户 `~/.local/share/applications/` 生成同名覆盖：`Terminal=false`、
  `Exec=/usr/local/bin/macbook-terminal-run <原 Exec>`。Podium 按同一 desktop ID 读取，
  不会多出重复图标。
- 排除 `open-me-in-terminal`、`geoclue-where-am-i` 等辅助/非交互条目。
