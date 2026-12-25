# MacBook10,1 — MacBook (12-inch, 2017)

2017 款 12" MacBook（无风扇、无 T2、无 Thunderbolt）。同一 `MacBook10,1` 目前有三个变体：

- **第一台（m3-7Y32）**：由 **Omarchy 实机**（2026-12-05）与 **macOS Mojave 10.14.6**（2026-12-06）采集，已安装 CachyOS + Pantheon 双系统；**后续 macOS 已升级到 Ventura**（Ventura 具体版本/EFI/Wi-Fi 固件待补采）。
- **第二台（i7-7Y75）**：**macOS 12.7.6 (21H1320)** 实机（2026-12-15 采集），EFI 529.140.2.0.0；已安装 CachyOS + Pantheon（2026-12-16），待物理验收。
- **第三台（i5-7Y54）**：**macOS 10.15.7 (19H15)** 实机（2026-12-19 采集），EFI 529.140.2.0.0；**已安装 CachyOS + Pantheon 双系统**（2026-12-20），`verify.sh` 无 FAIL，s2idle 短测与摄像头出图通过；物理音频/蓝牙待验收。

## 第一台（m3-7Y32，macOS 10.14.6 采集基线；后续 Ventura）状态

- [x] 硬件已采集（`hardware.md` + `hardware/raw/` + `hardware/raw/mojave/`）
- [x] 固件已排查；摄像头 5.60.0 已从 Mojave kext 直接解出，`CAMERA_*` 已按 Pro 同款配置
- [x] `model.conf` 已填写（音频：`AUDIO_DRIVER="macbook12-audio-driver"`，扬声器用 out-of-tree 驱动）
- [x] 双系统已安装：CachyOS root 104.6 GiB btrfs（p6），`/boot` 4 GiB `CACHY_EFI`（p4），macOS APFS（p2）保留
- [x] CachyOS + Pantheon + LightDM 已装好；摄像头 `/dev/video0` 已出图（facetimehd suspend/shutdown 已打 no-op 补丁）
- [x] 内核切到 linux-cachyos 7.3.7，deckify 已移除；Limine 默认直接进内核
- [x] keyd F1/F2 亮度、F3 多任务、F4 Podium；`macbook-key-action` 已安装（之前 bootstrap 漏装，已修）
- [x] **睡眠已修复**：s2idle + 禁止 NVMe 路径 D3cold；`PM: suspend exit`、btrfs scrub 无错误，见 `compatibility.md` §2.2
- [x] 内置扬声器已出声（`macbook12-audio-driver` + WirePlumber soft-mixer）；睡眠后待复验
- [x] 睡眠/Wi-Fi/摄像头已复验；s2idle 长睡后 Wi-Fi 偶发假死，hook 已改为 s2idle 前卸载/后重载（见 `compatibility.md` §2.3）
- [ ] 5G/149 区域差异：第一、第三台（U.S. 键盘）在 CachyOS/Live 看不到 149；第二台（中文键盘）同 LiveCD 可扫；第一台升级 macOS Ventura 后仍不行。旧“12 寸机型特性”结论已作废；详见 [wifi-149-region.md](wifi-149-region.md)

## 第二台（i7-7Y75，macOS 12.7.6）

- [x] 机型/硬件概览已采集；系统与固件信息见 `hardware.md` 的“第二台”一节
- [x] 补录固件差异：取回当前 EFI 镜像 `MB101.fd`（EFI 529.140.2.0.0）、EFI 5.92 更新载荷、新版 Wi-Fi/BT/摄像头 kext 及 `BootKernelExtensions.kc`，放在 `firmware/macos-only/macos-12.7.6/`（已 gitignore）
- [x] 通用固件树（`/usr/share/firmware`、`/usr/standalone/firmware`、`/usr/standalone/i386`、AppleHDA Resources）作为研究材料整体取回，放在仓库根 `firmware/unassigned/macos-12.7.6/`
- [x] 双系统分区：Apple ESP `nvme0n1p1` 未动；APFS 缩至 159G（macOS）；新建 4G ESP `p3`（/boot）、64G btrfs `p4`（CACHY_ROOT）、6.5G swap `p5`
- [x] CachyOS（linux-cachyos 7.3.8 + lts 6.18.67）已安装；2026-12-16 执行 `bootstrap.sh --desktop pantheon --audio --power ppd --keyd`
- [x] 已配置 USTC 源、国内 NTP、全局 DNS、`/tmp` 落盘、Pantheon + LightDM、keyd、s2idle + NVMe D3cold、CS4208 扬声器 DKMS、FaceTime HD；wingpanel Wi-Fi 密码框补丁已装
- [x] 扬声器驱动自动重建：源码留存 `/opt/macbook-revived/macbook10-1/speaker/`，pacman hook 监视内核/headers/dkms 升级；内核源码走 USTC 镜像
- [x] 蓝牙 hci_bcm 修复：`macbook12-bluetooth/0.1` DKMS + 源码留存 `/opt/macbook-revived/macbook10-1/bluetooth/` + 内核更新 hook；重启后 BlueZ 控制器恢复，pacman hook 重建验证通过
- [x] `verify.sh`：无 FAIL（仅 facetimehd 的 `1675_01XX.dat` 可选校准文件缺失 WARN）；摄像头 1280×720 抓帧成功
- [ ] 物理验收：扬声器/耳机/麦克风试听、蓝牙配对/传输、s2idle 合盖睡眠、Wi-Fi 5 GHz 长测（Live 已能扫 `Home_5G`/149；安装系统实测待补）

## 第三台（i5-7Y54，macOS 10.15.7）

- [x] 机型/硬件概览已采集（`hardware.md` 的“第三台”一节；原始数据在 `hardware/raw/catalina/`）
- [x] 全量固件已取回：`firmware/macos-only/macos-10.15.7/`（原始 dump 646 个普通文件 / 496 个符号链接，约 178 MB；本地补解后归档 651 个普通文件）；通用树另镜像到 `firmware/unassigned/macos-10.15.7/`
- [x] 与仓库既有固件逐文件哈希比对：新增 50 个唯一哈希（17 个 info 快照 + 33 个固件/驱动），详见 `firmware/macos-only/macos-10.15.7/README.md`
- [x] 确认 Wi-Fi 固件 7.77.111.1、蓝牙 v127 c5602、摄像头 ISP 5.60.0、AppleHDA layout-id 102；与第一/第二台的异同已写入 `hardware.md` 与固件文档
- [x] 安装策略：保留 macOS 10.15.7；`p1`/`p2`/`p5` 未动，新建 `p3` `/boot` 4G、`p4` `/home` 200G、`p6` `/` 109.6G、`p7` swap 32.7G；Limine 默认 direct 条目
- [x] CachyOS 安装完成：`linux-cachyos` 7.3.9 + `linux-cachyos-lts` 6.18.68，Pantheon + LightDM
- [x] 硬件驱动：CS4208 扬声器、`macbook12-bluetooth`、`facetimehd` 均为双内核 DKMS，自动重建 hook 已装；`macbook12-audio-rebuild` 已为 LTS 6.18.68 构建成功
- [x] 睡眠：s2idle + NVMe D3cold + s2idle Wi-Fi 重载 hook；RTC 挂起/唤醒短测通过（`PM: suspend entry/exit (s2idle)`，`btrfs device stats` 全 0）
- [x] 桌面与配置：Pantheon/LightDM、keyd、fcitx5、Files 双击、Dock 顺序、Chromium 默认浏览器
- [x] `verify.sh` 无 FAIL（仅 `facetimehd/1675_01XX.dat` 可选校准文件缺失 WARN）；摄像头 848×588 YUYV 抓帧（YAVG 77.6）；s2idle 后摄像头、音频 codec、蓝牙/brcmfmac 仍在
- [ ] 物理验收：扬声器/耳机/麦克风试听、蓝牙配对/传输；`wlan0` 未连接；Live 下 5G 36–48 可见但 149 不可见（见 [wifi-149-region.md](wifi-149-region.md)），安装系统 5G 待用户确认
- [x] 目标部署仓库 `/var/tmp/intel-macbook-linux-tricks` 验收后删除
- [x] Limine direct 启动修复（2026-12-20 17:09–17:16）：补充 `/etc/boot/hooks/post.d/80-limine-default`，并在 `bootstrap.sh` 中安装 `install-limine-default.sh`；direct-only marker 重启与 `verify.sh` 直启项哈希检查均通过
- [x] LightDM 重复 owner 修复（2026-12-20 17:15–17:41）：macbookw 同包同配置但无 root 会话；第三台由 root SSH 在 greeter 显示时触发 AccountsService `User0` 与 greeter `user_added` 重载。最终按用户决定不保留 root SSH：`PermitRootLogin no` + 删除 root authorized_keys，改用普通用户 `owner` 的 SSH key；临时 PAM 条件已撤回。17:40 重启验证 root SSH 被拒、owner 可登录、无 root 会话/User0，无重编译

## 与 MacBookPro14,1 的差异

| 项目 | MacBook10,1 | MacBookPro14,1 |
|---|---|---|
| CPU | m3-7Y32 / i7-7Y75 / i5-7Y54（同型号三个变体） | i5-7360U |
| 音频 | CS4208，`macbook12-audio-driver`（耳机主线原生，扬声器需 out-of-tree） | CS8409 + `snd-hda-macbookpro-dkms-git` |
| 摄像头固件 | 5.60.0（Pro/12" 同款） | 同款 5.60.0（1.57.00） |
| 风扇 | 无 | mbpfan 曲线 |
| 键盘/触控板 | `applespi`（DKMS `macbook12-spi-driver` 可选） | applespi |
| 屏幕 | 2304×1440 | 2560×1600 |
| 存储 | APPLE SSD AP0256J | KIOXIA（第三方） |
| 雷电 | 无 | Thunderbolt 3 |

## 目录

| 路径 | 内容 |
|---|---|
| `model.conf` | 机型元数据（bootstrap/verify 读取） |
| `hardware.md` | 逐部件实测（第一台 Linux/macOS 两轮 + 第二台 macOS 12.7.6） |
| `wifi-149-region.md` | 2026-12-20 5G 149 跨机/区域差异复核 |
| `compatibility.md` | 兼容性、已知坑、双系统与验收 |
| `firmware/manifest.tsv` | 固件结论（Wi-Fi/BT/摄像头/音频/风扇/T2） |
| `firmware/facetimehd/firmware.bin` | 5.60.0 摄像头固件（已 gitignore） |
| `firmware/MACOS-ONLY.md` | macOS 专用固件备份说明（EFI/SMC、Wi-Fi/BT kext、AppleHDA） |
| `firmware/macos-only/macos-12.7.6/` | 第二台 i7 / macOS 12.7.6 的增量固件，含 `MB101.fd` 与新版 Wi-Fi/BT kext（已 gitignore） |
| `firmware/macos-only/macos-10.15.7/` | 第三台 i5 / macOS 10.15.7 的全量固件（原始 dump 646 文件，含 50 个新哈希；归档 651 文件；已 gitignore） |
| `config/modules-load.d/` | `8250_dw` + `hci_uart` |
| `hardware/raw/` | Omarchy 原始采集（已 gitignore） |
| `hardware/raw/mojave/` | 第一台 macOS 10.14.6 原始采集 + AppleHDA layout102（已 gitignore） |
| `hardware/raw/catalina/` | 第三台 macOS 10.15.7 原始采集（已 gitignore） |

## 注意

- 摄像头固件 5.60.0 已确认 Pro/12" 通用（Pro 侧称 1.57.00，同一 hash）。
- 内核更新后 CS4208 扬声器可能失效：`AUDIO_REBUILD_HOOK=yes` 会让所有使用 `macbook12-audio-driver` 的机型安装 pacman hook；
  hook 调用的重建器会重新执行 `dkms install --force -k <krel>`，内核源码走 USTC 镜像。第一台若没有这个 hook，重跑 bootstrap 或 `sudo ./scripts/cachyos/install-audio-rebuild-hook.sh`。
- 7.x 蓝牙控制器偶发消失：`hci_bcm` 会向固定 115200 的 BCM4350C0 内部 ROM 发 0xfc18 设置波特率，偶尔超时后 BlueZ 没有 controller。
  `BT_DRIVER=macbook12-bluetooth-driver` 会安装 DKMS `macbook12-bluetooth/0.1`（上游 wakeup 补丁 + `oper_speed=0`）；
  `BT_REBUILD_HOOK=yes` 会在内核/headers 升级后自动重建。第一台若未安装，重跑 bootstrap 或 `sudo ./scripts/cachyos/install-macbook12-bluetooth.sh`。
- 无风扇，不要套用 mbpfan 配置。
- 同型号三个变体的固件版本不同：第一台 macOS 10.14.6 采集基线（EFI 451.140.1.0.0 / Wi-Fi 7.77.61.2 / 蓝牙 v127 c5602；后续已升级 macOS Ventura，Ventura 具体版本/EFI/Wi-Fi 固件待补采），
  第二台 macOS 12.7.6（EFI 529.140.2.0.0 / Wi-Fi 7.77.111.1 / 蓝牙 v134 c5628），
  第三台 macOS 10.15.7（EFI 529.140.2.0.0 / Wi-Fi 7.77.111.1 / 蓝牙 v127 c5602）；
  不要把三台的 macOS kext/固件结论混用。
- **第一台**当前是 macOS + CachyOS 双系统；CachyOS 在 p6、`/boot` 在 p4（CACHY_EFI），
  macOS 在 p2；不要格式化 Apple 的 p1/p2/p5，详见 `compatibility.md` §2.8。
- 第二台已安装 CachyOS + Pantheon（macOS 保留在 p2）；第一台的睡眠、音频和相机修复流程已复用，物理项（扬声器/耳机/麦克风、合盖睡眠、Wi-Fi 长测）仍待逐个复验。
- 已知 Linux 侧问题：唤醒后扬声器掉驱动（每次）、Wi-Fi 偶发掉驱动；先在 CachyOS 上复验，
  不要直接套用 Pro 的 deep + 双 hook 配方。
