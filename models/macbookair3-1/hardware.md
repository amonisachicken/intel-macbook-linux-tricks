# 硬件实测 — MacBookAir3,1

> 采集时间：2026-12-11 21:30 CST（Asia/Shanghai）
> 方式：SSH 到 `apple@mb-air-12.local`，macOS 10.8.5；
> `scripts/macos/collect.sh` 采集 + 补充 `ioreg`/`system_profiler`/`pmset`/`nvram`。
> 原始数据在 `hardware/raw/`（含序列号/UUID，已 `.gitignore`）。

## 1. 整机

| 项 | 实测值 | 备注 |
|---|---|---|
| 型号 | MacBook Air（11-inch, Late 2010） | `MacBookAir3,1` |
| CPU | Intel Core 2 Duo **U9400** @ 1.40 GHz | 2 核 / 3 MB L2 / 800 MHz FSB |
| 内存 | **2 GB**（2147483648 bytes） | 板载，最大 4 GB，不可升级 |
| 固件 | Boot ROM `MBA31.0061.B01`，SMC `1.67f4` | 与 macOS 10.8.5 配套 |
| 预装系统 | OS X 10.8.5（12F45） | 卷名 `Hackintosh HD`；该机型最高 10.13 |
| 引导 | 64-bit EFI | 无 Secure Boot |
| 序列号 | `C02G****DDQX`（已脱敏） | 完整值只在 `raw/` 与本地转储里 |

### macOS 现状

- 启动卷名为 **`Hackintosh HD`**，但 `kextstat` 没有第三方 kext，EFI 里也没有
  OpenCore/Clover/`/Extra`——**只是卷名，不是黑苹果引导**。
- 卷 40.4 GB，已用 8.2 GB，可用 29 GB；无 CoreStorage / FileVault 2 卷。
- 单用户 `apple`（admin），SSH 已启用；无 Thunderbolt、无 NVMe。
- EFI 分区只有 `EFI/APPLE/EXTENSIONS/Firmware.scap`（15 MB 级），
  没有 `EFI/OC`、`EFI/CLOVER`、`EFI/BOOT` 等第三方引导目录。

## 2. 显示与 GPU

| 项 | 值 |
|---|---|
| GPU | NVIDIA **GeForce 320M**（MCP89 / NVAC），`10de:08a2` |
| 显存 | 256 MB（共享系统内存） |
| 屏幕 | 11.6" LCD，**1366×768**，32-bit，内置 DisplayPort |
| macOS 驱动 | `NVDANV50HAL`、`NVDAResman`、`GeForce`（`kextstat` 已加载） |
| Linux 驱动 | `nouveau` + `modesetting`；**必须 `nouveau.noaccel=1` + Xorg `AccelMethod none`** |
| VBIOS | ROM Revision 3571；**不在文件系统**，无法从 macOS 用户态导出 |
| Debian 实测 | 1366×768 正常；`glamor disabled`；启动后无 GR trap；`nv_backlight` 可调 |

> 2 GB 内存 + 256 MB 共享显存意味着 GPU 会挤占系统内存；XFCE 不要开合成器/模糊，
> 浏览器限制内容进程数。
>
> **黑屏坑（已修复）**：开 glamor/3D 时，`gst-plugin-scan` 在 MCP89 上触发
> `PGRAPH` trap（`VRAM_LIMIT`），X 仍在渲染锁屏但扫描输出全黑，表现为“背光亮、屏幕黑”。
> 缺 `nouveau/nvaf_fuc084` 固件是诱因之一。修复：内核 `nouveau.noaccel=1` +
> `/etc/X11/xorg.conf.d/20-nouveau-noaccel.conf` 的 `Option "AccelMethod" "none"`。
> 代价是 3D/WebGL/VA-API 不可用，2D 走软件渲染。

## 3. 存储与分区

| 项 | macOS 时 | Debian 安装后 |
|---|---|---|
| SSD | APPLE SSD **SM128C**，128 GB，SATA，SMART Verified | 同左 |
| 分区表 | GPT | GPT |
| `sda1` / `disk0s1` | Apple ESP，**209.7 MB** | **保留未动**（Apple ESP） |
| `sda2` / `disk0s2` | Apple_HFS `Hackintosh HD`，**40.4 GB** | 保留，macOS 10.8.5 |
| `sda3` / `disk0s3` | Apple_Boot Recovery HD，650 MB | 保留 |
| `sda4` | — | **Debian ESP 512 MB**，FAT32，`/boot/efi` |
| `sda5` | — | ext4 **68.4 GB**，`/`（已用 9.0 GB） |
| `sda6` | — | swap **5.7 GB** |
| CoreStorage | 无（未加密） | — |
| FileVault | 无 CoreStorage 卷（FileVault 2 未启用；`fdesetup` 需 root，未取） | — |

> 实测 `efibootmgr`：`Boot0000 Debian`（`\EFI\Debian\shimx64.efi`，sda4）、
> `BootFFFF` fallback（`\EFI\BOOT\BOOTX64.efi`，sda4）、`Boot0080 Mac OS X`。
> Mac 的 Option 菜单能启动 Debian；**Apple ESP 未被格式化，`Firmware.scap` 仍在**。
> 只读复核：`Firmware.scap` 15,729,264 字节，SHA256
> `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`，与装机前一致。

> 实际安装路径：Calamares 要求 ESP ≥300 MB，Apple ESP 只有 209.7 MB，因此在空闲区
> 新建了 **512 MB 的 sda4** 给 Debian；**Apple ESP 保持原样**。这台 2010 Air 的固件
> 能识别并启动 sda4（`efibootmgr` 有 Debian 条目，Option 菜单能进系统），所以“第二个
> ESP”在本机是可行的——但仍建议下次先用 partman/共用 Apple ESP 作为首选，Calamares
> 只是没有这个选项。

## 4. Wi-Fi

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM43224**（macOS 报 `0x14E4, 0xD1`；PCI `14e4:4353`） |
| macOS 驱动 | `AirPort_Brcm4331`（`IO80211Family.kext` 的 `AirPortBrcm4331.kext`） |
| 固件 | macOS `Broadcom BCM43xx 1.0 (5.106.98.100.17)`；内嵌在 `AirPortBrcm4331` 二进制里 |
| 频段 | 802.11 a/b/g/n；2.4G + 5G（当前连 5G，信道 149，300 Mbps，信号 -35 dBm） |
| 国家码 | CN |
| Linux 驱动 | **`brcmsmac`**（PCIe/bcma）；不是 `brcmfmac`，也不是 `b43` |
| Linux 固件 | `brcm/bcm43xx-0.fw` + `brcm/bcm43xx_hdr-0.fw`；Debian `firmware-brcm80211` 已含 |
| Linux 接口 | **`wlp1s0b1`**（bcma 命名）；Debian 实测已连 5GHz |

> 证据：`modules.alias` 中 `14e4:4353` 匹配 `bcma`；`brcmsmac` 的支持列表包含
> BCM43224 `0x4353`；Debian trixie `firmware-brcm80211` 文件列表含上述两个 `.fw`。
> 已知风险：部分 BCM43224 在新内核上有冻结/断流报告；先测 `brcmsmac`，
> 失败再考虑 `broadcom-sta-dkms`（wl）兜底。
> Debian 实测：`wlp1s0b1` 已连 `Home_5G`，信道 149，`brcmsmac` 正常。

## 5. 蓝牙

| 项 | 值 |
|---|---|
| 芯片 | Broadcom **BCM2070B0**（`Chipset: 2070B0`，固件 v42 c848） |
| 总线 | USB：`BRCM2070 Hub`（`0a5c:4500`）下的 `Bluetooth USB Host Controller`（`05ac:821b`） |
| Linux 驱动 | `btusb`（`modules.alias` 含 `usb:v05ACp821B...`） |
| 固件 | 芯片 ROM；macOS 没有 `.hcd` 可提取，**不需要** `8250_dw`/`hci_uart` |
| 预期 | `hci0` + `bluetoothctl` 可用；配对鼠标/耳机需实测 |

## 6. 音频

| 项 | 值 |
|---|---|
| Codec | Cirrus Logic **CS4206**（HDA vendor `0x1013` device `0x4206`） |
| 控制器 | NVIDIA MCP89 HDA，`10de:0d94`（`pci10de,d94`） |
| layout-id | **99**（`AppleHDA.kext` 的 `layout99.xml`） |
| macOS 驱动 | `AppleHDAWidgetCS4206`、`AppleHDAFunctionGroupMCP89` |
| Linux 驱动 | `snd_hda_codec_cs420x`（内核原生，无需 DKMS） |
| Linux quirk | **`snd_hda_intel.model=mbp55`**（内核 quirk 表：`10de:0d94 "MacBookAir 3,1(2)" -> CS420X_MBP55`） |
| 接口 | 内置扬声器、组合耳机/外接麦克风、内置麦克风、HDMI/DP 音频 |
| Debian 实测 | `aplay -l` 已列出 `CS4206 Analog/Digital`；`model=mbp55` 已写入 modprobe，待重启测扬声器 |

> 已把 quirk 写进 `config/modprobe.d/50-macbookair3-1-audio.conf`。
> 注意：网上常见的 `model=mbp8` 是 2011 MacBookPro8,x 的；这台是 `mbp55`。

## 7. 摄像头

| 项 | 值 |
|---|---|
| 设备 | FaceTime Camera (Built-in)，USB `05ac:850a` |
| 类别 | UVC（`UVC Camera VendorID_1452 ProductID_34058`） |
| Linux 驱动 | `uvcvideo`，预期 `/dev/video0` |
| 固件 | 在摄像头设备内，磁盘上没有独立固件文件 |
| 注意 | **不要装 `facetimehd`**（那是 BCM1570 PCIe，2013+） |

## 8. 键盘 / 触控板

| 项 | 值 |
|---|---|
| 设备 | Apple Internal Keyboard / Trackpad，USB `05ac:0242` |
| Linux 触控板 | `bcm5974`（`modules.alias` 含 `05AC:0242`） |
| Linux 键盘 | `hid_apple` / `usbhid`；`fnmode` 控制 F1–F12 与媒体键 |
| 亮度键 | `nv_backlight` + `brightnessctl`（已装）；XFCE 电源管理可调 |
| 键盘背光 | SMC 控制（若本机配置了背光键盘）；Linux 侧查 `smc::kbd_backlight` LED |
| 触控板手势 | libinput：轻点、双指滚动、三指拖拽；无 Force Touch |

## 9. 电源 / 电池 / 风扇 / 睡眠

| 项 | 值 |
|---|---|
| 电池 | SMP bq20z451，**4788 mAh** 满充 / 5000 mAh 设计，**1 循环**，Condition Normal |
| 电池制造 | 2022 年（更换件）；温度约 29.8 °C |
| 充电 | 45 W MagSafe；Debian 实测 93%、健康 95.76%、AC 充电中 |
| macOS 睡眠 | `hibernatemode 3`、`standby 1`、`standbydelay 4200` |
| Linux 睡眠 | **S3 `deep`**；`mem_sleep_default=deep`；不要用 s2idle 作为默认 |
| 风扇 | `applesmc` + **mbpfan 2.4.0**；曲线 58/74/86；实测轻载 ~1994 RPM（2000–6500 RPM） |
| 亮度 | macOS `AppleBacklight`；**Linux `nv_backlight`**（nouveau），0–100 可调，实测有效 |
| 电源 | **TLP 1.8.0**：AC `performance` / BAT `schedutil`；Wi-Fi 省电关；PCIe ASPM 调优 |
| 内存 | **zram 1.3 GB**（75%，lz4，prio 100）；`vm.swappiness=100`、`page-cluster=0`；**earlyoom** 5%/2.5% |
| 软件源 | **USTC**：`trixie` + updates + security + backports，`main non-free-firmware` |

## 10. 端口与扩展

- 2 × USB 2.0、Mini DisplayPort、3.5 mm 耳机、MagSafe；11 英寸 2010 款**没有** SD 卡槽。
- 无 Thunderbolt、无以太网、无 FireWire。
- 无线：Wi-Fi + Bluetooth 2.1 + EDR。

## 11. 约束与风险（装机前必读）

1. **2 GB 内存**：这是最大瓶颈。建议 `zram` + `earlyoom`、XFCE 关合成器、Firefox ESR
   限制内容进程、避免 Electron 应用；办公优先 AbiWord/Gnumeric，LibreOffice 只装 Writer/Calc。
2. **ESP**：Apple ESP 209.7 MB 保留未动；Calamares 要求 ≥300 MB，因此实际新建了
   512 MB 的 sda4 给 Debian。不要格式化 Apple ESP（见 `compatibility.md`）。
3. **GPU 3D 弱**：`nouveau` 的 NVAC 支持偏基础；WebGL/视频硬解不要期待。
4. **BCM43224 稳定性**：`brcmsmac` 有冻结报告；先关 Wi-Fi 省电，失败再换 `wl`。
5. **电池虽新但机器老**：检查电池是否鼓包；长期插电建议偶尔放电。
6. **macOS 10.8.5 较老**：保留它用于 Recovery/固件更新；该机型最高可到 10.13。
