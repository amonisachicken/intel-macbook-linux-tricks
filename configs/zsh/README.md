# zsh 维护 shell（全机型）

- 安装：`zsh`、`zsh-syntax-highlighting`、`zsh-autosuggestions`
- 配置：本文件安装为 `~/.zshrc`，已有文件先备份为 `.zshrc.bak.<时间戳>`
- Prompt：`PROMPT='%F{cyan}%n@%m%f:%F{yellow}%~%f%# '`
- 只加载上述两个插件；不启用 oh-my-zsh 或其他插件
- `install-cli-tools.sh` 会把目标用户默认 shell 切到 `/usr/bin/zsh`
