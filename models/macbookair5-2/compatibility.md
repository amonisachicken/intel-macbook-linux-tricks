# MacBookAir5,2 兼容性与已知坑

> **状态：2026-12-23 已安装 CachyOS 7.3.9 并完成完整 bootstrap（Pantheon/LightDM；verify 0 FAIL/0 WARN）。** 机型：MacBook Air (13-inch, Mid 2012)，
> OS X 10.8.5 (12F45)，Boot ROM `MBA51.00EF.B04`，SMC `2.5f9`，无 T1/T2。
> §2 的“预期/待验证”是安装前分析；§4/§5 记录实装与完整 bootstrap 结果，未列出的物理部件仍未验收。

## 1. 总表（macOS + Linux 完整 bootstrap；未逐项物理验收）

| 部件 | macOS 侧 | Linux 侧状态 | 预期驱动 / 组件 | 说明 |
|---|---|---|---|---|
| CPU / 调度 | i5-3427U 2C/4T | ⚠️ 基础已装，未验 | `intel_pstate` / ppd | Ivy Bridge |
| 核显 | HD Graphics 4000 | ⚠️ 基础已装，未验 | `i915` | 无完整 Vulkan |
| 屏幕 / 亮度 | 13.3" 1440×900 | ⚠️ 基础已装，未验 | `i915` | 亮度/Fn 待测 |
| 存储 | Apple 128 GB SATA SSD | ⚠️ 基础已装，未验 | `ahci` | 无 NVMe/t302 |
| Wi-Fi（BCM43224） | `14e4:4353`，AirPortBrcm4331 | ✅ 已连 Home_5G（5 GHz） | `brcmsmac`（当前） | `broadcom-wl-dkms` 未安装；后续可评估 `wl` |
| 蓝牙（BCM20702A1） | USB `05ac:821f` | ⚠️ 基础已装，未验 | 预期 `btusb` | USB，不是 UART |
| 音频（CS4206） | SSID `106b:5600`，layout 86 | ⚠️ 基础已装，未验 | 预期主线 `snd-hda-codec-cs420x` | 不要用 CS8409/CS4208 驱动 |
| 键盘 / 触控板 | USB `05ac:024c` | ⚠️ 基础已装，未验 | 预期 `hid_apple` + `bcm5974` | 不是 SPI/applespi |
| 摄像头 | UVC `05ac:8510` | ⚠️ 基础已装，未验 | 预期 `uvcvideo` + `pantheon-camera-v4l2` | 不要装 facetimehd |
| 电池 / 温度 | `bq20z451`，82.6%，243 循环 | ⚠️ 基础已装，未验 | 预期 `applesmc` | 电池正常 |
| 风扇 | SMC 2.5f9 | ⚠️ 基础已装，未验 | 预期 `mbpfan` | 无独立固件 |
| 睡眠 | s2idle / deep S3 | ⚠️ deep S3 短/长睡眠功能通过；`SLEEP_MODE=deep` 已持久化；长睡眠电量读数异常 | deep S3 | 短 6m28s、长 4h30m40s；AC=0；长睡眠 BMS 不稳定，功耗待控电复测 |
| 雷电 1 | 控制器固件 23.4 | ❓ 未测 | `thunderbolt` | 未接外设 |
| SD 读卡器 | USB `05ac:8404` | ❓ 未测 | — | 有卡时再验 |
| 以太网 | 无内置 | — | — | 安装需 Wi-Fi 或 USB 网卡 |
| T1 / T2 | 无 | — | 标准 Linux 栈 | 不适用 t2linux/t2bce |

## 2. 已知坑与处理

### 2.1 不要照抄 Air5,1 / Air4,2 的结论

同代 13 英寸 `MacBookAir5,2` 与 11 英寸 `MacBookAir5,1`、13 英寸 `MacBookAir4,2` 芯片相近，
但本机有明确差异：

| 项目 | 本机 Air5,2 | Air5,1 | Air4,2 |
|---|---|---|---|
| CPU / GPU | i5-3427U / HD 4000 | i5-3317U / HD 4000 | i5-2557M / HD 3000 |
| 内存 / SSD | 4 GB / 128 GB | 8 GB / 512 GB | 4 GB / 256 GB |
| 音频 codec SSID / layout | CS4206 `106b:5600` / **86** | CS4206 `106b:5500` / 85 | CS4206 `106b:5b00` / 91 |
| 摄像头 USB | `05ac:8510` | `05ac:8510` | `05ac:850a` |
| 键盘 / 触控板 USB | `05ac:024c` | `05ac:0249` | `05ac:024c` |
| Boot ROM / SMC | `MBA51.00EF.B04` / `2.5f9` | `429.0.0` / `2.4f19` | `135.0.0` / `1.73f66` |
| 雷电固件 | 23.4 | 23.4 | 8.1 |
| 电池 | 6700 / 5531 mAh，243 循环 | 55 循环（容量约 78.66%） | 6700 / 4816 mAh，473 循环 |

安装后必须用本机 `lspci` / `lsusb` / `dmesg` / `verify.sh` 重新确认，不要直接复制另一台的
实测日志。Boot ROM 名字以 `MBA51` 开头不代表它是 `MacBookAir5,1`。

### 2.2 Wi-Fi：实装后实际使用 `brcmsmac`

- 2026-12-23 实装实测：`lspci -nnk -d 14e4:4353` 的驱动为 `bcma-pci-bridge`，实际工作模块是
  `brcmsmac`；`wlan0` 已连接 `Home_5G`（5 GHz，`iw dev` 可见）。
- `broadcom-wl-dkms`（`wl`）**未安装**；与它能共存的 `brcmsmac`/`b43` 等模块仍在。同芯片的
  `MacBookAir5,1`/`MacBookAir4,2` 曾使用 `wl`，但本机实装后用 `brcmsmac` 已能联网，
  后续是否切换需单独做吞吐/睡眠测试，不要直接照搬。
- 不要使用 macOS 的 Wi-Fi kext/blob，它们不能给 Linux 用。
- 检查：
  ```bash
  lspci -nnk -d 14e4:4353
  iw dev
  nmcli device wifi list
  lsmod | grep -E 'brcmsmac|wl'
  ```

### 2.3 蓝牙：USB，不要套用 UART 配置

- USB `05ac:821f`；预期 `btusb` + `hci0`，不使用 `8250_dw`/`hci_uart`。
- macOS 的 `.dfu` 不是 Linux `.hcd`；只有 dmesg 明确请求
  `BCM20702A1-05ac-821f.hcd` 时才补 `broadcom-bt-firmware`。
- 检查：
  ```bash
  lsusb | grep -i 821f
  dmesg | grep -iE 'bluetooth|btusb|hci0|firmware'
  bluetoothctl show
  ```

### 2.4 音频：CS4206，layout 86

- Codec `0x10134206`；SSID `106b:5600`；layout-id **86**。预期主线
  `snd-hda-codec-cs420x`，不需要 `snd-hda-macbookpro-dkms`、`macbook12-audio-driver` 或
  CS8409 驱动。
- macOS 的 `layout86.xml` / `Platforms.xml` 只作 GPIO/路由排障参考，不要放进 `/lib/firmware`。
- 安装后做扬声器→内置麦回环，并检查组合耳机口。若无声，先看 codec 是否枚举、pin 路由，
  再考虑 quirk，不要先装第三方驱动。
- 检查：
  ```bash
  dmesg | grep -iE 'snd_hda|cs420|codec'
  grep -h 'Codec:' /proc/asound/card*/codec#* 2>/dev/null
  amixer -c0 sget Master
  speaker-test -c2 -twav -l1
  ```

### 2.5 键盘 / 触控板：USB TopCase，不是 SPI

- USB `05ac:024c`；预期 `hid_apple` + `bcm5974`。
- 不要加 `spi_pxa2xx_*`、applespi 的 `modules-load.d` 或 T2 的按键配置；T2 BCE 不适用。
- F1–F12 行为可按需设 `options hid_apple fnmode=2`，位置是 `/etc/modprobe.d/hid_apple.conf`。
- 触控板三指拖拽/手势在 Pantheon 里安装后逐项验收。

### 2.6 摄像头：UVC，**不要装 facetimehd**

- USB UVC `05ac:8510`；没有 BCM1570。预期 `/dev/video0` 捕获、`/dev/video1` metadata，
  `uvcvideo`；`CAMERA_DEVICE=/dev/video0`、`CAMERA_IO_MODE=mmap`（待本机确认）。
- 不要装 facetimehd；使用 `pantheon-camera-v4l2`（缓存包 `9.0.0-3`，x86-64-v2）。
- 若应用报 `CPU ISA level is lower than required`，说明用了 x86-64-v3 构建；Ivy Bridge
  需要 v2 包，项目缓存里已有。

### 2.7 存储、ESP 与 macOS 保留

- 采集时磁盘：`disk0s1` 200 MB EFI、`disk0s2` 31.5 GB macOS（`Hackintosh HD`）、
  `disk0s3` 650 MB Recovery、`disk0s4` 89 GB ExFAT（卷标 `Debian`）。
- **`disk0s4` 不是 Debian 系统**：文件系统是 ExFAT，只是卷标叫 Debian。安装 Linux 前必须
  确认其中数据并备份；不要因为卷标就当作可覆盖的空分区。
- 盘是 SATA（`ahci`），不是 NVMe，无 `t302`；不要套用 T2/Apple NVMe 的固件流程。
- EFI 原仅 209.7 MB；建议在 Linux 目标分区内另建 4 GB vfat `/boot`（ESP2），不把 Limine
  塞进 209.7 MB 的 `disk0s1`，也不覆盖 macOS 的通用 `Firmware.scap`。
- 保留 macOS 10.8.5 与 Recovery；装后确认 `efibootmgr` 里 macOS/Recovery/Limine 条目都在。
- 2026-12-23 安装时：原 89 GB ExFAT 已被重分为 `sda4` 4 GB vfat（`ESP2`，`/boot`）与
  `sda5` 78.9 GB btrfs（root/home）；`sda1/sda2/sda3` 未动，无 swap 分区。

### 2.8 电池、性能和 Vulkan

- 电池设计 6700 mAh、满充 5531 mAh（约 82.6%）、循环 243，macOS 报 Normal；比 Air4,2 好，
  但仍建议装后记录 `charge_full` / `charge_full_design`。
- 4 GB 内存：安装/编译大包（WPS、字体、游戏）前注意磁盘和 swap；项目 `bootstrap.sh` 默认
  会把 `/tmp` bind 到 `/var/tmp`，不要用 `--no-tmp-disk` 跳过。
- Intel HD 4000 无完整 Vulkan（Air5,1 实测）；`model.conf` 的
  `WINE_GAMES="pvz angrybirds angrybirds-seasons"` 排除了水果忍者。若用户要求，先确认
  Vulkan 能跑；否则保持排除。

### 2.9 老系统与安全

- macOS 10.8.5 已停止安全更新；保留它只用于启动 macOS 和固件备份。日常使用建议装 Linux 后
  减少在 macOS 联网。
- 采集时插着 `Mac OS X Install ESD` USB 盘；安装 Linux 时注意不要误选那块盘。

### 2.10 live 安装阶段不要运行 UFW

- 安装器 base 会自动执行 `arch-chroot /mnt ufw enable`；chroot 不隔离网络命名空间，规则会作用到
  live netfilter，导致 live 的 SSH 在 WG 和 LAN 同时被拒。2026-12-23 本机发生该事故，用户用临时
  `iptables -I INPUT 1 -p tcp --dport 22 -j ACCEPT` 恢复。
- 后续重装/远程安装遵守远程安装仓库（`~/deve/macbook-cachyos-remoteinstall/`）的硬性规定：
  **live 阶段禁止安装/启用/操作 UFW**；目标 UFW 只由首次启动后的目标系统配置，或仅用隔离
  netns 写目标规则，详见其 `docs/no-live-ufw.md`。
- 本机目标当前 UFW 已 active，只允许 `198.51.100.6` 与 `192.0.2.0/24` 的 22/tcp。

### 2.11 睡眠：deep S3 短/长睡眠功能通过，长睡眠功耗读数异常

- 2026-12-23 短测：电池供电（`ADP1_online=0`）、Wi-Fi-only、运行时 `[deep]`；
  `Lid closed` 19:47:27 → `opened` 19:53:55，`PM: suspend entry (deep)` 19:47:27 →
  `exit` 19:53:55，共 **6m28s**；单次挂起、无重启、boot_id 不变、开盖唤醒。
- 2026-12-23/24 长测：正确路径 hook（`/usr/lib/systemd/system-sleep/99-mba52-sleep-test`）；
  `Lid closed` 20:01:08 → `Lid opened` 00:31:49，`PM: suspend entry (deep)` 20:01:09 →
  `exit` 00:31:49，共 **4h30m40s**；单次挂起、无重启、boot_id 不变、开盖唤醒。
- 唤醒后：LightDM active，owner seat0 会话保留，`gala` 运行；长测 `wlan0` 00:31:50
  重新纳入管理、00:31:55 连上 `Home_5G`，00:31:56 DHCP 成功，IP 变为 `192.0.2.107`；
  `hci0`、`bcm5974`、`brcmsmac`、CS4206/HDMI、`/dev/video0/1` 均恢复；`systemctl --failed` 为 0。
  长测 post hook 在服务/网络就绪前执行，显示 `wifi=unmanaged`、`gala=2`；随后查询确认恢复。
- 短测电池：capacity 40→39，`charge_now` 2,616,000→2,579,000 µAh（-37,000 µAh），
  测量区间 7m32s，含约 64s 清醒，不能当作精确 S3 功率。
- 长测电池：pre 36% / 2,402,000 µAh / 7,150,000 µV；post 34% / 2,217,000 µAh / 7,489,000 µV；
  00:33:03 查询 29% / 1,940,000 µAh（UPower 35.19%）；00:34:52 查询 29% / 1,880,000 µAh
  （UPower 34.27%，time-to-empty 49.8 min）。**post 唤醒瞬间到 3 分钟后 charge_now 下降
  337,000 µAh，物理上不可能只是待机；BMS/库仑计在唤醒后未稳定**（与 Air5,1 长睡眠
  57→61 的异常同类），不能据此计算 S3 功耗。
- 无需 `lid0-wakeoff`/sleep hook；`LID0` 开盖唤醒正常。2026-12-24 已用 `set-mem-sleep.sh deep` 写入 Limine 并重启验证：`/proc/cmdline` 含 `mem_sleep_default=deep`、运行时 `[deep]`、Limine direct 哈希有效、verify 0 FAIL/0 WARN；`model.conf` 的 `SLEEP_MODE="deep"`。下一步只剩长睡眠功耗受控复测。
- 原始记录：[`hardware/sleep-test-deep-2026-12-23.log`](hardware/sleep-test-deep-2026-12-23.log)、
  [`hardware/sleep-test-deep-long-2026-12-23.log`](hardware/sleep-test-deep-long-2026-12-23.log)。
  **记录口径**：短测临时 hook 放在 `/etc/systemd/system-sleep` 未执行（本机 systemd-sleep
  只扫描 `/usr/lib/systemd/system-sleep`），其 pre/post 为 19:47:03/19:54:35 手动口径；
  长测 hook 路径正确，pre/post 为精确记录；长测 IP 从 `.105` 变为 `.107`，此前对 `.105`
  的探测属于其他主机。

## 3. 固件结论

- 全量固件已经取回（`firmware/macos-only/`，425 MB / 5,016 文件），校验 5,014/5,014 通过。
- 与 `models/macbookair4-2/firmware/macos-only/` **逐文件同哈希**（`info/` 除外），
  与项目 `firmware/unassigned/macos-10.8.5/` 也无新固件哈希；详见
  [`firmware/README.md`](firmware/README.md)。
- Linux 侧不需要从 macOS 抄任何固件给这台机器；不要刷写备份的 `.scap`。

## 4. 当前结论

- 硬件识别完整，机型为 `MacBookAir5,2`；无 T2。
- **2026-12-23 已安装 CachyOS 7.3.9 并完成完整 bootstrap**（Pantheon/LightDM；Limine）；macOS 10.8.5 与 Recovery 保留。
- 最终磁盘：`sda1` macOS EFI、`sda2` macOS、`sda3` Recovery、`sda4` 4 GB vfat `/boot`、
  `sda5` 78.9 GB btrfs root/home；`sda1/sda2/sda3` 未动，无 swap 分区。
- 目标主机名 `mb-air-17`，用户 `owner`；root SSH 禁用；验收期间 `wg-quick@wg0`（198.51.100.11）active，验收后已执行 `finish-bootstrap` 销毁本地 WG 凭据，`wg0` inactive/disabled、`/etc/wireguard` 为空；现经 LAN 管理（当前 Wi-Fi DHCP `192.0.2.107`，长睡眠前 `.105`；有线 `.108` 未接）；`sshd`、NetworkManager、UFW、systemd-resolved、systemd-timesyncd active。
- 下一步：物理验收未验证部件，长睡眠功耗受控复测与 Limine 持久化，并切回 macOS 验证启动。

## 5. Linux 实装与完整 bootstrap 验收（2026-12-23）

- [x] `lspci -nnk -d 14e4:4353`：实际模块 `brcmsmac`；Wi-Fi 已连 `Home_5G`（5 GHz）
- [x] SSH：`owner` 经 WireGuard（198.51.100.11）登录成功；root 登录禁用
- [x] UFW：active，保留 `198.51.100.6`（管理期 WG）与 `192.0.2.0/24`（LAN）的 22/tcp
- [x] 验收期间 `wg-quick@wg0`、NetworkManager、sshd、systemd-resolved、systemd-timesyncd active；验收后 WG 已销毁（`wg0` inactive/disabled、`/etc/wireguard` 空），其余服务 active；`systemctl --failed` 为 0
- [x] Limine direct 默认项；fstab 与 `/tmp` bind；两个内核均安装
- [ ] 蓝牙 `btusb`/`hci0` 配对与 BLE 扫描
- [ ] CS4206 枚举、扬声器→内置麦回环、组合耳机口
- [ ] `bcm5974` 键盘/触控板手势
- [ ] UVC 摄像头录帧与 `pantheon-camera-v4l2`
- [ ] `mbpfan`、电池容量、温度
- [x] deep S3 合盖短睡眠：6m28s（AC=0；容量 40→39；Wi-Fi/桌面/设备恢复；单次挂起、无重启）
- [x] deep S3 合盖长睡眠：4h30m40s（AC=0；单次挂起、无重启、开盖唤醒；Wi-Fi/桌面/设备恢复；IP 变 .107）
- [x] `SLEEP_MODE=deep` 写 `/etc/default/limine` + `/boot/limine.conf`，重建 initramfs 并重启验证（cmdline 含 `mem_sleep_default=deep`，运行时 `[deep]`，verify 0 FAIL/0 WARN）
- [ ] 长睡眠功耗受控复测（长测 BMS 读数异常）
- [ ] SD 读卡器、雷电 1 外设
- [x] `lightdm`/gala/greeter active；`systemctl --failed` 0
- [x] `verify.sh --model macbookair5-2`：0 FAIL / 0 WARN
- [x] 验收后执行 `finish-bootstrap` 销毁 WG 本地凭据，现经 LAN 管理（当前 Wi-Fi DHCP `192.0.2.107`，长睡眠前 `.105`；有线 `.108` 未接）；服务器端 peer 未改动
