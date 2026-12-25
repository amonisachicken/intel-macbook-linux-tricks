# 精选应用与 legacy 适配（2026-12-12 决定）

> 对象：MacBookAir3,1 / Debian 13 XFCE / 2 GB RAM。  
> 原则：缩减到确定要用的应用；其余不再纳入。

## 决定移植

| 组件 | Debian 包/文件 | 用途 |
|---|---|---|
| Chromium | `chromium` + `configs/apps/webapp-launch` | 浏览器 + PWA runtime（`--app=URL`） |
| VLC | `vlc` | 本地媒体播放 |
| Remmina | `remmina` + `remmina-plugin-rdp/vnc/spice/x2go/www/exec` | 远程桌面及协议插件 |
| FocusWriter | `focuswriter` | 写作 |
| KCalc | `kcalc` | 计算器 |
| Noto CJK | `fonts-noto-cjk` | 中文/日文/韩文字体 |
| Liberation | `fonts-liberation2` | 度量兼容字体 |
| 浏览器策略 | `configs/browsers/*.json` | Chromium/Chrome/Firefox 首页、搜索、zh-CN |
| NTP | `configs/systemd/timesyncd.conf.d/10-timesyncd.conf` | 国内可达 NTP |
| `/tmp` 重定向 | `scripts/debian/redirect-tmp.sh` + `configs/fstab.d/10-tmp-var-tmp.conf` | 项目默认（所有 Debian 机型）：tmpfs → `/var/tmp` bind；2 GB 机型收益最大 |

## 明确不再纳入

OBS、Pinta、FocusWriter 之外的写作/绘图、Pantheon Screenshot、共享盘客户端、
Firefox 额外安装、PWA 条目/图标、Windows 字体、macOS 原版壁纸、Win7/Wine 游戏、

## 安装

```bash
sudo ./scripts/debian/install-gui-apps.sh
sudo ./scripts/debian/install-browser-policies.sh
sudo ./scripts/debian/configure-ntp.sh
sudo ./scripts/debian/redirect-tmp.sh
```

`/tmp` 重定向（`redirect-tmp.sh`）现为**项目默认、所有 Debian 机型适用**，不再只是 2 GB 机型可选项；修改 `/etc/fstab` 后需要重启后生效：

```bash
findmnt /tmp       # 重启后应为 /var/tmp bind
df -h /tmp
```

恢复 tmpfs：

```bash
sudo ./scripts/debian/redirect-tmp.sh --revert && sudo reboot
```

## 自由缓存

已把源项目所有**可自由再分发**的缓存复制到 `cache/`，共 37 个文件、约 26 MB：

- WhiteSur、EasySur GTK、Podium、Pantheon Tweaks、Salayatana、EasySur-Qt、
  PWA manifest、Wine `.reg`、nvim-lazy。

Wine msstyles、FaceTimeHD 固件、Apple 固件。

校验：`cd cache && sha256sum -c FREE-ASSETS.sha256`。

## 占位

- `scripts/model/`、`scripts/new-model.sh`、`scripts/check-model.sh`、`scripts/lib/model.sh`：
  多机型工具链占位，运行会以 78 退出。
- `scripts/debian/bootstrap.sh`、`scripts/debian/verify.sh`：
  统一 bootstrap/verify 占位。
- 自由文档：暂不移植，后续再做。

## 许可

各缓存遵循其上游许可；`cache/README.md` 有逐项说明。
本仓库自身代码沿用 MIT。


## 实施结果（2026-12-12 01:25）

已在 Air 上安装并验证：

```text
Chromium       156.0.8078.149
VLC            3.0.24
Remmina        1.4.39
FocusWriter    1.8.11
KCalc          25.04.0
Noto CJK       20240730
Liberation 2   2.1.5
```

- Remmina 协议插件：RDP / VNC / SPICE / X2Go / WWW / EXEC 已安装；
  `secret`/`kwallet`/`python` 作为依赖也被带入。
- `webapp-launch` 已写入 `/usr/local/bin/webapp-launch`。
- 浏览器策略已写入：
  - `/etc/chromium/policies/managed/00-homepage.json`
  - `/etc/opt/chrome/policies/managed/00-homepage.json`
  - `/etc/firefox/policies/policies.json`
  三份 JSON 均通过解析校验；浏览器重启后生效。
- `systemd-timesyncd` 已安装并启用，当前服务器：
  ```text
  ntp.aliyun.com ntp.ntsc.ac.cn time.apple.com
  ```
- `/tmp` 的 fstab 已改为 `/var/tmp` bind，`findmnt --verify` 通过；
  **需要重启后才会从当前 tmpfs 切换为磁盘**。
- 自由缓存：37 个文件、约 26 MB，`sha256sum -c cache/FREE-ASSETS.sha256` 通过。
- 多机型工具链、统一 bootstrap/verify 占位脚本已添加（退出码 78，提示未移植）。
- 自由文档按决定暂不移植。

重启后重点检查：

```bash
findmnt /tmp
df -h /tmp
fc-list | grep -i 'Noto Sans CJK'
```


## Chromium 可用性（2026-12-12 补充）

Chromium 156 已实测可用：

- 普通 GUI 窗口、PWA `--app` 窗口均可打开；
- 顶部全局菜单正常；
- 沙箱正常（不带 `--no-sandbox`）；
- 主进程约 240 MB RSS；GPU/VAAPI 报错但软件回退正常；
- 修复了 appmenu-gtk-module 重复加载导致的启动段错误。

详见 [`docs/11-chromium.md`](11-chromium.md)。
