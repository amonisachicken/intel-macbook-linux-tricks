# MacBookAir5,2 固件结论

> 采集：2026-12-23，OS X 10.8.5 (12F45)，Boot ROM `MBA51.00EF.B04`，SMC `2.5f9`。
> 全量备份：`scripts/macos/dump-all-firmware-legacy.sh --all-kexts`（root，只读复制）。
> 备份位置：`firmware/macos-only/`（gitignore；**425 MB / 5,016 个普通文件 / 0 个符号链接**，
> 其中 5,014 个文件列入 `SHA256SUMS`）。
> 通用研究副本：`firmware/unassigned/macos-10.8.5/`（既有 4,347 文件 / 348,300,443 字节）。
> 本机没有 `/usr/share/firmware`、`/usr/standalone/firmware`，是 10.8.5 的正常老布局，
> 不是采集缺失。

## 一句话

**本机没有发现项目尚未收录的固件内容。** 全量 dump 的 `kexts-all`（4,148 文件）、
`standalone-i386`（13）、`applehda`（78）、`kexts`（727）、`found`（20）与
`models/macbookair4-2/firmware/macos-only/` 中对应文件**逐哈希相同**；与
`firmware/unassigned/macos-10.8.5/` 及 `models/macbookair5-1/firmware/macos-only/` 也没有新固件
哈希。本次新增的哈希只有 `info/` 的 24 个快照、`manifest.tsv` 与 `README.md`（后两者不是固件）。

因此：

- 本机全量备份放在 `models/macbookair5-2/firmware/macos-only/`（仅本机，gitignore）；
- `firmware/unassigned/macos-10.8.5/` **不需要新增文件**，保持原样；
- 本机 EFI 只有通用 `Firmware.scap`，没有 `EFI/APPLE/FIRMWARE/` 下的机型专属载荷与
  `EFI/APPLE/CACHES/`，同 `MacBookAir4,2`；比 `MacBookAir5,1` 少 3 个文件（5,016 vs 5,019）；
- 采集时 Linux 尚未安装；**2026-12-23 已安装 CachyOS 7.3.9 并完成完整 bootstrap**。下表的固件结论不变：
  本机不需要从 macOS 抄固件；Wi-Fi 当前使用 `brcmsmac`、`wl` 未安装。

## 结论表

| 部件 | Linux 结论（待本机实测） | 处理 |
|---|---|---|
| Wi-Fi **BCM43224** (`14e4:4353`) | 预期 `wl` | macOS 用 `AirPortBrcm4331` 匹配；预期 CachyOS/chwd 装 `broadcom-wl-dkms`；**不要**从 macOS 抄固件；主线 `bcma`+`brcmsmac`+`bcm43xx-0.fw` 是备选 |
| 蓝牙 **BCM20702A1**（USB `05ac:821f`） | 预期 `btusb` | macOS 只有 `IOBluetoothUSBDFU.kext` 的 `.dfu`（本机 `20702_821F.dfu`），**不是** Linux `.hcd`；本次无需 `.hcd` |
| 摄像头 **FaceTime HD** | 预期 UVC | USB UVC `05ac:8510`，`uvcvideo`；**不是 BCM1570，不要装 facetimehd**；io-mode 待测 |
| 音频 **CS4206** | 预期主线 `snd-hda-codec-cs420x` | SSID `106b:5600`，**layout-id 86**；无 codec 固件；`applehda/layout86.xml` 仅作排障参考 |
| 键盘 / 触控板 | 预期 USB | `05ac:024c`；`hid_apple` + `bcm5974`；**不是** applespi/SPI；无固件 |
| 风扇 / 电池 | 预期 `applesmc` + `mbpfan` | SMC；电池 `bq20z451` 设计 6700 mAh / 满充 5531 mAh / 循环 243（Normal）；无独立固件 |
| SSD（Apple 128 GB） | 预期 `ahci` | `APPLE SSD TS128E`，**SATA**；控制器固件在盘内，不可从 macOS 提取；无 `t302`/NVMe |
| 雷电 1 | 备份 | 控制器固件 23.4，磁盘上无独立文件 |
| EFI / SMC | 备份 | 只有 `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` 与 `efi/Firmware-standalone-i386.scap`；Linux 不加载、不能刷 |
| GPU VBIOS | 不可得 | Intel HD 4000 的 VBIOS/选项 ROM 在 EFI 内，无独立文件 |
| T1 / T2 | — | **无**；不需要 t2linux/t2bce |

## 目录

```text
firmware/
├── manifest.tsv             本机全量 dump 的组件清单（127 行；已复制到模型层）
├── README.md                本文件
├── MACOS-ONLY.md            全量备份说明
└── macos-only/              全量备份（425 MB，gitignore，仅本机）
    ├── efi/                 2 个文件：通用 Firmware.scap + 根卷 Firmware.scap 副本
    ├── standalone-i386/     13 个：Firmware.scap、boot.efi、EfiLoginUI 等
    ├── kexts-all/           4,148 个 / 约 315 MB：整个 /System/Library/Extensions
    ├── kexts/               727 个：脚本选定的固件容器（IO80211Family、IOBluetoothFamily、AppleHDA 等）
    ├── applehda/            78 个：layout*/Platforms XML（从 .xml.zlib 解压）
    ├── found/               20 个：兜底搜索到的固件类文件（19 个 .dfu + Firmware.scap）
    ├── info/                25 个：system_profiler / ioreg / kextstat / nvram / pmset 快照
    ├── kexts-local/         空（本机 /Library/Extensions 为空）
    ├── manifest.tsv         全量清单
    ├── README.md            dump 脚本生成的说明
    └── SHA256SUMS           5,014 个文件的哈希
```

## 关键哈希

| 文件（相对 `firmware/macos-only/`） | SHA256 |
|---|---|
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `standalone-i386/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `kexts-all/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4331.kext/Contents/MacOS/AirPortBrcm4331` | `0b2b245bc7baa18abde7080c087298e1421d458b96a5cd0b7551e9e129dc5a06` |
| `kexts-all/IO80211Family.kext/Contents/PlugIns/AppleAirPortBrcm43224.kext/Contents/MacOS/AppleAirPortBrcm43224` | `e1178a42de00f1b020bfba44a8d0ff8c4f6b15d8813d7aa1601f1a6785735561` |
| `kexts-all/IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext/Contents/Resources/20702_821F.dfu` | `2231c1b4481235bdd81decc9dceeb9825097b6c9a3b503934562d26abbb07f03` |
| `kexts/AppleHDA.kext/Contents/Resources/layout86.xml.zlib` | `e953bd4ab34a3e54174d0fa813feeb77f1083c9d4b6724276fd8b2eeecc4b84a` |
| `applehda/layout86.xml` | `ebe81987d865e010594bc778fdf931d755ddc78a3155319cf39ed5a97df6c853` |

逐文件哈希以 `macos-only/SHA256SUMS` 为准。`pci14e4,4353` 由 `AirPortBrcm4331.kext` 匹配；
`AppleAirPortBrcm43224.kext` 的 `IONameMatch` 不含 4353，是其它芯片的驱动，只作研究留档。

## 与既有 10.8.5 归档的比对

- 与 `models/macbookair4-2/firmware/macos-only/` 比对（同为 10.8.5 / 12F45）：
  - 文件路径集合完全相同（均为 5,014 条哈希、5,016 个普通文件）；
  - 除去 `info/`、`manifest.tsv`、`README.md` 后，4,988 条 SHA256 **逐行相同**；
  - 结论：同一次 10.8.5 系统树，只是机器硬件信息不同。
- 与 `firmware/unassigned/macos-10.8.5/` 比对：`kexts-all`、`standalone-i386`、`applehda`
  全部已收录；既有通用副本另带 `applehda-resources/`（原始 `.xml.zlib`），本机 dump 没单独拆这棵，
  但文件已在 `kexts-all/AppleHDA.kext/Contents/Resources/` 内。
- 与 `models/macbookair5-1/firmware/macos-only/` 比对：本机 EFI 少 3 个文件
  （`MBA51.scap` 与 2 个 `CACHES/`），其余同哈希。
- 结论：**没有新的固件哈希**；`firmware/unassigned/` 不需要改动。

## 校验记录

- 目标机生成 dump 后打包，传回本地解包。
- 本地 `macos-only/SHA256SUMS` 校验：**5,014 / 5,014 通过**；文件总数 5,016
  （`README.md` 与 `SHA256SUMS` 自身不在哈希表内），符号链接 0。
- 目标机上的临时 dump 目录/脚本/压缩包已清理，不在目标机留存。

## 怎么用

- **Wi-Fi**：不要复制任何 macOS 文件；安装后先看 `lspci -nnk -d 14e4:4353` 和 `iw dev`，
  实际驱动以安装器/chwd 的选择为准。
- **蓝牙**：先用 `btusb`；不要使用 `.dfu`。仅当 dmesg 明确请求
  `BCM20702A1-05ac-821f.hcd` 时再补 `broadcom-bt-firmware`。
- **音频**：主线 `snd-hda-codec-cs420x`；`layout86.xml`/`Platforms.xml` 只作参考，不要放进
  `/lib/firmware`。
- **摄像头**：`uvcvideo`；不要装 facetimehd。
- **EFI/SMC/雷电/SSD/电池**：都只备份，不加载、不刷写。

## 没有取到 / 不可得

- **SMC 独立固件**：封装在 EFI capsule 中，没有单独文件。
- **Boot ROM 本体**：在 SPI Flash 内；备份的是更新胶囊，不是当前 Boot ROM 的完整镜像。
- **Thunderbolt 1 控制器固件**：系统显示 23.4，磁盘上无文件。
- **SSD 控制器固件**：Apple SATA SSD 的固件在控制器/盘内，用户态不可提取。
- **电池电量计固件 406**：在 `bq20z451` 芯片内，无文件。
- **摄像头固件**：UVC 设备内部，无文件。
- **蓝牙 `.hcd`**：macOS 只有 `.dfu`，Linux `.hcd` 不在 macOS 中。
- **Wi-Fi 内嵌固件单独抽出**：本机 BCM43224 的固件在 macOS 侧内嵌于 `AirPortBrcm4331` kext
  二进制中；备份保留 kext 本体，没有强行 carve；Linux 也不使用它。
- **机型专属 EFI 载荷**：本机 ESP 的 `EFI/APPLE/FIRMWARE/` 目录不存在；不是采集失败。
- **T1/T2、bridgeOS**：本机没有，不适用。
- **Recovery HD 里的 BaseSystem 副本**：未单独拆；主系统的 kext 已全量备份。
- **NVRAM/SMC 键值**：不是固件；部分已由 `info/nvram.txt` 留档。

## 重做（需要时）

```bash
scp scripts/macos/dump-all-firmware-legacy.sh <user>@<host>:/tmp/
ssh -t <user>@<host> "sudo bash /tmp/dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw-mba52"
# 取回 /tmp/mac-all-fw-mba52.tar.gz，解包到 models/macbookair5-2/firmware/macos-only
```

- 脚本只往输出目录复制、只读优先挂载 EFI，不修改 NVRAM/EFI；需要 root。
- 临时目录/脚本/压缩包在取回后删除，不在目标机留下部署副本。
