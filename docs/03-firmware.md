# 固件：结论、证据与通用提取方法

> 执行时间：2026-12-04，机型 `MacBookPro14,1`，macOS 13.7.8。
> 脚本：`scripts/macos/extract-firmware.sh`；输出：`models/macbookpro14-1/firmware/`（`manifest.tsv` + `bt-hex/`）。
>
> 2026-12-13 起加入 **T2 机型**（`MacBookAir8,2`）：T2 的结论完全不同——
> Wi-Fi 固件**必须**从 macOS 取 apple 变体。见 §3 末尾的「T2 机型」小节与
> [`docs/17-t2.md`](17-t2.md)、[`models/macbookair8-2/firmware/`](../models/macbookair8-2/firmware/README.md)。

## 1. 结论（先看这个）

| 部件 | 是否需要从 macOS 提取 | 说明 |
|---|---|---|
| Wi-Fi（BCM4350） | **不需要** | `linux-firmware` 已含 `brcmfmac4350c2-pcie.bin` |
| 蓝牙（BCM4350C0） | **不需要** | 芯片内置 ROM 即可；装了 C5 的 `.hcd` 反而坏事 |
| 摄像头（BCM1570） | **已可用** | 固件已提取校验；`facetimehd-dkms 0.7.2` 在 7.3.7 实测出图 |
| 键盘/触控板/风扇/电池 | 不需要 | 走 SMC/SPI，无固件文件 |
| 雷电/GPU/NVMe | 不需要 | 主线固件或无需固件 |

**一句话：这台机器不需要"到处找固件"——这是 2017 非 T2 机型的红利。**
网上"装 Linux 前要 extract firmware"的教程大多针对 T2 机型或老款 BCM4360，不适用于这里。

> 补充（12" / Mojave）：MacBook10,1 的 macOS 10.14.6 仍把摄像头固件放在
> `AppleCameraInterface` 二进制的 `__DATA,ISP_FIRMWARE` 段（gzip）。`extract-firmware.sh`
> 现在会自动解段；该机固件为 5.60.0（解压 1,417,220 字节，SHA256 `240ef2e9…4330`），
> 与 Pro 使用的是同一份固件（Pro 侧称 1.57.00，hash 相同），两边通用；不再视为机型专用。

## 2. 证据

### 2.1 Wi-Fi

本机 `linux-firmware 1:20261019-1` 中已存在：

```
/lib/firmware/brcm/brcmfmac4350c2-pcie.bin.zst
/lib/firmware/brcm/brcmfmac4350-pcie.bin.zst
```

`brcmfmac` 模块内建的固件名列表同时包含两者，C2 修订对应 `brcmfmac4350c2-pcie.bin`。
macOS 的 `/usr/share/firmware/wifi/` 只按新芯片（4355/4364/4377/4378/4387）分目录，没有 4350，
正说明 4350 的固件早已在 Linux 固件包中，不需要抄。

### 2.2 蓝牙

- `system_profiler SPBluetoothDataType` 显示 `Chipset: BCM_4350`、`Transport: UART`、`Firmware Version: v134 c5628`。
- macOS 提供的是 `BCM4350-MiniDriver-uart.hex` 与 `BCM4350-Updater.hex`（Apple 的升级格式，不是 Linux 的 `.hcd`）。
- 实际 Linux 侧只需要内核 `8250_dw` + `hci_uart`，芯片用 ROM 跑 115200 波特率即可；
  C5 修订的 `BCM-0a5c-6412.hcd` 打上去会返回 `Patch command fc4c failed (-16)`，蓝牙直接失联。

提取到的两个 `.hex` 仅作参考备份（sha256 已记录），**不要**转换成 `.hcd` 使用：

| 文件 | SHA256 |
|---|---|
| `BCM4350-MiniDriver-uart.hex` | `e8a603335f39af16786b08ec64c0804b3e58c266ae0627301e64b8262a3fd1cd` |
| `BCM4350-Updater.hex` | `76d0d847e0261b2b1f9095d9885bf27dd6ea6ebe39291c186002b6e02a35c3c2` |

### 2.3 摄像头

- `ioreg` 显示 `pci14e4,1570`，macOS 用 `com.apple.driver.AppleCameraInterface`（类 `AppleCamIn`）。
- `AppleCameraInterface.kext` 在 macOS 13 只有 `Info.plist` + `version.plist` + 代码签名（约 12 KB），
  **没有** `Contents/MacOS` 或 `Contents/Resources/firmware.bin`——驱动被收进了 `KernelCollections`。
- 因此 `/System/Library/Extensions` 里没有可提取的摄像头固件；**但固件仍在
  `SystemKernelExtensions.kc` 内嵌的 `AppleCameraInterface` 二进制里**（见下）。
- 已从 macOS 10.14.6 的 `AppleCameraInterface` 的 `__DATA,ISP_FIRMWARE`
  段提取 **1.57.00** 固件，SHA256 `240ef2e9…4330`，存放于
  `models/macbookpro14-1/firmware/facetimehd/firmware.bin`。
  13" 上实测：1.43.00 会报 `Sensor is null after hNVStorage Validate` 并黑屏；
  1.57.00 不再报该错误。
- 驱动为树外 DKMS `facetimehd-dkms 0.7.2`；已在 MacBookPro14,1 + `linux-cachyos 7.3.7`
  上编译、加载并采集成功（`/dev/video0`，1280×720 JPEG）。
- macOS 10.14（Mojave）及更老的系统仍可在 `AppleCameraInterface` 的
  `__DATA,ISP_FIRMWARE` 段里找到 gzip 固件；`extract-firmware.sh` 会自动解段。
  12" 的 5.60.0 就是这样在 2026-12-06 复核的（hash 与仓库文件一致）。
- **macOS 13 的 KC 仍带着同一份固件**：2026-12-15 在 MacBookPro14,1 第二台
  （macOS 13.6.5）的 `SystemKernelExtensions.kc` 中，`AppleCameraInterface 7.13.0` 的
  `__DATA,ISP_FIRMWARE` 段解压后仍是 1,417,220 字节、SHA256 `240ef2e9…4330`，
  与 10.14.6 / 5.60.0 完全相同。`extract-firmware.sh` 目前还不自动解析 KC，
  这条路径值得补进脚本；KC 本身已保存在该机的 `firmware/macos-only/macos-13.6.5/`。
- 安装：`sudo ./scripts/cachyos/install-facetimehd.sh`。内核升级后 DKMS 会重编，
  失败时先看 `dkms status`。

## 3. 通用提取方法（换别的 Intel Mac 时）

`extract-firmware.sh` 的设计是"先判断需不需要，再决定抄不抄"，核心逻辑：

1. **读 PCI ID**：`ioreg -r -c IOPCIDevice` 找 `pci14e4,xxxx`，映射到 `brcmfmac*-pcie.bin`。
2. **读蓝牙 Chipset**：`system_profiler SPBluetoothDataType` → `BCM_4350` 之类。
3. **摄像头**：`14e4:1570` → 找 `AppleCameraInterface.kext` 里的 `firmware.bin`（老系统才有）。
4. **T2 判断**：`system_profiler SPiBridgeDataType` 里有 "Apple T2"，或 PCI 上有 `106b:1801/1802/1803`，
   就按 T2 分支处理（macOS 12+ 的 `ioreg -l` 里已经搜不到 "AppleT2"，别用旧写法）。
   T2 分支会：Wi-Fi 只报 apple 变体的名字、蓝牙直接记"不需要"、摄像头记 UVC、并提示走 t2linux/CachyOS。
5. **写 manifest**：每个组件给出 `yes/ref/none`，附 sha256，避免"抄了一堆没用的"。

对其它机型的预期：

| 机型 | 可能需要抄的东西 |
|---|---|
| MacBookPro11,1/11,2/11,3（2013–2014） | 摄像头 `firmware.bin`（老 kext 里有）；Wi-Fi BCM4360 → `broadcom-wl-dkms` |
| MacBookPro11,4/11,5 与 12,1（2015） | 摄像头 `firmware.bin`（老 kext 里有）；Wi-Fi 是 BCM43602 → `brcmfmac`；**11,5/12,1 实测免 NVRAM**（11,4 同芯片未测），13,2 仍需板级 NVRAM |
| MacBookAir7,x（2015/2017） | 摄像头 `firmware.bin`（老 kext 里有）；Wi-Fi 也是 BCM4360 → `broadcom-wl-dkms`；音频 CS4208（HDA 子系统 8086:7270）需留意 MBA7,2 quirk。全量备份时 `Firmware.scap` 在 `/usr/standalone/i386/`，不在 ESP |
| MacBookAir5,x（2012） | 不需要从 macOS 抄：Wi-Fi BCM43224（`14e4:4353`）；CachyOS/chwd 实测选 `broadcom-wl-dkms`/`wl`（主线 `bcma`+`brcmsmac` + `bcm43xx-0.fw` 是备选但被 chwd 黑名单禁用）；蓝牙 BCM20702 USB 走 `btusb`；摄像头 UVC。全量备份用 `dump-all-firmware-legacy.sh --all-kexts` |
| MacBookPro13,x/14,x（2016–2017） | 基本不需要；13,2/13,3 的 BCM43602 需要板级 NVRAM（不是固件）；Touch Bar 机型要保住 ESP 上的 iBridge 固件 |
| MacBookPro12,1（2015 13" Retina，A1502） | 摄像头同 14,1（BCM1570，旧 kext 里仍含 ISP 固件）；Wi-Fi 实测**免 NVRAM**（5GHz 可用）；键盘是 USB bcm5974；音频 CS4208 woofer 已知未解决；蓝牙温重启 reset 超时需 `apple-bt-recover`；全量备份要包含 SystemKC、完整 Extensions 与预装外设固件 |
| T2 机型（15,x+ / Air8,x+ / mini8,x+） | **必须**：`/usr/share/firmware/wifi/C-<chip>__s-*` 里的 apple 变体（固件+监管+TxCap+NVRAM）；蓝牙视芯片；其余走 `t2bce`。用 `dump-all-firmware.sh` |

### 13,2 / 2016 13" Touch Bar（2026-12-09 实测）

- **Wi-Fi BCM43602 `14e4:43ba`**：`linux-firmware` 有 `brcmfmac43602-pcie.bin`，但**缺板级 NVRAM**
  `brcmfmac43602-pcie.txt`；不装时通常只有 2.4G/弱信号/握手失败。NVRAM 不是固件，需要单独获取，
  见 `models/macbookpro13-2/compatibility.md` §2.1。
- **摄像头**：不是 BCM1570，而是 iBridge `05ac:8600` 的 UVC 接口，`uvcvideo` 开箱可用；
  **不要装 facetimehd**。但 Mojave 的 `AppleCameraInterface.kext` 里仍带同款 5.60.0 ISP 固件，
  已备份到 `models/macbookpro13-2/firmware/facetimehd/firmware.bin`。
- **T1/iBridge**：Touch Bar/摄像头/ALS 挂在 T1 上；安装 Linux 时不要抹掉 Apple ESP 上的
  `EFI/APPLE`，否则 T1 可能回落 Recovery Mode。
- **全量备份**：`scripts/macos/dump-all-firmware.sh` 产出了 152 MB 的
  `models/macbookpro13-2/firmware/macos-only/`（EFI/SMC、iBridge、Wi-Fi/BT kext、AppleHDA、NFC），
  说明见 `firmware/MACOS-ONLY.md`。

### 12,1 / 2015 13" Retina（2026-12-17 采集；2026-12-18 装机复测）

本机 macOS 12.7.6 (21H1320) 的通用树（`/usr/share/firmware`、`/usr/standalone/firmware`、
`/usr/standalone/i386`、AppleHDA Resources）与既有 `firmware/unassigned/macos-12.7.6/`
**669 个文件 + 1,382 个符号链接逐项同哈希**，所以没有重复取。真正新增的是 OS 级固件/驱动容器：

- `SystemKernelExtensions.kc`（项目 12.7.6 此前只有 `MacBook10,1` 的 BootKC）；
- 完整 `/System/Library/Extensions`（5,676 文件），含不加载的 AMD `AGXFirmwareKext*`、
  其它 Wi-Fi 芯片的 `BCMWLANFirmware*_Hashstore.kext` 等；
- `/System/Library/DriverExtensions`、`/Library/Extensions`；
- 7 组 `MobileAccessoryUpdate` 预装外设固件（键盘/鼠标/触控板）；
- ESP 的 `MBP121.fd`。

结论：

- Wi-Fi **BCM43602**（`boardid 0x133 / boardrev 0x1315`）：CachyOS 7.3.9 实测**不需要板级 NVRAM**
  就连接 5GHz（Home_5G，5745MHz，400 Mbit/s）；项目 13,2（0x157/0x1108）的 NVRAM 经验
  不能当成本机必需。`no clm_blob/txcap_blob` 不影响当前使用。
- 键盘/触控板 Linux 实测是 **USB 05ac:0273，bcm5974 + hid_apple**，不是 applespi/SPI；
  `applespi` 会自动加载但不绑定。macOS ioreg 的 HSSPI 条目容易误导。
- 蓝牙 BCM20703A1 是 **USB 05ac:8290**；无 `.hcd`；温重启出现 `BCM: Reset failed (-110)`，
  新增 `apple-bt-recover`（启动/恢复时给 xHCI 端口断电）解决。
- 摄像头仍为 BCM1570；macOS 12.7.6 的 `AppleCameraInterface 7.9.1` **仍有实体二进制和
  `__DATA,ISP_FIRMWARE` 段**，解出仍是 5.60.0 / `240ef2e9…4330`；Linux 已安装 facetimehd 并抓帧。
- 音频 CS4208（SSID `106b:7b00` / layout-id 123）：440Hz 扬声器→麦回环通过；100Hz 低音弱/异常，
  woofer 仍未解决（见 [models/macbookpro12-1/compatibility.md](../models/macbookpro12-1/compatibility.md) §2.3）。
- 睡眠：本机选 **deep**；必须关闭 LID0 唤醒（否则入睡约 8s 即醒），RTC 2m6s 测试通过；
  开盖唤醒不可用，需按电源键（`SLEEP_LID_WAKE=off`）。
- 存储是 Apple SSD SM0128G，**PCIe AHCI**，不是 NVMe。
- **`/usr/standalone/firmware/t302` 在非 T2 的 macOS 12.7.6 上也存在**（本机和 MacBook10,1 实测），
  不能拿它判断 T2；`dump-all-firmware.sh` 当前用该目录置 `T2_HW=yes`，会误走 T2 分支。

同型号第二台（macOS 10.11.6，2026-12-21 入库）走老布局：没有 `/usr/share/firmware`、
`/usr/standalone/firmware`，用 `dump-all-firmware-legacy.sh --all-kexts` 取回；通用副本在
[`firmware/unassigned/macos-10.11.6/`](../firmware/unassigned/README.md)（3,802 个文件 / 0 链接，
1,986 个新哈希），机器专属备份在 `models/macbookpro12-1/firmware/macos-only/macos-10.11.6/`。
硬件 ID 与第一台一致，Linux 结论不变；该机摄像头 ISP 固件版本较旧（S2ISP-01.43.00），
**继续用项目验证过的 5.60.0**，不要替换。

全量备份说明见 [models/macbookpro12-1/firmware/MACOS-ONLY.md](../models/macbookpro12-1/firmware/MACOS-ONLY.md)。

### 11,5 / 2015 15" Retina（2026-12-18 实测）

本机 macOS 11.6 (20G165) 是项目此前没有的 **Big Sur** 来源。通用四棵树
（`/usr/share/firmware`、`/usr/standalone/firmware`、`/usr/standalone/i386`、AppleHDA Resources）
整树归档到 `firmware/unassigned/macos-11.6/`：**534 文件 + 1,020 符号链接**，
其中 161 个文件是既有仓库没有的哈希（其余 373 个与 10.8.5/12.7.6/13.6.5 同哈希，为版本树完整保留）。
OS 级容器另存 `models/macbookpro11-5/firmware/macos-only/macos-11.6/`（约 2.0 GB / 5,585 数据文件）：

- 两枚 KernelCollection（BootKC 63 MB、SystemKC 449 MB）与 `.elides`；
- 完整 `/System/Library/Extensions`（5,429 文件）、`/System/Library/DriverExtensions`、`/Library/Extensions`；
- 6 组 `MobileAccessoryUpdate` 预装外设固件（50 文件 / 14 个 `.afu`/`.bin`）；
- ESP 的 `MBP114.fd` 与 `Firmware.scap`；Wi-Fi/BT/摄像头/音频 kext 二进制；
- 本机 AppleHDA layout128 / Platforms 解压结果与相机 ISP 固件（5.60.0，同既有哈希）。

结论：

- Wi-Fi **BCM43602**（`boardid 0x152 / boardrev 0x1315`，子系统 `106b:0152`）：CachyOS 7.3.9
  实测**不需要板级 NVRAM** 就连上 5 GHz（Home_5G，5745 MHz，400 Mbit/s，约 -44 dBm）；
  `dmesg` 有 `no clm_blob/txcap_blob` 但不影响使用。不要装 `broadcom-wl`。
- 音频 **CS4208 SSID `106b:8000` / layout-id 128**；上游 `cs4208_mac_fixup_tbl` 没有 `106b:8000`，
  会落到默认 GPIO0；440 Hz 扬声器→麦回环通过，100 Hz 低音弱/异常，woofer 未解决；不要套 12 英寸驱动。
- **键盘/触控板是 USB TopCase `05ac:0274`**（`hid_apple` + `bcm5974`），不是 13,2/14,1 的 SPI/applespi；12,1 在 Linux 下也是 USB bcm5974。
- 摄像头仍为 BCM1570；macOS 11.6 的 `AppleCameraInterface 7.6.0` 仍有实体二进制和
  `__DATA,ISP_FIRMWARE` 段，解出仍是 5.60.0 / `240ef2e9…4330`（`extract-firmware.sh` 本次误判 none）；
  Linux 已安装 facetimehd 并抓帧成功。
- 蓝牙 BCM20703A1 是 USB `05ac:8290`；linux-firmware 无 `.hcd`，`20703_8290.dfu` 不是 Linux 格式；
  温重启后 btusb reset 超时，已安装 `apple-bt-recover`（端口断电 + `usbreset`）自动恢复。
- 图形：Linux 当前**只暴露 Radeon R9 M370X（`1002:6821`）**，`amdgpu` 驱动并点亮显示；
  Iris Pro 5200（`8086:0d26`）未出现在 `lspci`，iGPU/PRIME 尚未启用（Arch Wiki 11,4+ 提到
  `apple_set_os`/PRIME）。安装 Pantheon 时移除了与 `xorg-server` ABI 冲突的可选 `xf86-video-amdgpu`，
  改用 modesetting；详见 [compatibility](../models/macbookpro11-5/compatibility.md) §2.9。
- 睡眠：deep S3 RTC +120 s 实测通过；LID0 enabled 不会立刻唤醒，不需要 `lid0-wakeoff`/sleep hook。
- 存储是 APPLE SSD SM0512G，**PCIe AHCI**，不是 NVMe。
- **非 T2 的 macOS 11.6 也有 `/usr/standalone/firmware/t302`**，不能用它判断 T2；
  `dump-all-firmware.sh` 仍有此误判，且不取 KC/完整 Extensions/DriverExtensions/外设固件，
  本次用一次性扩展脚本补齐（缺口清单见 `models/macbookpro11-5/firmware/MACOS-ONLY.md`）。

全量备份说明见 [models/macbookpro11-5/firmware/MACOS-ONLY.md](../models/macbookpro11-5/firmware/MACOS-ONLY.md)。

### T2 机型（2026-12-13 实测，MacBookAir8,2 / BCM4355）

结论：**T2 是"必须抄固件"的分水岭**。`linux-firmware` 里的 `brcmfmac4355c1-pcie.bin`
在这台机器上加载不了——芯片会按板级 OTP 请求带 `apple,` 前缀的名字。

怎么知道要哪个名字（最靠谱的一步）：

```bash
ioreg -l -w0 | grep -i RequestedFiles
# 本机输出：
# RequestedFiles = ({"Firmware"="C-4355__s-C1/hawaii.trx",
#                    "TxCap"="C-4355__s-C1/hawaii-X2.txcb",
#                    "Regulatory"="C-4355__s-C1/hawaii-X2.clmb",
#                    "NVRAM"="C-4355__s-C1/P-hawaii-X2_M-YSBC_V-u__m-4.3.txt"})
```

改名规则（与 t2linux `firmware.sh` 的 `rename_firmware` 完全一致）：

```
brcmfmac<chip><rev>-pcie.apple,<platform>-<M>-<V>-<m>-<A>.<ext>
```

本机映射（已用 t2linux 的 renamer 实跑核对，sha256 见
[`models/macbookair8-2/firmware/wifi-map.tsv`](../models/macbookair8-2/firmware/wifi-map.tsv)）：

| macOS 源 | Linux 目标 |
|---|---|
| `C-4355__s-C1/hawaii.trx` | `brcmfmac4355c1-pcie.apple,hawaii.bin` |
| `C-4355__s-C1/hawaii.clmb` | `brcmfmac4355c1-pcie.apple,hawaii.clm_blob` |
| `C-4355__s-C1/hawaii.txcb` | `brcmfmac4355c1-pcie.apple,hawaii.txcap_blob` |
| `C-4355__s-C1/P-hawaii-X2_M-YSBC_V-u__m-4.3.txt` | `brcmfmac4355c1-pcie.apple,hawaii-YSBC-u-4.3.txt` |

其它 T2 结论：

- **蓝牙**：BCM4355 是 UART 老芯片，走芯片 ROM；t2linux 的 `firmware.sh` 对这类芯片直接 `continue`。
  不要抄 `.hex`，更不要造 `.hcd`。
- **摄像头**：T2 用虚拟总线暴露 UVC（`05ac:8514`），`uvcvideo` 即可；不是 BCM1570，也没有 `AppleCameraInterface.kext`。
- **音频**：没有 HDA codec（`layout-id = 0`），音频经 BCE；靠 `t2bce` 音频栈 + 机型布局，无固件可抄。
- **SSD 控制器**：`/usr/standalone/firmware/t302/` 里是 ANS2 on-flash 镜像（`bfh_ofw.t302.ofw.<vendor>_<nand>.bin` + 按固件卷号命名的 `.pak` 软链）。Linux 不用，救砖有参照。
- **雷电**：控制器固件更新载荷在 ESP 的 `EFI/APPLE/UPDATERS/MULTIUPDATER/…-C1_47.5-R0.bin`
  （所以"TB 固件不在磁盘上"这条只对老机型成立）。
- **EFI/SMC**：`Firmware.scap` 与 13,2 备份的哈希相同（同一份通用更新胶囊）。
- **bridgeOS**：T2 自身固件不在磁盘上，不可备份成可刷写镜像。

动手：

```bash
# macOS 侧全量（T2 分支会自动挑 /usr/share/firmware 与 /usr/standalone/firmware）
scp scripts/macos/dump-all-firmware.sh <user>@<host>:/tmp/
ssh -t <user>@<host> "sudo bash /tmp/dump-all-firmware.sh /tmp/mac-all-fw"

# Linux 侧部署（以 Air8,2 为例）
sudo install -m 644 brcmfmac4355c1-pcie.apple,hawaii* /lib/firmware/brcm/
sudo modprobe -r brcmfmac_wcc; sudo modprobe -r brcmfmac; sudo modprobe brcmfmac
journalctl -k --grep=brcmfmac | tail
```

### 10.8 / 10.10 / 10.11 等老系统（2026-12-16 MacBookAir5,1；2026-12-19 MacBookAir4,2；2026-12-21 MacBookPro12,1 第二台；2026-12-23 MacBookAir5,2；2026-12-24 MacBook8,1）

- 10.8.5（Mountain Lion）、10.10.5（Yosemite）与 10.11.6（El Capitan）**没有** `/usr/share/firmware` 和 `/usr/standalone/firmware`：
  Wi-Fi/蓝牙/摄像头固件内嵌在 `/System/Library/Extensions` 的 kext 里（Wi-Fi 在
  `AirPortBrcm4331` 二进制内——macOS 用它匹配 `pci14e4,4353`；蓝牙是
  `IOBluetoothUSBDFU.kext` 的 `.dfu`），
  EFI/SMC 胶囊在 `/usr/standalone/i386/Firmware.scap` 与 ESP 的 `EFI/APPLE/...`。
  这是系统世代差异，不是采集缺失。
- 本机 Wi-Fi **BCM43224 `14e4:4353`**：CachyOS 安装器/chwd 实际选择
  **`broadcom-wl-dkms`**（`wl`），并把 `brcmsmac`/`bcma`/`b43`/`ssb` 放入黑名单；
  `wlan0` 已连接 Home_5G（5 GHz）。主线 `bcma` + `brcmsmac` + `brcm/bcm43xx-0.fw`/`bcm43xx_hdr-0.fw`
  是另一条路（linux-firmware 已含），但当前没有启用。蓝牙 **BCM20702A1 USB** 走 `btusb`；
  音频 **CS4206**（layout 85）；摄像头 **UVC `05ac:8510`**；键鼠是 USB。
  **不需要从 macOS 抄固件**。
- 全量备份用 `scripts/macos/dump-all-firmware-legacy.sh --all-kexts`：默认只抄旧机型已知容器，
  `--all-kexts` 额外取整棵 `/System/Library/Extensions`、`/usr/standalone/i386`、`/Library/Extensions`。
  Air5,1 产物 **433 MB / 5,019 个普通文件**；机器档案见
  [`models/macbookair5-1/firmware/README.md`](../models/macbookair5-1/firmware/README.md)。
  2026-12-19 的 `MacBookAir4,2`（13" Mid 2011，同为 10.8.5）复测：**425 MB / 5,016 文件**，
  `kexts-all`/`standalone-i386`/`applehda` 与 Air5,1 逐文件同哈希，**没有新固件哈希**；
  其 EFI 只有通用 `Firmware.scap`（少 3 个文件），见
  [`models/macbookair4-2/firmware/README.md`](../models/macbookair4-2/firmware/README.md)。
  2026-12-23 的 `MacBookAir5,2`（13" Mid 2012，同为 10.8.5）复核：**425 MB / 5,016 文件**，
  与 Air4,2 全部非 `info/` 文件逐哈希相同，EFI 也只有通用 `Firmware.scap`，**没有新固件哈希**；
  见 [`models/macbookair5-2/firmware/README.md`](../models/macbookair5-2/firmware/README.md)。
  不含各机 EFI 的通用研究副本见
  [`firmware/unassigned/macos-10.8.5/`](../firmware/unassigned/README.md)。
- 2026-12-21 的 `MacBookPro12,1` 第二台是 **10.11.6**，同样没有这两棵树；通用副本
  [`firmware/unassigned/macos-10.11.6/`](../firmware/unassigned/README.md) 为 3,802 个文件 / 0 链接、
  1,986 个新哈希（`kexts-all` 3,558 文件内含 BCM43602 7.21.95.178、BCM20703A1 的 22 个 `.dfu`（13 个新哈希）、
  AppleHDA 274.12；摄像头 ISP 解出 S2ISP-01.43.00）。机器专属备份在
  `models/macbookpro12-1/firmware/macos-only/macos-10.11.6/`。
- 2026-12-24 的 `MacBook8,1`（2015 Early 12" Retina，Broadwell）是 **10.10.5**，同样没有这两棵树；
  通用副本 [`firmware/unassigned/macos-10.10.5/`](../firmware/unassigned/README.md) 为 3,970 个文件 / 0 链接、
  1,575 个新哈希（`kexts-all` 3,738 文件内含 `IO80211Family 7.3` / `AirPortBrcm4360 930.37.3`、
  20 个 Broadcom `.dfu`、`AppleHDA 272.18.3`、`AppleCameraInterface 5.36.0`；摄像头 ISP 解出
  S2ISP-01.40.00）。机器专属备份在 `models/macbook8-1/firmware/macos-only/macos-10.10.5/`。
  本机 Wi-Fi `14e4:43a3`（BCM4350C2）、音频 CS4208 layout 100、摄像头 BCM1570；Linux 栈沿用 9,1/10,1
  的 12 寸方案，但 NVMe 是 `03:00.0`、根端口 `00:1c.4`，睡眠修复不能直接套用 9,1/10,1 的地址。
  该机尚未安装 Linux。

```bash
# macOS 侧全量（老系统用 legacy 脚本）
scp scripts/macos/dump-all-firmware-legacy.sh <user>@<host>:/tmp/
ssh -t <user>@<host> "sudo bash /tmp/dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw"

# 本机 Linux 侧检查（CachyOS/chwd 实测用 wl；不用从 macOS 拷固件）
lspci -nnk -d 14e4:4353     # 预期 Kernel driver in use: wl
iw dev                      # wlan0
nmcli -t -f DEVICE,TYPE,STATE,CONNECTION dev  # wlan0 已连接
dkms status                 # broadcom-wl 已为当前/ LTS 内核编译
# 主线 bcm43xx 文件仍由 linux-firmware 提供，但当前被 01-chwd-net-blacklist.conf 禁用
ls -l /lib/firmware/brcm/bcm43xx-0.fw /lib/firmware/brcm/bcm43xx_hdr-0.fw
```

- 老机的 `.dfu` 不是 Linux 的 `.hcd`；BCM20702 若被内核请求 `.hcd`，再从
  `broadcom-bt-firmware`（AUR）补，不要改名用 `.dfu`。

### 在 macOS 上手动核对

```bash
# 1) 看 PCI ID
ioreg -r -c IOPCIDevice -l -w0 | grep IOName | grep 14e4

# 2) 看蓝牙芯片与传输
system_profiler SPBluetoothDataType | grep -E 'Chipset|Transport|Firmware'

# 3) 看固件目录
ls /usr/share/firmware/{wifi,bluetooth}

# 4) 看摄像头 kext 是否有实体
find /System/Library/Extensions/AppleCameraInterface.kext -type f
```

### 在 CachyOS 上核对固件是否齐

```bash
# brcmfmac 会告诉你它要哪个固件
dmesg | grep -i brcmfmac
# 直接看固件包里有没有
ls /lib/firmware/brcm/ | grep -i 4350
# 确认没有加载失败
journalctl -b | grep -i "firmware.*failed"
```

## 4. 版权与分发

`models/*/firmware/` 里的 `.hex`/`firmware.bin`/`.hcd` 是 Apple 版权固件，仅为个人设备备份保留。
这些文件已被 `.gitignore` 排除（不进 Git），换机器时用 `rsync` 拷贝对应机型目录。

## 5. 附：本次产物

```
models/macbookpro14-1/firmware/
├── manifest.tsv          逐组件结论（component/status/linux_target/sha256/note）
├── README.md             脚本生成的摘要
├── bt-hex/
│   ├── BCM4350-MiniDriver-uart.hex   20 KB
│   └── BCM4350-Updater.hex           177 KB
└── facetimehd/
    ├── firmware.bin      1.4 MB（从 macOS 10.14.6 kext 提取，SHA256 已校验；13.6.5 KC 内同哈希）
    └── README.md         来源、哈希、使用方式
```
