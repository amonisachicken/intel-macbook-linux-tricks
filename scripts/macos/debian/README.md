# macOS 采集脚本

这两个脚本在 Mac 上运行，通过 SSH 驱动也可以（`ssh ... "bash -s -- /tmp/out" < script.sh`）。

## collect.sh

硬件信息采集：`system_profiler`、`ioreg`、`kextstat`、`pmset`、`nvram`、`diskutil` 等，
输出 `raw/*.txt|json` + `summary.md` + tar.gz。

- 设计兼容 macOS 自带 bash 3.2；不需要 Homebrew。
- 在 OS X 10.8 上实测可用；`system_profiler -json`、`csrutil`、`diskutil apfs` 等
  较新命令在 10.8 上不存在，对应文件会是空/报错，属预期。
- 2026-12-22 在 **macOS 10.5.8**（MacBookPro5,1）上实测：JSON 输出、
  `SPCameraDataType`、`SPStorageDataType`、`SPEthernetDataType` 等要么不存在要么为空；
  `summary.md` 仍能给出 CPU/内存/机型/PCI 等关键值，详情见 `hardware.md` 的补充采集。
- 原始数据可能含序列号/UUID，`models/*/hardware/raw/` 已在 `.gitignore` 中。

## dump-all-firmware-legacy.sh

**legacy Mac 的全量固件转储**（只读，需要 root）：EFI 分区、`Firmware.scap`、
`/usr/standalone/i386`、`IO80211Family`/`IOBluetoothFamily`/`AppleHDA`/摄像头/触控板/
GPU/电源 kext、全部 HDA `layout*.xml.zlib` 解压、固件类文件兜底搜索、信息快照、
`manifest.tsv`、`SHA256SUMS`。

```bash
# 默认：只复制已知固件容器（与旧机型档案兼容）
sudo bash dump-all-firmware-legacy.sh /tmp/mac-all-fw

# 全量研究模式：连整个 /System/Library/Extensions、/usr/standalone/i386、
# /Library/Extensions 以及无关/不可用的固件容器一并取回
sudo bash dump-all-firmware-legacy.sh --all-kexts /tmp/mac-all-fw
# 产物：/tmp/mac-all-fw/ 与 /tmp/mac-all-fw.tar.gz
```

- 2026-12-16 在 MacBookAir5,1 / macOS 10.8.5 上以 `--all-kexts` 实测：
  433 MB / 5017 文件，tar.gz 约 200 MB，`SHA256SUMS` 全部通过。
- 2026-12-22 在 MacBookPro5,1 / macOS 10.5.8 上以 `--all-kexts` 实测：
  342 MB / 5224 常规文件 + 1665 符号链接（tar.gz 约 149 MB）；转储新增机型专属
  `MBP51_007E_06B_LOCKED.scap`（EFI 与 `/System/Library/CoreServices/Firmware Updates`
  各一份，同哈希），manifest 增加 `firmware-capsule:*` 与 `firmware-updates` 行。
- 10.5 没有 `shasum`，自带 OpenSSL 0.9.7 也不支持 sha256；脚本现在按
  `shasum` → `sha256sum` → `openssl` → Python `hashlib` 回退，`SHA256SUMS` 不会再为空。
  同时把电池字段解析改为大小写不敏感，并按是否存在 `IOBluetoothUSBDFU.kext` 写
  `bluetooth-firmware` 行。
- 脚本生成的 `README.md` 从本机探测 CPU/内存/GPU/Wi-Fi/蓝牙/音频 codec/摄像头/
  存储等基本信息，不再写死某一机型的结论。
- `--all-kexts` 会哈希整个 315 MB 的 kext 目录，耗时与产物都明显增加；只在
  需要“把所有东西带回去研究”时使用。

- 会尝试只读挂载 EFI；失败则退回读写挂载（仍只复制，不写 EFI）。
- 不修改 NVRAM、不刷写固件、不碰分区。
- 与源项目的 `extract-firmware.sh` 分工不同：后者回答“Linux 需不需要”，
  本脚本回答“机器上到底有什么、全部抄下来”。
- 产物是 Apple 版权固件，仅个人设备备份；不要提交到公开仓库。

## 已知差异 / 待修

- 源项目的 `extract-firmware.sh` 把 `14e4:4331` 误映射成 `brcmfmac4360`；
  本机型 `14e4:4353` 又是另一颗芯片（BCM43224），不能照抄那张表。
- 本仓库后续应补一个 `extract-firmware.sh`（legacy 版），把
  BCM43224 / BCM4322 / BCM4331 / USB 摄像头 / USB 蓝牙分别写清楚。
