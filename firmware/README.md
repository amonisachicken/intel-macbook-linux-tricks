# firmware/ — 未指派机型的通用固件

本目录放**不指派给某一台 Mac** 的通用固件/研究材料，与 `models/<slug>/firmware/` 里的机器专属备份分开。

- [`unassigned/`](unassigned/README.md)：按 macOS 版本归档的通用固件树，目前有六份：
  - **macOS 11.6**：MacBookPro11,5（2015 Mid 15" Retina），首个 Big Sur 版本树；534 个文件 / 1020 个链接，其中 161 个文件为既有仓库没有的哈希；
  - **macOS 12.7.6**：MacBook10,1 第二台（i7-7Y75），`/usr/share/firmware`、
    `/usr/standalone/firmware`、`/usr/standalone/i386` 与 AppleHDA Resources，669 个文件 / 1382 个链接；
  - **macOS 13.6.5**：MacBookPro14,1 第二台，同样的四棵完整树，891 个文件 / 2291 个链接；
    含 T2 专用 S4E/t302、NFC、iBridge 与大量其它 Wi-Fi/BT 芯片固件；
  - **macOS 10.15.7**：MacBook10,1 第三台（i5-7Y54），四棵通用树按本机实际内容镜像，
    551 个文件 / 496 个链接；机器专属 EFI/kext 在 `models/macbook10-1/firmware/`；
  - **macOS 10.8.5**：MacBookAir5,1（2012 年 11" Air），老系统没有 share-firmware/standalone，
    归档的是全量 `kexts-all`（含无关 Wi-Fi/GPU/蓝牙固件）、`standalone-i386` 与 AppleHDA，
    4,347 个文件 / 0 个链接。
  - **macOS 10.11.6**：MacBookPro12,1 第二台（2026-12-21），老布局（无 share-firmware/standalone），
    全量 `kexts-all` + `standalone-i386` + AppleHDA，3,802 个文件 / 0 个链接，1,986 个新哈希；
    机器专属备份在 `models/macbookpro12-1/firmware/macos-only/macos-10.11.6/`。
- 数据目录 `unassigned/*/` 为 Apple 版权，已在 `.gitignore` 中排除，仅本机保留；
  `README.md`、`manifest.tsv`、`SHA256SUMS`、`symlinks.tsv` 随仓库。
- 只对某台机器成立的 EFI 镜像、kext、更新载荷仍放 `models/<slug>/firmware/`，不要混放到这里。
