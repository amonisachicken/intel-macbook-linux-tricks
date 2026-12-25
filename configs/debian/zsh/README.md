# zsh 维护 shell

- 包：`zsh`、`zsh-autosuggestions`、`zsh-syntax-highlighting`（P0 已装）。
- 配置：`configs/zsh/zshrc` → `~/.zshrc`，已有文件先备份为 `.zshrc.bak.<时间戳>`。
- Debian 插件路径：
  - `/usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh`
  - `/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh`
  `zshrc` 同时兼容 Arch 的 `/usr/share/zsh/plugins/...`。
- Prompt：`%F{cyan}%n@%m%f:%F{yellow}%~%f%# `。
- `scripts/debian/install-shell.sh` 会把目标用户默认 shell 切到 `/usr/bin/zsh`，
  并确保 `/usr/bin/zsh` 在 `/etc/shells`。
