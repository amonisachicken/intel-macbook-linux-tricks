# MacBookPro5,1 入库：连接、机型识别与全量固件取回（2026-12-22）

> **状态**：已完成 SSH 连接、硬件采集、全量固件转储与校验；**随后已安装 Debian 13.8
> 并完成项目基线（2026-12-24）**，安装/验收记录见
> [`docs/34-macbookpro5-1-baseline.md`](34-macbookpro5-1-baseline.md)。
> 下文保留入库时的历史记录。
> 第一版机型档案见
> [`models/macbookpro5-1/`](../../models/macbookpro5-1/README.md)。
> 后续安装/基线/可选层文档待在装机后补。

## 1. 连接与识别

- 目标：`owner@mb-pro-02.local`（`192.0.2.113`）。
- 旧机需要兼容老 OpenSSH：

  ```bash
  ssh -oHostKeyAlgorithms=+ssh-rsa \
      -oPubkeyAcceptedAlgorithms=+ssh-rsa \
      owner@192.0.2.113
  ```

- 登录凭据由发起人单独提供，不写入仓库/文档。
- 识别结果：**MacBookPro5,1 = MacBook Pro (15-inch, Late 2008)**，64-bit EFI；
  macOS **10.5.8（9L31a）**。
- 登录用户 `owner` 在 `admin` 组；SSH 已启用。
- 首次连接时该 IP 在本机 `known_hosts` 中留有旧主机密钥，本次用独立的临时
  `known_hosts` 验证新机，未改写用户的 `~/.ssh/known_hosts`；后续从部署主机直连前
  需由发起人确认并更新该 IP 的主机密钥记录。

### 关键硬件

| 项 | 值 |
|---|---|
| CPU / 内存 | Intel **Core 2 Duo P8600** @ 2.40 GHz（2 核 / 3 MB L2，64-bit，VT-x，SSE4.1，无 AVX）/ **2 GB**（2×1 GB DDR3 1067） |
| GPU / 屏幕 | NVIDIA **GeForce 9400M**（`10de:0863`，主显示）+ **GeForce 9600M GT**（`10de:0647`，独显）；**1440×900** 15.4" |
| 存储 | **250 GB 5400 RPM SATA HDD**（Hitachi HTS543225L9SA02；SMART Verified） |
| Wi-Fi | Broadcom **BCM4322**，`14e4:432b`；macOS `AppleAirPortBrcm4311` 3.6.7 / BCM43xx 5.10.91.22；当前 5 GHz 信道 149 |
| 蓝牙 | Broadcom **BCM2046B1**，USB `05ac:8213`（`0a5c:4500` BRCM2046 Hub 下）；macOS 固件 v180 |
| 音频 | Realtek **ALC885**（`0x10ec0885`），SSID `0x106b:4000`，layout-id **64** |
| 摄像头 | Built-in iSight，USB **`05ac:8507`**，UVC 复合设备 |
| 键盘/触控板 | Apple Internal Keyboard / Trackpad，USB **`05ac:0236`** |
| 电池 | SMP bq20z951，**4600 mAh 设计 / 1019 mAh 满充（约 22.2%）**，**106 循环**，macOS **Check Battery** |
| 固件 | Boot ROM **`MBP51.007E.B06`**，SMC **`1.33f8`**；ACPI `GMUX` 1.7.3 |

完整采集结果在 [`models/macbookpro5-1/hardware/`](../../models/macbookpro5-1/hardware/summary.md)
与 [`hardware.md`](../../models/macbookpro5-1/hardware.md)。

### 磁盘与引导现状

```text
disk0  232.9 GiB  GUID_partition_scheme  Hitachi HTS543225L9SA02
├── disk0s1  200.0 MiB   EFI            Apple ESP（无第三方引导）
├── disk0s2  200.9 GiB   Apple_HFS      Macintosh HD（macOS 10.5.8；已用约 128 GiB / 余约 73 GiB）
└── disk0s3   31.7 GiB   Microsoft Basic Data  BOOTCAMP（NTFS；Windows XP Home Edition；已用约 18 GiB）
```

- **Windows XP Home Edition**（`boot.ini` 确认）；含 AutoCAD 2010、约 2 GB `pagefile.sys`。
- **混合 MBR**：`0xEE` 保护项、macOS `0xAF`、Windows `0x07` 且为**活动分区**。
  分区改动必须同时维护 GPT 与 MBR；不能在未确认下自动分区。
- **无 Recovery HD**；EFI 中没有 OpenCore/Clover/`EFI/BOOT`。
- `diskutil` 报告磁盘 SMART **Verified**；尚未用 `smartctl` 取详细属性。
- 光驱：MATSHITA DVD-R UJ-868。

## 2. 固件取回

先运行 `scripts/macos/collect.sh`，再执行全量固件脚本：

```bash
sudo bash dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-owner
# 从部署主机取回
ssh -oHostKeyAlgorithms=+ssh-rsa \
    -oPubkeyAcceptedAlgorithms=+ssh-rsa \
    owner@192.0.2.113 'cat /tmp/mac-all-fw-owner.tar.gz' \
    > /tmp/mac-all-fw-owner.tar.gz
mkdir -p models/macbookpro5-1/firmware/macos-only
tar -xzf /tmp/mac-all-fw-owner.tar.gz \
    -C models/macbookpro5-1/firmware/macos-only --strip-components=1
cd models/macbookpro5-1/firmware/macos-only && sha256sum -c SHA256SUMS --quiet
```

结果：

- 本地转储：**342 MB / 5,224 个常规文件 + 1,665 个符号链接**；
  tar.gz **149,286,956 B**，SHA256
  `02543874200aa27c72c85161cd3e636f6abb5a34dbcc321b7e96ceddff981243`。
- `SHA256SUMS`：**5,222/5,222 通过**（README 在生成清单后写入，未列入）。
- 内容：EFI 分区（`Firmware.scap` + `MBP51_007E_06B_LOCKED.scap`）、root 卷
  `Firmware.scap`、整个 `/usr/standalone/i386`、**整个 `/System/Library/Extensions`
  （235 个顶层 kext / 246 MB）**、系统 `Firmware Updates` 目录、已知固件容器、
  兜底搜索与硬件/软件快照。
- 关键 capsule：
  - `Firmware.scap`（15,729,264 B，SHA256 `ee783355…`）与 3,1、4,2、5,1 的转储相同；
  - **`MBP51_007E_06B_LOCKED.scap`**（4,260,464 B，SHA256 `b244ba90…`）为**本机型专属**，
    旧机型转储中没有；`/System/Library/CoreServices/Firmware Updates/MacBookProEFIUpdateTwo-2.8/`
    中另有一份同哈希副本，已一并取回。
- 本机 10.5 转储 **没有 `.dfu` / `.hcd`**；旧转储（3,1/4,2/5,1）的 **19 种**
  Broadcom DFU（含 `2046_8213.dfu`）不在本机。`.dfu` 不是 Linux 的 `.hcd`。
- 与 3,1/4,2/5,1 对比：2,624 个相对路径、4,732 个 SHA256 是旧转储中未出现的；
  差异主要来自 **10.5 vs 10.8 的旧版 kext/驱动/资源**。关键新容器是
  `MBP51` capsule、`AppleAirPortBrcm4311`（BCM4322）与 10.5 ALC885 资源。
- 额外检查：`/Library/Updates` 只有 `index.plist`；`/Volumes/BOOTCAMP` 未发现
  `.scap/.dfu/.hcd/.fw/.hex`；无 Recovery HD。

详细结论、哈希与“Linux 要不要”见
[`models/macbookpro5-1/firmware/README.md`](../../models/macbookpro5-1/firmware/README.md)；
逐组件清单见
[`models/macbookpro5-1/firmware/manifest.tsv`](../../models/macbookpro5-1/firmware/manifest.tsv)。

> 2026-12-22 在 macOS 10.5.8 上首次运行时发现脚本依赖 `shasum`（10.5 没有），
> `SHA256SUMS` 为空、manifest 的哈希为空。已为脚本加入 SHA-256 回退
> （Python 2.5 `hashlib`）、大小写不敏感的电池字段解析、机型 capsule 行、
> Bluetooth DFU 行判断和 `Firmware Updates` 目录复制，并重跑校验通过。

## 3. 与既有三台机型的关键差异

| 项 | MacBookAir3,1 | MacBookAir5,1 | MacBookAir4,2 | **MacBookPro5,1（本机）** |
|---|---|---|---|---|
| 屏幕 | 11" 1366×768 | 11" 1366×768 | 13" 1440×900 | **15" 1440×900** |
| CPU | Core 2 Duo U9400 | i5-3317U | i5-2557M | **Core 2 Duo P8600**（x86-64-v1） |
| 内存 | 2 GB 板载 | 8 GB 板载 | 4 GB 板载 | **2 GB（2×1 GB，可升级）** |
| GPU | GeForce 320M（单） | HD 4000 | HD 3000 | **NVIDIA 9400M + 9600M GT（双）** |
| Wi-Fi | BCM43224 | BCM43224 | BCM43224 | **BCM4322**（`brcmsmac` 不支持） |
| 蓝牙 | BCM2070 | BCM20702A1 | BCM20702A1 | **BCM2046B1**（`05ac:8213`） |
| 音频 | CS4206 / 99 / `mbp55` | CS4206 / 85 / 自动 | CS4206 / 91 / `CS420X_MBA42` | **ALC885 / 64 / `mb5`** |
| 摄像头 | 05ac:850a | 05ac:8510 | 05ac:850a | **05ac:8507** |
| 键盘/触控板 | 05ac:0249 | 05ac:0249 | 05ac:024c | **05ac:0236** |
| 电池健康 | ~96% / 1 循环 | ~103% / 53 循环 | ~72% / 473 循环 | **~22% / 106 循环，Check Battery** |
| 存储 | 128 GB SSD | 512 GB SSD | 256 GB SSD | **250 GB 5400 RPM HDD** |
| 引导 | 纯 GPT | 纯 GPT | 纯 GPT | **混合 MBR + Boot Camp Windows XP** |
| 专属 capsule | 无 | `MBA51.scap` | 无 | **`MBP51_007E_06B_LOCKED.scap`** |

## 4. 下一步建议

1. **先确认数据与分区去留**（不要直接安装）：
   - Boot Camp Windows XP / AutoCAD 2010 是否保留？是否已备份？
   - macOS 是否保留作回滚？Linux 用户名是否沿用 `owner`？
   - 是否先升级到 8 GB 内存（2×4 GB DDR3 1067）？
   - 分区方向三选一：保留 macOS+Windows（缩小 macOS + 混合 MBR 方案）、
     保留 macOS 删除 Windows（先备份，回收 31.7 GiB）、或整盘。
2. **准备 Debian 13 XFCE 安装介质**（带 non-free firmware）；
   安装期优先有线网（NVIDIA MCP79 `forcedeth`）。保护 Apple ESP，不刷写固件。
3. **首轮只做硬件验收与项目基线**：
   9400M 点亮/背光 → 键盘/触控板 → 音频 `ALC885_MB5`（`mb5`）→ 摄像头 → 蓝牙 →
   Wi-Fi（`wl`/`b43`）→ 风扇/电池/SMART → S3/合盖 → 有线网/FireWire。
   升级 8 GB / SSD 后再评估可选层。水果忍者仍默认不装，Wine 固定 11.23、不升 12.x。
5. 装完后再按需补 `docs/34`（安装/基线）与 `docs/35`（可选层）；在此之前
   [`models/macbookpro5-1/compatibility.md`](../../models/macbookpro5-1/compatibility.md)
   的预判与验收清单保持未勾选状态。

> 2026-12-23：上游 `legacy-fruit-shell` 已发布 `8bce312`，主题切换与壁纸彻底解耦；
> 本机安装时使用 `8bce312` 或更新版本。新装不再自动设置项目默认壁纸，需在
> XFCE「设置 → 桌面」中单独选择；主题切换不应改变当前壁纸。详见
> [`docs/05`](05-wallpapers.md) 与 [`docs/26`](26-cross-model-conventions.md) §14。

## 5. 本次未做的事

- 没有安装/删除/格式化任何分区，没有写入 EFI，没有刷写固件。
- 没有修改 NVRAM，没有升级 macOS。
- 没有更改 Boot Camp 或 EFI 内容；只读挂载/读取。
- 远端只使用临时目录和脚本；取回并校验后清理。
- 未验证 Linux 下的 GPU/背光/音频/Wi-Fi/蓝牙/摄像头/睡眠；相关结论均为预判。
