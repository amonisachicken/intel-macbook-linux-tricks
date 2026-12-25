# Maple Mono NF CN 字体与终端默认字体

> 2026-12-12。优先使用本机 Python 构建的本地缓存，不依赖 GitHub 下载。

## 1. 字体来源

本地缓存：

```text
~/inbox/maple-font-nf-cn/NF-CN/
```

共 **16 个 TTF**，约 **314 MB**，字族为：

```text
Maple Mono NF CN
```

Air 上先安装了终端最常用的四个权重（约 74 MB）：

```text
MapleMono-NF-CN-Regular.ttf
MapleMono-NF-CN-Bold.ttf
MapleMono-NF-CN-Italic.ttf
MapleMono-NF-CN-BoldItalic.ttf
```

安装位置：

```text
/usr/local/share/fonts/maple-mono/
```

`fc-match 'Maple Mono NF CN'` 已命中 Regular。

## 2. Debian 获取方式

Debian 13 主仓没有 Maple Mono 包，不能用 `apt install`。项目 GitHub：

- <https://github.com/subframe7536/maple-font>
- 最新稳定版 **v7.9**
- 发布资产：`MapleMono-NF-CN-unhinted.zip`（约 159 MB）
  <https://github.com/subframe7536/maple-font/releases/download/v7.9/MapleMono-NF-CN-unhinted.zip>

Debian 上的正路是**下载 release ZIP → 解压 TTF → 放字体目录 → `fc-cache`**；
Homebrew cask / Nixpkgs 不是 Debian 默认工具链。由于本机已有 Python 构建缓存，
优先使用本地文件，GitHub 只作为 fallback。

字体许可证：SIL OFL 1.1。

## 3. 仓库中的默认配置

- [`configs/fonts/maple-mono.conf`](../../configs/debian/fonts/maple-mono.conf)
- [`configs/fonts/maple-mono.sha256`](../../configs/debian/fonts/maple-mono.sha256)
- [`scripts/debian/install-maple-font.sh`](../../scripts/debian/install-maple-font.sh)
- [`scripts/debian/set-terminal-font.sh`](../../scripts/debian/set-terminal-font.sh)
- [`configs/terminal/terminalrc`](../../configs/debian/terminal/terminalrc)

安装：

```bash
sudo ./scripts/debian/install-maple-font.sh --source /path/to/NF-CN
./scripts/debian/set-terminal-font.sh --font "Maple Mono NF CN 10"
```

## 4. 终端默认字体

`~/.config/xfce4/terminal/terminalrc`：

```ini
[Configuration]
FontName=Maple Mono NF CN 10
FontUseSystem=FALSE
```

已保留原有配色、几何和标签设置，只改 `FontName`。

验证：

![Maple Mono NF CN 终端](assets/maple-terminal.png)

```bash
fc-match 'Maple Mono NF CN'
grep FontName ~/.config/xfce4/terminal/terminalrc
```

## 5. 备注

- 终端默认只需要 Regular/Bold/Italic/BoldItalic；本地完整 16 权重仍保留。
- 若需要 Light/Medium/SemiBold 等全部权重，再用同一安装脚本指向完整
  `~/inbox/maple-font-nf-cn/NF-CN` 即可。
