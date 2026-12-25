# MacBookAir4,2 兼容性与已知坑

> **状态：2026-12-21 已实装 CachyOS 7.3.9 + Pantheon Wayland，完成完整 bootstrap、
> verify、相机、deep S3 与 DNS 锁死。** 机型：MacBook Air (13-inch, Mid 2011)，
> OS X 10.8.5 (12F45)，Boot ROM `135.0.0`，SMC `1.73f66`，无 T1/T2。
> 本文开头是安装后的实测结果；§2 中标注“预期/待验证”的文字是安装前排查笔记，最终以
> §1 与 §4 为准。标 ✅ 已实测，⚠️ 部分/已知问题，❓ 未测。

## 1. 总表（Linux 实装后）

| 部件 | 状态 | 驱动 / 组件 | 说明 |
|---|---|---|---|
| CPU / 调度 | ✅ | `intel_pstate` / ppd | CachyOS 7.3.9；未单独调 |
| 核显 | ✅ | `i915` | Pantheon Wayland；无完整 Vulkan |
| 屏幕 / 亮度 | ⚠️ | `i915` | 画面正常；亮度/Fn 未单独确认 |
| 存储 | ✅ | `ahci` | Apple 256 GB SATA |
| Wi-Fi（BCM43224） | ⚠️ | `broadcom-wl-dkms` | `wl` 加载；用户连接 `Home_5G`（凭据不记录）；长睡眠期间 unmanaged；per-link DNS 已锁 |
| 蓝牙（BCM20702A1） | ⚠️ | `btusb` | `hci0`、bluetooth active；未配对 |
| 音频（CS4206） | ⚠️ | `snd-hda-codec-cs420x` | CS4206 + HDMI 枚举；物理听感未确认 |
| 键盘 / 触控板 | ✅ | `hid_apple` / `bcm5974` | verify PASS |
| 摄像头 | ✅ | `uvcvideo` + `pantheon-camera-v4l2 9.0.0-3` | 用户确认画面正常（v2 ISA 修复后） |
| 电池 / 温度 | ⚠️ | `applesmc` | 容量约 74%，循环 473 |
| 风扇 | ✅ | `mbpfan` | active，风扇可见 |
| Vulkan / 水果忍者 | ⚠️ | — | HD 3000 无完整 Vulkan；`WINE_GAMES` 排除 |
| 睡眠 | ✅ deep | `mem_sleep_default=deep` | 三次合盖（含 13h17m 长睡眠）；s2idle 未测 |
| 雷电 1 | ❓ | `thunderbolt` | 未接外设 |
| SD 读卡器 | ❓ | — | 未测 |
| 以太网 | ✅ USB | AX88179 | 用于安装/管理；无内置 |
| T1 / T2 | — | — | 无 T2 |

## 2. 已知坑与处理

### 2.1 与 MacBookAir5,1 芯片相似，但不要照抄结论

- 同是 10.8.5、BCM43224、BCM20702A1；但本机是 13 英寸 Mid 2011（`MacBookAir4,2`），Air5,1 是
  11 英寸 Mid 2012（`MacBookAir5,1`）。
- 明确不同：音频 layout **91 vs 85**、摄像头 UVC **05ac:850a vs 05ac:8510**、键盘 USB
  **05ac:024c vs 05ac:0249**、GPU HD 3000 vs HD 4000、内存 4 GB vs 8 GB、雷电固件 8.1 vs 23.4。
- 安装后要用本机 `lspci` / `lsusb` / `dmesg` / `verify.sh` 重新确认；不要直接复制 Air5,1 的
  实测日志。
- 仍可参考 Air5,1 的排障顺序（Wi-Fi `wl`、Linux `.hcd` 问题、UVC mmap 等），但结论要以本机为准。

### 2.2 Wi-Fi：预期 `wl`，先让安装器/chwd 自己选

- PCI `14e4:4353` = BCM43224。macOS 用 `AirPort.Brcm4331` 匹配；Linux 侧预计 CachyOS/chwd 会装
  `broadcom-wl-dkms`（`wl`）并 blacklist `brcmsmac`/`bcma`/`b43`/`ssb`。
- **不要**在没有验证前手动卸载 `broadcom-wl`、删除黑名单或切换 `brcmsmac`；先保留安装器给的
  网络路径，再单独测 2.4/5 GHz、吞吐和睡眠恢复。
- 不要使用 macOS 的 Wi-Fi kext/blob，它们不能给 Linux 用。
- 检查：
  ```bash
  lspci -nnk -d 14e4:4353
  iw dev
  nmcli device wifi list
  dkms status
  dmesg | grep -iE 'wl:|BCM4353|brcm'
  ```

### 2.3 蓝牙：USB，不要套用 UART 配置

- USB `05ac:821f`；预期 `btusb` + `hci0`，不使用 `8250_dw`/`hci_uart`。
- macOS 的 `.dfu` 不是 Linux `.hcd`。本次未安装 `broadcom-bt-firmware`；只有在 `dmesg`
  明确请求 `BCM20702A1-05ac-821f.hcd` 时才补。
- 检查：
  ```bash
  lsusb | grep -i 821f
  dmesg | grep -iE 'bluetooth|btusb|hci0|firmware'
  bluetoothctl show
  ```

### 2.4 音频：CS4206，layout 91

- Codec `0x10134206`；SSID `106b:5b00`；layout-id 91。预期主线 `snd-hda-codec-cs420x`，
  不需要 `snd-hda-macbookpro-dkms`、`macbook12-audio-driver` 或 CS8409 驱动。
- macOS 的 `layout91.xml` / `Platforms.xml` 只作 GPIO/路由排障参考，不要放进 `/lib/firmware`。
- 安装后做扬声器→内置麦回环，并检查组合耳机口；如无声，先看 codec 是否枚举和 pin 路由，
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

- USB UVC `05ac:850a`；没有 BCM1570。`/dev/video0` 捕获、`/dev/video1` metadata，`uvcvideo`。
- `io-mode=mmap` 成功（640×480 YUY2，约 15 fps），`io-mode=rw` 报 driver does not support IO method 1。
- 预编译 `pantheon-camera-v4l2 9.0.0-2` 是 x86-64-v3，Sandy Bridge 上 `io.elementary.camera`
  报 `CPU ISA level is lower than required`；已重建 `9.0.0-3`（x86-64-v2），用户确认桌面画面正常。
- 不要装 facetimehd；`CAMERA_DEVICE=/dev/video0`、`CAMERA_IO_MODE=mmap`。

### 2.7 存储、ESP 与 macOS 保留

- 最终分区：`sda1` Debian EFI、`sda2` macOS、`sda3` Recovery、`sda4` 空 vfat、`sda5` Debian 13、
  `sda6` 4 GB vfat `/boot`、`sda7` 156.3 GB btrfs（`@` 等子卷）、`sda8` 12.8 GB swap。
- 保留 macOS 10.8.5 与 Debian 13；`sda1`/`sda2`/`sda3`/`sda5` 未改。
- 盘是 SATA（`ahci`），不是 NVMe，无 `t302`；不要套用 T2/Apple NVMe 的固件流程。
- EFI 原仅 209.7 MB；Limine 在 `sda6`；没有往 `sda1` 塞 Limine/覆盖通用 `Firmware.scap`。

### 2.8 电池、性能和 Vulkan

- 电池设计 6700 mAh、满充 4816 mAh（约 72%）、循环 473，macOS 报 Service Battery：
  属于老化电池，续航会差；若更换，验收时记录新旧容量。
- 4 GB 内存：安装/编译大包（WPS、字体、游戏）前注意磁盘和 swap；项目 `bootstrap.sh` 默认会把
  `/tmp` bind 到 `/var/tmp`，不要用 `--no-tmp-disk` 跳过。
- Intel HD 3000 无完整 Vulkan；`model.conf` 的 `WINE_GAMES="pvz angrybirds angrybirds-seasons"`
  排除了水果忍者。若用户要求装水果忍者，先确认 Vulkan 能跑；否则保持排除。

### 2.9 老系统与安全

- macOS 10.8.5 已停止安全更新；保留它只用于启动 macOS 和固件备份。日常使用建议装 Linux 后
  减少在 macOS 联网。
- 本机唯一已确认“坏”的部件是电池健康；其他功能需 Linux 安装后逐项验收。

## 3. Linux 验收结果

- [x] `lspci -nnk -d 14e4:4353`：`Kernel driver in use: wl`
- [x] Wi-Fi `wl` 加载、`wlan0` 扫描；用户已连接 `Home_5G`（凭据不记录）
- [x] 蓝牙 `btusb` / `hci0` / bluetooth active（未配对）
- [x] CS4206 + HDMI 枚举；`speaker-test` 已跑（物理听感未确认）
- [x] `bcm5974` 键盘/触控板
- [x] UVC `/dev/video0`/`video1`；相机 v2 应用用户确认
- [ ] SD 读卡器、雷电 1（有设备时）
- [x] `mbpfan` 风扇；电池容量约 74%、循环 473
- [x] deep S3 三次合盖通过（含 13h17m 长睡眠）；`mem_sleep_default=deep` 写入 Limine 并重启验证
- [x] `verify.sh --model macbookair4-2`：0 FAIL / 0 WARN（重启后 NTP 同步）

## 4. 实装后仍待

- Wi-Fi 睡眠后恢复（本次长睡眠期间 `wlan0` unmanaged）；蓝牙配对。
- 音频/耳机口物理听感；SD 卡、Thunderbolt 1 外设。
- s2idle 对照（当前选定 deep）。
- 电池老化（循环 473、约 74%）；长睡眠已测 13h17m（71%→57%）。
