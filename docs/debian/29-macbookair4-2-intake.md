# MacBookAir4,2 入库：连接、机型识别与全量固件取回（2026-12-19）

> **后续状态（2026-12-19 晚）**：发起人已安装 Debian 13.8；随后完成了首轮硬件验收、
> 项目基线、CLI P0–P3、legacy-fruit-shell、全局菜单与 xfdesktop 补丁。
> 实际安装布局、验收结果和待办见
> [`docs/30-macbookair4-2-baseline.md`](30-macbookair4-2-baseline.md)。
> 下文保留为入库时的历史记录；当时尚未安装 Linux。

## 1. 连接与识别

- 目标：`owner@mb-air-13.local`；macOS **10.8.5（12F45）**。
- 旧机需要兼容老 OpenSSH：
  ```bash
  ssh -oHostKeyAlgorithms=+ssh-rsa \
      -oPubkeyAcceptedAlgorithms=+ssh-rsa \
      owner@mb-air-13.local
  ```
- 登录凭据由发起人单独提供，不写入仓库/文档。
- 识别结果：**MacBookAir4,2 = MacBook Air (13-inch, Mid 2011)**，64-bit EFI。
- 入库时仅 macOS；尚未安装 Linux（后续安装见 [`docs/30`](30-macbookair4-2-baseline.md)）。

### 关键硬件

| 项 | 值 |
|---|---|
| CPU / 内存 | Intel Core **i5-2557M** @ 1.70 GHz（2C/4T，Sandy Bridge）/ **4 GB**（2×2 GB DDR3 1333，板载不可升级） |
| GPU / 屏幕 | Intel **HD Graphics 3000**（`8086:0116`）/ **1440×900** 13.3" |
| 存储 | **256 GB SATA SSD**（APPLE SSD SM256C，SMART Verified） |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353`；macOS 已连 5 GHz 信道 149 |
| 蓝牙 | Broadcom **BCM20702A1**，USB `05ac:821f`（固件 v156 c5917） |
| 音频 | Cirrus Logic **CS4206**，layout **91**，codec SSID **`0x106b:0x5b00`** |
| 摄像头 | FaceTime Camera，USB **`05ac:850a`**，UVC |
| 键盘/触控板 | Apple Internal Keyboard / Trackpad，USB **`05ac:024c`** |
| 固件 | Boot ROM **`135.0.0`**，SMC **`1.73f66`** |
| 电池 | SMP bq20z451，**6700 mAh 设计 / 4816 mAh 满充**（约 71.9%），**473 循环**，Condition: **Service Battery** |

完整采集结果在
[`models/macbookair4-2/hardware/`](../../models/macbookair4-2/distros/debian/hardware/summary.md)
与 [`hardware.md`](../../models/macbookair4-2/distros/debian/hardware.md)。

### 磁盘与引导现状

- 251 GB Apple SSD：`disk0s1` EFI 209.7 MB、`disk0s2` macOS 29.5 GB
  （卷标 `Hackintosh HD`）、`disk0s3` Recovery 650 MB、`disk0s4` exFAT
  `Linux` **220.7 GB（空）**。
- EFI 中只有 `EFI/APPLE/EXTENSIONS/Firmware.scap`；没有 Linux 引导文件/条目，
  没有 OpenCore/Clover。`efi-boot-device` 指向 macOS。
- `Linux` 卷内只有 Spotlight/Trash 元数据，没有需要保留的数据。
- 该分区适合下一步直接格式化为 Debian 根分区；**不要重排整盘**。

## 2. 固件取回

先运行 `scripts/macos/collect.sh`，再以全量模式运行：

```bash
sudo bash dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-owner
# 从部署主机取回
ssh ... 'cat /tmp/mac-all-fw-owner.tar.gz' > /tmp/mac-all-fw-owner.tar.gz
mkdir -p models/macbookair4-2/firmware/macos-only
tar -xzf /tmp/mac-all-fw-owner.tar.gz \
  -C models/macbookair4-2/firmware/macos-only --strip-components=1
cd models/macbookair4-2/firmware/macos-only && shasum -a 256 -c SHA256SUMS
```

结果：

- 本地转储：**425 MB / 5,016 个文件**；tar.gz 204,854,043 B（约 195 MB），
  SHA256 `c096f5f89925c38df34fb17d4e09c33ecb69debdfe4d3a6df75930e2bf3aac93`。
- `SHA256SUMS`：**5,014/5,014 通过**；`README.md` 在生成清单后追加，未列入。
- 内容：EFI 分区、root `Firmware.scap`、整个 `/usr/standalone/i386`、
  **整个 `/System/Library/Extensions`（185 个 kext，约 315 MB）**、
  19 个蓝牙 `.dfu`、AppleHDA 78 个 XML、固件兜底搜索与信息快照。
- 额外检查：`/Library/Updates`、`/System/Library/CoreServices/Firmware Updates`
  为空；Recovery HD、空的 `Linux` 卷没有 `.scap/.dfu/.hcd/.fw`；EFI 中没有
  第三方引导。

### 固件侧发现：本轮没有新的独有二进制

- 4,2 的 **5,014 个受哈希保护文件**在 5,1 中都有同路径文件；其中
  **4,989 个逐字节一致**，只有 24 个 `info/` 快照和 `manifest.tsv` 不同。
- 5,1 比 4,2 多 3 个文件：`MBA51.scap` 和 EFI 下两个 `.cbl` 缓存。
- **4,2 没有任何 `MBA41*.scap` 机型专用胶囊**；EFI 里只有 `Firmware.scap`。
- `Firmware.scap`（15,729,264 B）的 SHA256 为
  `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`，
  与 3,1、5,1 的转储相同。
- 因此，本轮新增的是 4,2 的 Boot ROM/SMC 版本、硬件/软件快照与分区信息；
  **没有项目尚未收录的二进制固件载荷**。若未来需要 4,2 专用 EFI 更新包
  （例如 `MBA41*.scap`），需另行从 Apple 更新获取，本机没有。

详细结论见
[`models/macbookair4-2/firmware/README.md`](../../models/macbookair4-2/distros/debian/firmware/README.md)，
逐组件清单见
[`models/macbookair4-2/firmware/manifest.tsv`](../../models/macbookair4-2/distros/debian/firmware/manifest.tsv)。

## 3. 与既有两台机型的关键差异

| 项 | MacBookAir3,1 | MacBookAir5,1 | **MacBookAir4,2（本机）** |
|---|---|---|---|
| 屏幕 | 11" 1366×768 | 11" 1366×768 | **13" 1440×900** |
| CPU | Core 2 Duo U9400 | i5-3317U | **i5-2557M** |
| 内存 | 2 GB | 8 GB | **4 GB（板载，不可升级）** |
| GPU | GeForce 320M | HD 4000 | **HD 3000** |
| 摄像头 | `05ac:850a` | `05ac:8510` | **`05ac:850a`** |
| 键盘/触控板 | `05ac:0249` | `05ac:0249` | **`05ac:024c`** |
| 音频 SSID / layout | 无专用 quirk / 99 | `0x106b:0x5500` / 85 | **`0x106b:0x5b00` / 91** |
| 音频 Linux quirk | `model=mbp55` | 通用 Apple | **专用 `CS420X_MBA42`** |
| 电池 | 健康 ~96%，1 循环 | 健康 ~103%，53 循环 | **健康 ~72%，473 循环，Service Battery** |
| 空余分区 | 无 | 约 366 GB 空分区（保留） | 入库时 220.7 GB 空 exFAT `Linux`；安装后拆为 p4–p8，实际见 [`docs/30`](30-macbookair4-2-baseline.md) |

## 4. 验收与下一步

- [x] SSH 连接、机型识别、硬件采集
- [x] 全量固件转储与 SHA256 校验
- [x] 与 3,1/5,1 的固件重复性比对
- [x] 第一版 `model.conf`、硬件档案、兼容性预判、固件结论
- [x] 发起人确认安装 Debian 13 XFCE；Debian 用户名 `owner`
- [x] 准备带 non-free firmware 的安装介质（实际安装已完成）
- [x] 安装 Debian（实际使用 p5 32 GiB `/`、p8 swap；p4/p6/p7 保留为空，见 [`docs/30`](30-macbookair4-2-baseline.md)）
- [x] 首轮验收：Wi-Fi、蓝牙、音频、摄像头、GPU/背光、键盘背光、触控板、风扇、电池、SMART、EFI 固件哈希（S3 实际挂起、耳机/HDMI 等仍待测）
- [x] 基线补齐（mbpfan/TLP/keyd/xbindkeys/触控板、CLI P0–P3、legacy-fruit-shell、全局菜单）
- [x] 4,2 Wi-Fi 因 `brcmsmac` 负载下降速改用 `wl`（5 GHz 300 Mbit/s）；`owner` 加入 `render` 组

### 建议的安装方式（历史建议）

> 实际安装没有使用整块 220.7 GB 分区，而是在其中保留了 p4/p6/p7 空分区；
> 其余原则（保留 macOS/ESP、Debian 13）沿用。实际布局见
> [`docs/30`](30-macbookair4-2-baseline.md)。以下保留为入库时的建议原文。

1. **发行版**：Debian 13 XFCE。4,2 是 x86-64-v2，CachyOS 的 v3/v4 优化用不上；
   项目基线也全部按 Debian 设计。
2. **分区**：`disk0s4` 格式化为 ext4 作 `/`；`disk0s1` Apple ESP 作 `/boot/efi`
   但不格式化；`disk0s2`/`disk0s3` 保留。不要选择自动分区/整盘安装。
3. **网络**：本机没有内置 RJ45；安装介质需带 `firmware-brcm80211`（non-free
   firmware）或使用 USB 网卡。否则安装器可能无法使用 BCM43224。
4. **内存/交换**：4 GB 板载，安装后启用 zram；必要时再加 4–8 GB swapfile。
5. **首轮重点风险**：
   - Wi-Fi `brcmsmac` 在 4,2 有告警/降速历史；
   - 音频必须走专用 `CS420X_MBA42`，不要写 `model=mbp55`；
   - 4,2 历史有合盖显示不灭报告，S3/合盖验收优先；
   - 电池已 Service Battery，续航预期要降低。
6. **不要**格式化 Apple ESP、不要装 `facetimehd`、不要把 `.dfu` 当 `.hcd`、
   不要默认装水果忍者、不要升级到 WineHQ 12.x。

完整兼容性预判与验收清单见
[`models/macbookair4-2/compatibility.md`](../../models/macbookair4-2/distros/debian/compatibility.md)。

## 5. 本次未做的事

- 没有安装/删除/格式化任何分区，没有写入 EFI，没有刷写固件。
- 没有修改 NVRAM。
- 远端仅使用 `/tmp/mac-hw-owner`、`/tmp/mac-all-fw-owner` 等临时目录；
  取回并校验后已清理。
