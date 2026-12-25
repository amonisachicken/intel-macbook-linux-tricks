# MacBookAir8,2 — MacBook Air (Retina, 13-inch, 2019)

2019 款 13" Air（A1932，i5-8210Y / 8 GB / 256 GB，**Apple T2**）。
本目录由 **macOS 14.8.8 (23J620)** 实机采集（2026-12-13）。
这是本项目的**第一台 T2 机型**，也是第一台"必须从 macOS 抄 Wi-Fi 固件"的机器。

## 状态

- [x] 硬件已采集（`hardware.md` + `hardware/raw/`，原始数据 gitignore）
- [x] 固件已全量提取（`firmware/macos-only/` 190 MB / 968 文件，含 `/usr/share/firmware` 与 `/usr/standalone/firmware` 两棵整树 + ESP）
- [x] Wi-Fi 固件改名表已实测（`firmware/wifi-map.tsv`，用 t2linux 的 renamer 跑过，4 个文件哈希已核对）
- [x] `model.conf` 已填（BCM4355 / BT BCM4355 UART / T2 音频 / 摄像头 none / 无风扇驱动）
- [x] `compatibility.md` 已写（T2 装机路线、Wi-Fi 固件三法、音频/风扇/睡眠、EFI/双系统）
- [x] **已安装 CachyOS**（2026-12-13，Limine + 独立 4 GB ESP + btrfs；macOS 保留）
- [x] Step 0：内核参数（s2idle / IOMMU / pm_async）已写入并重启生效；风扇交回 SMC（`fan1_target` 不可写）
- [x] Step 1：Wi-Fi 打通（macOS 固件 apple 名 + 裸名，iwd 后端，5 GHz 实测 315 Mbit/s）
- [ ] Step 2：桌面（Pantheon）+ 仓库通用层（`bootstrap.sh`）
- [x] 实机验收：Wi-Fi/蓝牙配对（iPhone）/音频/摄像头（App + 10 s 录像）/风扇/亮度键/合盖 s2idle 唤醒 全部通过
      （10 分钟长测按用户要求跳过；A2DP 音频待有耳机时补测，见 `compatibility.md` §4）

## 这台机器的关键点

1. **键盘/触控板/摄像头/音频全部挂在 T2 上**（BCE 虚拟 USB）。没有 `t2bce` 就完全不能用内置键鼠，
   所以**不能用普通发行版 ISO 裸装**——用 CachyOS 官方 ISO 或 t2linux 的 archiso-t2。
2. **Wi-Fi 固件必须从 macOS 取**：BCM4355 要 `brcmfmac4355c1-pcie.apple,hawaii.{bin,clm_blob,txcap_blob}`
   + `hawaii-YSBC-u-4.3.txt`，linux-firmware 没有 apple 变体。见 `firmware/wifi-map.tsv`。
3. **Secure Boot 必须关**（Recovery → 启动安全性实用工具 → 无安全性 + 允许外置启动）；
   ESP 还有 296 MB 空闲，可以直接把 GRUB 装进 `disk0s1`。想学 13,2 另建独立的 4 GB ESP 也可以
   （t2linux 文档支持，步骤与取舍见 `compatibility.md` §2.8），但这里没有 13,2 那种"被迫"的理由。
4. **音频不是 CS8409**：`layout-id=0`，走 T2/BCE，装 `t2-better-audio` 或 CachyOS 的 `apple-t2-audio-config`；
   千万别装 `snd-hda-macbookpro`。
5. **风扇只能 SMC 自动**：t2fanrd 不认 macsmc 布局，`fan1_target` 写入返回 `EOPNOTSUPP`；
   `mbpfan` 也不适用。**睡眠只能 s2idle**（`mem_sleep_default=s2idle` 已生效），三个非 T2 睡眠 hook 都不要装。
6. **保留 macOS**：T2 的固件更新、Recovery、DFU 都依赖它；磁盘上已有 196 GB 的空白 `LEO` 分区可用。
7. 电池 81%（3549/4381 mAh，224 循环），8 GB 内存，2 个 USB-C。

## 与 13,2 / 14,1 的差异

| 项目 | 本机（T2） | MacBookPro13,2（T1） | MacBookPro14,1（非 T1/T2） |
|---|---|---|---|
| 键盘触控板 | `t2bce`（BCE） | `applespi` + iBridge | `applespi` |
| Wi-Fi | **macOS apple 固件** | linux-firmware + NVRAM | linux-firmware 开箱 |
| 音频 | T2/BCE（无 DKMS） | CS8409 DKMS | CS8409 DKMS |
| 摄像头 | T2 UVC（t2bce） | iBridge UVC | BCM1570 + facetimehd |
| 风扇 | `t2fanrd` | mbpfan | mbpfan |
| 引导 | GRUB `--removable` → 同一 ESP | Limine + 独立 4 GB ESP | Limine |
| 本项目 bootstrap | 仅通用层（见 `compatibility.md` §5） | 全部 | 全部 |

**不要套用 14,1/13,2 的"Wi-Fi/摄像头开箱可用"或"applespi 搞定键盘"结论。**

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（bootstrap/verify 读取） |
| `hardware.md` | 逐部件实测 + macOS 证据 |
| `compatibility.md` | 兼容性矩阵、T2 装机路线、已知坑、验收清单 |
| `config/modprobe.d/90-brcmfmac-apple.conf` | `brcmfmac feature_disable=0x82000`（wpa_supplicant 2.11 回归的兜底） |
| `firmware/README.md` | Linux 视角的固件结论 + 部署命令 |
| `firmware/wifi-map.tsv` | macOS 固件 → Linux 文件名的实测对照（含 sha256） |
| `firmware/manifest.tsv` | 逐组件固件结论 |
| `firmware/MACOS-ONLY.md` | 全量备份说明（190 MB，两棵固件树 + ESP） |
| `firmware/macos-only/` | 全量固件（gitignore，仅本机） |
| `hardware/raw/` | macOS 原始采集（gitignore） |

## 快速开始（装机时）

```bash
# 0) macOS 侧先做：备份、确认 disk0s4/LEO 是空的、关 Secure Boot、把 Wi-Fi 固件塞进 ESP
#    （本仓库 firmware/ 已有全量备份，可直接 ssh/scp 取用）

# 1) 写 CachyOS ISO 到 USB-C U 盘，按住 ⌥ 选 "EFI Boot"

# 2) 安装器手动分区：/dev/nvme0n1p1 -> /boot/efi，根分区用 LEO 那块空白

# 3) 首次进系统（先 USB-C 以太网或手机共享联网）
sudo pacman -Syu

# 4) 装 Wi-Fi 固件（compatibility.md §2.1 A 或 C），swap iwd 后端，重启

# 5) 音频（§2.3）、风扇 t2fanrd（§2.7）

# 6) 应用仓库通用层（跳过 T2 无关的专项）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --keyd --no-fan --no-sleep-hooks
# 注意：--audio 不要加（T2 不是 CS8409）；不要加 --no-tmp-disk

# 7) 验收
sudo ./scripts/cachyos/verify.sh --model macbookair8-2   # T2 分支尚未实现，会误报，见 compatibility.md §5
./scripts/check-model.sh macbookair8-2
```

## 注意

- **全量固件是 Apple 版权**，仅个人设备备份，不要再分发；`models/*/firmware/macos-only/` 已被 `.gitignore` 排除。
- **NVRAM 文件含本机 Wi-Fi MAC**（`P-hawaii-X2_…-4.3.txt`），`hardware/raw/` 与 `macos-only/` 都不入 Git。
- 采集时 ESP 被挂载过，macOS 会写 `.Spotlight-V100`/`.Trashes`，属正常现象，不影响启动。
- 这台机器目前**只有 macOS**；下文所有"待实测"项要在装完 Linux 后回填。
