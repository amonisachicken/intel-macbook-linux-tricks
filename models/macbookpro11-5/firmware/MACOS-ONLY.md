# macOS 专用固件全量备份 — MacBookPro11,5（macOS 11.6）

> 采集：2026-12-18，`mb-pro-03.local`；`MacBookPro11,5`（2015 Mid 15"，A1398），
> macOS 11.6 (20G165)，System Firmware 427.140.8.0.0，SMC 2.30f2。
> 存放：
> - `firmware/macos-only/macos-11.6/`：模型专属 OS 容器（已 gitignore，仅本机；约 2.0 GB / 5,585 个数据文件）；
> - `firmware/unassigned/macos-11.6/`：通用四棵树（已 gitignore，仅本机；152 MB / 534 文件 + 1,020 链接）。
> 本文件是**差量说明**；逐文件哈希见两处各自的 `SHA256SUMS`，完整说明见
> macos-only/macos-11.6/README.md 与
> [`firmware/unassigned/README.md`](../../../firmware/unassigned/README.md)。

## 这次为什么超出普通差量

用户要求取回**机上携带、本项目此前未采集的全部固件**，不论是否与这台机器的硬件有关、
是否能在 Linux 下使用。本机是项目第一个 macOS 11.6 (Big Sur) 来源，因此：

- 通用四棵树与项目已有的 10.8.5 / 12.7.6 / 13.6.5 **不是同一 OS 版本**，
  按版本归档到 `firmware/unassigned/macos-11.6/`；其中 161 个文件在既有仓库找不到同哈希
  （share-firmware 136、standalone 19、standalone-i386 3、applehda-resources 3），
  其余 373 个与既有版本同哈希，为保持版本树完整仍整树保留；
- macOS 11.6 的部分驱动/固件容器不在上述目录里，而在 `KernelCollections` 与独立的
  `/System/Library/Extensions` kext（例如 `AGXFirmwareKext*`、`AppleBCMWLANFirmware*`、
  `IOBluetoothFamily` 的 DFU 资源）中，所以本次把两棵 KernelCollection、完整 Extensions、
  DriverExtensions、`/Library/Extensions` 都取了回来；
- 另外发现 6 组预装 MobileAccessoryUpdate 固件资产（键盘/鼠标/触控板），也一并保存；
- 通用树中的非 T2 机器也有 `t302` 目录，**不能**用它判断 T2；本机实际无 T2/T1。

## 内容（`firmware/macos-only/macos-11.6/`）

| 路径 | 规模 | 说明 | Linux 是否使用 |
|---|---:|---|---|
| `efi/APPLE/FIRMWARE/MBP114.fd` | 8.4 MB | 本机当前 EFI 完整镜像；Model `MBP114` | 否；回滚/研究 |
| `efi/APPLE/EXTENSIONS/Firmware.scap` | 15.7 MB | EFI/SMC 更新胶囊；SHA256 `ee7833…c039`，与既有 12.7.6/10.8.5 备份同哈希 | 否；Linux 不刷 |
| `kernelcollections/BootKernelExtensions.kc` | 63 MB | 含 `AirPort.BrcmNIC 14.0` 等；SHA256 `cbc6fa…f763` | 否；kext/固件容器 |
| `kernelcollections/SystemKernelExtensions.kc` | 449 MB | **新增**；含本机摄像头/音频/蓝牙等驱动二进制；SHA256 `b5e128…3b79` | 否；kext/固件容器 |
| `kernelcollections/*.kc.elides` | 169 B ×2 | KC 的 elides 元数据；两枚同哈希 `572652…85ec` | 否 |
| `extensions/` | 1.5 GB / 5,429 文件 | **新增**：`/System/Library/Extensions` 全量。含本机不用的 AMD/NVIDIA GPU 固件容器、`AGXFirmwareKext*`、其它 Wi-Fi/BT 芯片的 `BCMWLANFirmware*`、DirectX/Thunderbolt/Intel 驱动等 | 否；研究与回滚 |
| `driverextensions/` | 2.5 MB / 44 文件 | **新增**：`/System/Library/DriverExtensions` 全量（DriverKit dext） | 否 |
| `library-extensions/` | 2.2 MB / 21 文件 | **新增**：`/Library/Extensions`（AppleMobileDevice 等第三方 kext） | 否 |
| `kexts/` | 14 MB / 5 文件 | `AirPortBrcmNIC`（14.0，固件内嵌）、`IOBluetoothFamily`、`BroadcomBluetooth20703USBTransport`、`AppleCameraInterface`（7.6.0）、`AppleHDA`（283.15） | 否；Linux 用主线驱动 |
| `mobile-accessory-firmware/` | 1.0 MB / 50 文件 | **新增**：6 组 `com_apple_MobileAsset_MobileAccessoryUpdate_*` 资产；含 14 个 `.afu`/`.bin` 固件（键盘/鼠标/触控板；含本机不用的外设） | 否；Mac 外设固件 |
| `applehda/layout128.xml`、`Platforms.xml` | 616 KB | 本机 CS4208 SSID `106b:8000` / layout-id 128 的 AppleHDA 配置解压结果 | 仅排障参考 |
| `camera/ISP-firmware.bin` | 1.4 MB | 从 `AppleCameraInterface 7.6.0` 的 `__DATA,ISP_FIRMWARE` 解出；SHA256 `240ef2e9…4330`，与仓库既有 1.57.00 相同 | 是（facetimehd） |
| `info/` | 2.1 MB / 27 文件 | `kmutil inspect` + system_profiler/ioreg/kextstat/nvram/pmset 等快照；含序列号/MAC，仅本机 | 研究 |

## 通用树（`firmware/unassigned/macos-11.6/`）

| 路径 | 文件 / 链接 | 字节 | 说明 |
|---|---:|---:|---|
| `share-firmware/` | 349 / 914 | 31,622,293 | `/usr/share/firmware`：wifi（5 个芯片目录：C-4355/C-4364 B2/B3/C-4377/C-4378）、multitouch 104 项、hidfw 3 项、isp 空 |
| `standalone/` | 77 / 106 | 91,492,055 | `/usr/standalone/firmware`：T2 专用 S4E/SLAM/t302、iBridge1_1（旧 T1）、nfrestore、MCDP29XX、FUD（含 AMD GPU payload）、`USB-C_HPM,11.bin` |
| `standalone-i386/` | 17 / 0 | 28,776,643 | `/usr/standalone/i386`：Firmware.scap、boot.efi、apfs.efi/apfs_aligned.efi、EfiLoginUI 等 |
| `applehda-resources/` | 91 / 0 | 456,150 | AppleHDA 283.15 的全部 layout/Platforms 与本地化资源 |

合计 **534 个普通文件、1,020 个符号链接、152,347,141 字节**；其中 161 个文件是此前仓库
没有的新哈希（见上）。

## 本次新增（此前仓库没有同哈希内容）

| 范围 | 新增条目 | 说明 |
|---|---:|---|
| 通用树 | 161 | share-firmware 136 / standalone 19 / standalone-i386 3 / applehda-resources 3 |
| 模型专属 | 3,322 | 两枚 KC + elides 4、Extensions 3,232、DriverExtensions 44、Library Extensions 5、MobileAccessory 18、kexts 5、efi 1、info 12、applehda 1 |
| **合计** | **3,483 个条目 / 去重 2,955 个 SHA256（约 1.89 GB）** | 其余为同一快照内的重复副本或版本树完整性所需的同哈希文件 |

几个代表性的新增固件/容器：

- `t302/bfh_ofw.t302.ofw.hynix_tlc_3d_g4_4p_512gb.bin`（本机 512 GB SM0512G 对应的 T302 固件镜像；Linux 不用，救砖参考）；
- `SLAM/SLAM.sefw`；
- `FUD/GPUFirmwareUpdater/AMDFirmware/Payloads/*.sb`（AMD GPU 更新载荷）；
- `USB-C_HPM,11.bin`；
- `nfrestore/firmware/fw/SN100V_…bin`、`SN200V_…bin`、`JCOP-11.04-015.1-*.bin`；
- `share-firmware/wifi/C-4364__s-B2|B3`、`C-4378__s-B1` 的新版本文件与 PlatformConfig；
- 两棵 KC、完整 Extensions（含 `AGXFirmwareKext*` 与其它 Wi-Fi/BT 芯片 Hashstore）；
- 6 组 MobileAccessoryUpdate（KeyboardFirmware_5 / ExternalKeyboardFirmware / MouseFirmware_1 / TrackpadFirmware_1_2 / _3 / _6）。

## 关键哈希

| 文件 | SHA256 |
|---|---|
| `efi/APPLE/FIRMWARE/MBP114.fd` | `0daf6c7efd382e29f4a9d37e7f322792415e542dd2d51f981927b81b4efc2a37` |
| `efi/APPLE/EXTENSIONS/Firmware.scap` | `ee783355cc1387e1135f375af71d3dc3343e43ef82d211e1d9cb8f17888bc039`（同既有 MacBook10,1 等） |
| `kernelcollections/BootKernelExtensions.kc` | `cbc6fa79bc0b11fcfa141afdabd005f453c5a02380922bfd725e28caa494f763` |
| `kernelcollections/SystemKernelExtensions.kc` | `b5e128979f43dcc28ef583cb8d45effa4b86d37263a8d16fdb53f34702903b79` |
| `kernelcollections/*.kc.elides` | `572652b41ef37439b2b852e8669ef13d45d9a74db62b463e3c577507e15c85ec`（两枚同哈希） |
| `camera/ISP-firmware.bin` | `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`（同既有仓库） |
| `applehda/layout128.xml` | `c1a79cc56bfb5c5649bc1c728a5e5acffd6be70e551521137169abd6de919c8e` |
| `applehda/Platforms.xml` | `a1f788cb4f5cbd56ac70b8f356e2a349136c5392377a17dad8b2cecda83ed965`（同既有 12.7.6） |
| `kexts/AirPortBrcmNIC` | `4db390c99fbe7076a5126520961bf1c51d9fd5220b986fb4ce7561edea23d970` |
| `kexts/AppleCameraInterface` | `24d272703a5f5485d61ec91323ab7d750901c85b5c4e549c5b5ccbb0c80ddce2` |
| `kexts/AppleHDA` | `73e21dffab5dccbf418d8ec216bb313affd24e50ba8bb97a4b16578c1f60bad6` |
| `kexts/BroadcomBluetooth20703USBTransport` | `559bd5759a2123ccaaec667f7a03a0c88935e9e825c5b8ada48fbafcf3dc4b2b` |
| `kexts/IOBluetoothFamily` | `74885603ed34e420afc8fe7e693659ddf18235e2654c94fd2e0f8f3006888b04` |
| `extensions/.../IOBluetoothUSBDFU.kext/.../20703_8290.dfu` | `34945897c89766cd979d8521640a1db9c3491d3ce67dda57440e93ab9222ea16` |

## 没有作为文件取出的

- **SMC 固件本体**：只有 `Firmware.scap` 与更新载荷，当前 SMC 2.30f2 无法从用户态读成文件。
- **Thunderbolt 控制器固件本体**：系统报告 Thunderbolt 固件 27.1，但 ESP 没有 UPDATERS 目录，
  磁盘上没有可单独复制的 `.bin`；控制器内的当前值不可提取。
- **SSD 固件**：`APPLE SSD SM0512G`（PCIe AHCI，`144d:a801`），未发现独立固件文件/更新包。
- **BCM43602 板级 NVRAM**（`brcmfmac43602-pcie.txt`）：macOS 上不是独立文件；
  Linux 7.3.9 实测**不需要**（没有它也能连 5 GHz）。如以后出现异常再另行取得
  （见 `../../README.md` 与 `../manifest.tsv`）。
- **T2 bridgeOS**：本机没有 T2；通用树里的 T2 材料只是 11.6 固件缓存，与本机硬件无关。
- Recovery/Preboot 中的启动用 kernelcache、BaseSystem 镜像未备份：它们属于启动/恢复系统，
  不是固件；需要时另有 macOS 安装盘/Time Machine。
- NVRAM/SMC 键值在 `info/`；不是固件。
- `/System/Library/CoreServices/Firmware Updates/` 为空；`/usr/libexec/firmwarecheckers/` 是 EFI 校验器与
  `.ealf` 白名单，不是固件载荷；`AssetsV2/.../VoiceTriggerAssetsMac` 等语音/模型资产不属于固件，均未纳入。

## 校验与来源

- 通用树：**534 / 534 文件哈希、1,020 / 1,020 符号链接名字与目标**与源机一致（0 缺失、0 多余、0 不一致）。
- 模型专属：Extensions 5,429 / 5,429、DriverExtensions 44 / 44、Library Extensions 21 / 21、
  MobileAccessory 50 / 50、两枚 KC、ESP 镜像、kext 二进制均与源机逐文件 SHA256 核对；
  `info/`、`applehda/`、`camera/` 为源机数据/解出结果。
- 两处目录的 `SHA256SUMS` 可 `sha256sum -c` 复核；本目录没有保留目标机 `root:wheel` 属主
  与 macOS xattr/SCHILY.fflags（GNU tar 解包时忽略），文件内容、路径与 SHA256 已核对。
- ESP 用只读挂载，取完立即卸载；全程未写 NVRAM、未改系统文件。
- 本机没有可用 python3（未装 Command Line Tools），
  所以脚本未在 Mac 上解压 XML/解相机段；这些在 Linux 侧从已备份的二进制解出。

## 采集脚本暴露的缺口（建议下一步修）

1. `dump-all-firmware.sh` 用 `/usr/standalone/firmware/t302` 判 T2；macOS 11.6 的非 T2 机器
   （本机）也有这个目录，会误走 T2 分支。应以 `T2_MODEL` 或真实芯片检测（SPiBridge/PCI）为准。
2. `dump-all-firmware.sh` 不取 `KernelCollections`，也不取完整 `/System/Library/Extensions`；
   而 macOS 11.6 的 SystemKC 与未加载 kext 里都有固件容器。
3. 非 T2 分支不取 ESP 的 `EFI/APPLE/FIRMWARE/<model>.fd` 和整个 `EFI/APPLE`；本机有 `MBP114.fd`。
4. 不取 `/System/Library/DriverExtensions`、`/Library/Extensions` 和
   `AssetsV2/.../com_apple_MobileAsset_MobileAccessoryUpdate_*`。
5. `extract-firmware.sh` 在 macOS 11.6 上把相机判成 `none`（本机无 python3，且脚本只找
   kext 的 Resources 文件）；`AppleCameraInterface 7.6.0` 的 `__DATA,ISP_FIRMWARE` 仍在，
   能解出 `240ef2e9…`。脚本的相机分支需要补 Mach-O 段解析。
6. `dump-all-firmware.sh` 只解压 `layout54`；本机是 `layout128`，应改为按本机 layout-id 或全量解压。

## 使用限制

- Apple 版权，仅个人设备备份，不提交 Git、不再分发。
- 不要把 `MBP114.fd`、`Firmware.scap`、kext、`.afu/.dfu` 刷进或装进 Linux。
- Linux 实际结论见 [README.md](README.md)、[manifest.tsv](manifest.tsv) 与
  [`../compatibility.md`](../compatibility.md)。
