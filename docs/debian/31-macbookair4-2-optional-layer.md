# MacBookAir4,2 可选层安装记录（2026-12-20）

> 状态：按发起人“补装全部可选层”的要求，已安装 Chromium/精选应用、浏览器策略、
> DNS 锁定；水果忍者仍按项目默认不装。
> 基线安装与硬件验收见 [`docs/30`](30-macbookair4-2-baseline.md)；
> 机型档案见 [`models/macbookair4-2/`](../../models/macbookair4-2/distros/debian/README.md)。

## 1. 结果摘要

- 根分区 `sda5`（32 GiB）在可选层安装、清理临时资产和清理 APT 缓存后约用 20 GiB，
  余约 10 GiB；156.3 GiB 的 `sda7`（btrfs `CACHY`）仍为空、未回收。
- Podium X11 扫描到 **103 个应用**；`~/Games/` 有 **8 个** Win7 游戏快捷方式；
  PvZ、愤怒的小鸟和季节版保留应用菜单项；水果忍者前缀、菜单项和快捷方式均不存在。
- Wine 前缀：`.wine-win7games11` 2.2 GiB、`.wine-pvz` 1.8 GiB、
  `.wine-angrybirds` 1.7 GiB、`.wine-angrybirds-seasons` 1.7 GiB。
- 系统无 failed unit；`/tmp` 中的部署 clone、可选资产和 WineHQ .deb 已删除。

## 2. 网络前置：从 brcmsmac 切到 Broadcom `wl`

这是本次安装中唯一超出 5,1 可选层清单的系统变更，原因和验证如下：

- 4,2 的 BCM43224 在 Debian 13 的 `brcmsmac` 下，5 GHz 信道 149 空闲时仅约
  -40 dBm；一旦有持续负载，RX 降到 **6.5 Mbit/s / MCS 0**，实测 50 MiB 传输
  超过 120 秒、约 **0.2 MB/s**。1.8 GiB 可选资产在这个速率下不可接受。
  这与 4,2 历史上 `brcmsmac` 的降速告警一致。
- 安装 `linux-headers-6.12.117+deb13-amd64`、`dkms`、`broadcom-sta-dkms`
  **6.30.223.271-26**（trixie `non-free`），DKMS 构建 `wl.ko` 并成功加载。
  切换时用临时 systemd 服务自动回滚，实测 `wl` 后 5 GHz 链路为 **300 Mbit/s**，
  50 MiB 传输 3 秒，1.8 GiB 资产传输 90 秒。
- 为使依赖关系可维护，保留 non-free 源
  `/etc/apt/sources.list.d/99-broadcom-wl.list`；`broadcom-sta-dkms` 的
  modprobe blacklist 已把 `b43` / `b43legacy` / `b44` / `bcma` / `brcm80211` /
  `brcmsmac` / `ssb` 排除。不要和 `wl` 同时加载这些模块。
- `owner` 已加入 **`render`** 组；`/dev/dri/renderD128` 是 `root:render 0660`，
  缺少该组时 Wine 报 `failed to open /dev/dri/renderD128: 权限不够`。
  新 SSH 登录和下次登录会带 `render`；**当前 GUI 会话是在加组前启动的，
  需要重新登录后桌面会话才会继承该组**。
- 5,1 / 3,1 仍使用 `brcmsmac`；4,2 是当前唯一使用 `wl` 的机型。运行时 `wl`
  已验证；**尚未重启验证开机自动加载**，下次重启后请确认 `wifi`、SSH 和
  `lsmod | grep wl` 正常。若将来切回 `brcmsmac`，需同时移除 blacklist、
  卸载/禁用 `wl`，并重新确认吞吐；不要只改 NetworkManager。

## 3. GUI 应用、Chromium 与浏览器

- 已装 Chromium **156.0.8078.149**、VLC 3.0.24、Remmina 1.4.39 及协议插件、
  FocusWriter、KCalc、Noto CJK、Liberation；全局菜单和 AppMenu 位置未回归：
  `/plugins/plugin-1/plugins/plugin-1/expand=false`。
- Chromium 仍走 `/usr/local/bin/chromium` wrapper；浏览器策略已下发
  （主页/搜索、关闭 DoH）；默认浏览器为 `chromium.desktop`。
- Chromium 默认 profile 的 `extensions.theme.system_theme=1` 已写入并复验。
  本次发现：在首次启动前写的这段 JSON 会被首次 profile 初始化移除；在 profile
  初始化后重新写入，关闭 Chromium 再检查可保持。最终 `Preferences` 中为
  `{"extensions":{"theme":{"system_theme":1}}}`。
- **已知桌面行为**：首次启动 Chromium/PWA 时可能弹出 “Unlock Login Keyring”
  （登录钥匙环）；这不是 Chromium 崩溃。用登录密码解锁或取消后继续即可。
  本次自动化验收使用 `--password-store=basic` 完成窗口启动和 PWA 验证，
  没有修改系统钥匙环。详见 [`docs/14`](14-chromium-appearance.md)。

## 4. zram / earlyoom

- `zram-tools` 与 `earlyoom` 已装并 active；`zramswap` 使用 lz4、50% RAM，
  `zram0` 约 1.9 GiB、PRIO 100；earlyoom 使用默认参数。
- `model.conf` 的 `MEMORY_TUNING` 已记录为 `zram-tools (lz4, 50%); earlyoom (default)`。

## 5. 字体、PWA、壁纸与 DNS

- **Maple Mono NF CN**：16 个字重，安装到 `/usr/local/share/fonts/maple-mono/`；
  `xfce4-terminal` 默认字体 `Maple Mono NF CN 10`。
- **Windows 字体**：151 个文件，安装到 `/usr/share/fonts/windows/`；
  Arial / Times New Roman / Calibri / Cambria / Segoe UI / Microsoft YaHei /
  SimSun / SimHei 等可识别。
- **PWA**：5 个（网易云音乐、元宝、豆包、小红书、爱奇艺）安装到
  `/usr/share/applications/`，图标安装到 hicolor；`webapp-launch` 已实测。
- **macOS 壁纸**：53 个文件到 `/usr/share/backgrounds/macos/`，53 个顶层
  `macos-*` 符号链接；GTK 书签已加入。另运行了 `register-wallpapers.sh`，
  6 张 Legacy Fruit Shell 壁纸已链接到 `/usr/share/backgrounds/xfce/` 并加书签。
- **LightDM greeter**：必选用户名显示由 `install-password-login.sh` 设置
  `greeter-hide-users=false`；因启用了可选 macOS 壁纸层，脚本额外安装
  greeter 背景 drop-in，背景为 `/usr/share/backgrounds/macos/10.7/10-7.png`、
  `user-background=false`。见 [`docs/32`](32-lightdm-greeter-default-user.md)。
- **DNS 锁定**：`/etc/resolv.conf` 已改为 `180.76.76.76` + `8.8.8.8` 并
  `chattr +i`，备份为 `/etc/resolv.conf.bak.dns-lock.20261220-015135`；
  `/etc/NetworkManager/conf.d/90-dns-lock.conf` 已写入 `dns=none` /
  `rc-manager=unmanaged`。`getent`/`curl` 解析和 HTTPS 访问验证通过；
  NetworkManager 配置在下次启动/重启后完全生效。

## 6. 第三方专有应用层（本仓库不收录）

> 本节原有的专有桌面应用 / CLI agent 及其分发细则不在本仓库范围内；自有介质与可再分发边界见 [NON-FREE.md](../../NON-FREE.md)。

## 7. Wine 栈与游戏

- Debian Wine **10.0~repack-6**：`wine64`、`wine32:i386`、`libwine`；
  Debian 二进制在 `/usr/lib/wine/wine64`。
- WineHQ **11.23~trixie-1**：`winehq-devel`、`wine-devel`、
  `wine-devel-amd64`、`wine-devel-i386` 从清华镜像固定 .deb 安装；
  `/usr/bin/wine` 指向 `/opt/wine-devel/bin/wine`，`wine --version` 为
  `wine-11.23`。所有 Wine 包已 `apt-mark hold`，WineHQ 12.x 源未启用。
- Windows 7 小游戏 8 款（Chess / FreeCell / Hearts / Mahjong / MineSweeper /
  Purble Place / Solitaire / Spider Solitaire），前缀 `~/.wine-win7games11`；
  桌面快捷方式在 `~/Games/`，应用菜单项保留。
- Wine 游戏 3 款：植物大战僵尸（`~/.wine-pvz`）、愤怒的小鸟
  （`~/.wine-angrybirds`）、愤怒的小鸟季节版（`~/.wine-angrybirds-seasons`）；
  **水果忍者未安装**（`install-wine-games.sh` 默认跳过）。
- `Embedded.msstyles` 已注入以上 4 个游戏前缀；`ThemeActive` 与
  `Resources/Themes/Embedded/Embedded.msstyles` 已验证。
- 启动验证：Win7 Solitaire（窗口 `Solitaire`）、PvZ（`Plants vs. Zombies`）、
  愤怒的小鸟（`AngryBirds - Wine 桌面`）均打开窗口并正常关闭。
- **安装问题与修复**：
  - 第一次 Win7 安装的 `wineboot` 因 4,2 首次初始化较慢，报
    `wine: could not load kernel32.dll`；同时 `owner` 不在 `render` 组。
    加组并手动 `wineboot -i` 后重跑安装器成功。后续 4 个前缀都可用。
  - `scripts/debian/install-wine-theme.sh` 原来在 root 下错误使用 `HOME=/root`
    来做 `wine reg import`，导致大量 `Fontconfig error: No writable cache directories`。
    已改为 root 时从 `TARGET_USER` 取 home，重跑 4 个前缀无该错误。
- 相关：[`docs/18-win7-wine-games.md`](18-win7-wine-games.md)。

## 8. 验收记录与待办

已验收：

- 可选层版本、字体（Maple 16 / Arial 5 / YaHei 6）、壁纸 53、PWA 5、
  Win7 8 + Wine 3、Podium 103、`~/Games/` 8、无水果忍者。
- 默认浏览器、终端字体、AppMenu 位置、Chromium system theme、
  zram/earlyoom、DNS 锁定、无 failed unit。
- `/tmp/mac-optional-assets`、`/tmp/wine-debs`、`/tmp/intel-macbook-linux-tricks`
  与临时脚本均已清理；`apt-get clean` 已执行。

仍需人工或下次启动确认：

- 下次重启确认 `wl` 自动加载、5 GHz 链路和 SSH 正常（不要同时回到 `brcmsmac`）。
- 下次 greeter 启动目视确认：默认选中 `owner`、可选层背景为 `10.7/10-7.png`。
- 重新登录一次桌面会话，使 `render` 组在当前 XFCE 会话生效。
- 首次 Chromium/PWA 的 “Unlock Login Keyring” 提示用登录密码解锁。
- S3 实际挂起/唤醒、合盖显示、音频听感、耳机/麦克风/HDMI、蓝牙配对、
  F4/F9–F11/CapsLock 物理键、触控板手势、背光普通用户权限。
- 根分区 10 GiB 余量；如后续迁移 `/home` 或增装内容，再决定是否复用
  `sda7`（156.3 GiB，仍空）；不要擅自回收。
