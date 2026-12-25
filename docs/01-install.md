# 安装 CachyOS（Intel Mac）

> 目标：在 Intel Mac 上装 CachyOS，并保留可回退的能力。
> **首次装机建议先双系统**，跑 1–2 周确认 Wi-Fi/蓝牙/音频/睡眠都正常，再决定是否抹掉 macOS。
> 单系统与双系统的分区差异见 §0.3 和 §3。

## 0. 装之前

### 0.1 备份

```bash
# macOS 上
tmutil listlocalsnapshots /
# 外置硬盘做一次 Time Machine（GUI 或 tmutil）
```

另外建议：
- 用另一台机器/外置盘保留一份对应版本的 macOS 安装盘（`createinstallmedia`；Pro 是 13.7.8，12" 是 Mojave 10.14.6），或至少记住 Recovery 的进入方式（开机 `Cmd+R`）。
- 退出 iCloud / "查找我的 Mac"（本机无 T2，不存在 Activation Lock，但省得麻烦）。
- 记录 Wi-Fi 密码、SSH key、常用软件清单。

### 0.2 确认 macOS 版本

不同机型的终版不同：MacBookPro14,1 是 **13.7.8**，MacBook10,1 当前是 **10.14.6 (18G103)**。
Apple 固件/SMC 更新只能通过 macOS 完成，所以**抹盘前**确认系统已是该机型可用的最新版本。

### 0.3 检查 EFI 分区（关键）

Apple 的 EFI 分区大小随机型/机器而不同：MacBookPro14,1 第一台 **209.7 MB**、第二台 **314.6 MB**，
2017 12"（MacBook10,1）是 **314.6 MB**。双系统时先确认：

```bash
# macOS
diskutil list
sudo diskutil mount disk0s1
df -h /Volumes/EFI
```

CachyOS 当前对引导分区的要求（官方安装文档）：

| 引导器 | 要求 |
|---|---|
| **Limine**（默认） | 一个 **≥ 4096 MiB** 的 FAT32 分区挂到 `/boot`，并带 boot 标志 |
| **GRUB** | ESP **≥ 512 MiB**，挂到 `/boot/efi` |
| systemd-boot / rEFInd | 按安装器对应布局要求（通常也需要较大的 `/boot`/ESP） |

因此：

- **单系统**：直接抹盘，让安装器建 4 GB ESP + 根分区（推荐，和 Pro 一致）。
- **保留 macOS**：
  - 现有 Apple ESP（209.7 / 314.6 MB）**不够** Limine 的 4 GB，也不够 GRUB 的 512 MiB；
  - 在 macOS「磁盘工具」里缩小 APFS 容器，留出 ≥ 4 GB（建议 8 GB）空闲；
  - 在 CachyOS live 的**手动分区**里，在空闲区新建 4 GB FAT32 分区、设 boot 标志、挂 `/boot`；
  - **不要格式化 `disk0s1`**，macOS 的启动文件要留着；
  - 装完用 Option 键验证 macOS / Limine 两个入口。
- **不要试图在 macOS 下直接“扩大”原 EFI**：EFI 在 APFS 之前，Disk Utility 缩 APFS
  只会在磁盘尾部留下空闲，要扩 EFI 必须移动 APFS，风险高且非官方支持；新建 ESP 才是正路。

> 如果安装器提示 “EFI partition too small”，通常就是选错了 ESP 或没新建 4 GB 分区；
> 不要为了省事把 macOS 的 EFI 格式化。
> 所有机型 `bootstrap.sh` 默认把 `/tmp` bind 到 `/var/tmp`（`redirect-tmp.sh`），
> 装 WPS 等 4GB+ deb 时必须保留；只有显式 `--no-tmp-disk` 才用 tmpfs。

## 1. 制作启动盘

1. 从 [cachyos.org](https://cachyos.org/) 下载 ISO，校验 SHA256。
2. 写入 U 盘（≥ 8 GB，USB-C 或 A 口转接）：

   **Linux（推荐，最可靠）**
   ```bash
   sudo dd if=cachyos-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```

   **macOS**
   ```bash
   diskutil list                       # 找到 U 盘，如 /dev/disk2
   diskutil unmountDisk /dev/disk2
   sudo dd if=cachyos-*.iso of=/dev/rdisk2 bs=1m status=progress
   ```
   或使用 balenaEtcher。

> 这台机器只有 USB-C 口，需要转接器/扩展坞。若启动时看不到 U 盘，优先换 **USB 2.0** 盘或换一个转接头。

## 2. 启动

1. 完全关机（不是重启）。
2. 按住 **Option (⌥)** 开机，出现启动管理器。
3. 选 **EFI Boot**（金色/橙色图标，名字可能是 `EFI Boot`）。
4. 进入 CachyOS live 环境。

若看不到：
- 换口/换盘重试；
- 重置 NVRAM：`Cmd+Option+P+R` 听到两次启动声；
- 确认 ISO 是 UEFI 可引导的（CachyOS 是 isohybrid，正常）。

## 3. 分区方案

### 方案 A：单系统（抹掉 macOS）

安装器里选择整盘安装，自动分区即可。

- 优点：最简单，EFI 空间充裕（安装器会建 4 GB ESP）。
- 代价：macOS 与 Recovery 一起消失；以后想回 macOS 需要重装。
- 建议：**只有在你已经用双系统验证过一切之后**才选这个；Pro 最终就是单系统 Limine。

### 方案 B：双系统（推荐先这样）

1. 先在 macOS「磁盘工具」里把 APFS 容器**缩小**，留出 ≥ 80 GB 未分配空间。
   - 若开了 FileVault，先解密再缩容。
2. CachyOS 安装器选 **手动分区**（不要用 “Install alongside”，官方明确说它不可靠）：
   - `disk0s1`（Apple EFI）：**不要格式化、不要动**；它继续只给 macOS 用。
   - 在 APFS 尾部空闲区新建 **4 GB FAT32 + boot 标志**，挂到 `/boot`（Limine 用）。
   - 新建 `/`：btrfs（建议 `compress=zstd`），占满剩余空间。
   - 不建 swap 分区：用 zram。
3. 引导器：**Limine**（默认，带 `limine-snapper-sync` 快照集成）。
   安装器会写入新 ESP，并通过 `limine-entry-tool` 加 NVRAM 启动项。
   若坚持用 GRUB：新 ESP 同样要 ≥ 512 MiB，4 GB 的新 ESP 也满足。
4. 装完重启，按 **Option**，应同时看到 macOS 和 Limine/CachyOS。
   多 ESP 通常可见；若看不到，先用 `efibootmgr -v` 检查 NVRAM 里是否有 Limine 条目。

> 若安装器提示 “EFI partition too small”，通常是选了 Apple 的 `disk0s1`，或者没有新建 4 GB 分区。
> **不要**为了省事把 macOS 的 EFI 分区格式化；需要的是“新建第二个 ESP”，不是“扩原 ESP”。

> 12"（MacBook10,1）已按此完成安装：`/boot` 在 **p4**（4 GiB CACHY_EFI），
> `/` 在 **p6**（104.6 GiB btrfs），p3 为 8 GiB swap；macOS 的 p2 保留。详见
> [`models/macbook10-1/compatibility.md`](../models/macbook10-1/compatibility.md) §2.8。

## 4. 安装器选项

| 选项 | 建议 | 理由 |
|---|---|---|
| 桌面环境 | **最小/无桌面**（推荐） | Pantheon 由 `bootstrap.sh --desktop pantheon` 安装；安装器不提供 Pantheon |
| 文件系统 | **btrfs** + zstd | 快照回滚，装驱动/升级内核翻车可救 |
| 快照 | 启用 snapper（若提供） | `bootstrap.sh` 会在改动前自动打快照 |
| 引导器 | **Limine**（默认） | 快照集成；需要 4 GB 的 FAT32 `/boot` ESP |
| 交换 | zram（默认） | 8 GB 内存 + 无休眠需求 |
| Secure Boot | 不启用 | Mac 无 Secure Boot |
| 加密 | 可选 LUKS | 与 macOS 共存时注意别加密 EFI；忘密码=数据没了 |

> CachyOS 安装器没有 Pantheon 选项。选 KDE/GNOME 也能装，之后 `desktop-pantheon.sh` 会把显示管理器换成 LightDM；
> 想少装东西就选"最小安装/无桌面"。Pantheon 的安装与默认外观见 [04-pantheon.md](04-pantheon.md)。

## 5. 首次启动

1. 关机，按 **Option**，选 `CachyOS`（Limine）。
2. 若黑屏/花屏：
   - Limine 菜单按 `e` 编辑启动项，在 `linux` 行尾加 `nomodeset` 先进系统；
   - 进去后检查 `dmesg | grep -i i915`，再决定是否加 `i915.enable_psr=0`。
3. 连 Wi-Fi（`nmcli device wifi list` / 桌面托盘），确认能上网。
4. 更新系统：
   ```bash
   sudo pacman -Syu
   ```
5. 跑体检：
   ```bash
   sudo ./scripts/cachyos/verify.sh
   ```

## 6. 回到 macOS / 卸载 Linux

- **回 macOS**：开机按 Option，选 `Macintosh HD`。
- **彻底删 Linux（双系统场景）**：删掉 Linux 根分区和**新建的那个 ESP**；Apple 的 `disk0s1`
  原封未动，macOS 启动项仍在。NVRAM 里多余的 Limine 条目可用 `efibootmgr -b <num> -B`（从 Linux live）
  或重置 NVRAM 清掉。更稳妥的做法是重装 macOS（Internet Recovery：`Cmd+Option+R`）。

## 7. 常见安装问题

| 现象 | 处理 |
|---|---|
| Option 界面没有 EFI Boot | 换 USB 2.0 盘/换转接器；重置 NVRAM；确认 ISO 完整 |
| live 环境键盘/触控板不动 | 接 USB 键鼠（`applespi` 在 live 内核里通常可用，但个别 ISO 会裁模块） |
| live 环境没有 Wi-Fi | 用 USB-C 转以太网，或手机 USB 网络共享；也可先装、进系统再修 |
| 安装器找不到磁盘 | 确认 macOS 已缩容；NVMe 是标准盘，正常应能识别 |
| 装完 Limine 里没有 macOS | macOS 仍可从 Option 键启动；需要菜单项时在 `limine.conf` 加 chainload 条目 |
| 装完进 Limine 后黑屏 | `nomodeset` 先进系统，再调 `i915` 参数 |
| 装完没有 Wi-Fi | `lspci -nnk` 看 `brcmfmac` 是否绑定；`dmesg | grep brcmfmac` 看固件 |
| 装完没有声音 | 看机型：Pro 的 CS8409 需 DKMS；12" 的 CS4208 由内核原生，先查 codec 和唤醒问题（见 02 与机型 compatibility） |
| 时间差 8 小时 | `timedatectl set-local-rtc 0`（与 macOS 共存时 macOS 会用 UTC） |
| 时间回到 2024/旧日期 | 先跑 `scripts/cachyos/configure-ntp.sh`（国内 NTP）；若每次冷启动都复现，检查 RTC 电池/主板 RTC 供电 |
