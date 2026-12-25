# MacBookPro14,1 — 2017 款 13"（功能键版）

同型号目前有两台：第一台（下表，Linux 实测基准）已经运行 CachyOS；第二台 2026-12-15 加入，
是原装 SSD、采集时运行 macOS 13.6.5 的机器；2026-12-16 已安装 CachyOS 双系统并完成基线配置
（软件层验收通过，物理验收待做）。

第一台配置：

```text
机型: MacBookPro14,1
CPU:  Intel Core i5-7360U (2C/4T, Kaby Lake)
内存: 8 GB LPDDR3-2133（板载）
GPU:  Intel Iris Plus Graphics 640
屏幕: 2560x1600 (227 PPI)
存储: KIOXIA KBG40ZNS256G 256 GB NVMe
Wi-Fi: BCM4350 (14e4:43a3) / Bluetooth: BCM4350C0 (UART)
音频: Cirrus CS8409 + CS42L83 + 4x SSM3515
摄像头: BCM1570 (14e4:1570)
电池: 设计 4790 mAh / 满充 4243 mAh (88.6%), 41 循环
T2: 无
```

- 149 对照机的销售区域：**第一台已由用户确认是国行**（2026-12-24）；见
  [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md) §3.3。

## 第二台（macOS + CachyOS 双系统，2026-12-16 安装）

第二台为 2017 款 13" 原装配置：`APPLE SSD SM0256L` 251 GB（固件 `CXS4LA0Q`），
设计 4790 mAh / 满充 3581 mAh（**74.8%**），**568 循环**，macOS 13.6.5 (22G610，采集时)，
EFI 526.0.0.0.0 / SMC 2.43f11，EFI 分区 314.6 MB，**FileVault On（采集时）**。

- [x] 硬件/系统概况已采集（`hardware.md` §1.1、`hardware/raw/macos-13.6.5/`）
- [x] 本机专属全量固件已取回（EFI/APPLE、两棵 KernelCollection 等，约 472 MB，见
      [`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)）
- [x] 通用固件树已取回（891 文件 / 2291 链接，见
      [`firmware/unassigned/macos-13.6.5/`](../../firmware/unassigned/README.md)）
- [ ] 在 macOS 内更新到 13.7.8、解密 FileVault、做完整备份（Linux 侧未复核；按需在 macOS 内确认）
- [x] 缩小 APFS 容器并另建 4 GB ESP（p3）
- [x] 安装 CachyOS 7.3.8（Limine + 独立 ESP，macOS 分区保留）
- [x] 完整 bootstrap：Pantheon、CS8409 音频、facetimehd、mbpfan、s2idle、睡眠 hook、应用与工具
- [x] `verify.sh --model macbookpro14-1`：0 FAIL
- [ ] 物理验收：扬声器/耳机出声、摄像头成像、触控板手势、亮度/音量键、合盖睡眠与唤醒

这台机器的 Linux 驱动路线与第一台相同；已知坑见 [`compatibility.md`](compatibility.md)。

### CachyOS 安装记录（2026-12-16）

- **分区/引导**：`p1` EFI 300 MiB（macOS 保留）、`p2` APFS 153.3 GiB、`p3` ESP 4 GiB（`/boot`，Limine）、
  `p4` btrfs 70 GiB（`CACHY_ROOT`）、`p5` swap 6.2 GiB；EFI 启动顺序仍保留 macOS 项。
- **内核/睡眠**：`7.3.8-1-cachyos`；`mem_sleep_default=s2idle`，`/sys/power/mem_sleep` 为 `[s2idle]`；
  `/tmp` 已重定向到磁盘（`/var/tmp`）。
- **桌面/服务**：LightDM + Pantheon Wayland 会话运行中；PipeWire/WirePlumber、PipeWire ALSA sink、
  keyd、mbpfan、bluetooth、NetworkManager、systemd-resolved、timesyncd 均正常。
- **硬件层**：Wi‑Fi 5 GHz 已连接（省电 off）；蓝牙 `hci0` + BlueZ 控制器；CS8409 自定义 DKMS 模块已加载；
  `facetimehd` 已加载、`/dev/video0` 存在；applespi 键盘/触控板已识别；风扇可见（低速 ~1200 RPM）。
- **验收**：`bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 返回 0；
  `verify.sh --model macbookpro14-1` 返回 0（0 FAIL）。首次检查时 NTP 尚未同步，随后已
  `System clock synchronized: yes`。
- **待物理确认**：开机后扬声器/耳机实际出声、摄像头实际成像、触控板手势与亮度/音量键、
  合盖 s2idle 睡眠与唤醒。当前摄像头在 V4L2 下显示 YUYV/YVYU 1296×736 30 fps（第一台记录为
  1280×720 JPEG），成像结果以实机为准。
- **电池**：仍为原装电池（macOS 采集健康度 74.8%、568 循环）；Linux `upower` 容量健康度约
  73.5%，建议长时间使用时接电。

## 本目录内容

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（bootstrap/verify 读取） |
| `hardware.md` | 逐部件实测报告与对 Linux 的影响 |
| `compatibility.md` | 兼容性矩阵、已知坑、修复方法 |
| `config/` | **仅本机型**的本地化配置 |
| `firmware/` | 本机型固件排查结论 + 备份（二进制不进 Git） |
| `firmware/MACOS-ONLY.md` | 第二台 macOS 13.6.5 的全量专用备份说明（EFI、KernelCollections、kexts） |
| `firmware/macos-only/` | 全量备份数据，gitignore；仅本机保留 |
| `hardware/` | `collect.sh` 的原始采集数据（raw 不进 Git） |
| `hardware/summary-macos-13.6.5.md` | 第二台硬件摘要 |

## 本机型的三个关键点

1. **无 T2**：标准驱动栈，不需要 t2linux。
2. **音频是唯一硬骨头**：CS8409 必须 DKMS（`snd-hda-macbookpro-dkms-git`）。
3. **蓝牙有陷阱**：BCM4350C0 用内置 ROM；不要 blacklist `8250_dw`，不要装 C5 的 `.hcd`。

## 用法

```bash
# 采集（在 macOS 上，或经 ssh）
ssh apple@MacBook-Pro.local "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh

# 应用本机型配置（在 CachyOS 上）
sudo ./scripts/cachyos/bootstrap.sh --dry-run --desktop pantheon --audio --power ppd --keyd
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd
sudo ./scripts/cachyos/verify.sh
```

## 恢复/重装提示

- 本机型最后一个 macOS 是 **13.7.8**（终版，无更多安全更新）；第二台采集时为 13.6.5。
  若 macOS 侧仍是旧固件，抹盘前应先升级并再次备份固件。
- 第一台原 EFI 209.7 MB、第二台 314.6 MB，都不够 Limine/GRUB；保留 macOS 时需另建
  4 GB ESP，不要格式化 Apple 的 `disk0s1`（见 `docs/01-install.md`）。
- 双系统已经装好；先完成上面的物理验收再考虑抹盘。第二台沿用三个 hook 的 s2idle
  配方，`mem_sleep_default=s2idle` 已写入 Limine。
