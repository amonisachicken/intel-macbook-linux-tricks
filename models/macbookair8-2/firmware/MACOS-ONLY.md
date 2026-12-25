# macOS 专用固件全量备份（不全部适用于 Linux）

> 采集时间：2026-12-13，MacBookAir8,2，macOS 14.8.8 (23J620)，T2/iBridge `23P6068`。
> 存放：`firmware/macos-only/`（已 gitignore；解压后 190 MB，968 个文件；tar.gz 144 MB，仅本机）。
>
> 这里的绝大多数文件 Linux 永远用不到；**Linux 真正需要的只有 `share-firmware/wifi/C-4355__s-C1/`
> 里的 4 个文件**（见 `wifi-map.tsv`），其余是回滚/排障/逆向着想。
>
> 体积说明：macOS 侧 `/usr/share/firmware` 用硬链接去重（`du -sh` 只算 16 MB 的 wifi），
> `cp -R` 备份成了实体拷贝，所以本目录 wifi 是 39 MB、总共 190 MB。
>
> 生成：`scripts/macos/dump-all-firmware.sh`（root，只读复制，不改固件、不写 NVRAM）。

## 为什么有这份备份

T2 机型上"固件"分散在两个完全不同的地方：

- `/usr/share/firmware/` —— 运行时给外设芯片用的固件缓存（Wi-Fi/BT/UWB/触控板）；
- `/usr/standalone/firmware/` —— 整机固件库（T2 存储控制器、SEP、显示控制器、NFC、旧 iBridge 包）。

外加 ESP 上的 EFI 更新载荷。`extract-firmware.sh` 只回答"Linux 要不要"，本备份反过来：**全抄**。

## 目录与关键文件

| 路径 | 大小 | 说明 | Linux 为什么用/不用 |
|---|---|---|---|
| `efi/Firmware.scap` | 15.7 MB | Apple EFI/SMC 固件更新胶囊（UEFI capsule） | 不加载、不能刷；与 13,2 备份**哈希相同**（同一份通用更新胶囊 `ee783355…c039`） |
| `efi/APPLE/EXTENSIONS/Firmware.scap` | 15.7 MB | 同上（ESP 上的原件位置） | 同上 |
| `efi/APPLE/UPDATERS/MULTIUPDATER/Mac-226CB3C6A851A671-C0_16.2.0-C1_47.5-R0.bin` | 516 KB | **雷电控制器固件更新载荷**（本机 TB 固件 47.5） | 不刷；是"TB 控制器固件在哪"的实证 |
| `efi/APPLE/UPDATERS/MULTIUPDATER/MultiUpdater.efi`、`ThorUtil.efi`、`*.im4m` | 103 KB + 223 KB | EFI 固件更新器；`j140aap` = 本机板号 | 否 |
| `efi/APPLE/LOG/BOOT-1.LOG`、`BOOT-2.LOG` | 25 KB ×2 | 上次固件更新的日志 | 否（排障有用） |
| `efi/APPLE/CACHES/CAFEBEEF/` | 0 | ESP 缓存目录（空） | 否 |
| `share-firmware/wifi/` | 39 MB，685 个文件（10 个芯片目录） | 10 种芯片（C-4355…C-4388）的 `trx/clmb/txcb/txt` | **是**：本机取 `C-4355__s-C1`（平台 hawaii） |
| `share-firmware/bluetooth/` | 20 MB，96 项 | BCM4377/4378/4387/4388 的 `.bin/.ptb/.msf` + 老 UART 芯片的 `.hex/.dfu` | 否：本机 4355 是 UART+ROM；4377+ 才要 `.bin` |
| `share-firmware/multitouch/` | 304 KB，4 项 | `J132/J213/J680/J780.mtprops` | 否：都不是 j140（本机板号），Linux 用 `t2bce`+内核触控板驱动 |
| `share-firmware/wpan/` | 40 KB，10 项 | BCM4388 的 UWB/Thread 固件 | 否：本机无该射频 |
| `share-firmware/isp/`、`hidfw/` | 0 | 空目录 | 否：本机摄像头走 UVC，ISP 在 T2 侧 |
| `standalone/t302/` | 13 MB | **T2 存储控制器（ANS2）on-flash 固件**：18 个实镜像 `bfh_ofw.t302.ofw.<vendor>_<nand>_<容量>.bin` + 75 个按固件卷号命名的 `.pak` 软链 | 否；换 SSD/救砖时是唯一的对照镜像 |
| `standalone/S4E/` | 6.1 MB，99 项 | 99 个 `.pak`（T2 侧固件卷） | 否 |
| `standalone/SLAM/` | 5.3 MB | `SLAM.sefw`（与 T2 配套的安全/引导固件） | 否 |
| `standalone/PFX/` | 1.5 MB | `PFX_J180dAP.uarp`（j180 = 本机世代） | 否 |
| `standalone/MCDP29XX/` | 540 KB | 显示控制器（MCDP29xx）固件 + `versions.plist` | 否；花屏排障参考 |
| `standalone/nfrestore/` | 12 MB | NFC 控制器固件 | 否（本机无 NFC 读头用途） |
| `standalone/FUD/` | 196 KB | `MultiUpdater` + `USBCAccessoryFirmwareUpdater` | 否 |
| `standalone/iBridge1_1Customer.bundle/` | 61 MB | **T1 (x619) 全量恢复包**，给 2016/2017 Touch Bar 机型用的；本机 T2 不用 | 否（但别删，13,2 那类机器要用） |
| `kexts/AppleHDA-Resources/` | 516 KB，53 项 | macOS HDA 的 `layout*.xml.zlib` / `Platforms.xml.zlib` | 仅排障参考 |
| `t2/requested-files.txt` | 222 B | `ioreg` 里芯片实际请求的 4 个文件名 | **是**：Wi-Fi 改名的依据 |
| `info/` | 2.1 MB，19 项 | system_profiler / ioreg / kextstat / `efi-space.txt` / `df.txt` 快照 | — |
| `manifest.tsv` | 4.7 KB | 33 行（含表头）逐组件清单 | — |
| `SHA256SUMS` | 120 KB | 967 个文件的哈希（不含自身） | — |

## 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039` |
| `share-firmware/wifi/C-4355__s-C1/hawaii.trx` | `396d62da84fb2eb01264165f2740913deca1289c4341f94afc300c978f749dee` |
| `share-firmware/wifi/C-4355__s-C1/hawaii.clmb` | `bff2235a753c9c17312ad63626786f164d6d9748b6aef6fd2c00b3b157e1ad8f` |
| `share-firmware/wifi/C-4355__s-C1/hawaii.txcb` | `9d2fd0125cd4eb6a73dbc0dfdf270dbd87618645511a682640c3845a1f41118a` |
| `share-firmware/wifi/C-4355__s-C1/P-hawaii_M-YSBC_V-u__m-4.3.txt` | `45f9bc9979e3a56161a536a0bd93794ab7c145aef979669703f6a82f913923ae` |

全量哈希见 `macos-only/SHA256SUMS`。

## ESP 现状（装机相关）

采集时实测：`disk0s1` 314.6 MB，**已用 17.6 MB，可用 296 MB**（`info/efi-space.txt`）。
T2 机型可以直接把 `disk0s1` 挂到 `/boot/efi` 装 GRUB，不需要像 13,2 那样另建 4 GB ESP。

ESP 根目录实测只有 `.Spotlight-V100/`、`.Trashes/`、`EFI/`；`EFI/` 下**只有 `APPLE/`（16 MB）**，
没有 `EFI/BOOT`——**`EFI/APPLE` 不要删**，T2 的固件更新依赖它；装 Linux 时 `grub-install --removable`
会新建 `EFI/BOOT/BOOTX64.EFI`，与 `APPLE/` 并存，互不影响。
（`.Spotlight-V100` 是 macOS 挂载 FAT32 时自己写的，属于正常现象。）

> 注意：`diskutil info` 在 ESP 被别的进程占着时可能报 `Volume Free Space: 0 B`；
> 以 `df -h` / 重新 `diskutil info` 为准（本机 `df` 显示 282 MiB free）。

## 没有备份/不可得的

- **T2 bridgeOS 本体（23P6068）**：不在磁盘上，只有更新载荷；恢复只能 macOS 更新或
  Apple Configurator DFU。**这份备份不能重建 T2 固件**。
- **SEP 固件**：`standalone/S4E/` 里是加密的 `.pak`，无法当 Linux 固件用。
- **Wi-Fi 驱动的实体**：Sonoma 把 `IO80211Family` 收进 `SystemKernelExtensions.kc`（425 MB，
  非固件，未备份）；`kexts/` 里只剩 AppleHDA 资源。
- **SMC 固件**：只有 `Firmware.scap` 里的更新载荷，无独立文件。
- **SMC 键值 / NVRAM 变量**：不是固件；硬件采集里另有记录（`hardware/raw/`，gitignore）。
- **触控板 `mtprops`（j140）**：本机 `/usr/share/firmware/multitouch/` 只有别的机型，没有 j140。

## 使用限制

- 这些是 Apple 版权固件/驱动；仅为本机备份，不要再分发。
- 不能替代 macOS 安装盘；回滚仍应依赖 Time Machine / Internet Recovery。
- Linux 侧只取 `wifi-map.tsv` 里那 4 个文件，别把 macOS 的 Wi-Fi kext 或蓝牙 `.hex` 塞进 Linux。
- `share-firmware/wifi/**/*.txt` 与 `info/` 含本机 MAC / 序列号；`macos-only/` 已 gitignore，不要公开。
