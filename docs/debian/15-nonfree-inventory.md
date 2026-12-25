# non-free 资产统计与清单（2026-12-12）

> 统计范围：源仓库、目标仓库、Air 本机系统。  
> 口径：non-free = 不可自由再分发/需要单独许可的内容；另列第三方品牌资源作区分。  
> 本轮只统计，不删除、不迁移任何内容。

## 1. 汇总

| 范围 | 体积 | 说明 |
|---|---:|---|
| 源仓库 `cache/` 的 non-free/第三方缓存 | **约 1,540 MB** | 字体、壁纸、游戏、Wine、Spark、图标、FaceTimeHD |
| 源仓库其他机型 Apple 固件 | **约 183.6 MB** | `models/*/firmware`，本地未入 Git |
| 目标仓库 Air Apple 固件 | **约 79 MB** | `models/macbookair3-1/firmware/macos-only` |
| Air 系统 `non-free-firmware` 包 | **798.2 MB**（34 包） | `/lib/firmware` 共 664 MB |
| **严格 non-free 合计（安装前）** | **约 2.43 GiB** | 不含第三方品牌资源 |
| Air 本地新增 Windows 字体 | **398 MB** | `/usr/share/fonts/windows`，151 个 |
| Air 本地新增 macOS 壁纸 | **676 MB** | `/usr/share/backgrounds/macos`，53 个 |
| Air 本地新增 PWA 图标 | **424 KB** | 5 个 |
| **安装后严格 non-free 物理合计** | **约 3.48 GiB** | 含源缓存/Air 副本，不含 macOS 分区 |
| macOS 系统分区（机器级，不计入仓库） | 37.6 GB + 619.9 MB | `sda2` macOS、`sda3` Recovery |

源仓库约 1.8 GB 本地内容中，non-free 相关约 1.72 GB，占绝大多数。

## 2. 源仓库部类与清单

### 2.1 确认 non-free

| 部类 | 路径 | 体积 | 数量 | 处理 |
|---|---|---:|---:|---|
| Microsoft Windows 字体 | `cache/windows-fonts/fonts/` | 398 MB | 151（133 ttf + 18 ttc） | 排除，未复制 |
| Apple macOS 壁纸 | `cache/wallpapers/images/` | 676 MB | 53（37 jpg + 15 png + 1 heic） | 排除，未复制 |
| Microsoft Win7 游戏 | `cache/win7games/*.tar.xz` | 92 MB | 2 个归档 | 排除，未复制 |
| 第三方 Wine 游戏 | `cache/wine-games/*.tar.xz` | 262 MB | 5 个归档 | 排除，未复制 |
| Windows 主题 msstyles | `cache/wine-theme/Embedded.msstyles` | 1.4 MB | 1 个 msstyles（另 4 个 `.reg` 为自由配置） | 排除 msstyles |
| FaceTimeHD 固件/数据 | `cache/facetimehd/`、`cache/facetimehd-data/` | 1.7 MB | 5 个文件 | 排除 |
| Apple 机型固件 | `models/macbook10-1/firmware/` | 28 MB | 13 | 本地备份，不入 Git |
| Apple 机型固件 | `models/macbookpro13-2/firmware/` | 154 MB | 423 | 本地备份，不入 Git |
| Apple 机型固件 | `models/macbookpro14-1/firmware/` | 1.6 MB | 6 | 本地备份，不入 Git |

Apple 固件来源合计：**约 183.6 MB / 442 个文件**。  
其中 `cache/facetimehd/firmware-1.57.00.bin` 和 `facetimehd-data` 的
Arch 包是**已进入 Git 跟踪**的 non-free 例外，需要在后续仓库清理时特别处理。

### 2.2 第三方/品牌资源（不一定是法律意义的 non-free，但不能随意再分发）

| 部类 | 路径 | 体积 | 数量 | 处理 |
|---|---|---:|---:|---|
| Spark Store 缓存 | `cache/spark-store/` | 105 MB | 2 个 Arch 包 + 4 个构建文件 | 不进目标仓库 |
| PWA 图标 | `cache/pwas/icons/` | 424 KB | 5 | 不进目标仓库 |

> 仍不入库。按“分发桌面壳必须同时分发源码”的仓库规范，品牌资源仅随源码快照分发。
| 合计 | | **约 108.9 MB** | | |

Spark Store 的 `PKGBUILD`/补丁/README 本身是自由构建文件；体积来自第三方
二进制包，未按 non-free 许可证逐项审计，统一按“第三方缓存”排除。

## 3. 目标仓库

| 内容 | 路径 | 体积 | 数量 | 说明 |
|---|---|---:|---:|---|
| Apple Air 固件/kext 转储 | `models/macbookair3-1/firmware/macos-only/` | 79 MB | 761 | 本机备份，不是 Git 内容 |
| Air 固件清单/说明 | `.../firmware/manifest.tsv`、`README.md` | 16 KB | 2 | 自由文档 |


## 4. Air 系统 non-free-firmware 清单

### 4.1 总量

```text
34 个 non-free-firmware 包
Installed-Size 合计：798.2 MB
/lib/firmware：664 MB
```

其中 2 个是元包（`firmware-linux`、`firmware-linux-nonfree`），实际内容包 32 个。

### 4.2 按硬件部类

| 部类 | 包 |
|---|---|
| CPU 微码 | `intel-microcode`、`amd64-microcode` |
| 蓝牙 | `bluez-firmware` |
| Wi-Fi | `firmware-brcm80211`、`firmware-atheros`、`firmware-ath9k-htc`、`firmware-carl9170`、`firmware-ipw2x00`、`firmware-iwlwifi`、`firmware-libertas`、`firmware-mediatek`、`firmware-realtek`、`firmware-zd1211` |
| GPU | `firmware-nvidia-graphics`、`firmware-amd-graphics`、`firmware-intel-graphics`、`firmware-ast`、`firmware-cirrus`、`firmware-misc-nonfree` |
| 有线/存储/其他 | `firmware-bnx2`、`firmware-bnx2x`、`firmware-cavium`、`firmware-marvell-prestera`、`firmware-myricom`、`firmware-netronome`、`firmware-netxen`、`firmware-qlogic`、`firmware-siano`、`atmel-firmware`、`dahdi-firmware-nonfree` |
| 音频 | `firmware-intel-sound`、`firmware-sof-signed` |
| TV 卡 | `firmware-ivtv` |
| 元包 | `firmware-linux`、`firmware-linux-nonfree` |

### 4.3 Air 实际需要的部分

| 硬件 | 驱动 | 需要的包 | 大小 |
|---|---|---|---:|
| BCM43224 Wi-Fi `14e4:4353` | `brcmsmac` | `firmware-brcm80211` | 18.3 MB |
| BCM2070 蓝牙 `05ac:821b` | `btusb`/`btbcm` | `bluez-firmware` | 0.35 MB |
| Intel Core 2 Duo | 内核微码 | `intel-microcode` | 22.1 MB |
| NVIDIA GeForce 320M（nouveau） | `nouveau` | `firmware-nvidia-graphics`（建议保留） | 64.6 MB |

其余约 **690 MB** 对应 AMD/Intel 显卡、其他 Wi-Fi、网卡、音频 DSP、电视卡等
Air 不存在的硬件，当前是由 `firmware-linux-nonfree` 元包一起带入的。

> 不建议现在直接批量删除：`firmware-linux-nonfree` 是元包，删除/替换需要
> 先确认依赖关系；后续可做一次“只保留 Air 必需 firmware”的清理并回归 Wi-Fi/BT/GPU。

## 5. macOS 分区（机器级）

```text
sda1  vfat      200.0 MB   Apple ESP
sda2  hfsplus    37.6 GB    macOS
sda3  hfsplus   619.9 MB    Recovery
sda4  vfat      512.1 MB    Debian ESP（保留）
sda5  ext4       68.4 GB    Debian /
sda6  swap        5.7 GB
```

这些是原来的 macOS/Recovery 系统，属于机器级 non-free，不在仓库统计内；
当前保留，未格式化。

## 6. 安装后新增（2026-12-12）

PWA、Windows 字体、macOS 壁纸已实际安装到 Air：

| 内容 | 位置 | 体积 | 数量 |
|---|---|---:|---:|
| Windows 字体 | `/usr/share/fonts/windows/` | 398 MB | 151 |
| macOS 壁纸 | `/usr/share/backgrounds/macos/` | 676 MB | 53 |
| PWA 图标 | `/usr/share/icons/hicolor/256x256/apps/` | 424 KB | 5 |

这些仍是 non-free/第三方版权资产，只在 Air 本机，不进入仓库。
详见 `docs/16-pwa-fonts-wallpapers.md`。

## 7. 结论

1. **源仓库的 non-free 已基本隔离**：字体、壁纸、游戏、Wine 主题、FaceTimeHD
   都在 `.gitignore`/缓存层，未进入目标 `cache/`。
2. **目标仓库只剩 Air 的 79 MB 本地固件备份**，且不在 Git。
3. **Air 系统的 798 MB non-free-firmware 偏大**：只有约 100 MB 与 Air 硬件直接相关，
   其余约 690 MB 是元包带入的无关固件。
4. 后续若要“彻底 non-free 最小化”，优先处理：
   - 从 Git 移除 `cache/facetimehd/firmware-1.57.00.bin` 和 `facetimehd-data` 包；
   - 评估移除 `firmware-linux-nonfree` 元包及无关 firmware 包；
   - 保留 `firmware-brcm80211`、`bluez-firmware`、`intel-microcode`、
     视情况保留 `firmware-nvidia-graphics`。
