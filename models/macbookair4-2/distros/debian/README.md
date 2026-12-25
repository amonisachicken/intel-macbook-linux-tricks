# MacBookAir4,2 — MacBook Air (13-inch, Mid 2011)

> 机型库第 3 号。2026-12-19 完成 SSH 硬件采集与全量固件转储（`--all-kexts`）；
> 随后安装 **Debian 13.8 XFCE**，并完成首轮硬件验收、项目基线、CLI P0–P3、
> legacy-fruit-shell、全局菜单与 xfdesktop 补丁。
> **2026-12-20 已按发起人要求安装完整可选内容层（Chromium/精选应用、zram/earlyoom、
> 入库记录见 [`docs/29`](../../../../docs/debian/29-macbookair4-2-intake.md)；
> 安装与基线验收见 [`docs/30`](../../../../docs/debian/30-macbookair4-2-baseline.md)；
> 可选层记录见 [`docs/31`](../../../../docs/debian/31-macbookair4-2-optional-layer.md)。

## 速览

| 项 | 值 |
|---|---|
| 机型标识 | `MacBookAir4,2` |
| 上市 | Mid 2011，13.3 英寸 |
| CPU | Intel Core **i5-2557M** @ 1.70 GHz（2 核 / 4 线程 / 3 MB L3，Sandy Bridge；AVX，无 AVX2） |
| 内存 | **4 GB**（2×2 GB DDR3 1333，板载不可升级；官方最大值 4 GB） |
| GPU | Intel **HD Graphics 3000**，`8086:0116`，384 MB 共享显存；`i915`；Mesa 25.0.7 |
| 屏幕 | **1440×900**，13.3 英寸 |
| 存储 | **256 GB SATA SSD**（APPLE SSD SM256C；SMART PASSED） |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353`；2026-12-20 起因 `brcmsmac` 降速改用 `broadcom-sta-dkms`（`wl`）；5 GHz 300 Mbit/s |
| 蓝牙 | Broadcom **BCM20702A1**，USB `05ac:821f`；Debian `hci0` 正常 |
| 音频 | Cirrus Logic **CS4206**（HDA `1013:4206`，layout-id **91**，codec SSID **`0x106b:0x5b00`**） |
| 摄像头 | FaceTime Camera，USB **`05ac:850a`**，UVC（仅 YUYV） |
| 键盘/触控板 | Apple Internal Keyboard / Trackpad，USB **`05ac:024c`** |
| 电池 | SMP bq20z451，6700 mAh 设计 / **4816 mAh 满充**（约 **71.9%**），**473 循环**，macOS: **Service Battery** |
| 固件 | Boot ROM **`135.0.0`**，SMC **`1.73f66`** |
| 原系统 | OS X **10.8.5**（12F45）；该机型最高 10.13（High Sierra），保留 |
| 现系统 | **Debian 13.8 (trixie) XFCE 4.20.1**，kernel `6.12.117+deb13-amd64`，LightDM/X11 |
| 用户 | `owner`（已加入 sudo、`render` 等组）；密码登录，自动登录已禁用 |
| 引导 | 64-bit EFI；共享 Apple ESP；`debian` 与 `Mac OS X` 两个引导项 |
| 根分区 | `sda5` **32 GiB ext4**；2026-12-20 可选层安装并清理后约用 20 GiB、余约 10 GiB；`sda8` 12.8 GiB swap |
| 保留空分区 | `sda4` 512 MiB ESP、`sda6` 4 GiB vfat、`sda7` 156.3 GiB btrfs `CACHY`（均空，未回收） |

## 这台机器的关键结论

1. **4 GB 板载内存、Sandy Bridge 双核，Debian 13 XFCE 已作为基线运行。**
   CPU 只到 x86-64-v2（有 AVX，无 AVX2），拿不到 CachyOS 的 v3/v4 优化。
   `earlyoom`（默认参数），可选层已装后根分区仍余约 10 GiB。
   DDR3 是板载的，不能升级。

2. **实际安装没有把入库时的 220.7 GB 分区整块格式化。**
   安装用了 `sda5` 32 GiB 根 + `sda8` 12.8 GiB swap；同时保留
   `sda4` 512 MiB ESP、`sda6` 4 GiB vfat、`sda7` 156.3 GiB btrfs（标签 `CACHY`），
   三者均为空。EFI 中已有 Debian 与 Mac OS X 引导项，macOS 与 Recovery 保留。
   是否回收/复用这些空分区需另行确认。

3. **无线芯片与第 2 号相同（BCM43224 + BCM20702A1），但 4,2 已改用 Broadcom `wl`。**
   首轮 `brcmsmac` 能连 5 GHz 信道 149；但 2026-12-20 安装可选层时实测持续负载下
   RX 降到 6.5 Mbit/s、LAN 约 0.2 MB/s，1.8 GiB 资产不可用。已换
   `broadcom-sta-dkms`（`wl`，non-free 源保留），5 GHz 链路 300 Mbit/s，
   50 MiB 传输 3 秒；`brcmsmac`/`bcma`/`b43` 已 blacklist，不要再同时加载。
   5,1 / 3,1 仍使用 `brcmsmac`。蓝牙 `hci0` 正常，不需要从 macOS 搬 `.hcd`；
   实际配对仍待测。

4. **音频是 4,2 专属 quirk，不能用第 1 号的 `model=mbp55`。**
   CS4206 的 codec SSID 是 **`0x106b:0x5b00`**，内核自动应用
   `SND_PCI_QUIRK(0x106b, 0x5b00, ..., CS420X_MBA42)`，pin 0x0b speaker、
   pin 0x0d mic。`aplay` 880 Hz 时内置麦克风能检出同频信号，但录到电平较低；
   内置扬声器音量/音质、耳机、外接麦克风、HDMI/DP 仍需人工验收。

5. **摄像头和键盘/触控板是 4,2 自己的 USB 组合。**
   摄像头 `05ac:850a`（与 3,1 相同，不是 5,1 的 `8510`）是 UVC、仅 YUYV，
   实测 640×480 抓帧 5 帧成功；不要装 `facetimehd`。键盘/触控板 `05ac:024c`
   （不是 3,1/5,1 的 `0249`）由 `hid_apple` + `bcm5974` 驱动；tap-to-click 与
   自然滚动已启用，keyd 日志确认匹配键盘，xbindkeys F3 实测可打开 rofi。

6. **电池健康已经明显下降。**
   满充 4816 mAh / 设计 6700 mAh，473 循环；upower 容量 **71.88%**，macOS 报
   **Service Battery**。机器能正常充电和使用，但续航预期要打折；建议评估换电池，
   至少先做真实续航与 S3 长睡眠测试。

7. **S3 默认已配置，但实际挂起/唤醒仍需验证。**
   logind 合盖 suspend、`SuspendState=mem`、`MemorySleepMode=deep` 已生效，
   `/sys/power/mem_sleep` 为 `s2idle [deep]`，XFCE 已释放 `handle-lid-switch` 抑制。
   4,2 历史上有“合盖后显示不灭”的报告，首次 S3 测试要重点看。

8. **本轮固件转储没有新增可归档的独有二进制固件。**
   4,2 的 5,014 个受 SHA256 保护文件在 5,1 中都有同路径文件；其中只有 24 个
   `info/` 快照和 `manifest.tsv` 内容不同，其余 **4,989 个文件逐字节一致**
   （固件/驱动/kext/HDA 全部在内）。EFI 里只有 `Firmware.scap`，与 3,1/5,1 同哈希
   `ee783355…`；没有 5,1 的 `MBA51.scap`，也没有任何 `MBA41*.scap`。
   没有带来项目尚未收录的“新固件载荷”，但带回了本机 Boot ROM/SMC 版本、
   硬件快照与分区信息。

## Debian 安装与基线

- 系统：Debian 13.8 (trixie)，kernel `6.12.117+deb13-amd64`，XFCE 4.20.1，
  LightDM，X11；显示 1440×900。APT 已切 USTC。
- 用户 `owner`（sudo、`render` 组）；LightDM 密码登录，自动登录禁用。
  当前 GUI 会话启动于加 `render` 组之前，需要重新登录。
- 项目默认：NTP、Wi-Fi 省电关闭、nm-applet 延迟启动、`fstrim.timer`、
  S3 deep、`/tmp` bind `/var/tmp`（已重启验证）。
- 硬件栈：mbpfan、TLP、keyd、xbindkeys、blueman、libinput、v4l-utils、
  guvcview、brightnessctl、rofi、smartmontools 等。
- 机型配置在 config/：mbpfan、TLP、keyd、X11 tap-to-click、
  xbindkeys、appmenu environment、GTK settings。
- CLI P0–P3：30 个包、zsh 5.9、Neovim 0.10.4（7 个插件，`checkhealth` 无致命错误）、
  terminal wrapper（desktop 覆盖默认关闭）。
- legacy-fruit-shell（`fdf9e9a`）：EasySur-Light / WhiteSur-light / 自由壁纸 /
  Plank Reloaded 0.11.179 / Podium X11 / fcitx5+pinyin / 主题切换插件；
  面板插件列表 `27,1,21,22,23,24,25,29,26`，时钟 `digital-layout=0`，
  窗口按钮 `CHM|`。
- xfce4-appmenu-plugin 已从 Debian 源码构建并打 xfdesktop 补丁；
  `/etc/profile.d/vala-panel-appmenu.sh` 已禁用，XSettings `/Gtk/Modules` 已删除。
- 全局菜单已实拍验证：菜单条紧贴左侧 Apple 图标；桌面菜单“桌面 / 文件 / 文档 /
  音乐 / 图片 / 视频”，终端菜单“文件/编辑/视图/终端/标签/帮助”。
  （已修复 appmenu 25.04 启动时强制 `expand=true` 导致菜单居中的问题。）
- XFWM4 新窗口默认居中：`placement_mode=center` + `placement_ratio=100`。
  4,2 上实测 ratio=20 时 738×482 的 `xfce4-terminal` 出现在 `X=2,Y=85`，
  改为 100 后位于屏幕正中；详见 [`docs/08`](../../../../docs/debian/08-window-behavior.md)。

![Fruit Shell 桌面](../../../../docs/debian/assets/macbookair4-2-desktop.png)

![终端全局菜单](../../../../docs/debian/assets/macbookair4-2-global-menu.png)

## 可选内容层（2026-12-20）

按发起人“补装全部可选层”的要求，与 5,1 可选层同范围完成：

- Chromium **156.0.8078.149**、VLC 3.0.24、Remmina 1.4.39、FocusWriter、KCalc、
  Noto CJK、Liberation；Chromium wrapper、浏览器策略、默认浏览器、GTK 系统主题；
- `zram-tools`（lz4、50%，`zram0` 约 1.9 GiB，PRIO 100）+ `earlyoom`（默认）；
- Maple Mono NF CN 16 字重（终端字体 `Maple Mono NF CN 10`）；Windows 字体 151 个；
  5 个 PWA；macOS 壁纸 53 个 + GTK 书签；另注册 6 张 Legacy Fruit Shell 壁纸；
  DNS 锁定为 `180.76.76.76` + `8.8.8.8`（`/etc/resolv.conf` 已 `chattr +i`）；
- LightDM greeter 默认 `greeter-hide-users=false`，显示并默认选中 `owner`，只需密码；
  因已启用可选 macOS 壁纸层，greeter 背景设为 `10.7/10-7.png`
  （`/usr/share/backgrounds/macos/10.7/10-7.png`，`user-background=false`）；见
  [`docs/32`](../../../../docs/debian/32-lightdm-greeter-default-user.md)；
- Debian Wine 10.0 + WineHQ 11.23（固定并 hold）；Win7 小游戏 8 款、PvZ、愤怒的小鸟、
  愤怒的小鸟季节版；**水果忍者仍默认不装**；
- Podium 扫描 **103 个应用**；`~/Games/` 8 个 Win7 快捷方式；4 个游戏前缀；
- 本次网络前置：4,2 的 `brcmsmac` 负载下仅约 0.2 MB/s，已切 `wl`
  （`broadcom-sta-dkms 6.30.223.271-26`），5 GHz 300 Mbit/s；non-free 源保留给驱动更新，
  `brcmsmac`/`bcma`/`b43` 已 blacklist；`owner` 已加入 `render` 组。
  当前 GUI 会话需要重新登录后 `render` 才生效；尚未重启验证 `wl` 自动加载。

详细记录、验收与待办见 [`docs/31`](../../../../docs/debian/31-macbookair4-2-optional-layer.md)。
基线时根分区余 25 GiB；可选层/清理后约余 10 GiB，`sda7` 的 156.3 GiB 仍为空。

## 固件转储（2026-12-19）

按项目要求使用全量研究模式，把整个 `/System/Library/Extensions`、
`/usr/standalone/i386`、EFI 分区、所有 HDA layout 和与本机无关的固件容器一并取回：

```bash
# 在 Mac 上（需要 root）
sudo bash dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-owner

# 从部署主机取回
ssh ... owner@mb-air-13.local \
  'cat /tmp/mac-all-fw-owner.tar.gz' > /tmp/mac-all-fw-owner.tar.gz
mkdir -p models/macbookair4-2/firmware/macos-only
tar -xzf /tmp/mac-all-fw-owner.tar.gz \
  -C models/macbookair4-2/firmware/macos-only --strip-components=1
cd models/macbookair4-2/firmware/macos-only && shasum -a 256 -c SHA256SUMS
```

结果：

- 本地转储：**5,016 个文件 / 425 MB**；tar.gz 204,854,043 B（约 195 MB），
  SHA256 `c096f5f89925c38df34fb17d4e09c33ecb69debdfe4d3a6df75930e2bf3aac93`。
- `SHA256SUMS`：**5,014/5,014 通过**（`README.md` 在生成清单后追加，未列入清单）。
- 内容：EFI 分区（仅 `Firmware.scap`）、root 卷 `Firmware.scap`、整个
  `/usr/standalone/i386`、**整个 `/System/Library/Extensions`（185 个 kext，约 315 MB）**、
  19 个蓝牙 `.dfu`、AppleHDA 全部 78 个 `.xml`（含 `Platforms.xml`）解压结果、
  固件兜底搜索结果与硬件/软件信息快照。
- 关键胶囊：只有 `Firmware.scap`（15,729,264 B，SHA256 `ee783355…`）；
  与 3,1、5,1 的 `Firmware.scap` 同哈希。本机 **没有**机型专用胶囊。
- 额外检查：`/Library/Updates`、`/System/Library/CoreServices/Firmware Updates`
  为空；Recovery HD 和安装前的空 `Linux` 卷没有 `.scap/.dfu/.hcd`；EFI 中无
  Clover/OpenCore。Debian 安装后 `/boot/efi/EFI/APPLE/EXTENSIONS/Firmware.scap`
  仍为同一哈希。

详细结论、重复性分析与“不可提取项”见
[`firmware/README.md`](firmware/README.md)；逐组件清单见
[`firmware/manifest.tsv`](firmware/manifest.tsv)。

## 目录

```text
models/macbookair4-2/
├── model.conf                 # 机型元数据（shell 可 source）
├── README.md                  # 本文件
├── hardware.md                # 逐部件实测 + Linux 对应
├── compatibility.md           # 兼容性矩阵、风险与验收清单
├── config/                    # 本机专属配置（mbpfan/TLP/keyd/X11/xbindkeys/appmenu/GTK）
├── firmware/
│   ├── manifest.tsv           # 固件逐项结论
│   ├── README.md              # 固件结论（Linux 要不要、能不能用）
│   └── macos-only/            # 全量转储（Apple 版权，.gitignore；仅本地）
└── hardware/
    ├── summary.md             # collect.sh 摘要
    └── raw/                   # 原始采集（含序列号/UUID，.gitignore）
```

## 当前状态与下一步

- [x] 机型识别、SSH 硬件采集、全量固件转储与 SHA256 校验
- [x] 第一版 `model.conf`、硬件档案、兼容性档案、固件结论
- [x] Debian 13.8 XFCE 安装；用户 `owner` 加入 sudo；USTC 源
- [x] 首轮硬件验收：GPU/VA-API、显示、Wi-Fi、蓝牙、音频链路、摄像头、
      背光、键盘背光、触控板、风扇、电池、SMART、EFI 固件哈希
- [x] 跨机型默认：NTP、Wi-Fi 省电关闭、S3 deep、`/tmp` bind `/var/tmp`、
      nm-applet 延迟启动、fstrim；重启后验证
- [x] 基线：mbpfan、TLP、keyd、xbindkeys、tap-to-click、blueman、CLI P0–P3
- [x] legacy-fruit-shell、全局菜单、xfdesktop 桌面菜单补丁；截图留存
      游戏、Windows 字体、PWA、macOS 壁纸、DNS 锁定；水果忍者未装
- [x] 4,2 Wi-Fi 改用 `wl`（`brcmsmac` 负载下降到 ~0.2 MB/s）；`owner` 加入 `render`
- [x] LightDM greeter 默认显示并选中本地账号；可选层背景 `10.7/10-7.png` 已安装
      （下次 greeter 启动生效；见 [`docs/32`](../../../../docs/debian/32-lightdm-greeter-default-user.md)）
- [ ] 下次登录/重启目视确认 greeter 用户名与背景
- [x] XFWM4 新窗口默认居中（`placement_mode=center`、`placement_ratio=100`）
- [ ] 下次重启验证 `wl` 自动加载；当前 GUI 会话重新登录使 `render` 生效
- [ ] S3 实际挂起/唤醒；4,2 合盖显示熄灭重点验证
- [ ] 音频人工验收（音量/音质、耳机、外接麦克风、HDMI/DP）
- [ ] 蓝牙实际配对；F4/Podium、F9–F11、CapsLock 物理键；触控板手势
- [ ] 背光普通用户权限（当前 brightnessctl 需 root）
- [ ] 首次 Chromium/PWA 的 “Unlock Login Keyring”（可用登录密码解锁）
- [ ] 电池更换评估；32 GiB 根（可选层后余约 10 GiB）与空的 sda4/sda6/sda7 的容量决定
