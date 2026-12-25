# MacBookAir5,1 — MacBook Air (11-inch, Mid 2012)

> 机型库第 2 号。2026-12-16 完成 SSH 硬件采集与全量固件转储（含全部 kexts）；
> 同日安装 **Debian 13.8 (trixie) XFCE**、完成首轮硬件验收，并按第 1 号基线补齐
> mbpfan/TLP/keyd/xbindkeys、CLI P0–P3、legacy-fruit-shell 与全局菜单。
> 发行版对比结论仍是 **推荐 Debian 13 XFCE**；CachyOS 未安装。
> 基线记录与截图见 [`docs/25-macbookair5-1-baseline.md`](../../../../docs/debian/25-macbookair5-1-baseline.md)。

## 速览

| 项 | 值 |
|---|---|
| 机型标识 | `MacBookAir5,1` |
| 上市 | Mid 2012，11.6 英寸 |
| CPU | Intel Core **i5-3317U @ 1.70 GHz**（2 核 / 4 线程 / 3 MB L3，Ivy Bridge） |
| 内存 | **8 GB**（2×4 GB DDR3 1600，板载不可升级） |
| GPU | Intel **HD Graphics 4000**，`8086:0166`，512 MB 共享显存 |
| 屏幕 | 1366×768，11.6 英寸 |
| 存储 | **512 GB** SATA SSD（SAMSUNG MZNTN512HDJH-00000） |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353`，802.11 a/b/g/n（5 GHz 可用） |
| 蓝牙 | Broadcom **BCM20702A1**，USB `05ac:821f`（Bluetooth 4.0） |
| 音频 | Cirrus Logic **CS4206**（HDA `1013:4206`，layout-id 85） |
| 摄像头 | FaceTime HD Camera，USB `05ac:8510`，UVC |
| 键盘/触控板 | Apple Internal Keyboard / Trackpad，USB `05ac:0249` |
| 电池 | SMP bq20z451，5000 mAh 设计 / 5163 mAh 满充，**53 循环**（macOS）/ **54 循环**（Debian），Condition Normal |
| 固件 | Boot ROM `429.0.0`，SMC `2.4f19`（未刷写） |
| 原系统 | OS X **10.8.5**（12F45）；该机型最高 10.15（Catalina），保留 |
| 现系统 | **Debian 13.8 (trixie) XFCE**，kernel `6.12.117+deb13-amd64` |
| 桌面 | legacy-fruit-shell：EasySur-Light / WhiteSur-light / Fruit Plank / Podium / fcitx5 |
| CLI | zsh + Neovim 0.10.4（7 插件）+ 30 个 CLI 包 + terminal wrapper |
| 引导 | 64-bit EFI；Debian 使用 Apple ESP（sda1）；macOS 29.8 GB + Recovery 619.9 MB 保留 |
| 空分区 | sda4 512 MB / sda7 4 GB（空 ESP）；sda8 100 GB / sda9 261.8 GB（空 btrfs，标签 `CACHY_*`）；**先保留** |

> 安装时 Debian 直接把启动文件写进了 **Apple ESP（sda1）**；`EFI/APPLE` 下两个 `.scap`
> 哈希与安装前一致。macOS 与 Recovery 都保留。磁盘上另有约 **366 GB 空分区**
> （sda4/sda7/sda8/sda9），看起来像未完成的 CachyOS 安装，但没有 CachyOS 的
> EFI/GRUB 条目；发起人已决定**先保留**，未删除/格式化。

## 这台机器的六个关键结论

1. **Wi-Fi 仍是 BCM43224（`14e4:4353`），Debian 实测走 `brcmsmac`。**
   与机型库第 1 号（MacBookAir3,1）是同一颗芯片/同一个 PCI ID；接口 `wlp2s0b1`
   已连 5 GHz 信道 149，省电 off。固件 `brcm/bcm43xx-0.fw` +
   `brcm/bcm43xx_hdr-0.fw` 由 Debian `firmware-brcm80211` 提供，
   **不需要从 macOS 搬 Wi-Fi 固件**。

2. **音频不是 `model=mbp55`，而是 Apple 通用 quirk。**
   CS4206 的 codec SSID 为 `0x106b:0x5500`；Debian 13 自动走 Apple 通用 quirk，
   未设 `model=`。**扬声器 + 内置麦克风已用 880 Hz 回环验证通过**；
   耳机/外接麦克风待测。不要照抄 3,1 的 `snd_hda_intel.model=mbp55`。

3. **蓝牙是 BCM20702A1（`05ac:821f`），Debian 实测不需要 `.hcd`。**
   `btusb` + `btbcm` 让 `hci0` 正常出现为 `Apple Bluetooth Device`，
   BlueZ active、`rfkill` 无阻塞；10 秒扫描未发现设备，实际配对待测。
   macOS 转储里的 `20702_821F.dfu` 仅作备份；`.dfu` 不是 Linux 的 `.hcd`。

4. **GPU 是 Intel HD 4000（`i915`），不需要 `nouveau.noaccel=1`。**
   `i915` 绑定，eDP 1366×768@60 正常；**背光实测是 `acpi_video0`**
   （i915 跳过 `intel_backlight`），15 档可调；键盘背光 `smc::kbd_backlight` 可调。
   3D/VA-API 尚未单独验收。

5. **摄像头、触控板与无线总线类型明确。**
   摄像头 `05ac:8510` 是 USB UVC（**不要** `facetimehd`），v4l2 1280×720 抓帧通过；
   触控板 `05ac:0249` 由 `bcm5974` 绑定，tap-to-click 已启用；手势待确认；
   蓝牙是 USB `05ac:821f`（**不要** `hci_uart`/`8250_dw`）。

6. **第 1 号基线已补齐。**
   mbpfan 2.4.0（58/74/86）、TLP 1.8.0、keyd 2.5.0 + xbindkeys、CLI P0–P3、
   legacy-fruit-shell（主题/图标/壁纸/Plank/Podium/fcitx5）、全局菜单、NTP、
   nm-applet 延迟自启动和 `fstrim.timer` 已配置。`apple` 已加入 `sudo` 组。

## 固件转储（2026-12-16）

本次按发起人要求取回**所有**固件/固件容器，包括与本机硬件无关的驱动内嵌固件
以及在 Linux 上不能直接使用的原始容器：

```bash
# 在 Mac 上（需要 root）
sudo bash dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-mba51

# 从 Linux 取回
/tmp/macssh 'cat /tmp/mac-all-fw-mba51.tar.gz' > /tmp/mac-all-fw-mba51.tar.gz
mkdir -p models/macbookair5-1/firmware/macos-only
tar -xzf /tmp/mac-all-fw-mba51.tar.gz \
  -C models/macbookair5-1/firmware/macos-only --strip-components=1
cd models/macbookair5-1/firmware/macos-only && sha256sum -c SHA256SUMS
```

- 本地转储：**433 MB / 5017 个文件**；tar.gz 约 200 MB，SHA256
  `a1e54ef5a37bf38cb52ec2d411e15bd9ea90fb53e5add8ae43249d24cba1ada7`。
- `SHA256SUMS` 逐文件校验：**5017/5017 通过**。
- 包含：EFI 分区、root 卷 `Firmware.scap`、整个 `/usr/standalone/i386`、
  **整个 `/System/Library/Extensions`（185 个 kext）**、19 个蓝牙 `.dfu`、
  AppleHDA 全部 77 个 `.zlib`（76 个 layout + Platforms）解压结果、信息快照。
- 关键胶囊：`Firmware.scap`（15,729,264 B，SHA256 `ee783355…`，与第 1 号转储同哈希）
  与 `MBA51.scap`（8,454,768 B，SHA256 `3ac61820…`，含 `Model: MBA51`）。

详细结论见 [`firmware/README.md`](firmware/README.md)；
逐组件清单见 [`firmware/manifest.tsv`](firmware/manifest.tsv)。

## 目录

```text
models/macbookair5-1/
├── model.conf                 # 机型元数据（shell 可 source）
├── README.md                  # 本文件
├── hardware.md                # 逐部件实测 + Linux 对应（含安装后复核）
├── compatibility.md           # 兼容性矩阵、装机实录、验收清单
├── config/                    # 本机专属：mbpfan/TLP/keyd/X11/appmenu/xbindkeys
├── firmware/
│   ├── manifest.tsv           # 固件逐项结论
│   ├── README.md              # 固件结论（Linux 要不要、能不能用）
│   └── macos-only/            # 全量转储（Apple 版权，.gitignore；仅本地）
└── hardware/
    ├── summary.md             # collect.sh 摘要
    └── raw/                   # 原始采集（含序列号/UUID，.gitignore）
```

## 关键文件

- 固件全量转储：`firmware/macos-only/`（433 MB，`SHA256SUMS` 已校验）
- 固件结论：[`firmware/README.md`](firmware/README.md)
- 硬件逐项：[`hardware.md`](hardware.md)
- 兼容性与装机实录：[`compatibility.md`](compatibility.md)
- 基线补齐记录与截图：[`docs/25-macbookair5-1-baseline.md`](../../../../docs/debian/25-macbookair5-1-baseline.md)
- 采集脚本：`scripts/macos/collect.sh`、`scripts/macos/dump-all-firmware-legacy.sh`

## 当前状态与下一步

- [x] 机型识别（MacBookAir5,1 / 11" Mid 2012）、SSH 硬件采集
- [x] 全量固件转储（`--all-kexts`，含无关/不可用容器）、SHA256 校验
- [x] 第一版 `model.conf`、硬件档案、兼容性档案、固件结论
- [x] 发行版对比：推荐 Debian 13 XFCE；**Debian 13.8 XFCE 已安装**（CachyOS 未装）
- [x] USTC 源（与模板 diff 为空）；验证工具（v4l-utils/guvcview/brightnessctl/rfkill/upower/libinput-tools/smartmontools）
- [x] Wi-Fi 5GHz、蓝牙 `hci0`、音频扬声器/内置麦克风回环、摄像头抓帧、显示/背光/键盘背光、风扇/温度、电池、SMART、EFI 条目
- [x] 第 1 号基线：mbpfan/TLP/keyd/xbindkeys/tap-to-click、CLI P0–P3、legacy-fruit-shell、全局菜单、NTP、`fstrim.timer`
- [x] 2026-12-17 修正：时钟双排（上日期下时间）；窗口按钮 `CHM|`；全局菜单模块来源；Chromium wrapper
- [x] 发起人决定：空 sda4/sda7/sda8/sda9（约 366 GB）**先保留**；`apple` 加入 `sudo` 组
- [x] 蓝牙实际配对/音量（发起人 2026-12-17 实测；测试后当前无已配对设备）
- [x] S3 长睡眠：14h18m49s，电池 98%→96%，正常唤醒（[`docs/28`](../../../../docs/debian/28-macbookair5-1-s3-long-sleep.md)）
- [ ] 耳机/外接麦克风/HDMI 音频
- [ ] 触控板手势；3D/VA-API；Option 菜单进 macOS；重启双入口
- [x] Wine 版本固定：Debian Wine 10.0 + WineHQ 11.23，apt pin/hold；**禁止升级到 WineHQ 12.x**
- [x] 项目默认 `/tmp` bind `/var/tmp`（2026-12-17 改 `/etc/fstab`，重启后 `findmnt /tmp` 验证为 `/dev/sda5[/var/tmp]` ext4）
- [x] 水果忍者：2026-12-17 已卸载；项目默认不再安装（仅用户显式要求才装），限制与原因见 `compatibility.md` / `docs/18` §9
- [x] xfdesktop 桌面全局菜单补丁：已按项目默认从源码构建并安装，中文桌面菜单恢复（见 `docs/10` / `docs/27` §10）
- [ ] 回填 `compatibility.md` 剩余验收项
