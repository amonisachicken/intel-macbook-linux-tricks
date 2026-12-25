# Maple Mono NF CN（Nerd Font + 中文字形）

从本机 `/usr/share/fonts/truetype/MapleMono-NF-CN-*.ttf` 抓的 **16 个字重**（Thin → ExtraBold + 斜体），
共约 **314 MB**。字形本体不入 Git（`.gitignore` 里排除 `cache/fonts/maple-mono/*.ttf`），
换机器时 `rsync cache/fonts/maple-mono/` 即可。

| 项 | 值 |
|---|---|
| 家族名 | `Maple Mono NF CN`（Nerd Font 变体带图标） |
| 字重 | Thin / ExtraLight / Light / Regular / Medium / SemiBold / Bold / ExtraBold，各带 Italic |
| 来源 | 本机已装字体（`/usr/share/fonts/truetype/`），非发行版包 |
| 许可 | SIL Open Font License 1.1（Maple Mono 上游），可再分发 |
| 校验 | `SHA256SUMS`（16 行） |

安装：`sudo ./scripts/cachyos/install-terminal.sh --user <name>`
→ 装到 `/usr/share/fonts/truetype/maple-mono/` 并 `fc-cache -f`。

> 314 MB 的体积全部来自中文（CN）字形；如果只想给终端用，其实 Regular/Bold/Italic/BoldItalic
> 四个字重就够（约 80 MB）。本仓库按"和本机完全一致"的要求留了全部 16 个。
