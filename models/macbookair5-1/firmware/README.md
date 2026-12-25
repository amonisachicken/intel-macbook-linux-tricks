# MacBookAir5,1 固件结论

> 采集：2026-12-16，macOS 10.8.5 (12F45)，Boot ROM `429.0.0`，SMC `2.4f19`。
> Linux 安装/复测：2026-12-17，CachyOS 7.3.7-2-cachyos；结论已按实测更新。
> 全量备份：`scripts/macos/dump-all-firmware-legacy.sh --all-kexts`（root，只读复制）。
> 备份位置：`firmware/macos-only/`（gitignore；**433 MB / 5,019 个普通文件 / 0 个符号链接**，
> 其中 5,017 个文件列入 `SHA256SUMS`）。
> 通用研究副本：`firmware/unassigned/macos-10.8.5/`（4,347 文件 / 348,300,443 字节）。
> 本机没有 `/usr/share/firmware`、`/usr/standalone/firmware`，因此不是现代 macOS 的那套
> “Wi-Fi 固件目录”布局；固件主要在 `/System/Library/Extensions` 的 kext、`/usr/standalone/i386`
> 与 ESP 中。`extract-firmware.sh` 对 10.8.5 的 kext 内嵌固件识别有限，本页结论以
> `manifest.tsv` 和实际备份为准。

## 一句话

**这台机器不需要从 macOS 抄任何固件给 Linux。** 2012 年的 11" MacBook Air 是“老而省心”的
世代：Wi-Fi 是 BCM43224，CachyOS 安装器/chwd 实际用 `broadcom-wl-dkms`（`wl`），
主线 `brcmsmac` + `linux-firmware` 的 `bcm43xx-0.fw` 是备选但被 chwd 黑名单禁用；
蓝牙是 USB BCM20702A1，走 `btusb`；音频 CS4206、摄像头 UVC、键鼠 USB 都有主线驱动。

本次仍然按要求做了**全量备份**：除了本机需要的材料，还把 `/System/Library/Extensions` 整个
（315 MB，225 个顶层条目：185 kext + 20 bundle + 20 plugin/ppp）、EFI/SMC 胶囊、`/usr/standalone/i386`、AppleHDA 资源等一起取回。
其中大量内容与本机硬件无关、在 Linux 上不可用（AirPortBrcm4360/Atheros 等其它 Wi-Fi 驱动、AMD/NVIDIA GPU、
其它 Broadcom 蓝牙 `.dfu` 等），作为研究/回滚材料保留。

2026-12-17 在 CachyOS 7.3.7-2-cachyos 上实测：Wi-Fi 用 `wl`、蓝牙 `btusb`、
音频 CS4206、摄像头 UVC（mmap）、键鼠 `bcm5974`；**没有复制任何 macOS 固件到 Linux**，
`verify.sh` 全 PASS（详见 [`../compatibility.md`](../compatibility.md)）。

## 结论表

| 部件 | Linux 结论 | 处理 |
|---|---|---|
| Wi-Fi **BCM43224** (`14e4:4353`) | ✅ 实测 `wl` | CachyOS/chwd 用 **`broadcom-wl-dkms` 6.30.223.271-50**（`wl`）；`wlan0` 已连接 Home_5G（5 GHz）。**不要**从 macOS 抄。主线 `bcma` + `brcmsmac` + `bcm43xx-0.fw`/`bcm43xx_hdr-0.fw` 是备选，但当前被 `/etc/modprobe.d/01-chwd-net-blacklist.conf` 禁用 |
| 蓝牙 **BCM20702A1**（USB `05ac:821f`） | ✅ 实测 `btusb` | `hci0` 存在、可扫描；macOS 只有 `IOBluetoothUSBDFU.kext` 的 `.dfu`（本机 `20702_821F.dfu`），**不是** Linux `.hcd`；本次未需要 `.hcd` |
| 摄像头 **FaceTime HD** | ✅ UVC，mmap | USB UVC `05ac:8510`，`uvcvideo`；**不是 BCM1570，不要装 facetimehd**；`io-mode=mmap` 成功、rw 失败；用 `pantheon-camera-v4l2` |
| 音频 **CS4206** | ✅ 主线 `snd-hda-codec-cs420x` | SSID `106b:5500`，layout-id 85；无 codec 固件；440 Hz 回环通过；`applehda/layout85.xml` 仅作排障参考 |
| 键盘 / 触控板 | ✅ USB | `05ac:0249`；`hid_apple` + `bcm5974`；**不是** applespi/SPI；无固件 |
| 风扇 / 电池 | ✅ `applesmc` + `mbpfan` | SMC；电池 `bq20z451` 循环 55、容量 78.66%（macOS 时 53 循环 / 5163 mAh）；无独立固件 |
| SSD（Samsung 512 GB） | ✅ `ahci` | **SATA** SSD；控制器固件在盘内，不可从 macOS 提取；无 `t302`/NVMe |
| 雷电 1 | 备份 | 控制器固件 23.4，磁盘上无独立文件 |
| EFI / SMC | 备份 | `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` + `efi/EFI/APPLE/FIRMWARE/MBA51.scap`；Linux 不加载、不能刷 |
| GPU VBIOS | 不可得 | Intel HD 4000 的 VBIOS/选项 ROM 在 EFI 内，无独立文件 |
| T1 / T2 | — | **无**；不需要 t2linux/t2bce |

## 目录

```text
firmware/
├── manifest.tsv              Linux 视角逐组件结论
├── README.md                 本文件
├── MACOS-ONLY.md             全量备份说明
└── macos-only/               全量备份（433 MB，gitignore，仅本机）
    ├── efi/
    │   ├── EFI/              ESP 全量：APPLE/FIRMWARE/MBA51.scap、APPLE/EXTENSIONS/Firmware.scap、CACHES 等
    │   └── Firmware-standalone-i386.scap   /usr/standalone/i386/Firmware.scap 的副本
    ├── standalone-i386/      /usr/standalone/i386 整棵：Firmware.scap、boot.efi、EfiLoginUI 等
    ├── kexts-all/            /System/Library/Extensions 整棵（225 个顶层条目：185 kext + 20 bundle + 20 plugin/ppp，315 MB）
    ├── kexts/                指定固件容器（IO80211Family、IOBluetoothFamily、AppleHDA、GPU、触控板等）
    ├── applehda/             78 个 layout*/Platforms XML（从 .xml.zlib 解压）
    ├── found/                兜底搜索到的 20 个固件类文件（本机是 19 个 .dfu + Firmware.scap）
    ├── info/                 25 个 system_profiler / ioreg / kextstat / nvram / pmset 快照
    ├── kexts-local/          /Library/Extensions（本机为空）
    ├── manifest.tsv          全量清单（127 行）
    ├── README.md             dump 脚本生成的说明
    └── SHA256SUMS            5,017 个文件的哈希
```

## 关键哈希

| 文件（相对 `firmware/macos-only/`） | SHA256 |
|---|---|
| `efi/EFI/APPLE/EXTENSIONS/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `efi/EFI/APPLE/FIRMWARE/MBA51.scap` | `3ac6182098f24f07c62a4b73b1ce940fe13cbb40492cdd01502fc39664b1b22e` |
| `standalone-i386/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `kexts-all/IO80211Family.kext/Contents/PlugIns/AppleAirPortBrcm43224.kext/Contents/MacOS/AppleAirPortBrcm43224` | `e1178a42de00f1b020bfba44a8d0ff8c4f6b15d8813d7aa1601f1a6785735561` |
| `kexts-all/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4331.kext/Contents/MacOS/AirPortBrcm4331` | `0b2b245bc7baa18abde7080c087298e1421d458b96a5cd0b7551e9e129dc5a06` |
| `kexts-all/IO80211Family.kext/Contents/PlugIns/AirPortBrcm4360.kext/Contents/MacOS/AirPortBrcm4360` | `38a271e6710c56fa9cb7eac5f38192ce5b20c78db5eef45a7346cd031f7d37ba` |
| `kexts/IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext/Contents/Resources/20702_821F.dfu` | `2231c1b4481235bdd81decc9dceeb9825097b6c9a3b503934562d26abbb07f03` |
| `kexts/AppleHDA.kext/Contents/Resources/layout85.xml.zlib` | `c561599235da3d3396fa533159ab8db5b3ab446b9433b8ab6c3a1abff451f66c` |
| `applehda/layout85.xml` | `9c2133861de74b4e35fa332190ad34856a2ab676a1d1e0c82a5ad5d262f4bafa` |

逐文件哈希以 `macos-only/SHA256SUMS` 为准。本机 `pci14e4,4353` 由 `AirPortBrcm4331.kext` 匹配；
`AppleAirPortBrcm43224.kext` 的 `IONameMatch` 不含 4353，是其它芯片的驱动，只作研究留档。

## 校验记录

- 目标机原始 dump 的 `SHA256SUMS`：**5,017 / 5,017 通过**。
- 经 tar.gz 传回本地后，解包目录的 `SHA256SUMS`：**5,017 / 5,017 通过**；
  文件数 5,019（其中 `README.md` 与 `SHA256SUMS` 自身不在哈希表内），符号链接 0。
- 通用研究副本 `firmware/unassigned/macos-10.8.5/`：**4,347 / 4,347 通过**，符号链接 0。
- EFI 分区按脚本先只读挂载（失败才退回读写）后复制；dump 结束后已卸载。

## 怎么用

- **Wi-Fi**：不需要复制任何 macOS 文件。本机当前是 `wl`（broadcom-wl-dkms，chwd 选择）；
  检查：
  ```bash
  lspci -nnk -d 14e4:4353
  iw dev
  nmcli device wifi list
  dkms status
  ```
  不要无测试地删除 `01-chwd-net-blacklist.conf` 或切换到 `brcmsmac`；
  关联/切换的注意事项见 [`../compatibility.md`](../compatibility.md) §2.1。
- **蓝牙**：先用 `btusb`；不要使用 `.dfu`。只有当 `dmesg` 明确请求
  `BCM20702A1-05ac-821f.hcd` 时才补 `broadcom-bt-firmware`（AUR）。
- **音频**：主线 `snd-hda-codec-cs420x`；`layout85.xml`/`Platforms.xml` 只作参考，不要放进
  `/lib/firmware`。
- **摄像头**：`uvcvideo`；不要装 facetimehd。
- **EFI/SMC/雷电/SSD/电池**：都只备份，不加载、不刷写；保留即可。

## 没有取到 / 不可得

- **SMC 独立固件**：封装在 EFI capsule（`Firmware.scap`）中，没有单独文件。
- **Boot ROM 本体**：在 SPI Flash 内；备份的是更新胶囊，不是当前 Boot ROM 的完整镜像。
- **Thunderbolt 1 控制器固件**：系统显示 23.4，磁盘上无文件。
- **SSD 控制器固件**：Samsung SATA SSD 的固件在控制器/盘内，用户态不可提取。
- **电池电量计固件 406**：在 `bq20z451` 芯片内，无文件。
- **摄像头固件**：UVC 设备内部，无文件。
- **蓝牙运行时补丁固件**：macOS 只提供 `.dfu`；Linux `.hcd` 不在 macOS 中。
- **Wi-Fi 内嵌固件单独抽出**：本机 BCM43224 的固件在 macOS 侧内嵌于 `AirPortBrcm4331` kext
  二进制中（`com.apple.driver.AirPort.Brcm4331` 6.1.5 匹配 `pci14e4,4353`）；本备份保留了 kext
  本体，没有强行 carve；Linux 也不使用它。
- **T1/T2、bridgeOS**：本机没有，不适用。
- **Recovery HD 里的 BaseSystem 副本**：未单独拆；主系统的 kext 已全量备份。
- **NVRAM/SMC 键值**：不是固件；部分已由 `info/nvram.txt` 留档。

## 与其它机型固件对比

| 项目 | Air5,1（本机，2012） | Air7,2（2017） | Pro14,1（2017） | Air8,2（2019，T2） |
|---|---|---|---|---|
| macOS 采集版本 | 10.8.5 | 10.15.7 | 13.6.5 | 14.8.8 |
| Wi-Fi | BCM43224 → `wl`（chwd；`brcmsmac` 备选） | BCM4360 → `broadcom-wl` | BCM4350 → `brcmfmac` | BCM4355 → macOS apple 变体 |
| 蓝牙 | BCM20702A1 USB | BCM20702B0 USB | BCM4350 UART ROM | BCM4355 UART ROM |
| 摄像头 | **UVC** | BCM1570 + facetimehd | BCM1570 + facetimehd | T2 UVC |
| 音频 | CS4206 | CS4208 | CS8409 DKMS | T2 BCE |
| 键盘/触控板 | **USB** | **USB** | SPI applespi | T2 BCE 虚拟 USB |
| 全量备份 | 433 MB（本机全量） | 148 MB | 见各机型 | 190 MB |
