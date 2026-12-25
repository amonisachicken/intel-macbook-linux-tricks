# 兼容性与验收 — MacBookAir4,2

> **状态：Debian 13.8 XFCE 已安装；首轮硬件验收、项目跨机型默认、CLI P0–P3、
> legacy-fruit-shell、全局菜单、xfdesktop 补丁与完整可选内容层已完成。**
> 可选层已装，水果忍者仍默认不装；Wi-Fi 已按 4,2 实测改用 `wl`。
> S3 实际睡眠、音频人工听感、蓝牙配对、物理 F 键等仍待测；
> 当前 GUI 会话需重新登录使 `render` 组生效。
> 实测详情与截图见 [`docs/30`](../../../../docs/debian/30-macbookair4-2-baseline.md)；
> 可选层记录见 [`docs/31`](../../../../docs/debian/31-macbookair4-2-optional-layer.md)；
> 入库记录见 [`docs/29`](../../../../docs/debian/29-macbookair4-2-intake.md)。
> 相关：[硬件档案](hardware.md)、[固件结论](firmware/README.md)。

## 0. 发行版选择

**实际采用 Debian 13 XFCE；CachyOS 未安装。** 依据与入库时一致：

| 维度 | 本机情况 | 结论 |
|---|---|---|
| CPU | i5-2557M，Sandy Bridge，x86-64-v2（有 AVX、无 AVX2） | CachyOS 的 x86-64-v3/v4 优化包用不上 |
| 内存 | 4 GB 板载，不可升级 | Debian 13 XFCE 更稳妥 |
| 无线 | BCM43224；`brcmsmac` 可用但 4,2 负载下降速，已改用 `broadcom-sta`（`wl`） | 无需引入另一套发行版 |
| 项目基线 | 脚本、`model.conf`、legacy-fruit-shell 都按 Debian 设计 | 沿用 Debian |
| 系统年龄 | macOS 10.8.5 已很老 | Debian 作为日常系统，macOS 作回滚 |

如果以后做 CachyOS 对比，建议单独分区/虚拟机，不要覆盖 macOS 与当前 Debian。

## 1. 兼容性总表（首轮实测）

| 部件 | 状态 | 驱动 / 包 | 实测与待验点 |
|---|---|---|---|
| CPU / 平台 | ✅ | 通用 x86-64 | i5-2557M 2C/4T；4 GB；x86-64-v2 |
| GPU / 显示 | ✅ | `i915` + `modesetting` | HD 3000；1440×900；Mesa 25.0.7 OpenGL 3.3 |
| GPU 用户访问 | ✅ / 需重登录 | `render` 组 | `/dev/dri/renderD128` 为 `root:render 0660`；`owner` 已加入；当前 GUI 会话需重新登录 |
| VA-API | ✅ | `i965` 2.4.1 | 默认先试 iHD 失败、回退 i965；H.264/MPEG2/VC1 入口可用 |
| 背光 | ⚠️ | `acpi_video0` | root `brightnessctl` 15→10→15；普通用户写 sysfs 无权限，F1/F2 未测 |
| Wi-Fi | ✅（重启待验） | `broadcom-sta-dkms`（`wl`） | 5 GHz 信道149、300 Mbit/s；`brcmsmac` 负载下仅 ~0.2 MB/s，已 blacklist；non-free 源保留 |
| 蓝牙 | ✅ / 待配对 | `btusb` + `btbcm` | `hci0` 正常，无需 `.hcd`；5 秒扫描未发现设备，配对/音频未测 |
| 音频 | ⚠️ 部分 | `snd_hda_codec_cirrus` | 自动 `CS420X_MBA42`；880 Hz 链路可检出；音量/听感、耳机、HDMI 待测 |
| 摄像头 | ✅ | `uvcvideo` | `05ac:850a`；5 帧 640×480 YUYV 非空；仅 YUYV；不要 `facetimehd` |
| 键盘 / 触控板 | ✅ / 部分待验 | `hid_apple` + `bcm5974` | keyd 匹配键盘；tap-to-click/自然滚动已开；xbindkeys F3 实测 rofi；F4/F9–F11/CapsLock/手势待人工 |
| 输入法 | ✅ / 待人工 | `fcitx5` + pinyin | 运行中；`fcitx5-remote -t` 实测可切到 pinyin；CapsLock 物理键待确认 |
| 键盘背光 | ⚠️ | `applesmc` | `smc::kbd_backlight` 0–255；root 下 0→128→0；普通用户权限未加 |
| 风扇 / 温度 | ✅ | `applesmc` + `mbpfan` | 2001 RPM；CPU 约 67 °C（验证时，非满载） |
| 电池 | ⚠️ 已降级 | `upower` | 容量 71.88%，473 循环；充电中；Service Battery |
| 存储 | ✅ | `ahci`/`sd` + `smartmontools` | SM256C；SMART PASSED；32 GiB 根用 5.5 GiB |
| 睡眠 | ⚠️ 待实测 | S3 `deep` | drop-in 与 `mem_sleep=[deep]` 已配置；实际挂起/唤醒未做；4,2 历史合盖显示问题需看 |
| EFI / 双系统 | ✅ | GRUB/shim + Apple ESP | Debian + Mac OS X；`Firmware.scap` 哈希未变；macOS/Recovery 保留 |
| 内存 | ✅ / 4 GB 上限 | swap + zram/earlyoom | 12.8 GiB swap；zram0 约 1.9 GiB（lz4、50%、PRIO 100）；earlyoom active；4 GB 不可升级 |
| 桌面 shell / 全局菜单 | ✅ | legacy-fruit-shell `fdf9e9a` + `ffa5c84` + 补丁插件 | 面板/主题/Plank/Podium/fcitx5；AppMenu 紧贴 Apple 图标；截图见 docs/30 |

## 2. 实际安装与分区

Debian 安装器最终使用了 **p5 32 GiB 根 + p8 12.8 GiB swap**，而不是把入库时的
220.7 GB 分区整块格式化；p4/p6/p7 被保留为空。当前：

```text
sda1  209.7 MB  vfat   Apple ESP（Debian /boot/efi；EFI/APPLE 固件哈希未变）
sda2   27.5 GiB hfs+   macOS 10.8.5（保留）
sda3  619.9 MiB hfs+   Recovery HD（保留）
sda4  512 MiB   vfat   ESP（空，保留）
sda5   32 GiB   ext4   /（可选层并清理后约 20 GiB，余约 10 GiB）
sda6    4 GiB   vfat   （空，保留）
sda7  156.3 GiB btrfs  CACHY（空，保留）
sda8   12.8 GiB swap
```

- **不要重排整盘**；macOS、Recovery、Apple ESP 都已保留。
- `/tmp` 已 bind 到 `/var/tmp`，重启后验证；没有部署 clone 留在目标机。
- 可选层已装入 32 GiB 根，清理后约余 10 GiB；若后续迁移 `/home` 或增装内容，
  先决定是否复用 `sda7` 或 `sda4`/`sda6`，不要擅自回收。

## 3. 重点风险与依据

### 3.1 音频：专用 quirk，不是 `mbp55`

本机 CS4206 的 codec SSID 为 **`0x106b:0x5b00`**，Linux 6.x
`sound/pci/hda/patch_cirrus.c` 有：

```c
SND_PCI_QUIRK(0x106b, 0x5b00, "MacBookAir 4,2", CS420X_MBA42),
```

内核自动应用 `CS420X_MBA42`；`/proc/asound/card0/codec#0` 中 pin 0x0b
speaker (`0x90100120`)、0x0d mic (`0x90a00110`) 与内核表一致。**不要写**
`options snd-hda-intel model=mbp55`（那是 3,1 的条目）。

首轮实测：`aplay -l` 有 CS4206 Analog + 3 HDMI；880 Hz 播放时内置麦克风
可检出同频信号，但录音电平较低，**音量/音质听感仍需人工确认**；耳机、
外接麦克风、HDMI/DP 音频未测。不要安装 CS8409/CS4208 的 DKMS 驱动。

### 3.2 Wi-Fi：已从 brcmsmac 切到 Broadcom `wl`

- BCM43224，`14e4:4353`；与 3,1、5,1 相同。首轮 `brcmsmac` 能连 5 GHz 信道 149，
  但 2026-12-20 安装可选层时实测：持续负载下 RX 降到 6.5 Mbit/s、LAN 约
  0.2 MB/s（50 MiB 超过 120 秒），与 4,2 历史降速报告一致
  （[Launchpad #1046507](https://bugs.launchpad.net/ubuntu/+source/linux/+bug/1046507)）。
- 已安装 `broadcom-sta-dkms 6.30.223.271-26`（trixie `non-free`），DKMS 构建
  `wl.ko`；5 GHz 链路 300 Mbit/s，50 MiB 传输 3 秒，1.8 GiB 资产传输 90 秒。
- `brcmsmac` / `bcma` / `b43` / `b43legacy` / `b44` / `brcm80211` / `ssb` 已在
  `/etc/modprobe.d/broadcom-sta-dkms.conf` blacklist；**不要与 `wl` 同时加载**。
  非自由源保留在 `/etc/apt/sources.list.d/99-broadcom-wl.list`，供驱动更新。
- 5,1 / 3,1 仍为 `brcmsmac`；4,2 是例外。运行时已验证，**尚未重启验证开机
  自动加载**。若将来切回 `brcmsmac`，要同时移除 blacklist、禁用 `wl`，并重新测速。
- 不要从 macOS 的 `IO80211Family.kext` 直接拷 Broadcom 二进制给 Linux。

### 3.3 RENDER 组与当前 GUI 会话

`/dev/dri/renderD128` 是 `root:render 0660`。`owner` 已加入 `render`（`id` 可见
992）；新 SSH 登录和下次图形登录会继承。当前 XFCE 会话启动于加组之前，进程组里
没有 `render`，因此**需要重新登录**才能让桌面会话和其子进程访问 render 节点。
Wine/Chromium 的 GPU 路径和 32 位游戏依赖它；本次游戏启动验收是在带 `render`
的新 SSH 会话中完成的。

### 3.4 睡眠/合盖

配置已生效：

- logind：`HandleLidSwitch=suspend`、`HandleLidSwitchExternalPower=suspend`；
- sleep：`SuspendState=mem`、`MemorySleepMode=deep`；
- `/sys/power/mem_sleep` = `s2idle [deep]`；
- XFCE 已不再持有 `handle-lid-switch` 抑制。

**尚未实际测试挂起/唤醒。** 4,2 历史上有“合盖后显示不灭”的报告；首次测试
要确认系统进入 suspend、屏幕熄灭、无中途唤醒、唤醒后 Wi-Fi/蓝牙/音频/
触控板恢复。若失败，先收集 `journalctl -b` 和 `/proc/acpi/wakeup`，不要
直接改成 s2idle/hybrid-sleep；改默认前按项目约定记录并确认。

### 3.5 电池与热

- 满充 4816 mAh / 设计 6700 mAh，473 循环；macOS Service Battery；
  upower capacity 71.88%。
- 验证时充电、CPU 约 67 °C、风扇约 2001 RPM；`mbpfan` 使用 58/74/86 初始曲线。
- 先做真实续航/待机耗电/充电测试；如果长期日常使用，建议评估换电池。
  不要在未测试前承诺“电池耐用”。

### 3.6 4 GB 内存

- 不可升级。已装 12.8 GiB swap，并装 `zram-tools`（lz4、50%，`zram0` 约 1.9 GiB，
  PRIO 100）与 `earlyoom`（默认参数）。可选层已装后根分区仍余约 10 GiB。

### 3.7 背光权限与键位

- 屏幕背光 `acpi_video0`、键盘背光 `smc::kbd_backlight` 目前 root 下可调；
  普通用户直接调用 `brightnessctl` 会 permission denied。
- 未加入 udev 权限规则；F1/F2、F5/F6 热键是否可直接工作未验收。
- F3 已用 XTest 验证可启动 rofi；F4→Podium、F9–F11、左 Command、CapsLock
  中文切换、触控板三指手势仍需人工按键验收。

## 4. 验收清单

### 安装与引导

- [x] Debian 13 XFCE 能启动，1440×900；macOS/Recovery 仍保留
- [x] EFI 中 Apple 固件哈希未变；引导项有 Debian 与 Mac OS X
- [x] USTC 源 apt 可用；系统/服务无 failed unit
- [x] 自动登录禁用；下次开机需要密码（当前会话仍登录）
- [x] `/tmp` bind `/var/tmp` 已重启验证

### 硬件

- [x] GPU `i915`、3D/OpenGL、VA-API i965
- [x] Wi-Fi 运行中切到 `wl`：5 GHz、300 Mbit/s、50 MiB/3 秒；`brcmsmac` 已 blacklist
- [ ] 下次重启验证 `wl` 自动加载和 SSH
- [x] `owner` 加入 `render`；新 SSH 会话可见
- [ ] 当前 GUI 会话重新登录使 `render` 生效
- [x] 摄像头 `uvcvideo` 抓帧 640×480 YUYV
- [x] 触控板 tapping / 自然滚动；keyd 匹配键盘；F3→rofi
- [x] 风扇/温度、SMART、电池读取
- [x] 屏幕/键盘背光 root 下可调
- [x] 音频专用 quirk 生效；880 Hz 链路可检出
- [ ] 音频人工听感：扬声器音量/音质、耳机、外接麦克风、HDMI/DP
- [ ] 蓝牙实际扫描/配对/音频
- [ ] S3 实际挂起/唤醒；4,2 合盖显示熄灭
- [ ] 外接 Mini DisplayPort/Thunderbolt 显示；视频硬解长测
- [ ] F4 → Podium、F9–F11、左 Command、CapsLock、触控板手势
- [ ] 普通用户背光权限 / F1/F2、F5/F6 热键

### 桌面与内容

- [x] CLI P0–P3（30 包、zsh、Neovim 7 插件、wrapper）
- [x] legacy-fruit-shell：主题/图标/壁纸/Plank/Podium/fcitx5
- [x] 全局菜单、xfdesktop 补丁、双排时钟、窗口按钮
- [x] fcitx5 `-t` 可切到 pinyin
      Wine 11.23 + 游戏、PWA、macOS 壁纸、DNS 锁定；水果忍者未装
- [x] Podium 103 个应用；`~/Games/` 8 个 Win7 快捷方式；4 个游戏前缀
- [x] LightDM greeter 默认显示/选中本地账号（`greeter-hide-users=false`）；可选层背景
      `10.7/10-7.png` 已配置；见 [`docs/32`](../../../../docs/debian/32-lightdm-greeter-default-user.md)
- [x] XFWM4 新窗口默认居中（`placement_mode=center`、`placement_ratio=100`）；
      实测 1440×900 下终端从 `X=2,Y=85` 变为居中
- [ ] 下次登录/重启目视确认 LightDM greeter 用户名与背景
- [ ] 首次 Chromium/PWA 的 “Unlock Login Keyring” 用登录密码解锁
- [ ] 电池更换评估；32 GiB 根（余约 10 GiB）与空的 `sda4`/`sda6`/`sda7` 容量决定

## 5. 明确不要做

- ❌ 不要用自动分区/整盘安装覆盖 macOS、Recovery 或 Apple ESP。
- ❌ 不要格式化 `sda1`；只允许安装器在其中新增 Linux 引导文件。
- ❌ 不要照抄 3,1 的 `snd-hda-intel model=mbp55`；4,2 用专用 `CS420X_MBA42`。
- ❌ 不要安装 `facetimehd`；本机摄像头是 UVC。
- ❌ 不要把 macOS 的 `.dfu` 改名当作 Linux `.hcd`。
- ❌ 除发起人明确要求外，不要在 S3/音频/蓝牙未完成人工验收、或未确认容量前，
- ❌ 不要在 4,2 上无确认切回 `brcmsmac`；它的持续负载吞吐约 0.2 MB/s。
- ❌ 不要同时加载 `wl` 与 `brcmsmac`/`bcma`/`b43`；当前 blacklist 已生效。
- ❌ 不要默认安装水果忍者；只有发起人明确要求才装。
- ❌ 不要升级到 WineHQ 12.x；Wine 已固定 WineHQ 11.23 + Debian Wine 10.0。
