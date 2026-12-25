# MacBook9,1 兼容性

> 2026-12-24 已在本机安装 CachyOS（macOS 12.7.6 保留）并完成完整 bootstrap、
> `verify.sh`、s2idle 短测与 5h55m 合盖长睡测试。硬件/固件采集见 `hardware.md`；以下“已实测”均为
> 本机 Linux 侧结果。

## 结论

| 功能 | 状态 | 说明 |
|---|---|---|
| Wi-Fi | ✅ 149 可用 | `brcmfmac` 连接 `Home_5G` 5 GHz **5745 MHz（149）**；本机是 U.S. 键盘 + 国行机身。早期 `US`/`CN`/`00` 现场测试均能扫到 5745；2026-12-24 晚已在 CN 下用 `scan flush` 复核。卡级 `revinfo`、CLM、信道表差异与本地备份见 [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md) §3.1.1 |
| 蓝牙 | ✅ 已人工验收 | BCM4350 UART；`macbook12-bluetooth-driver` DKMS 已为 7.3.9 与 6.18.68 构建；`hci0` 控制器正常，`hci_uart` 为 out-of-tree 模块；蓝牙配对/传输经用户手动验证正常（2026-12-24）。原厂 hci_bcm 的 baudrate/BCM.hcd 报错由该补丁模块规避 |
| 音频 | ✅ 已人工验收 | CS4208（layout-id 101）；`macbook12-audio-driver` 双内核 DKMS；扬声器/耳机/麦克风经用户手动试听正常（2026-12-24） |
| 摄像头 | ✅ 出图 | `facetimehd-dkms 0.7.2` + 5.60.0 固件；`/dev/video0` 848×588 YUYV 抓帧成功；suspend/shutdown no-op 补丁已应用；`facetimehd/1675_01XX.dat` 可选校准文件缺失只报 WARN |
| 键盘/触控板 | ✅ | `applespi` 已识别；keyd 已配置并启用 |
| 风扇 | — | 无风扇，不装 mbpfan |
| 睡眠 | ✅ s2idle（含长睡） | `mem_sleep_default=s2idle`；NVMe 路径禁 D3cold；brcmfmac s2idle 重载；applespi 唤醒钩子；`rtcwake -m mem -s 30` 短测通过；2026-12-24 合盖长睡 5h55m53s（电池、AC=0，98%→91%，约 359 mAh），唤醒后 verify 无 FAIL、failed=0，相机/音频/蓝牙/Wi-Fi/键盘恢复；btrfs stats 全 0 |
| T2 | — | 无 T2，标准驱动栈 |
| Thunderbolt | — | 无 Thunderbolt |
| 双系统 | ✅ | `p1` Apple ESP、`p2` macOS 12.7.6 APFS 保留；`p3` 4 GiB vfat `/boot`；`p4` 191.6 GiB btrfs `/`；Limine 第一启动项，macOS 仍在 BootOrder；2026-12-24 用户确认 macOS 12.7.6 可正常启动 |

## 最终磁盘与引导（2026-12-24）

| 分区 | 大小 | 用途 |
|---|---:|---|
| `nvme0n1p1` | 300 MiB | Apple EFI（只读保留；只有 `Firmware.scap` 与 `BOOT-1.LOG`，NVRAM 引用的 `MB91.fd` 不在磁盘） |
| `nvme0n1p2` | 37.9 GiB | macOS 12.7.6 APFS，保留 |
| `nvme0n1p3` | 4.0 GiB | vfat，卷标 `ESP2`，`/boot`（Limine）；UUID `5033-2751` |
| `nvme0n1p4` | 191.6 GiB | btrfs `/`；UUID `<uuid-redacted>`；子卷 `@ /@root /@srv /@cache /@tmp /@log /@home` |

- 安装前 `disk0s4` 是 210 GB 空 ExFAT `CACHY`；已删除该空卷并重建为 `p3` + `p4`。
- UEFI：`BootOrder: 0000,0080`，`Boot0000* Limine`、`Boot0080* Mac OS X`；Limine 顶层
  direct 条目 `default_entry: 1`，cmdline 为 `... rootflags=subvol=/@ root=UUID=773f... mem_sleep_default=s2idle`。
- Apple ESP 上缺 `MB91.fd`（NVRAM 仍引用）；不影响 Linux，但不要格式化或改写 `p1`。
- 安装器 boot 分区只保留 Apple ESP 不动，新建独立 4 GiB `/boot`；不要试图扩大原 ESP。

## 与 MacBook10,1 的关键差异

| 项目 | MacBook9,1 | MacBook10,1 |
|---|---|---|
| 世代 | Skylake（2016） | Kaby Lake（2017） |
| CPU/GPU | m3-6Y30 / HD 515 | m3-7Y32 等 / HD 615 |
| EFI | 529.120.1.0.0 | 529.140.2.0.0 |
| 音频 layout-id | 101 | 102 |

- 不要直接复用 MacBook10,1 的 macOS 侧固件结论（EFI 版本不同）。
- 12 寸的 NVMe D3cold 修复（`01:00.0` / 根端口 `00:1c.0`）和 `facetimehd` suspend/shutdown
  no-op 已在本机确认 PCI 地址一致后按同一配方启用，并在本机 s2idle/摄像头短测通过。
- CS4208 音频驱动与 `macbook12-bluetooth-driver` 沿用 12 寸驱动；双内核均已构建。
- 5h55m 合盖长睡未复现 Wi-Fi 假死；更长时控电测试可选；brcmfmac s2idle 重载钩子已安装。

## 已验收（软件侧）

- `verify.sh --model macbook9-1`：**无 FAIL**；唯一 WARN 为 `facetimehd/1675_01XX.dat`
  可选校准文件缺失（摄像头实际抓帧成功）。
- 摄像头 `/dev/video0` 848×588 YUYV 抓帧；s2idle RTC 30 秒与 5h55m 合盖长睡后再次抓帧成功。
- 合盖长睡 2026-12-24 04:40:53→10:36:46（5h55m53s，电池 98%→91%，AC=0，charge_now
  5160000→4801000 µAh，约 359 mAh）：`PM: suspend entry (s2idle)`→`exit`，唤醒后
  `verify.sh` 无 FAIL（仅可选 camera 校准 WARN）、`failed=0`、Wi-Fi 5745/音频/蓝牙/键盘恢复。
- 蓝牙 `hci0` 控制器存在；`hci_uart` 为 out-of-tree 模块；双内核 DKMS 已构建。
- CS4208 codec 枚举、out-of-tree 模块加载；双内核 DKMS 已构建。
- Wi-Fi `Home_5G` 5 GHz 149 连接；`brcmfmac` 驱动。
- 时间同步（systemd-timesyncd）最终为 synchronized；DNS 固定、无链路级 DNS。
- 2026-12-24 用户手动验收：扬声器/耳机/麦克风试听、蓝牙配对/传输、fcitx5 图形桌面输入切换正常。
  Win7/Wine 游戏、Windows/macOS 字体、壁纸、PWA。

## 仍待物理验收

1. 扬声器/耳机/麦克风实际试听（尤其唤醒后）。
2. 蓝牙配对与数据传输；控制器长时稳定性。
4. fcitx5 在图形桌面登录后的实际输入法切换（配置与 `GTK_IM_MODULE` 等已写入；系统仍保留
   ibus，若冲突可按 `docs/05-fcitx5.md` 处理）。
5. 电池阈值、触控板手势、USB-C 外接；Wi-Fi 5 GHz 长睡假死。

## 重装参考

- 保留 macOS 12.7.6 双系统；`/boot` 新建 4 GiB FAT32，根分区 btrfs，Limine。
- 安装后：`sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd`
  （`model.conf` 已含 `SLEEP_MODE="s2idle"`、`SLEEP_HOOKS="all"`、`SLEEP_WIFI_RELOAD="s2idle"`）。
- 不要装：mbpfan、Thunderbolt 睡眠 hook、CS8409（Pro 专用）。
