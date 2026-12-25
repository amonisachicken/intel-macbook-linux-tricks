# MacBookPro5,1：PWA、Windows 字体、macOS 壁纸与 DNS 锁定（2026-12-24）

> 承接 [`docs/35`](35-macbookpro5-1-chromium-wine.md) 的 Chromium 可选层。
> 水果忍者仍未安装。资产本体均不入库（non-free/大文件），只保留清单/脚本。

## 1. PWA（5 个）

- `scripts/debian/install-pwas.sh --icons /tmp/.../pwas-icons`
  → `/usr/share/applications/{网易云音乐,元宝,豆包,小红书,爱奇艺}.desktop`，
  图标到 `/usr/share/icons/hicolor/256x256/apps/`。
- 启动器 `/usr/local/bin/webapp-launch`（来自 `configs/apps/webapp-launch`）
  调用 Chromium app 模式；经 `/usr/local/bin/chromium` wrapper 走私有
  `XDG_CONFIG_HOME` + `GTK_MODULES`，避免 appmenu 重复加载。
- 实测：`webapp-launch "https://music.163.com/st/webplayer"` 出现
  `music.163.com_/st/webplayer` 窗口（随后已关闭）。
- 图标 SHA256 与 `configs/pwas/manifest.tsv` 一致（5/5）。

## 2. Windows 字体（151 个）

- `scripts/debian/install-windows-fonts.sh --source .../fonts` → `/usr/share/fonts/windows/`
  （151 个文件，约 398 MB），已 `fc-cache -f`。
- 清单 `configs/fonts/windows-fonts.manifest.tsv`：151 项 SHA256 全部匹配。
- `fc-list` 识别：Arial、Times New Roman、Calibri、Cambria、Segoe UI、
  Microsoft YaHei（微软雅黑）、SimSun（宋体）、SimHei（黑体）、NSimSun（新宋体）。

## 3. macOS 壁纸（53 个）

- `scripts/debian/install-macos-wallpapers.sh --source .../images --user owner`
  → `/usr/share/backgrounds/macos/` 53 个文件、`/usr/share/backgrounds/macos-*`
  53 个顶层符号链接；GTK 书签已加入 `file:///usr/share/backgrounds/macos macOS 壁纸`。
- 清单 `configs/wallpapers/macos-wallpapers.manifest.tsv`：53 项 SHA256 全部匹配。
- 源目录含 `10.7/10-7.png`，脚本同时安装
  `/etc/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf`
  （`background=/usr/share/backgrounds/macos/10.7/10-7.png`、
  `user-background=false`）；**下次 LightDM 启动生效**。
- **没有修改当前桌面壁纸**（仍为 Debian 默认 `desktop-base/default`）；
  Legacy Fruit Shell 六张壁纸仍只注册目录/书签。见 [`docs/05`](05-wallpapers.md)。

## 4. DNS 锁定

- `scripts/debian/lock-dns.sh`：
  - `/etc/resolv.conf` → `nameserver 180.76.76.76`、`nameserver 8.8.8.8`，
    `chattr +i`（`lsattr` 显示 `----i---------e-------`）；
  - 备份：`/etc/resolv.conf.bak.dns-lock.20261224-141811`；
  - `/etc/NetworkManager/conf.d/90-dns-lock.conf`（`dns=none`、`rc-manager=unmanaged`）。
- 验证：`getent hosts www.baidu.com`、`curl -I https://www.baidu.com`
  与 `curl -I https://mirrors.ustc.edu.cn` 通过。
- NetworkManager 的 `dns=none` 在下次重启/重启 NM 后完全生效；
  当前 resolv.conf 已生效。
- 恢复：`sudo ./scripts/debian/lock-dns.sh --revert`。

## 5. 体积/状态

- 根分区：安装可选资产前约 103 GiB 已用；字体 398 MB + 壁纸 676 MB + PWA 图标
  约 0.4 MB，安装后约 104 GiB 已用 / 80 GiB 可用（以 `df -h /` 为准）。
- 部署用的 `/tmp/lmrp`、`/tmp/lmrp-assets2` 已清理。
