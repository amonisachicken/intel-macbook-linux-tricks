# 新机基础应用分发

> 已与使用者确认：分发 A 档全部 + Noto CJK / Liberation。
> B 档办公套件另行决定；微信/钉钉/飞书/腾讯会议等国产应用由用户自行从星火商店安装。
> AI 桌面应用（ChatGPT/Claude/Cursor/Antigravity/WorkBuddy）不由本脚本安装，而是
> `bootstrap.sh` 的独立步骤，见 [18-ai-apps.md](18-ai-apps.md)。

## 1. 安装内容

| 类别 | 包 | 安装体积 | 用途 |
|---|---|---|---|
| 浏览器 | `chromium` | 448 MB | 主浏览器，兼 PWA 载体 |
| 浏览器 | `firefox` | 306 MB | 备用/兼容 |
| 媒体 | `vlc` + `vlc-plugins-all` | 42 MB | 网课视频、DVD、全格式 |
| 远程 | `remmina` + `freerdp` | 16 MB | RDP/VNC 远程办公 |
| 共享盘 | `smbclient` `gvfs-smb` | 30 MB | 公司共享盘/NAS（Pantheon Files 直接访问，不装 samba 服务端） |
| 文本编辑 | `xed` | ~12 MB | Linux Mint 轻量文本编辑器（GTK3） |
| 截图 | `pantheon-screenshot` | 0.5 MB | Pantheon 原生截图 |
| 写作 | `focuswriter` | 8.6 MB | 全屏无干扰写作 |
| 绘图 | `pinta` | 20 MB | 轻量图片标注/裁剪 |
| 计算器 | `kcalc` | 3 MB | 科学计算器 |
| 蓝牙管理器 | `blueman` | ~8 MB | 图形化配对/适配器/文件发送；`blueman-applet` 随会话自启（用户级 autostart 覆盖） |
| 亮度键 | `brightnessctl` | <0.1 MB | F1/F2 调背光（keyd 的 command 调用） |
| 录屏 | `obs-studio` | 27 MB | 录课/直播（`--no-obs` 可跳过） |
| 字体 | `noto-fonts-cjk` | 299 MB | 中日韩字体 |
| 字体 | `ttf-liberation` | 4.3 MB | 与 Arial/Times/Courier 度量兼容 |
| 屏幕共享 | `xdg-desktop-portal` `xdg-desktop-portal-gtk` | 小 | Wayland 会议共享屏幕 |

合计安装体积约 **1.21 GB**。

## 2. 用法

```bash
# 随整机配置（默认）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 跳过
sudo ./scripts/cachyos/bootstrap.sh --no-apps

# 单独安装
sudo ./scripts/cachyos/install-apps.sh
sudo ./scripts/cachyos/install-apps.sh --dry-run
sudo ./scripts/cachyos/install-apps.sh --no-obs
sudo ./scripts/cachyos/install-apps.sh --user <name>   # 同时装 blueman 的自启覆盖
```

脚本只做 `pacman -S` + `fc-cache`，全部来自官方仓库，不需要本地缓存。

## 3. 验证

```bash
pacman -Q chromium firefox vlc remmina smbclient gvfs-smb xed pinta focuswriter kcalc obs-studio
fc-list --format '%{family}\n' | grep -i 'Noto Sans CJK'
fc-list --format '%{family}\n' | grep -i 'Liberation Sans'
```

## 4. 不在本次范围

- **办公套件**（LibreOffice、Evince、Xournal++、PDF Arranger、Thunderbird、CUPS/扫描等）——
  属于 B 档，等确认后再加。
- **国产应用**（腾讯会议、微信、QQ、钉钉、飞书、WPS、OnlyOffice、百度网盘）——
  由用户从星火商店安装；星火商店已在安装流程里。
- **开发/创作/游戏**（Blender、Krita、Ardour、Podman Desktop、ROCm、Heroic 等）——
  不面向网课学生/职员/轻办公，不分发。

## 5. 注意

- 共享盘只装客户端（`smbclient` + `gvfs-smb`），不装 `samba` 服务端和 `smb4k`（省掉 Qt/KDE 依赖）。
- `obs-studio` 对 8 GB 内存的 2017 机器偏重；只录屏可用更轻的 `kooha`（B 档建议）。
- 会议软件共享屏幕依赖 PipeWire + portal；本脚本已装 `xdg-desktop-portal-gtk`。
- Chromium 首次启动会创建配置；PWA 安装脚本会复用它。
