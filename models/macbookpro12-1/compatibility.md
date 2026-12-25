# 兼容性矩阵与已知坑 — MacBookPro12,1

> 针对 `MacBookPro12,1`（MacBook Pro Retina 13" Early 2015，A1502）。
> 2026-12-17 macOS 12.7.6 采集；**2026-12-18 已安装 CachyOS 7.3.9-1-cachyos + Pantheon**，
> 执行了 `bootstrap.sh --desktop pantheon --audio --power ppd --keyd` 和 `verify.sh`。
> 下表是**真机实测**结果；⏳ 表示仍需人工/物理验证。
>
> **第二台（2026-12-21）**已实装 CachyOS 7.3.9 + Pantheon，`verify.sh` 0 FAIL / 0 WARN，
> 合盖 deep 睡眠 25m38s 与过夜 13h05m48s 通过（电量计读数异常）；硬件 ID 与第一台相同，
> 本文件结论沿用。第二台当前 Limine 菜单
> 没有 macOS 项，Option 键启动
> 仍待物理验证；实装与验收细节见
> [`hardware/summary-linux-2026-12-21.md`](hardware/summary-linux-2026-12-21.md)。

## 1. 总表

| 部件 | 状态 | 驱动/组件 | 实测备注 |
|---|---|---|---|
| CPU / 调度 | ✅ | `intel_pstate` / PPD / thermald | i5-5257U，2C/4T，15 W；thermald active；TLP 未装 |
| 核显 | ✅ 基本 | `i915` + Mesa | LightDM/Pantheon 启动；2560×1600 体验、Vulkan 未专测 ⏳ |
| 屏幕/亮度 | ✅ 基本 | `i915` backlight | `intel_backlight` 存在；物理亮度调节未自动测 ⏳ |
| Wi-Fi | ✅ **可用** | `brcmfmac` + linux-firmware | **无需板级 NVRAM**；5 GHz 5745 MHz，400/162–270 Mbit/s，约 -48 dBm；见 §2.1 |
| 蓝牙 | ✅（有温重启坑） | `btusb` + `apple-bt-recover` | 05ac:8290；温重启会 `BCM: Reset failed (-110)`，已加恢复；见 §2.2 |
| 音频 | ⚠️ 部分 | `snd-hda-codec-cs420x` | 440 Hz 扬声器→麦回环通过；100 Hz 低音回环弱/异常，woofer 仍待解决；见 §2.3 |
| 摄像头 | ✅ | `facetimehd` 0.7.2 + 5.60.0 | `/dev/video0`，1280×720 YUYV 抓帧成功；见 §2.4 |
| 键盘/触控板 | ✅ 基本 | **USB `bcm5974` + `hid_apple`** | 不是 applespi/SPI；按键/手势未自动化；Force 压感不完整 ⏳ |
| 电池/温度 | ✅ | `applesmc` + upower | 98 循环，健康度约 82.3%；AC 未接时 Discharging；充电阈值不可设 ⏳ |
| 风扇 | ✅ | `applesmc` + `mbpfan` | 单风扇，mbpfan active，空闲约 1287 RPM；曲线未调 ⏳ |
| 睡眠 | ✅ **deep** | deep S3 + `lid0-wakeoff` | 必须关闭 LID0 唤醒；RTC 2m6s 测试通过；开盖唤醒不可用；见 §2.5 |
| 雷电 2 | ⚠️ 未验证 | `thunderbolt` | 驱动加载，无外接设备；热插拔/睡眠恢复未测 ⏳ |
| 存储 | ✅ | `ahci` + btrfs | Apple SSD SM0128G 128 GB；**PCIe AHCI，不适用 NVMe D3cold** |
| 读卡器 | ⚠️ 未验证 | SD/USB | 05ac:8406；未插卡 ⏳ |
| T2 / T1 | 不适用 | — | 无 T2、无 T1 |

项目验收：`bootstrap.sh` **RC=0**；`verify.sh --model macbookpro12-1` **0 FAIL / 0 WARN**；
`systemctl --failed` 为空。NTP 在刚开机时可能短暂显示未同步（约 1 分钟后通过；`ntp.ntsc.ac.cn`
常超时，最终由 `time.apple.com` 完成同步）。

## 2. 已知坑与修复

### 2.1 Wi-Fi BCM43602：本机实测**不需要** NVRAM

- 设备：BCM43602 `14e4:43ba`，`boardid 0x133`，`boardrev 0x1315`，驱动 `brcmfmac`。
- 本机 `/lib/firmware/brcm/` **没有** `brcmfmac43602-pcie.txt`；只有
  `brcmfmac43602-pcie.bin` / `.ap.bin`。仍直接连上 Home_5G（5745 MHz，40 MHz，400 Mbit/s，
  约 -48 dBm）。`dmesg` 有 `no clm_blob` / `no txcap_blob`，但不影响当前 5 GHz 使用。
- 结论：项目 `MacBookPro13,2` 的“BCM43602 必须 NVRAM”经验**不能直接套到 12,1**。
  不要把 kernel bug 193121 的 NVRAM 当成安装前置步骤；本机未安装它。
- 仍需注意：
  - 不要装 `broadcom-wl`/`bcmwl`，只能用内核 `brcmfmac`；
  - 监管域 `iw reg get` 当前为 global `country CN`；如果后续出现频段/功率异常，再考虑
    `cfg80211.ieee80211_regdom=CN` 或补 `clm_blob`；
  - 12,1 社区提到过 `brcmfmac` runtime PM 导致 probe 失败、`chip backplane type 15 is not supported`
    的情况；如以后遇到，再关闭该 PCI 设备的 runtime PM（不是本机当前问题）；
  - 本机 deep 睡眠后 5 GHz 仍连接（§2.5），不需要 s2idle 重载 hook。
- 回退参考：kernel bug 193121 / omarchy PR #7487 的 NVRAM 路径仍然有效，但仅作为排查手段。

### 2.2 Apple USB 蓝牙温重启问题（BCM20703A1 / 05ac:8290）

**现象**：一次温重启后：

```text
Bluetooth: hci0: command 0x0c03 tx timeout
Bluetooth: hci0: BCM: Reset failed (-110)
bluetoothctl: No default controller available
```

冷启动时控制器正常（`BCM: chip id 102 build 0729` / `product 05ac:8290`）；
`modprobe -r btusb` 重载不能恢复。

**原因/修复**：这是 Apple Broadcom USB 蓝牙在温重启后芯片保持供电、首次 HCI reset 超时的已知问题
（05ac:8294 在 iMac17,1 上、05ac:8290 在 2015 Mac 上均有报告）。给该 USB 设备所在 xHCI 端口
**断电再上电**（`usb1-port3/disable` 写 1→0）可恢复控制器（本机手工验证成功）。

项目新增并已安装：

- `scripts/cachyos/install-apple-bt-recover.sh`
- `apple-bt-recover.service`（开机后检测不到控制器时执行端口断电）
- `/usr/lib/systemd/system-sleep/apple-bt-recover`（resume 后重启该 oneshot）
- 服务只匹配 `05ac:8290/8294`，没有该设备时 no-op；也适用于 `MacBookPro11,5` 等同类芯片。

**未做/注意**：没有 `.hcd` 需要安装；macOS 的 `20703_8290.dfu` 不是 Linux `.hcd`，不要转换。
蓝牙配对、音频、键鼠连接没有自动化测试，待人工验证。

### 2.3 音频 CS4208：440 Hz 链路通过，woofer 仍未解决

- 硬件：CS4208（`0x10134208`），SSID `0x106b7b00`，layout-id 123；
  `snd_hda_codec_cs420x` 生效，`line_outs=2`（0x12/0x13）、耳机 0x10。
- 控件：`Master` 63%、`Speaker`/`Bass Speaker` 100%、`Headphone` off、`Auto-Mute` disabled。
- 440 Hz 回环（内置扬声器 → 内置麦）：录音 RMS ≈ 1986/32768，440 Hz 分量显著，链路可用。
- 100 Hz 低音测试：录音 RMS 很高但频谱主要落在亚声频/低频噪声，100 Hz 分量弱且不稳定；
  无法证明 woofer 正常。与 `omacom/omarchy#12217` 的已知问题一致，**未安装第三方音频驱动**。
- **不要**套用 `scripts/cachyos/install-cs4208-speaker.sh` / `macbook12-audio-driver`：它只支持
  MacBook9,1/MacBook10,1；`leifliddy/macbook12-audio-driver` issue #87 也报告 12,1 装后仍无扬声器。
- 若只求可用：耳机/高音单元可用，woofer 暂缺；若必须修 woofer，需单独研究 TDM/class-D 路径，
  不要阻塞日常使用。本机 `firmware/macos-only/.../applehda/layout123.xml` 可作参考。
- 耳机插拔、麦克风、物理听感待人工确认。

### 2.4 摄像头（BCM1570）

- `facetimehd-dkms 0.7.2` + `facetimehd-data 5.1.5769-2` 已安装，模块加载。
- `/dev/video0`：1280×720 YUYV/YVYU @ 30fps；`v4l2-ctl` mmap 抓帧成功
  （1,843,200 字节；Y 均值 62.9 / 标准差 37.1，不是黑帧）。深度睡眠后再次抓帧也成功。
- 模型 `CAMERA_IO_MODE="rw"`，Pantheon Camera 用 `pantheon-camera-v4l2`；应用内画面待人工确认。
- 本机 macOS 12.7.6 的 `AppleCameraInterface 7.9.1` 仍带 ISP 段（5.60.0），仓库已有固件。

### 2.5 睡眠：deep 可用，但必须关闭 LID0 唤醒

- 当前：`mem_sleep=s2idle [deep]`，cmdline 含 `mem_sleep_default=deep`；
  `model.conf`：`SLEEP_MODE="deep"`、`SLEEP_HOOKS="0"`、`SLEEP_LID_WAKE="off"`。
- **LID0 默认开启时**：`PM: suspend entry (deep)` 14:36:35 → `PM: suspend exit` 14:36:43，
  仅 8 秒即被唤醒（RTC wakealarm 仍在未来）——12,1 的已知开盖立即唤醒问题。
- **2026-12-18 15:01 复测**：临时恢复 LID0 enabled（XHC1 也 enabled），用户确认不触碰机器，
  RTC 设在 15:03:17；实际 15:01:18 entry → 15:01:29 exit，11 秒即醒。随后恢复 LID0 disabled。
  因此这次不是（至少不只是）误操作，LID0 启用仍会立即唤醒。
- **关闭 LID0 后**（`lid0-wakeoff.service`，当前 `LID0 S4 *disabled`）：
  RTC wakealarm +120s 的 deep 睡眠 14:40:54 → 14:43:00（2m6s，单次、无重启）。
  唤醒后 Wi-Fi 5 GHz、蓝牙、LightDM、`/dev/video0`、`bcm5974` 均恢复，failed_units=0。
- 代价：**开盖不会唤醒**，需要按电源键；USB 键鼠等其它唤醒源保留。
- 电池读数异常：`ADP1_online=0` 时 `charge_now` 4,210,000→4,335,000 µAh（capacity 65→67），
  不能用来计算耗电。合盖长睡眠、开盖唤醒、s2idle 对比均未做。
- 未安装 thunderbolt/brcmfmac/applespi 睡眠 hook；`apple-bt-recover` 的 resume hook 已安装。
- 原始记录：[`hardware/sleep-test-deep-2026-12-18.log`](hardware/sleep-test-deep-2026-12-18.log)。

### 2.6 键盘/触控板：USB bcm5974，不是 applespi

- Linux `lsusb`：`05ac:0273 Apple, Inc. Internal Keyboard/Trackpad (ISO)`；
  `usbhid` + `bcm5974` + `hid_apple`。`/proc/bus/input/devices` 有
  `Apple Inc. Apple Internal Keyboard / Trackpad` 与 `bcm5974`。
- `applespi` 模块会自动加载，但只打印 `USB interface already enabled`，不绑定设备；
  **不要**照 13,2/14,1 配 applespi 的 `modules-load.d` 或睡眠 hook。
- Fn 模式在 `hid_apple`（默认媒体键优先）；如要 F1–F12：写
  `/etc/modprobe.d/hid_apple.conf` 的 `options hid_apple fnmode=2`，重建 initramfs 后重启。
- 触控板 Force 压感在 Linux 不完整；点击/拖动/多点手势待人工验证。

### 2.7 GPU、显示与 Vulkan

- Iris 6100（Broadwell Gen8）`i915` 已加载，LightDM/Pantheon 可启动；2560×1600。
- Broadwell 支持 Vulkan 1.0（ANV）；4 个 Wine 游戏前缀已安装，但游戏实际启动/Vulkan 未测 ⏳。
- 若高分屏卡顿可考虑降分辨率，但项目目标是保持 Retina。

### 2.8 存储与双系统现状

- `sda1` 200M Apple EFI（原 `EFI/APPLE` 未动）；`sda2` 29G APFS/macOS；
  `sda3` 8G swap；`sda4` **4G ESP `/boot`**（Limine）；`sda5` 71.8G btrfs/CachyOS。
- 根分区约 15G 已用、57G 可用；`/boot` 303M 已用、3.7G 可用。
- Limine 默认启动 CachyOS，菜单保留 macOS；macOS 数据仍有 APFS 容器。
- 原 Apple ESP 只有 209.7 MB，不足以装 Limine/GRUB；已新建 4 GB ESP，不要格式化 `sda1`。
- FileVault 仍 Off；SIP `Custom Configuration`（NVRAM `csr-active-config=0x14`），
  NVRAM 有 Boot Camp 痕迹但无 Windows 分区。按非标准 macOS 对待，重要数据另备份。
- 本机是 PCIe AHCI SSD，**不要**套 10,1/13,2 的 NVMe D3cold 规则。

### 2.9 未完成 / 待人工验收

- [ ] 耳机/麦克风/外放物理听感（440 Hz 回环已通过；woofer 低音仍弱/异常）
- [ ] 蓝牙配对、蓝牙音频/键鼠
- [ ] 合盖长睡眠、开盖唤醒（已明确禁用，需按电源键）
- [ ] s2idle 对比测试（当前选 deep）
- [ ] Thunderbolt 2 接设备、睡眠恢复
- [ ] SD 读卡器、键盘快捷键/Fn、触控板多点手势、Force 按压
- [ ] 摄像头在 Pantheon Camera 应用内画面
- [ ] 2560×1600 桌面流畅度、Vulkan/游戏
- [ ] TLP 与 mbpfan 长期调优（thermald 已启用）

## 3. 下一步建议

1. **物理验收**上列未完成项；尤其听一下内置扬声器低音，确认是否与 `omarchy#12217` 一致。
2. 问题定位优先级：若蓝牙在另一端设备配对失败，先看 `journalctl -u apple-bt-recover.service`
   与 `dmesg | grep -i hci0`；若合盖后仍立即唤醒，复查 `LID0` 是否在别的启动路径被重新使能。
3. 若希望更“macOS”的睡眠体验，可研究只对“合盖状态”禁用 LID0 的动态方案；当前是全局关闭，
   代价是开盖不唤醒。
4. 可选改进：补 `clm_blob`/`txcap_blob`、调 regulator、TLP、mbpfan 曲线；不要改
   BCM43602 驱动为 `broadcom-wl`。
5. 长期维护：目标机不要保留部署仓库（本机临时部署在 `/var/tmp/intel-macbook-linux-tricks`，

## 4. 验收命令

```bash
sudo ./scripts/cachyos/verify.sh --model macbookpro12-1
# 期望：0 FAIL；NTP 刚开机可能短暂 WARN，稍等重跑

lspci -nnk -d 14e4:43ba        # Wi-Fi 驱动
iw dev wlan0 link              # 5 GHz / 速率
bluetoothctl show              # 蓝牙控制器
ls /dev/video0                 # 摄像头
cat /sys/power/mem_sleep       # s2idle [deep]
grep LID0 /proc/acpi/wakeup    # 应为 *disabled
systemctl is-active lid0-wakeoff apple-bt-recover lightdm mbpfan keyd
sensors                        # 温度/风扇
```

## 5. 参考

- [Arch Wiki Laptop/Apple](https://wiki.archlinux.org/title/Laptop/Apple)（12,1/11,4+ 条目）
- [kernel bug 193121](https://bugzilla.kernel.org/show_bug.cgi?id=193121)（BCM43602 NVRAM，本机未使用）
- [omarchy PR #7487](https://github.com/omacom/omarchy/pull/7487)（BCM43602 NVRAM）
- [omarchy #12217](https://github.com/omacom/omarchy/issues/12217)（MacBookPro12,1 CS4208 woofer）
- [leifliddy issue #87](https://github.com/leifliddy/macbook12-audio-driver/issues/87)（12,1 扬声器）
- [omarchy #12120](https://github.com/omacom/omarchy/issues/12120) /
  [PR #15413](https://github.com/omacom/omarchy/pull/15413)（Apple USB Broadcom 蓝牙温重启 reset）
- [Chamal1120/macbookpro-12-1-linux-fix-files](https://github.com/Chamal1120/macbookpro-12-1-linux-fix-files)
  （LID0/USB 唤醒、iwd）
- [lakotamm/Macbook_Pro_Early_2015_A1502_Linux_Fedora](https://github.com/lakotamm/Macbook_Pro_Early_2015_A1502_Linux_Fedora)
  （deep、LID0、macfand、tlp 经验）
- 项目同芯参考：[13,2 compatibility](../macbookpro13-2/compatibility.md)、[10,1 hardware](../macbook10-1/hardware.md)
