# MacBook9,1 固件结论

采集：2026-12-23，先来自目标机本地采集包（工具 1.0.3），随后经 SSH
（`owner@192.0.2.105`）用 `collect.sh` / `dump-all-firmware.sh` 补采。

| 部件 | 结论 |
|---|---|
| Wi-Fi | BCM4350C2，用 linux-firmware 的 `brcmfmac4350c2-pcie.bin`，无需从 macOS 提取；macOS 侧是 7.77.111.1，Linux 侧 7.35.180.133，**不要互相替换** |
| 蓝牙 | BCM4350 UART + 芯片内置 ROM，不需要 `.hcd`；macOS 固件 v134 c5628；`/usr/share/firmware/bluetooth` 里的 `.hex` 仅参考 |
| 摄像头 | BCM1570，5.60.0 固件已取，SHA256 `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`（1,417,220 字节），与项目已验证版本同哈希 |
| 音频 | CS4208（layout-id 101），无固件；Linux 用内核 `snd_hda_codec_cs420x` + `macbook12-audio-driver` |
| 风扇 | 无风扇 |
| T2 | 无 T2，标准驱动栈 |

## 全量归档结论

按 AGENTS.md 第 0 条用 `scripts/macos/dump-all-firmware.sh` 做了全量 dump（665 个普通文件、
411 个唯一哈希），与原包和仓库逐文件比对：**没有任何仓库未收录的新固件哈希**。
本机 macOS 12.7.6 的通用固件树与 `firmware/unassigned/macos-12.7.6/`
（来自 MacBook10,1 第二台，同 build 21H1320）逐文件相同，未重复保存。

本机专属快照在 `macos-only/macos-12.7.6/`（已 gitignore），说明与比对明细见该目录 README。
其中 `info/` 是硬件与驱动快照，`kexts/` 是摄像头/蓝牙驱动备份；`BootKernelExtensions.kc`
哈希与既有归档相同（`df05bb02…`），未重复存；`SystemKernelExtensions.kc`
（426 MB）未归档。

**EFI 完整镜像取不到**：本机 NVRAM 仍引用
`\EFI\APPLE\FIRMWARE\MB91.fd`，但 ESP 上只有 `EFI/APPLE/EXTENSIONS/Firmware.scap`
与 `EFI/APPLE/LOG/BOOT-1.LOG`，`MB91.fd` 已不在磁盘上。`Firmware.scap`
（`ee783355…`）是项目通用文件，早已收录。不要格式化或改写 Apple ESP。

## 导入现有安装器

- 摄像头：`scripts/cachyos/install-facetimehd.sh` 读取 `CAMERA_FIRMWARE`
  （`model.conf` 指向 `firmware/facetimehd/firmware.bin`）；
- 非 T2 Wi-Fi / 蓝牙由 `linux-firmware` 与内核驱动提供，本目录不搬运。

`firmware.bin` 为 Apple 版权材料，仅限本机使用，已 gitignore。

## 采集时修掉的脚本问题

在 macOS 12.7.6 的非 T2 机器上，`dump-all-firmware.sh` 曾有两处误判，已提交修复：

1. 用 `/usr/standalone/firmware/t302` 存在与否判断 T2（macOS 12 非 T2 也有该目录）；
2. 用 `awk '/EFI EFI/'` 解析 `diskutil list`（macOS 12 的卷名含不换行空格，匹配失败）。

`extract-firmware.sh` 在本机因未装 Command Line Tools 无法用 Python 解
`AppleCameraInterface` 的 ISP 段，故 `extract-firmware.sh` 会把 camera 记为
`none`；本机固件由采集包给出，哈希一致。
