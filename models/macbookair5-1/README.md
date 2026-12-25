# MacBookAir5,1 — MacBook Air (11-inch, Mid 2012)

> 11.6" Ivy Bridge MacBook Air，非 T1/T2；i5-3317U、8 GB、1366×768。
> macOS **10.8.5 (12F45)** 保留在盘上，Boot ROM `429.0.0`，SMC `2.4f19`。
> **Linux 已安装并运行**（2026-12-17）：CachyOS 7.3.7-2-cachyos、Pantheon Wayland、LightDM；
> `bootstrap.sh --desktop pantheon --power ppd --keyd` 已完成，`verify.sh` 全 PASS。
> 全量固件于 2026-12-16 取回：`firmware/macos-only/`，**433 MB / 5,019 个普通文件**
> （5,017 个有 SHA256），另在 `firmware/unassigned/macos-10.8.5/` 保存了通用研究副本。

## 一句话

这是本项目目前**最老的机型**（2012 年、macOS 10.8.5）。它早于 T2 和现代固件布局，Linux 侧
也基本不需要从 macOS 抄固件：

- Wi-Fi 是 **BCM43224 (`14e4:4353`)**；CachyOS 安装器/chwd 实际安装了 **broadcom-wl-dkms**
  （`wl`，6.30.223.271-50），并把 `brcmsmac`/`bcma`/`b43`/`ssb` 放入黑名单。`wl` 已加载，
  `wlan0` 已连接 Home_5G（5 GHz / 5745 MHz）。**不需要 macOS 固件**；主线 `brcmsmac` +
  `bcm43xx-0.fw` 是另一条路，但当前系统没有启用它；
- 蓝牙是 **BCM20702A1（USB `05ac:821f`）**，`btusb` + `hci0` 已工作，扫描到 BLE 设备；
- 音频是 **CS4206**（SSID `106b:5500`，layout-id 85），主线 `snd-hda-codec-cs420x`；
  440 Hz 扬声器→内置麦回环通过；
- 摄像头是 **USB UVC `05ac:8510`**，`uvcvideo`；mmap 能抓 640×480 与 1280×720@10，
  **`io-mode=rw` 会 not-negotiated**，Camera 用 `pantheon-camera-v4l2` + `mmap`；
- 内置键盘/触控板是 **USB `05ac:0249`**（`hid_apple` + `bcm5974`），不是 applespi/SPI；
- 硬盘是 512 GB **SATA** Samsung SSD；CachyOS 已装在 sda8/sda9，另有 Debian、macOS 分区保留。

**Vulkan**：Intel HD 4000（Gen 7）的 Mesa 支持不完整（构建/运行时出现
`MESA-INTEL: warning: Ivy Bridge Vulkan support is incomplete`）。按用户要求**不安装水果忍者**；
`model.conf` 用 `WINE_GAMES="pvz angrybirds angrybirds-seasons"` 只装另外三个 Wine 游戏，
`bootstrap.sh` 重跑也不会把它装回来。

## 状态

- [x] 硬件已采集（[`hardware.md`](hardware.md)、`hardware/`；`hardware/raw/` 被 gitignore）
- [x] 固件已全量备份并校验（[`firmware/README.md`](firmware/README.md)）
- [x] `model.conf` 已填写并有 Linux 实测备注
- [x] CachyOS 7.3.7-2-cachyos + Pantheon Wayland + LightDM（用户已登录图形会话）
- [x] `bootstrap.sh --desktop pantheon --power ppd --keyd` 全套完成（含 Wine 游戏子集）
- [x] `verify.sh --model macbookair5-1`：**没有 FAIL / WARN**（NTP 同步后复跑）
- [x] Wi-Fi：`wl` 已加载，`wlan0` 已连接 **Home_5G**（5 GHz / 5745 MHz）；扫描正常
- [x] 蓝牙：`btusb` + `hci0`，`bluetoothctl` 可扫描
- [x] 音频：CS4206 枚举，440 Hz 扬声器→内置麦回环通过
- [x] 摄像头：`/dev/video0`，mmap 抓帧成功（640×480 / 1280×720）
- [x] 键盘/触控板：`bcm5974` + USB HID；Pantheon 会话正常
- [x] 风扇/电池：`mbpfan` active，`sensors` 有风扇；电池循环 55、容量约 78.66%
- [x] 睡眠：**s2idle 研究测试通过**（RTC +300s，4m44s；AC 在线；唤醒后设备/Wi-Fi/桌面恢复）
- [x] 睡眠：**deep S3 长睡眠通过**（合盖 17:04:09 → 开盖 20:36:52，3h32m42s；`PM: suspend entry (deep)` / exit 一致；唤醒后设备/Wi-Fi/桌面恢复，0 failed unit）
- [x] 已切/持久 **deep S3**：当前运行时 `[deep]`，`/proc/cmdline` 含 `mem_sleep_default=deep`
- [ ] deep S3 电量数据异常：pre/post `ADP1_online=0`，但 `charge_now` 2,814,000→3,033,000 µAh（capacity 57→61%），不能用于耗电结论；需受控重测
- [ ] 雷电 1 外设、耳机/麦克风组合口：未做物理测试
- [ ] macOS 10.8.5 / Debian 分区仍保留；其启动项在固件中可见，未在本次验收中切换启动

## 实测的 Linux 对应关系（2026-12-17）

| 部件 | 本机硬件 | CachyOS 实际驱动 / 结果 |
|---|---|---|
| CPU/核显 | i5-3317U / Intel HD 4000 | `intel_pstate` / `i915`；Pantheon Wayland 会话正常 |
| 显示 | 11.6"，1366×768 | i915 + gala；桌面已登录 |
| Wi-Fi | BCM43224 `14e4:4353` | **`wl`（broadcom-wl-dkms）**；`wlan0` 已连接 Home_5G（5 GHz） |
| 蓝牙 | BCM20702A1 USB `05ac:821f` | `btusb`，`hci0`，扫描到 BLE 设备 |
| 音频 | CS4206，layout 85 | `snd-hda-codec-cs420x`；440 Hz 回环通过 |
| 摄像头 | UVC `05ac:8510` | `uvcvideo`；mmap 有效，rw 失败；`pantheon-camera-v4l2` |
| 键鼠/触控板 | USB `05ac:0249` | `hid_apple` + `bcm5974`；已带起图形会话 |
| 风扇/电池 | SMC / `bq20z451` | `mbpfan` active；fan1 约 2281 RPM；循环 55、容量 78.66% |
| 存储 | 512 GB SATA SSD | `ahci`；sda8 根 100 GB、sda9 home 262 GB |
| 睡眠 | s2idle / deep S3 | s2idle 研究 4m44s（AC）；deep 长睡眠 3h32m42s；电量数据异常，未作功耗结论 |
| 雷电 1 | 控制器固件 23.4 | 未接设备、未测 |
| Vulkan | Intel HD 4000 | Mesa 报 Ivy Bridge 支持不完整；不装水果忍者 |
| T1/T2 | 无 | 标准 Linux 栈 |

## 当前磁盘（CachyOS 安装后）

| 分区 | 大小 | 内容 |
|---|---|---|
| `sda1` | 200 MB | Apple EFI（含 `EFI/APPLE`、Debian shim 等） |
| `sda2` | 29.8 GB | macOS 10.8.5 HFS+（保留） |
| `sda3` | 619.9 MB | macOS Recovery HD |
| `sda4` | 512 MB | 一个未挂载的 vfat ESP |
| `sda5` | 64 GB | Debian root（ext4，保留） |
| `sda6` | 16 GB | swap（另有 zram0 7.7 GB） |
| `sda7` | 4 GB | **ESP2，挂 `/boot`**（Limine，当前默认启动项 `Boot0001`） |
| `sda8` | 100 GB | btrfs `CACHY_ROOT`（`/`，含 `@tmp`；根已用约 13 GB） |
| `sda9` | 262 GB | btrfs `CACHY_HOME`（`/home`，已用约 1.8 GB） |

- 盘型号 `SAMSUNG MZNTN512HDJH-00000`，协议 **SATA**（不是 NVMe，没有 `t302`）。
- `/tmp` 已按项目规范 bind 到 `/var/tmp`（sda8）；重启后 `findmnt /tmp` 显示 btrfs。
- `efibootmgr` 中保留 Debian、Limine、Mac OS X、Recovery 条目；当前 `BootCurrent=0001` 是 Limine。
- 本次没有改 Debian / macOS 分区，也没有改启动项顺序。

## 目录

| 路径 | 内容 |
|---|---|
| [`model.conf`](model.conf) | 机型元数据（bootstrap/verify 读取） |
| [`hardware.md`](hardware.md) | 逐部件实测（macOS + Linux 结果） |
| [`compatibility.md`](compatibility.md) | 兼容性、已知坑与验收清单 |
| config/ | 暂无本机专属配置（驱动选择由 CachyOS/chwd 与通用层负责） |
| firmware/ | Linux 固件结论 + 全量备份说明 |
| `firmware/macos-only/` | 433 MB 全量备份（gitignore，仅本机） |
| hardware/ | 采集原始数据（`raw/` 被 gitignore） |

## 关键文件

- [`hardware.md`](hardware.md)：CPU/GPU/屏幕/Wi-Fi/蓝牙/音频/摄像头/存储/电池/雷电
- [`compatibility.md`](compatibility.md)：wl、btusb、CS4206、UVC、Vulkan/Wine 游戏注意点
- [`firmware/README.md`](firmware/README.md)：每个部件“要不要从 macOS 抄”
- [`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)：全量备份清单、关键哈希和校验结果
- [`hardware/sleep-test-s2idle-2026-12-17.log`](hardware/sleep-test-s2idle-2026-12-17.log)：s2idle 研究测试 pre/post 记录
- [`hardware/sleep-test-deep-2026-12-17.log`](hardware/sleep-test-deep-2026-12-17.log)：deep S3 长睡眠（3h32m42s）pre/post 记录
- [`firmware/unassigned/macos-10.8.5/`](../../NON-FREE.md)（说明见
  [`firmware/unassigned/README.md`](../../firmware/unassigned/README.md)）：通用研究副本

## 下一步

1. 物理验收：耳机/麦克风组合口、雷电 1 外设、屏幕亮度/键盘背光、触控板手势。
2. 睡眠：s2idle 研究测试和 deep S3 长睡眠功能均已通过；日志见
   [`hardware/sleep-test-s2idle-2026-12-17.log`](hardware/sleep-test-s2idle-2026-12-17.log) 与
   [`hardware/sleep-test-deep-2026-12-17.log`](hardware/sleep-test-deep-2026-12-17.log)。
   S3 长睡眠电量数据异常（57→61%，AC=0），若要评估功耗需在受控条件下重测（确认全程不接电/校准电量计）。
3. 检查 macOS 10.8.5 与 Debian 仍可从 Limine/固件菜单启动（本次未切换启动）。
4. 如输入法切换异常，可按项目提示 `sudo pacman -Rns ibus`（ibus 仍安装，fcitx5 已运行）。
5. 长期保留 macOS 10.8.5 时请注意它已无安全更新；Apple 固件/驱动全量备份已在本机
   `firmware/macos-only/`（gitignore）。

## 注意

- 这台机器**没有 T2/T1**，不适用 t2linux/t2bce；也不要套用 `Air8,2` / `Pro14,1` 的
  applespi/SPI 或 T2 结论。
- **Wi-Fi 不要随意切换驱动**：CachyOS/chwd 已选 `wl`，并在
  `/etc/modprobe.d/01-chwd-net-blacklist.conf` 禁用 `brcmsmac`/`bcma`/`b43`/`ssb`。
  主线 `brcmsmac` 是另一条可行方向，但需先解除黑名单并重新验证，当前没有这样做。
- **水果忍者不安装**：HD 4000 的 Vulkan 不完整；`WINE_GAMES` 已排除 fruitninja。
  如将来换到有 Vulkan 的机器，删掉该字段或设为四个游戏即可。
- `ibus` 仍在系统中；`fcitx5` 已于 Pantheon 会话运行。若输入法冲突，移除 ibus 后重新登录。
- 11 英寸 2012 款**没有** SD 卡槽、没有内置以太网；当前有线网络靠 USB AX88179B。
- 本文档不保存序列号、UUID、MAC 或密码；原始采集数据里仍可能含这些字段，`hardware/raw/`、
  `firmware/macos-only/` 与被 `.gitignore` 排除的固件数据都仅本机保留。
