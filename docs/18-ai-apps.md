# AI 桌面应用（全机型）

`bootstrap.sh` 默认调用 [`install-ai-apps.sh`](../scripts/cachyos/install-ai-apps.sh)，
为所有机型安装以下应用。跳过用 `bootstrap.sh --no-ai-apps`。

## 包与来源

| 包 | 来源 | 说明 |
|---|---|---|
| `chatgpt-desktop` | CachyOS 仓库 | ChatGPT 桌面应用（官方二进制重打包） |
| `claude-desktop` | CachyOS 仓库 | Anthropic Claude 桌面应用 |
| `cursor-bin` | CachyOS 仓库 | Cursor（AI 编程 IDE） |
| `antigravity` | CachyOS 仓库 | Google Antigravity |
| `paru` | CachyOS 仓库 | AUR 助手，同时供后续 `workbuddy` 使用 |
| `base-devel` | CachyOS 仓库 | `makepkg`/AUR 构建依赖 |
| `workbuddy` | **AUR** | 腾讯云 WorkBuddy；不在 pacman 仓库中 |

已安装体积约 **4.6 GiB**（按 pacman 安装大小合计；`base-devel` 与可选依赖另计）。

## 执行方式

```bash
# 随整机配置（默认，全机型）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd

# 跳过
sudo ./scripts/cachyos/bootstrap.sh --no-ai-apps

# 单独安装 / 只预览
sudo ./scripts/cachyos/install-ai-apps.sh
sudo ./scripts/cachyos/install-ai-apps.sh --dry-run
sudo ./scripts/cachyos/install-ai-apps.sh --user xiaomaomi
```

脚本内部等价于：

```bash
pacman -S --needed --noconfirm chatgpt-desktop claude-desktop cursor-bin antigravity paru base-devel
runuser -u "$SUDO_USER" -- paru -S --needed --noconfirm workbuddy
```

`workbuddy` 的 AUR 构建必须由普通用户执行；`paru` 不能在 root 下构建 AUR。脚本会自动切到
`SUDO_USER`（或 `--user` 指定的用户），并在该用户的 sudo 凭据未缓存时提示输入密码。
如果 bootstrap 运行在无 TTY 的自动化环境里，先确保该用户已缓存 sudo 凭据，或把
`--no-ai-apps` 打开后单独运行 `paru -S workbuddy`。

## 命令有效性验证（2026-12-18）

在 `xiaomaomi-air`（MacBookAir7,2，CachyOS 7.3.9）上实测：

| 检查 | 结果 |
|---|---|
| `pacman -Ss '^chatgpt-desktop$'` | CachyOS 仓库有包，已装 `26.1215.22330-1` |
| `pacman -Ss '^claude-desktop$'` | CachyOS 仓库有包，已装 `19.28495.1-1` |
| `pacman -Ss '^cursor-bin$'` | CachyOS 仓库有包，已装 `3.35.4-1` |
| `pacman -Ss '^antigravity$'` | CachyOS 仓库有包，已装 `2.41.3-1` |
| `pacman -Ss '^paru$'` | CachyOS 仓库有包，已装 `2.2.1-1` |
| `pacman -Ss '^workbuddy$'` | pacman 仓库无此包 |
| `paru -Si workbuddy` | AUR 有包，已装 `5.11.8.45417984_2cb2a2cb-1` |
| `sudo pacman -S --needed --noconfirm ...` | 返回 0，全部 up to date |
| `paru -S --needed --noconfirm workbuddy`（普通用户） | 返回 0，up to date |
| `install-ai-apps.sh --dry-run` | 返回 0，显示 pacman 与 runuser 两个步骤 |
| `install-ai-apps.sh --user xiaomaomi` | 返回 0，全部已安装 |
| `bootstrap.sh --dry-run --desktop pantheon ...` | 返回 0，包含本步骤 |

也就是说，用户给出的五条 `sudo pacman -S` 与 `paru -S workbuddy`
都指向有效包；`workbuddy` 只能走 AUR，`paru` 必须由普通用户运行。
