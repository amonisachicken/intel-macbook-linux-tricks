# CLI 桌面启动器（可选）

- `macbook-terminal-run`：把 CLI 命令交给终端启动。
- 默认**不启用** desktop 覆盖：XFCE 原生菜单本身能处理 `Terminal=true`。
- `legacy-fruit-shell` 用 Podium X11；如果 Podium 不处理 `Terminal=true`，
  在 Podium 验收时运行：

  ```bash
  sudo ./scripts/debian/install-terminal-wrapper.sh --user apple --with-desktop
  ```

  它会在 `~/.local/share/applications/` 生成同名覆盖：
  `Terminal=false`、`Exec=/usr/local/bin/macbook-terminal-run <原 Exec>`。
- 排除 `open-me-in-terminal.desktop`、`geoclue-where-am-i.desktop` 等辅助条目。
