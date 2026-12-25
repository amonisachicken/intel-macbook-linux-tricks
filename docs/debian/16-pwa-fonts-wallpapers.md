# PWA、Windows 字体、macOS 壁纸移植（2026-12-12）

> 本轮把三项 non-free 资产安装到 Air 本机；**没有把资产本体复制进仓库**。
> 仓库只保留清单、安装脚本和记录。

## 1. PWA

已安装 5 个 Chromium app 启动项：

| 名称 | URL |
|---|---|
| 网易云音乐 | https://music.163.com/st/webplayer |
| 元宝 | https://yuanbao.tencent.com |
| 豆包 | https://www.doubao.com/chat/ |
| 小红书 | https://www.xiaohongshu.com/explore |
| 爱奇艺 | https://www.iqiyi.com/ |

- 启动器：`/usr/local/bin/webapp-launch` → Chromium `--app`
- 桌面项：`/usr/share/applications/<名称>.desktop`
- 图标：`/usr/share/icons/hicolor/256x256/apps/<名称>.png`
- 实测 `gtk-launch 网易云音乐` 打开独立窗口 `网易云音乐`。

安装脚本：

```bash
sudo ./scripts/debian/install-pwas.sh --icons /path/to/pwas/icons
```

清单：`configs/pwas/manifest.tsv`。

## 2. Windows 字体

- 已安装 **151 个**字体文件到 `/usr/share/fonts/windows/`（约 **398 MB**）。
- 已执行 `fc-cache`。
- 已识别：Arial、Times New Roman、Calibri、Cambria、Segoe UI、
  Microsoft YaHei/微软雅黑、SimSun/宋体、NSimSun/新宋体等。

安装脚本：

```bash
sudo ./scripts/debian/install-windows-fonts.sh --source /path/to/fonts
```

清单：`configs/fonts/windows-fonts.manifest.tsv`。

## 3. macOS 壁纸

- 已安装 **53 个**壁纸文件到 `/usr/share/backgrounds/macos/`（约 **676 MB**）。
- 已在 `/usr/share/backgrounds/` 建立 **53 个** `macos-*` 顶层符号链接。
- 已在 `~/.config/gtk-3.0/bookmarks` 加入：
  ```text
  file:///usr/share/backgrounds/macos macOS 壁纸
  ```
- **没有修改当前桌面壁纸**；只是在 XFCE 背景选择器里增加可访问目录。
- 2026-12-20 起，可选层安装脚本在源目录含 `10.7/10-7.png` 时，还会安装
  lightdm-gtk-greeter 背景 drop-in，把登录界面背景设为该图；未启用
  可选层/没有该图时不设置。详见 [`docs/32`](32-lightdm-greeter-default-user.md)。

安装脚本：

```bash
sudo ./scripts/debian/install-macos-wallpapers.sh --source /path/to/images --user apple
```

清单：`configs/wallpapers/macos-wallpapers.manifest.tsv`。

## 4. 传输与许可

- 大文件走 Air 有线网络 `192.0.2.102`（约 20 MB/s），未走 Wi-Fi。
- 资产本体（PWA 图标、Windows 字体、macOS 壁纸）均为 non-free/第三方版权，
  只安装到 Air，不提交进仓库。
- 仓库中的 `configs/` 只含文件名/大小/SHA256 清单和安装脚本。

## 5. 验收命令

```bash
ls /usr/share/applications/*.desktop | grep -E '网易|元宝|豆包|小红|爱奇艺'
fc-list --format '%{family}\n' | grep -E 'Arial|Microsoft YaHei|SimSun' | sort -u
find /usr/share/backgrounds/macos -type f | wc -l
find /usr/share/backgrounds -maxdepth 1 -type l -name 'macos-*' | wc -l
```

## 6. MacBookAir5,1 安装记录（2026-12-17）

- 使用同一套清单/脚本，从部署主机缓存安装（资产本体不入仓库）：
  - PWA 5 个：`install-pwas.sh --icons ...`；桌面项与 hicolor 图标已装，
    `webapp-launch` 启动 `网易云音乐` 独立窗口验证通过；
  - Windows 字体 151 个/398 MB：`install-windows-fonts.sh`；SHA256 151/151 通过；
  - macOS 壁纸 53 个/676 MB：`install-macos-wallpapers.sh --user apple`；
    SHA256 53/53 通过，53 个顶层链接、GTK 书签已建立。
- Podium 扫描数由 97 增到 102（新增 5 个 PWA）。
- 当前桌面壁纸未修改。

## 7. MacBookPro5,1 安装记录（2026-12-24）

- PWA 5 个：`install-pwas.sh --icons ...`；图标 SHA256 5/5 一致，
  `/usr/local/bin/webapp-launch` 已安装；实测 `网易云音乐` 的 Chromium app 窗口出现。
- Windows 字体 151 个 / 约 398 MB：`install-windows-fonts.sh`；清单 SHA256 151/151，
  Arial / Calibri / Segoe UI / Microsoft YaHei / SimSun / SimHei 等可识别。
- macOS 壁纸 53 个 / 约 676 MB：`install-macos-wallpapers.sh --user owner`；
  SHA256 53/53，53 个顶层链接与 GTK 书签已建立；源目录含 `10.7/10-7.png`，
  已安装 greeter 背景 drop-in（下次 LightDM 启动生效）。
- **当前桌面壁纸未修改**（仍为 Debian 默认）；DNS 锁定见
  [`docs/36`](36-macbookpro5-1-pwa-fonts-wallpapers.md)。
