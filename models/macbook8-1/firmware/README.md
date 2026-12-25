# MacBook8,1 固件结论

采集：2026-12-24（目标机本地时间 2026-12-25 01:39 NZDT），先由目标机本地
「Intel Mac 机型适配实用工具 1.0.3」生成采集包，随后经 SSH 用 `collect.sh` /
`dump-all-firmware-legacy.sh --all-kexts` 补采。目标机 macOS 10.10.5 (14F2511)，
Boot ROM `MB81.0174.B00`，SMC `2.25f87`，非 T2。

| 部件 | 结论 |
|---|---|
| Wi-Fi | `14e4:43a3`，BCM4350C2；Linux 用 `brcmfmac` + `linux-firmware` 的 `brcmfmac4350c2-pcie.bin`，**不需要从 macOS 提取**。macOS 是 `AirPortBrcm4360 930.37.3`，Broadcom `7.15.166.24.3`；本机 macOS 当前已连 `Home_5G` 5 GHz 149，但 Linux 下 CLM/信道仍需实测 |
| 蓝牙 | BCM4350C1，UART，macOS 固件 `v82 c5384`；芯片内置 ROM，**不需要 `.hcd`**。`IOBluetoothUSBDFU.kext` 里有 20 个 Broadcom `.dfu`，只作研究，不能当 Linux 固件。Linux 沿用 `macbook12-bluetooth-driver`（hci_bcm 补丁） |
| 摄像头 | `14e4:1570`，BCM1570，`facetimehd`。macOS 10.10.5 的 `AppleCameraInterface 5.36.0` 解出 **S2ISP-01.40.00**（1,421,316 字节，SHA256 `504fcf1565bf10d61b31a12511226ae51991fb55d480f82de202a2f7ee9c966e`），较旧，**只作研究**；装机使用项目已验证的 5.60.0（`S2ISP-01.57.00`，1,417,220 字节，`240ef2e9…4330`） |
| 音频 | CS4208，AppleHDA layout-id **100**，无独立固件；Linux 耳机/麦克风走主线 `snd_hda_codec_cs420x`，内置扬声器需 `macbook12-audio-driver` |
| 风扇 | 无风扇，不装 mbpfan |
| T2 / T1 | 无 / 无，标准驱动栈 |

## 全量归档结论

按 AGENTS.md 第 0 条用 `scripts/macos/dump-all-firmware-legacy.sh --all-kexts` 做了全量 dump：

- 目标机全量 **4,639 个文件**（含 `README.md` / `manifest.tsv` / `SHA256SUMS`）；`SHA256SUMS`
  覆盖 4,638 个文件，源机与本地均校验通过；
- 4,638 个文件（不含 `SHA256SUMS`）有 2,864 个唯一 SHA256，其中 **1,613 个哈希是仓库此前
  没有的**（2,246 个文件命中新哈希）；
- 老布局：**没有** `/usr/share/firmware` 与 `/usr/standalone/firmware`；Wi-Fi/蓝牙/摄像头固件
  内嵌在 `/System/Library/Extensions`，EFI/SMC 胶囊在 `/usr/standalone/i386` 与 ESP。
  版本特征：`IO80211Family 7.3`（`AirPortBrcm4360 930.37.3`）、`IOBluetoothFamily 4.3.6f4`、
  `AppleHDA 272.18.3`、`AppleCameraInterface 5.36.0`、`AppleSMC 3.1.9`。

通用研究副本在 [`firmware/unassigned/macos-10.10.5/`](../../../firmware/unassigned/README.md)：
`kexts-all`（3,738 文件）+ `standalone-i386`（14）+ `applehda-resources`（126）+ `applehda`（92），
共 **3,970 个文件 / 0 个符号链接 / 514,522,599 字节**；相对既有六份归档贡献 **1,575 个新哈希**
（2,007 个文件命中新哈希；其中 `kexts-all` 1,990、`standalone-i386` 1、`applehda` 5、
`applehda-resources` 11）。本机专属的 EFI、`info/`、选定的 `kexts/`、`found/`、`kexts-local/`
和摄像头旧固件留在 `macos-only/macos-10.10.5/`（已 gitignore），不要当通用材料使用。

**EFI 完整镜像取不到**：NVRAM 的 `efi-apple-recovery` 仍引用
`\EFI\APPLE\FIRMWARE\MB81_0174_B00_LOCKED.fd`，但 ESP 上只有
`EFI/APPLE/EXTENSIONS/Firmware.scap`（通用哈希 `ee783355…`）与启动日志，`MB81_…fd` 不在磁盘。
不要格式化或改写 Apple ESP。`/Library/Extensions` 还带有一个与本机硬件无关的第三方
`SoftRAID.kext`，已随全量归档保留。

## 导入现有安装器

- 摄像头：`scripts/cachyos/install-facetimehd.sh` 按 `model.conf` 的 `CAMERA_FIRMWARE`
  读取 `firmware/facetimehd/firmware.bin`（本目录是项目已验证的 5.60.0）；
- 非 T2 Wi-Fi / 蓝牙由 `linux-firmware`、内核驱动与 `macbook12-bluetooth-driver` 处理，
  本目录不搬运；
- `firmware.bin` 与 `macos-only/` 为 Apple 版权材料，仅限本机使用，已 gitignore。

## 采集时修掉的脚本问题

`dump-all-firmware-legacy.sh` 原先把所有摄像头都记为“USB UVC、固件在设备内、磁盘上没有”。
本机是 BCM1570（PCI `14e4:1570`），ISP 固件实际嵌在 `AppleCameraInterface.kext` 的
`__DATA,ISP_FIRMWARE` 段。已改为按 ioreg 的 `AppleCamIn` 判断 BCM1570，并在 manifest/README
里指向 `AppleCameraInterface`；Mach-O 段解析仍由采集工具或 `extract-firmware.sh` 负责。
