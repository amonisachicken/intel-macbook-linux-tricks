# Non-free 边界：本仓库不放什么，以及怎么自己取

本仓库发布的是**知识与可执行配置**：机型档案、排查记录、修复配方、脚本、补丁、
`systemd`/`udev`/`modprobe`/`keyd` 等配置。凡是不能自由再分发的**载荷（payload）**，
一个字节都没有进仓库。

一句话原则：**授权跟着介质走**。你从自己的 Mac / Windows 里抄出来的东西，留在你自己的机器上；
仓库只负责告诉你"要哪个文件、放在哪、哈希对不对、为什么需要它"。

---

## 1. 被排除的内容（实测体积来自源仓库）

| 类别 | 具体内容 | 源体积 | 为什么不能发 | 你自己怎么取 |
|---|---|---:|---|---|
| Apple 固件全量转储 | `models/<机型>/firmware/macos-only/`（kext、EFI、`Firmware.scap`、AppleHDA layout、T1/T2 的 `t302`/`S4E`/`SLAM` 等） | 7.3 GB + 1.3 GB | Apple Inc. 版权，与"个人设备备份"之外的分发无关 | [`scripts/macos/dump-all-firmware.sh`](scripts/macos/dump-all-firmware.sh)（macOS 10.12+）/ [`dump-all-firmware-legacy.sh`](scripts/macos/dump-all-firmware-legacy.sh)（≤10.11，加 `--all-kexts`） |
| 未指派机型的通用固件树 | `firmware/unassigned/macos-{10.8.5,10.10.5,10.11.6,10.15.7,11.6,12.7.6,13.6.5}/` | 2.1 GB | 同上；且是研究材料，读者用不到别人的副本 | 同上；本仓库只发布 [`firmware/unassigned/manifest.tsv`](firmware/unassigned/manifest.tsv)（组成、文件数、字节数、结论） |
| FaceTime HD（BCM1570）S2ISP 固件 | `firmware.bin`（1.4 MB，5.60.0 / 1.57.00） | — | 内嵌在 `AppleCameraInterface.kext` 的 `__DATA,ISP_FIRMWARE` 段，Apple 版权 | [`scripts/fetch-facetimehd-firmware.sh`](scripts/fetch-facetimehd-firmware.sh) 或采集 App；已验证 SHA256 见各机型 `model.conf` 的 `CAMERA_FIRMWARE_SHA256` |
| Windows 系统字体 | 151 个（Arial / Segoe UI / 微软雅黑 / 宋体 …） | 398 MB | Microsoft 许可不允许再分发 | 自有 Windows 安装：[`scripts/capture-windows-fonts.sh`](scripts/capture-windows-fonts.sh)，清单 [`cache/windows-fonts/manifest.tsv`](cache/windows-fonts/manifest.tsv) |
| macOS 原版壁纸 | 53 张（10.1–11 + NaturePatterns） | 676 MB | Apple 版权 | 自有 macOS：[`scripts/capture-wallpapers.sh`](scripts/capture-wallpapers.sh)，清单 [`cache/wallpapers/manifest.tsv`](cache/wallpapers/manifest.tsv) |
| Windows 7 小游戏 / Wine 游戏 | 8 款 Win7 游戏、PvZ、愤怒的小鸟、季节版、水果忍者 | 92 + 262 MB | Microsoft / PopCap / Rovio 版权 | 自有安装介质；做法见 [docs/09-win7games.md](docs/09-win7games.md)、[docs/14-wine-games.md](docs/14-wine-games.md) |
| Wine 主题 `Embedded.msstyles` | 1 个 `.msstyles` | 1.4 MB | Microsoft 版权 | 自有 Windows 提取；随附的 4 个 `.reg` 是自由配置，已保留——它们不绑定 Embedded，可用来导入任何你喜欢的 msstyles（见 `cache/wine-theme/README.md`） |
| 专有桌面应用 / CLI agent 整层 | 原仓库里的 `dsh-desktop` 二进制 + 源码快照 + 品牌图标、`pi` 安装器、以及它们的文档与安装脚本 | 5.4 MB | 专有产品与其品牌资产，不在"回馈开源"范围 | **整条撤下**：本仓库不含该层的任何文件、哈希或安装脚本；`bootstrap.sh` 也不再调用 |
| 第三方二进制包 | 星火商店 `spark-store` / `amber-package-manager` 的 `pkg.tar.zst` | 105 MB | 上游许可未按可再分发逐项审计 | 按 [`cache/spark-store/BUILD-NOTES.md`](cache/spark-store/BUILD-NOTES.md) 从上游重新打包 |
| GPL 编译产物 | `pantheon-bluetooth/libbluetooth.so`、`wingpanel-network/libnetwork.so{,.orig}` | 1.1 MB | 合法但没必要：发二进制等于让读者跳过源码 | 源码与补丁在 [`cache/wingpanel-network/`](cache/wingpanel-network/) 与 [`configs/pantheon/`](configs/pantheon/)，按 `desktop-pantheon.sh` 自建 |
| 自由上游归档 | WhiteSur / EasySur / Podium / Salayatana / pantheon-tweaks / nvim-lazy 的 `.tar.*` | 25 MB | 都是自由许可，但重复搬运上游产物没有价值 | [`cache/MANIFEST.md`](cache/MANIFEST.md) 有 URL + 版本 + SHA256；一条命令重建见 [`scripts/fetch-cache.sh`](scripts/fetch-cache.sh) |
| Maple Mono NF CN 字体 | 16 字重 TTF | 314 MB | SIL OFL 1.1，**可**再分发，仅因体积不入库 | 上游 GitHub release；校验表 [`cache/fonts/maple-mono/SHA256SUMS`](cache/fonts/maple-mono/SHA256SUMS) 已随仓库 |
| 硬件采集原始数据 | `models/<机型>/hardware/raw/`（`ioreg`、`dmidecode`、`ifconfig`、抓包式扫描记录） | 69 MB | 含序列号、硬件 UUID、真实 MAC 与现场 SSID（隐私，见 [PRIVACY.md](PRIVACY.md)） | 只在自己的机器上重跑 [`scripts/macos/collect.sh`](scripts/macos/collect.sh) |

**总计约 11 GB 载荷没有进入本仓库**；仓库本身约 6.5 MB。

## 2. 仍然保留在仓库里的"边界文件"

以下都是文本，不含载荷，保留是为了让"从自有介质自取"这条路可复现：

- `cache/MANIFEST.md`、`cache/checksums.sha256`、`cache/FREE-ASSETS.debian.sha256`：版本、上游 URL、SHA256；
- `cache/{windows-fonts,wallpapers,pwas}/manifest.tsv`：文件名 + 哈希的**清单**（用于校验你抄回来的东西，不含文件本体）；
- `models/<机型>/firmware/manifest.tsv`、`wifi-map.tsv`、`MACOS-ONLY.md`、`README.md`：逐部件"Linux 要不要、能不能用、放哪里"的结论；
- `models/<机型>/model.conf` 里的 `*_SHA256` 字段：装机脚本据此校验你本地放入的文件；
- `docs/07…11`、`docs/14`、`docs/18`、`docs/06`：如何注入自有字体/壁纸/游戏/第三方应用的做法；
- `scripts/**` 里读取 `cache/` 的安装脚本：缺载荷时它们会报错并提示放哪里，而不是去下载。

## 3. 装机时的载荷目录

保持目录名不变，把自有介质抄进对应位置即可（这些路径全部被 `.gitignore` 挡住，不会被提交）：

```text
cache/windows-fonts/fonts/                     # 151 个 .ttf/.ttc
cache/wallpapers/images/                       # 53 张
cache/win7games/win7games-wine-*.tar.xz
cache/wine-games/*.tar.xz
cache/wine-theme/Embedded.msstyles
cache/spark-store/*.pkg.tar.zst
cache/fonts/maple-mono/*.ttf
models/<slug>/firmware/macos-only/             # Apple 全量转储
models/<slug>/firmware/facetimehd/firmware.bin # 或让脚本从采集包提取
models/<slug>/hardware/raw/                    # 原始采集，可能含序列号
```

重建自由缓存：

```bash
./scripts/fetch-cache.sh            # 按 cache/MANIFEST.md 拉上游归档并校验
cd cache && sha256sum -c checksums.sha256
```

## 4. 如果你要 fork / 二次分发

- 请**继续不要**把上面第 1 节的任何载荷塞进 fork。要分享排查结论，就分享文档；
  要分享固件，唯一正确的对象是"从自己的设备提取"。
- 上游自由组件的许可各自生效（pantheon-tweaks GPL-3.0、Salayatana LGPL-2.1、
  EasySur-Qt GPL-3.0、WhiteSur/EasySur 见各自仓库、Maple Mono SIL OFL 1.1）；
  本仓库的 MIT 不改变它们。
- 补丁（`patches/`、`models/<机型>/**/*.patch`、`configs/pantheon/camera/*.patch`）针对的上游代码
  按各自许可执行；这些补丁本身按本仓库 MIT 发布。
