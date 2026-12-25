# MacBookAir5,2 硬件实测

> macOS 采集：2026-12-23，OS X 10.8.5 (12F45)，经 SSH 只读采集（主机名、密码不入库）。
> **2026-12-23 已安装 CachyOS 7.3.9 并完成完整 bootstrap**（Pantheon/LightDM；Limine）；§4 为实装/验收实测，其余 Linux 侧仍为同代推断/待验证。
> 采集脚本：`scripts/macos/collect.sh`；全量固件 dump 的 `info/` 另存于
> `firmware/macos-only/info/`。macOS 原始数据在 `hardware/raw/`（gitignore）；本文件已脱敏
> 序列号/UUID/MAC。

## 0. 机型识别

| 项目 | 值 |
|---|---|
| 机型标识 | `MacBookAir5,2` |
| 显示名（本项目登记） | MacBook Air (13-inch, Mid 2012) |
| 年份 | 2012（Ivy Bridge） |
| macOS | 10.8.5 (12F45)，Mountain Lion |
| Linux | **CachyOS 7.3.9 + Pantheon/LightDM**（2026-12-23；完整 bootstrap） |
| Boot ROM / SMC | `MBA51.00EF.B04` / `2.5f9` |
| CPU | Intel Core i5-3427U @ 1.80 GHz，2C/4T |
| 内存 | 4 GB（板载） |
| GPU / 显存 | Intel HD Graphics 4000（`8086:0166`），macOS 报 512 MB |
| 屏幕 | 13.3"，1440×900 LCD |
| 存储 | `APPLE SSD TS128E`，128 GB，**SATA** SSD |
| 电池 | SMP `bq20z451`，设计 6700 mAh / 满充 5531 mAh（约 82.6%），循环 243，Normal |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353` |
| 蓝牙 | Broadcom **BCM20702A1**，USB `05ac:821f` |
| 音频 | Cirrus Logic **CS4206**，SSID `106b:5600`，layout-id **86** |
| 摄像头 | FaceTime HD，**UVC `05ac:8510`** |
| 键盘 / 触控板 | USB `05ac:024c` |
| 雷电 | Thunderbolt 1，控制器固件 23.4 |
| SD 读卡器 | 内置，USB `05ac:8404` |
| 以太网 | 无内置 |
| T1 / T2 | 无 |
| 启动卷 | `Hackintosh HD`（HFS+）；EFI 只有通用 `Firmware.scap` |

## 1. 部件总表

| 部件 | macOS 采集 | Linux 侧（完整 bootstrap；未逐项物理验收） |
|---|---|---|
| CPU | i5-3427U，2C/4T，1.8 GHz | 预期 `intel_pstate` / ppd |
| 内存 | 4 GB | 4 GB；安装大包前注意 swap 与磁盘 |
| GPU | Intel HD Graphics 4000 | 预期 `i915`；Vulkan 不完整（同代 Air5,1 实测） |
| 屏幕 | 13.3"，1440×900 | 预期 `i915`；亮度/Fn 待测 |
| 存储 | Apple 128 GB **SATA** SSD | 预期 `ahci`/SATA；无 NVMe/t302 |
| Wi-Fi | BCM43224 `14e4:4353` | 实装使用 `brcmsmac`，已连 Home_5G（5 GHz）；`wl` 未安装 |
| 蓝牙 | BCM20702A1 USB `05ac:821f` | 预期 `btusb` + `hci0`；待配对 |
| 音频 | CS4206，SSID `106b:5600`，layout 86 | 预期主线 `snd-hda-codec-cs420x`；物理听感待测 |
| 键盘/触控板 | USB `05ac:024c` | 预期 `hid_apple` + `bcm5974` |
| 摄像头 | UVC `05ac:8510` | 预期 `uvcvideo`；不装 facetimehd |
| 电池/风扇 | SMC / `bq20z451` | 预期 `applesmc` + `mbpfan`；电池约 82.6% |
| 睡眠 | s2idle / deep S3 | deep S3 短 6m28s、长 4h30m40s 功能通过；`SLEEP_MODE=deep` 已写 Limine 并重启验证；长睡眠电量读数异常，功耗待控电复测 |
| 雷电 1 | 控制器固件 23.4 | 未接外设、未测 |
| SD 读卡器 | USB `05ac:8404` | 未测 |
| 以太网 | 无内置 | 无内置；安装时需 Wi-Fi 或 USB 网卡 |
| Vulkan | Intel HD 4000 | 不完整；`WINE_GAMES` 排除水果忍者 |
| T1/T2 | 无 | 标准 Linux 栈 |

## 2. 逐项证据

### 2.1 机型 / 固件版本

```text
Model Name:        MacBook Air
Model Identifier:  MacBookAir5,2
Processor Name:    Intel Core i5
Processor Speed:   1.8 GHz
Memory:            4 GB
Boot ROM Version:  MBA51.00EF.B04
SMC Version:       2.5f9
```

- OS X **10.8.5 (12F45)**，Darwin 12.5.0。10.8.5 没有 SIP，也没有现代
  `/usr/share/firmware` / `/usr/standalone/firmware` 布局。
- 启动卷名 `Hackintosh HD`，HFS+；EFI 分区只有 `EFI/APPLE/EXTENSIONS/Firmware.scap`，
  没有 `EFI/APPLE/FIRMWARE/` 下的机型专属载荷，也没有 `CACHES/`。NVRAM 里可见
  `MBA51_00EF_B04_LOCKED.scap` / `MBA.bin` 的启动引用，但 ESP 当前没有这些文件。
- 13 英寸 Mid 2012 的官方标识是 `MacBookAir5,2`（11 英寸是 `5,1`）；本机 1440×900、
  128 GB SSD、4 GB 内存与 13 英寸配置一致。虽然 Boot ROM 名为 `MBA51...`，机型仍应按
  `MacBookAir5,2` 处理，不要登记到 `macbookair5-1`。

### 2.2 CPU / GPU / 屏幕

```text
CPU: Intel(R) Core(TM) i5-3427U CPU @ 1.80GHz，2 核 4 线程
GPU: Intel HD Graphics 4000 (0x8086:0x0166)，macOS 报 VRAM 512 MB
Display: Color LCD，1440 x 900，Built-In，DisplayPort
```

- 4 GB 板载内存，无独立显卡。
- 同 GPU 的 `MacBookAir5,1` 在 Linux 上 Mesa 报 Ivy Bridge Vulkan 支持不完整，因此本项目
  暂按“无完整 Vulkan”处理，`WINE_GAMES` 不含水果忍者；本机装后需实测确认。
- GPU VBIOS 在 EFI 固件内，无独立文件可抄。

### 2.3 Wi-Fi（BCM43224 / `14e4:4353`）

macOS：

```text
Card Type: AirPort Extreme  (0x14E4, 0xE9)
Firmware Version: Broadcom BCM43xx 1.0 (5.106.98.100.17)
Supported PHY Modes: 802.11 a/b/g/n
PCI IOName: pci14e4,4353
Kext: com.apple.iokit.IO80211Family 530.5 / AirPortBrcm4331
```

- 与 `MacBookAir5,1`、`MacBookAir4,2` 同芯片。macOS 的 Wi-Fi 固件内嵌在
  `AirPortBrcm4331` kext 二进制中，已随全量备份保存。
- Linux 侧未验证。项目内两台同芯片机型最终都使用 `broadcom-wl-dkms`（`wl`）+
  `/etc/modprobe.d/01-chwd-net-blacklist.conf`；本机安装时应先让 CachyOS 安装器/chwd 自己选，
  如果没装 `wl` 再按那两台的处理补。
- **不要**把 macOS 的 `AirPortBrcm4331`/`AppleAirPortBrcm43224` kext 或任何 Wi-Fi blob
  拷进 Linux `/lib/firmware`。

### 2.4 蓝牙（BCM20702A1，USB）

```text
Chipset: 20702A1
Firmware Version: v151 c5845
USB: Broadcom BRCM20702 Hub (0a5c:4500) → Apple Bluetooth USB Host Controller (05ac:821f)
```

- 这是 USB 蓝牙，不是 2016/2017 Pro 的 UART/`8250_dw` 路线。
- macOS 10.8.5 固件以 `.dfu` 形式在 `IOBluetoothFamily.kext/Contents/PlugIns/IOBluetoothUSBDFU.kext`
  内（含 `20702_821F.dfu`）；`.dfu` 不是 Linux `.hcd`，不要改名使用。
- Linux 预期 `btusb` + `hci0`；若 dmesg 明确请求
  `BCM20702A1-05ac-821f.hcd`，再补 `broadcom-bt-firmware`。

### 2.5 音频（CS4206，layout 86）

```text
IOHDACodecVendorID: 269697542 = 0x10134206           → Cirrus Logic CS4206
IOHDACodecFunctionSubsystemID: 275469824 = 0x106b5600
layout-id = 0x56 = 86
AppleHDA 2.4.7fc4；Audio ID 86
内置麦克风 / 内置扬声器；耳机+麦克风组合口；HDMI 输出
```

- 本机 layout-id 是 **86**、SSID `106b:5600`；与 `MacBookAir5,1`（85 / `106b:5500`）和
  `MacBookAir4,2`（91 / `106b:5b00`）都不同。`applehda/layout86.xml` 已随备份保存。
- Linux 预期主线 `snd-hda-codec-cs420x`，不需要 out-of-tree 音频驱动；**尚未验证**。
- `layout86.xml` / `Platforms.xml` 仅作排障参考，不要放进 `/lib/firmware`。

### 2.6 键盘 / 触控板

- USB `05ac:024c`（Apple Internal Keyboard / Trackpad，版本 2.19）；macOS 用
  `AppleUSBMultitouch`。
- Linux 预期 `hid_apple` + `bcm5974`；**不是** applespi/SPI，不要照搬 Pro14,1 或 T2 配置，
  也不要套用 `MacBookAir5,1` 的 USB ID `05ac:0249`。
- F1–F12 若需切功能键，按 `hid_apple` 的 `fnmode` 配置，不要写 `options applespi`。

### 2.7 摄像头

```text
FaceTime Camera (Built-in):
  Model ID: UVC Camera VendorID_1452 ProductID_34064
  USB: 05ac:8510，Version 80.25
```

- USB UVC，预期 `uvcvideo` 开箱；没有 BCM1570，不要装 `facetimehd`。
- Camera 应用预期用 `pantheon-camera-v4l2`；`CAMERA_IO_MODE` 暂按同代 UVC 预置 `mmap`，
  Linux 安装后需实测确认。

### 2.8 存储与分区（采集时状态）

- 盘型号 `APPLE SSD TS128E`，128 GB，**SATA**；没有 NVMe/t302 控制器。

```text
disk0  121.3 GB
  disk0s1   209.7 MB  EFI
  disk0s2    31.5 GB  Apple_HFS  Hackintosh HD (macOS 10.8.5)
  disk0s3   650.0 MB  Apple_Boot Recovery HD
  disk0s4    89.0 GB  Microsoft Basic Data  Debian（文件系统显示为 ExFAT）

disk1    8.1 GB  USB 安装盘
  disk1s1   209.7 MB  EFI
  disk1s2     7.7 GB  Apple_HFS  Mac OS X Install ESD
```

- **`disk0s4` 只是卷标叫 `Debian`，文件系统是 ExFAT，并不是已安装的 Debian 系统。**
  采集时它是可写、可用约 88.97 GB 的数据分区；里面是否有用户数据未检查、不能默认清空。
- 采集时还插着一个 8.1 GB 的 `Mac OS X Install ESD` USB 盘；这不是内置存储，取走即可。
- EFI 原仅 209.7 MB；只有通用 `Firmware.scap`。安装 CachyOS 前要规划 ESP/Limine：
  可沿用项目在同代 13 英寸机型上的做法，在 Linux 目标分区内另建 4 GB vfat `/boot`（ESP2），
  不动 `disk0s1` 里的 macOS/通用固件。
- 如果准备把 `disk0s4` 当 Linux 安装目标，**必须先确认其中数据已备份**；该分区当前不是
  Linux 根分区，不存在可保留的 Debian 系统。

### 2.9 电池 / 风扇 / 雷电 / SD

```text
Battery: SMP bq20z451，DesignCapacity 6700 mAh，MaxCapacity 5531 mAh
CycleCount: 243；macOS Condition: Normal；Firmware Version: 406
Thunderbolt Bus: Firmware 23.4；Port Micro Firmware 0.12.3；无设备连接
SD card reader: USB 05ac:8404
```

- 电池健康约 82.6%、循环 243，macOS 报 Normal；比项目里 Air4,2 的 72% / 473 好，但仍是
  12 年机龄，装 Linux 后建议记录 `charge_full` / `charge_full_design`。
- 风扇由 SMC 管理，预期 `mbpfan`；无独立固件。
- Thunderbolt 1 控制器固件只在系统里报版本，磁盘上没有独立文件。

## 3. 原始数据

- `hardware/raw/`（gitignore）：`collect.sh` 的原始文件。
- `firmware/macos-only/info/`（gitignore）：全量 dump 附带的 25 个 `system_profiler` /
  `ioreg` / `kextstat` / `nvram` / `pmset` 快照。

## 4. Linux 实装与完整 bootstrap（2026-12-23）

- 磁盘：`sda4` 4 GB vfat `ESP2` → `/boot`，`sda5` 78.9 GB btrfs → `/`（`@/@root/@srv/@cache/@tmp/@log/@home`）；`sda1/sda2/sda3` 未动；无 swap 分区。
- 目标主机名 `mb-air-17`；用户 `owner`；root SSH 禁用；管理机公钥登录；已加 wheel sudoers。
- 网络：有线 `enp0s20u2c2=192.0.2.108`（当前未接）；Wi-Fi `wlan0` 由 `brcmsmac` 连接 `Home_5G`（5 GHz；长睡眠后 DHCP `192.0.2.107`，此前 `.105`）；`broadcom-wl-dkms` 未安装。
- 远程接入：验收期间 `wg-quick@wg0` active，`198.51.100.11/32`，重启后从管理机 `198.51.100.6` 经 WireGuard SSH 登录成功；验收后用户执行 `finish-bootstrap`，WG 本地凭据已销毁（`wg0` inactive/disabled，`/etc/wireguard` 为空），现经 LAN 管理（当前 Wi-Fi DHCP `192.0.2.107`，长睡眠前 `.105`；有线 `.108` 未接）。
- 防火墙：UFW active，保留 `198.51.100.6`（管理期 WG 来源）和 `192.0.2.0/24`（LAN）的 22/tcp；WG 已销毁，前者无对应接口。
- 系统服务：`NetworkManager`、`sshd`、`ufw`、`systemd-resolved`、`systemd-timesyncd` 均 active；`wg-quick@wg0` 验收后 disabled；`systemctl --failed` 为 0。
- 挂载：`/`、`/boot`、`/home`、`/var/tmp`、`/tmp`（bind）均正确；Limine 顶层 direct 默认项为 `linux-cachyos`，LTS 子菜单保留。
- 安装事故：安装器 base 自动执行的 `arch-chroot /mnt ufw enable` 曾切断 live SSH（WG 与 LAN 同时超时）；用户临时 `iptables` 放行恢复。后续重装禁止在 live 阶段运行 UFW。
- **物理未验证**：蓝牙配对、CS4206 音频/耳机口、摄像头实拍、SD、雷电 1、长睡眠功耗受控复测；`verify.sh --model macbookair5-2` 已 0 FAIL/0 WARN。
- 睡眠短测（2026-12-23）：电池供电、Wi-Fi-only；合盖 19:47:27→开盖 19:53:55，`PM: suspend entry (deep)`→`exit` 6m28s；单次挂起、无重启、开盖唤醒；Wi-Fi/桌面/设备恢复，0 failed；容量 40→39、`charge_now` -37,000 µAh（含约 64s 清醒）；`SLEEP_MODE` 仍留空。详见 [`hardware/sleep-test-deep-2026-12-23.log`](hardware/sleep-test-deep-2026-12-23.log)。
- 睡眠长测（2026-12-23/24）：正确路径 hook；合盖 20:01:08→开盖 00:31:49，`PM: suspend entry (deep)` 20:01:09→`exit` 00:31:49，4h30m40s；单次挂起、无重启、开盖唤醒；Wi-Fi 00:31:55 重连（DHCP .107）、LightDM/gala/设备恢复，0 failed；电池 pre 36%/2,402,000 µAh、post 34%/2,217,000 µAh，但唤醒后 3 分钟降到 29%/1,880,000 µAh（UPower 34.3%），BMS 未稳定，功耗不可据此计算；长测当时 cmdline 无 `mem_sleep_default`、`SLEEP_MODE` 留空。详见 [`hardware/sleep-test-deep-long-2026-12-23.log`](hardware/sleep-test-deep-long-2026-12-23.log)。
- 睡眠持久化（2026-12-24）：`set-mem-sleep.sh deep` 写 `/etc/default/limine` + `/boot/limine.conf`，`limine-update` 重建两内核 initramfs；重启后 `/proc/cmdline` 含 `mem_sleep_default=deep`、`/sys/power/mem_sleep` 为 `s2idle [deep]`、Limine direct 哈希有效；`/opt` verify 退出 0、无 FAIL/WARN。
