# MacBookAir5,1 入库：连接、机型识别与全量固件取回（2026-12-16）

## 1. 连接与识别

- 目标：`apple@mb-air-11.local`；macOS 10.8.5（12F45），Linux 侧经 SSH 取数。
- 旧机需兼容老 OpenSSH：`-oHostKeyAlgorithms=+ssh-rsa -oPubkeyAcceptedAlgorithms=+ssh-rsa`。
- 登录凭据由发起人单独提供，不写入仓库/文档。
- 识别结果：**MacBookAir5,1 = MacBook Air (11-inch, Mid 2012)**，64-bit EFI。

### 关键硬件

| 项 | 值 |
|---|---|
| CPU / 内存 | Intel Core i5-3317U @ 1.70 GHz（2C/4T）/ **8 GB** DDR3 1600（2×4 GB 板载） |
| GPU / 屏幕 | Intel HD Graphics 4000（`8086:0166`）/ 1366×768 11.6" |
| 存储 | **512 GB** SATA SSD（SAMSUNG MZNTN512HDJH-00000）；macOS 仅占 32 GB，约 **479 GB 未分配** |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353`（与 3,1 相同） |
| 蓝牙 | Broadcom **BCM20702A1**，USB `05ac:821f` |
| 音频 | Cirrus Logic **CS4206**，layout 85，codec SSID `0x106b:0x5500` |
| 摄像头 | FaceTime HD，USB `05ac:8510`，UVC |
| 键盘/触控板 | Apple Internal Keyboard / Trackpad，USB `05ac:0249` |
| 固件 | Boot ROM `429.0.0`，SMC `2.4f19`；EFI 分区有 `Firmware.scap` + `MBA51.scap` |
| 电池 | SMP bq20z451，5000 mAh 设计 / 5163 mAh 满充，53 循环，Condition Normal |

完整采集结果在 [`models/macbookair5-1/hardware/`](../../models/macbookair5-1/distros/debian/hardware/summary.md)
与 [`hardware.md`](../../models/macbookair5-1/distros/debian/hardware.md)。

## 2. 固件取回

脚本先加 `--all-kexts`（全量研究模式），再在 Mac 上执行：

```bash
sudo bash dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-mba51
# 从 Linux 取回
/tmp/macssh 'cat /tmp/mac-all-fw-mba51.tar.gz' > /tmp/mac-all-fw-mba51.tar.gz
tar -xzf /tmp/mac-all-fw-mba51.tar.gz \
  -C models/macbookair5-1/firmware/macos-only --strip-components=1
cd models/macbookair5-1/firmware/macos-only && sha256sum -c SHA256SUMS
```

结果：

- 本地转储：**433 MB / 5017 个文件**；tar.gz 209,518,336 B（约 200 MB），SHA256
  `a1e54ef5a37bf38cb52ec2d411e15bd9ea90fb53e5add8ae43249d24cba1ada7`。
- `SHA256SUMS`：**5017/5017 校验通过**。
- 内容包括 EFI 分区、root `Firmware.scap`、整个 `/usr/standalone/i386`、
  **整个 `/System/Library/Extensions`（185 个 kext / 315 MB）**、19 个蓝牙 `.dfu`、
  AppleHDA 全部 77 个 `.zlib` 解压结果、固件兜底搜索与信息快照。
- 特意保留与本机无关的驱动/固件（NVIDIA/AMD/Intel 多代 GPU、FireWire、RAID、WWAN、
  Thunderbolt、所有 Broadcom 蓝牙 DFU、所有 Wi-Fi 插件）以及 Linux 不能直接用的
  `.scap`/`.dfu`/kext 容器，供后续研究比对。
- 另检查了 Recovery HD 与 `/System/Library/CoreServices/Firmware Updates`、`/Library/Updates`：
  没有额外的 `.scap/.dfu/.hcd` 固件文件（Recovery 只有 recovery boot，后两者为空）。

## 3. 固件侧发现

- Wi-Fi BCM43224 与第 1 号同芯片；Linux 侧仍走 `brcmsmac` + Debian
  `firmware-brcm80211`，**不需要从 macOS 搬 Wi-Fi 固件**。
- 蓝牙从 3,1 的 BCM2070 变成 **BCM20702A1**；macOS 里有 `20702_821F.dfu`，
  但这是 DFU 包不是 Linux `.hcd`；Linux 是否需要 patchram 待装机验证。
- 音频 CS4206 的 codec SSID 是 `0x106b:0x5500`，内核 `cs420x` 表无 5500 专用项，
  预期走 `SND_PCI_QUIRK_VENDOR(0x106b, ..., CS420X_APPLE)`；**不能套 3,1 的 `mbp55`**。
- EFI 中有两个胶囊：`Firmware.scap`（15.7 MB，SHA256 `ee783355…`，与 3,1 的转储
  同哈希）和 `MBA51.scap`（8.45 MB，SHA256 `3ac61820…`，机型专用）。
- 已更新 `scripts/macos/dump-all-firmware-legacy.sh`：新增 `--all-kexts` 模式，
  全量 HDA layout 解压，生成的 README 改为从本机动态探测。

详细结论见 [`models/macbookair5-1/firmware/README.md`](../../models/macbookair5-1/distros/debian/firmware/README.md)，
逐组件清单见 [`manifest.tsv`](../../models/macbookair5-1/distros/debian/firmware/manifest.tsv)。

## 4. 验收与下一步

- [x] 机型识别、硬件采集、全量固件转储与 SHA256 校验
- [x] 第一版 `model.conf`、硬件档案、兼容性预判、固件结论
- [x] 采集脚本支持 `--all-kexts`，方法可复现
- [x] 发行版对比：推荐 Debian 13 XFCE；随后于 2026-12-16 晚实际安装 Debian 13.8 XFCE
- [x] Debian 13.8 XFCE 真机安装（Apple ESP 被共用，固件哈希未变；macOS/Recovery 保留）
- [x] 首轮验收：Wi-Fi 5GHz、蓝牙 hci0、音频扬声器/内置麦克风、摄像头抓帧、背光、键盘背光、风扇、电池、SMART、EFI 条目
- [x] 第 1 号基线补齐：mbpfan/TLP/keyd/xbindkeys/tap-to-click、CLI P0–P3、legacy-fruit-shell、全局菜单
- [x] 蓝牙（发起人 2026-12-17 实测）、S3 长睡眠（[`docs/28`](28-macbookair5-1-s3-long-sleep.md)）
- [ ] 耳机/外接麦克风、触控板手势、Option 菜单进 macOS
- [ ] 回填 `compatibility.md` 的剩余验收项

## 5. 发行版选择（2026-12-16，暂缓）

- **结论**：这台 MacBookAir5,1 更适合 **Debian 13 XFCE**；CachyOS 不作为首选。
- **主要原因**：项目基线已在 Debian；本机 CPU 是 Ivy Bridge（x86-64-v2，有 AVX、
  无 AVX2/BMI2/FMA），拿不到 CachyOS 的 x86-64-v3/v4 优化包；CachyOS 官方安装器
  需要在线安装，而本机 BCM43224 的 `brcmsmac` 稳定性尚未实测；Debian 13 的 6.12
  LTS 内核对 2012 年硬件已足够。
- **决定（当日）**：发起人选择**暂缓安装，只保留对比结论**。本次未分区、未安装任何系统；
  以后若要做 CachyOS 对比实验，建议单独分区或虚拟机，不动 Debian 主系统与 Apple 分区。
- **后续（2026-12-16 晚）**：实际已安装 **Debian 13.8 XFCE**；CachyOS 未安装。
- 完整对比表见 [`compatibility.md`](../../models/macbookair5-1/distros/debian/compatibility.md) 第 0 节。

## 6. Debian 安装与首轮验收（2026-12-16 晚）

### 实际安装

- 系统：**Debian 13.8 (trixie) XFCE**，kernel `6.12.117+deb13-amd64`，LightDM；
  `apple` 已登录图形会话。
- 分区：Debian 的 `/boot/efi` 是 **sda1 Apple ESP**；sda5 64 GB ext4 `/`、
  sda6 16 GB swap；sda2 macOS 10.8.5、sda3 Recovery 保留。
- Apple ESP：`EFI/APPLE` 两个 `.scap` 哈希与安装前一致（`ee783355…`、
  `3ac61820…`）；`EFI/debian`、`EFI/BOOT` 由 Debian 安装器写入。
- 磁盘上另有 **sda4 512 MB / sda7 4 GB 空 ESP，sda8 100 GB / sda9 261.8 GB 空 btrfs
  （标签 CACHY_ROOT/CACHY_HOME）**；`efibootmgr`/GRUB 没有 CachyOS 条目。
  看起来像一次未完成的 CachyOS 安装，约 366 GB；发起人已决定**先保留**。
- 安装器最初没有可用 APT 网络源；已用仓库脚本切 **USTC**，`/etc/apt/sources.list`
  与模板 diff 为空，`apt-get update` 通过。
- `apple` 已加入 `sudo` 组（发起人决定）；仍用密码认证。

### 首轮实测

| 部件 | 结果 |
|---|---|
| Wi-Fi | `brcmsmac`（`bcma-pci-bridge`），`wlp2s0b1` 连 5GHz 信道149，省电 off，rfkill 无阻塞；`b43` probe 失败但未绑定；启动有 02:00.0 的 DMAR 故障，继续观察 |
| 蓝牙 | `btusb`+`btbcm`，`hci0` = Apple Bluetooth Device，**无需 `.hcd`**；发起人 2026-12-17 实测通过，当时无已配对设备 |
| 音频 | CS4206 自动 quirk；扬声器+内置麦克风 880Hz 回环通过；耳机/外接麦克风/HDMI 待测 |
| 摄像头 | uvcvideo；v4l2 1280×720 MJPG 抓帧，首帧黑、后续正常 |
| GPU/显示 | i915；eDP 1366×768@60；背光 `acpi_video0` 15档可调（i915 跳过 intel_backlight） |
| 键盘/触控板 | bcm5974 绑定；tap-to-click 已启用；keyd/xbindkeys 已配；键盘背光 `smc::kbd_backlight` 0–255 可调 |
| 风扇/温度 | applesmc；Exhaust ~1998–2000 RPM，CPU ~49 °C；mbpfan 2.4.0 active（58/74/86） |
| 电池/存储 | 54 循环、charge_full 5.18 Ah、健康约 103%；SMART PASSED；根 64 GB ext4 |
| 睡眠 | `mem_sleep=[deep]`；S3 长睡眠实测 14h18m49s，电池 98%→96%，正常唤醒 |

### 发起人决定（2026-12-16 晚）

1. **空分区**：sda4/sda7/sda8/sda9（约 366 GB）**先保留**，不删不改。
2. **`apple` 的 sudo**：已加入 `sudo` 组。
3. **第 1 号基线**：已补齐 mbpfan/TLP、keyd/xbindkeys、tap-to-click、CLI P0–P3、
   legacy-fruit-shell、全局菜单、NTP 等；详见
   [`docs/25-macbookair5-1-baseline.md`](25-macbookair5-1-baseline.md)。

### 仍未完成

- 耳机/外接麦克风/HDMI 音频、3D/VA-API、Thunderbolt 外设、Option 菜单进 macOS、
  重启双入口、触控板手势。S3 长睡眠见 [`docs/28`](28-macbookair5-1-s3-long-sleep.md)。
- 已完成注销重登（2026-12-16 23:37）；此后面板由 xfce4-session 管理。
  2026-12-17 安装 appmenu 桌面菜单补丁时手动重启了面板；下次重新登录/重启后
  会恢复由 xfce4-session 托管（补丁插件在重启后仍生效）。

### 可选内容层（2026-12-17 补装）

Chromium 156 + 精选应用 + 浏览器策略 + 默认浏览器、zram/earlyoom、Maple Mono NF CN、
PvZ/愤怒的小鸟/季节版、Wine msstyles、Windows 字体 151 个、PWA 5 个、
macOS 壁纸 53 个、全局 DNS 锁定均已安装。Wine 版本按上一机型固定，
不得升级到 WineHQ 12.x。项目默认 `/tmp` bind `/var/tmp` 也已应用并在重启后验证。
水果忍者已于 2026-12-17 卸载，项目默认不再安装（仅显式要求时安装）。xfdesktop
桌面菜单补丁也已成为项目默认并完成本机验证。详见
[`docs/27-macbookair5-1-optional-layer.md`](27-macbookair5-1-optional-layer.md)。
