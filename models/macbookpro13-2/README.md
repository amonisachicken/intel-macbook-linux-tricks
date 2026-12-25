# MacBookPro13,2 — MacBook Pro (13-inch, 2016, Four Thunderbolt 3 ports)

2016 款 13" Touch Bar（A1706，4× Thunderbolt 3，i5-6267U，T1/iBridge）。
本目录由 **macOS Mojave 10.14.6 (18G103)** 实机采集（2026-12-09），
并已在 **CachyOS（linux-cachyos 7.3.8 + Pantheon）** 上完成安装与初步验收（2026-12-09）。

## 状态

- [x] 硬件已采集（`hardware.md` + `hardware/raw/`，原始数据 gitignore）
- [x] 固件已全量提取（`firmware/macos-only/` 约 152 MB，含 EFI/SMC、T1/iBridge、Wi-Fi/BT kext、AppleHDA、NFC）
- [x] 摄像头 ISP 固件已从 Mojave kext 解出（5.60.0，与 14,1/10,1 同款；本机走 iBridge UVC，不需要）
- [x] `model.conf` 已填（Wi-Fi BCM43602、BT BCM20703A2、CS8409、摄像头 none、双风扇）
- [x] `compatibility.md` 已写（Wi-Fi NVRAM、Touch Bar/T1、CS8409、s2idle/NVMe/TB、双系统）
- [x] CachyOS 已安装：linux-cachyos 7.3.8 + Pantheon + LightDM；`/` btrfs，`/boot` 4 GB ESP，macOS 保留
- [x] Wi-Fi 5G 已通：NVRAM + 监管域 + s2idle；实测 5745 MHz / -38 dBm / 400 Mbit/s；s2idle 唤醒后 5G 关联失败已由 `brcmfmac-s2idle-reload` hook 修复
- [x] Wi-Fi 密码窗口正常：已装 `network-manager-applet` + autostart；初始闪烁由 patched `wingpanel-indicator-network` 修复（本地包 `~/wingpanel-network-patch/`）
- [x] 音频 CS8409 DKMS 已装；`speaker-test` 已执行，用户确认扬声器正常
- [x] 摄像头 `/dev/video0` `/dev/video1`（iBridge UVC）；已换 `pantheon-camera-v4l2`（v4l2src + mmap），用户确认菜单启动有画面、指示灯亮
- [x] Touch Bar 驱动已加载：`apple_ibridge` / `apple_ib_tb` / `apple_ib_als`，已创建虚拟 HID；用户确认亮灯/按键正常
- [x] NVMe D3cold=0、双风扇 mbpfan、keyd、蓝牙、s2idle 已配置
- [x] 国内 NTP：`ntp.aliyun.com` / `ntp.ntsc.ac.cn` / `time.apple.com`；`systemd-timesyncd` 已同步（全机型默认，见 `configure-ntp.sh`）
- [x] Qt 主题：EasySur-Qt v0.8.0（Kvantum EasySur + qt5ct/qt6ct）已安装；VLC 用户确认 EasySur 风格，WPS/VLC 菜单项已加 qt5ct override
- [x] Wine 游戏已装：PvZ / 愤怒的小鸟 / 季节版 / 水果忍者（4 个独立前缀；缓存 hash 与主机一致）
- [x] `/tmp` 已 bind 到 `/var/tmp`（WPS 解包约 4.06 GiB）；WPS Office 已通过 APM 安装
- [x] 睡眠/唤醒已实测：s2idle 两次，`PM: suspend exit`，声音/Wi-Fi/Touch Bar 均正常
- [ ] Pi 安装失败：pi.dev TLS 证书校验失败（上游/网络问题，非硬件）


## 这台机器的关键点

1. **Wi-Fi 不是开箱可用**：BCM43602 有固件但缺板级 NVRAM，裸装通常只有 2.4G/弱信号/握手失败；
   需要 `brcmfmac43602-pcie.txt`（真实 MAC + 校准字段）+ 监管域 + **s2idle**。本机实测 5G 正常。见 `compatibility.md` §2.1。
2. **Touch Bar 是 Esc/F1–F12 的唯一来源**：没有 `apple-ib-tb` 驱动就没有 Esc 和功能键；
   本机已用 out-of-tree DKMS（`bgausden/mbp-t1-touchbar-driver` pinned `a43c79f`）加载，不能 live-reload。见 §2.2。
3. **摄像头走 iBridge UVC**（`05ac:8600`），`uvcvideo` 开箱可用；**不要装 facetimehd**。
   普通 `pantheon-camera 9.0.0` 走 PipeWire 设备源会黑屏/卡死，已换打过 v4l2src 补丁的
   `pantheon-camera-v4l2`（`CAMERA_IO_MODE=mmap`）。见 §2.4。
4. **音频 CS8409 需要 DKMS**（`snd-hda-macbookpro`）；扬声器/耳机可用，麦克风偏小。见 §2.3。
5. **只能 s2idle**：deep S3 唤醒后 5G Wi-Fi 坏；还需 NVMe D3cold=0 + Thunderbolt 双子树 hook。见 §2.5。
6. **T1 固件依赖 Apple ESP**：装 Linux 不要格式化 `disk0s1`；双系统另建 4 GB ESP 给 Limine。本机双系统已完成。见 §2.8。
7. **只有 USB-C 口**：装系统需要 USB-C U 盘/转接器；安装时 Wi-Fi 可能不可用，先准备 USB-C 以太网或手机共享。
8. 8 GB 板载内存、256 GB SSD、双风扇、电池仅 13 循环（96.6% 健康）。

## 与 14,1/10,1 的差异

| 项目 | 本机 | MacBookPro14,1 | MacBook10,1 |
|---|---|---|---|
| Wi-Fi | BCM43602 `43ba`（需 NVRAM） | BCM4350 `43a3`（开箱） | BCM4350 `43a3`（开箱） |
| 摄像头 | iBridge UVC | BCM1570 + facetimehd | BCM1570 + facetimehd |
| 音频 | CS8409 DKMS | CS8409 DKMS | CS4208 原生 |
| Touch Bar/T1 | 有 | 无 | 无 |
| 风扇 | 2 | 1 | 0 |
| 睡眠 | s2idle + NVMe + TB 双子树 | s2idle + TB hook | s2idle + NVMe |

**不要直接套用 14,1 的"Wi-Fi/摄像头开箱可用"结论。**

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（bootstrap/verify 读取） |
| `hardware.md` | 逐部件实测 + macOS 证据 |
| `compatibility.md` | 兼容性、Wi-Fi/Touch Bar/睡眠/双系统安装建议 |
| `config/modules-load.d/` | `8250_dw` + `hci_uart`；Touch Bar 三模块 |
| `config/mbpfan.conf` | 双风扇 55/72/85 曲线 |
| `config/modprobe.d/` | 黑名单 `hid_sensor_hub` 等，避免抢 iBridge |
| `config/udev.rules/` | NVMe/Thunderbolt D3cold=0；iBridge unbind/rebind |
| `scripts/cachyos/install-camera-app.sh` | UVC 机型的 Pantheon Camera 补丁安装 |
| `firmware/manifest.tsv` | Linux 视角的固件结论 |
| `firmware/README.md` | 固件总览 |
| `firmware/facetimehd/firmware.bin` | 5.60.0 ISP 固件（本机不需要，备份给 BCM1570 机型） |
| `firmware/MACOS-ONLY.md` | 全量固件备份说明（EFI/SMC、T1/iBridge、kext、NFC） |
| `firmware/macos-only/` | 全量固件（152 MB，gitignore，仅本机） |
| `hardware/raw/` | macOS 原始采集（gitignore） |

## 快速开始（装机时）

```bash
# 本机已完成以下步骤，换机复现时按顺序执行：

# 0) 先在 macOS 上备份 EFI 和固件（本仓库已完成一份）
#    确认 disk0s1 不动，缩 APFS 留 ≥ 80 GB

# 1) 装 CachyOS（手动分区：新 4 GB ESP + btrfs + Limine；详见 compatibility.md §2.8）

# 2) 首次进系统，先用 USB-C 以太网/手机共享联网
sudo pacman -Syu

# 3) 按 compatibility.md §2.1 配 Wi-Fi NVRAM + 监管域，再重启
# 4) 应用仓库配置（core）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd

# 5) 按 compatibility.md §2.2 装 Touch Bar 驱动（本机已装；脚本见 scripts/cachyos/install-touchbar.sh）

# 6) 第三方专有应用层（本仓库不收录）

> 本节原有的专有桌面应用 / CLI agent 及其分发细则不在本仓库范围内；自有介质与可再分发边界见 [NON-FREE.md](../../NON-FREE.md)。

# 注意：不要加 --no-tmp-disk；WPS 解包约 4.06 GiB，需要 /tmp 在磁盘上

# 7) 验收
sudo ./scripts/cachyos/verify.sh --model macbookpro13-2
```

## 注意

- 本机 macOS 卷名 "Hackintosh HD"、SIP Custom、EFI 有 OpenCore 残留；装 Linux 前按"非标准 macOS"对待，先备份。
- **WPS / 大 deb**：8 GB 内存的 `/tmp` tmpfs 只有 3.8 GB，WPS 解包约 4.06 GiB 会 ENOSPC；
  已执行 `redirect-tmp.sh` 把 `/tmp` 改为 `/var/tmp` bind mount，WPS 已装好。见 [docs/06-spark-store.md](../../docs/06-spark-store.md) §7。
- **相机本地修复包**：本机 `$HOME/camera-repair/` 留有补丁包、源码、补丁和 `fix-camera.sh`；
  系统更新把 Camera 覆盖后运行 `sudo ~/camera-repair/fix-camera.sh` 即可恢复（当前会话菜单也生效）。
- **Wi-Fi 密码框本地修复包**：`$HOME/wingpanel-network-patch/` 留有 patched
  `libnetwork.so`、源码、补丁和 `fix-wingpanel-network.sh`；系统更新覆盖 wingpanel 网络插件后重跑即可。
- 全量固件是 Apple 版权，仅个人设备备份，不要再分发；`models/*/firmware/macos-only/` 已被 `.gitignore` 排除。
- Wi-Fi NVRAM 含本机 MAC，不要把它提交到公开仓库；`firmware/macos-only/` 与 `hardware/raw/` 都不入 Git。
- 如果 `lsusb` 看到 `05ac:1281`（T1 Recovery Mode），先回 macOS 正常关机，再试 Linux。
