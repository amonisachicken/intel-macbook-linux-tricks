# 兼容性矩阵与已知坑

> 针对 `MacBookPro14,1`（2017 13" 功能键版）。状态来自社区资料 + 本机硬件实测，
> 标"待实测"的项目要等真正装完 CachyOS 才能定论。
>
> **同型号第二台**（原装 Apple SSD，电池 568 循环）于 2026-12-15 采集；2026-12-16 已安装
> CachyOS 7.3.8 双系统（保留 macOS、独立 4 GB ESP），并完成完整 bootstrap。软件层
> `verify.sh` 为 0 FAIL；扬声器/耳机实际出声、摄像头实际成像、触控板手势、亮度/音量键和
> 合盖睡眠唤醒仍待物理验收。macOS 侧是否已升级 13.7.8/处理 FileVault 未在 Linux 下复核。
> 差异见 [`hardware.md`](hardware.md) §1.1 与 [`firmware/MACOS-ONLY.md`](firmware/MACOS-ONLY.md)，
> 安装记录见 [`README.md`](README.md) §第二台。

## 1. 总表

| 部件 | 状态 | 使用的驱动/组件 | 备注 |
|---|---|---|---|
| CPU / 调度 | ✅ 开箱可用 | `intel_pstate` / `schedutil` / BORE | 15 W 双核，注意散热 |
| 核显 | ✅ 开箱可用 | `i915` + Mesa | 4K 外接、VA-API 正常 |
| 屏幕/亮度 | ✅ 基本可用 | `i915` backlight | 闪屏则 `i915.enable_psr=0` |
| NVMe | ✅ 开箱可用 | `nvme` | 第三方 KIOXIA 盘，无坑 |
| Wi-Fi | ✅ 开箱可用 | `brcmfmac` | 需关省电 |
| 蓝牙 | ✅ 可用（有坑） | `8250_dw` + `hci_uart` | 见 §2.1 |
| 音频 | ⚠️ 需第三方驱动 | `snd-hda-macbookpro` DKMS | 见 §2.2 |
| 键盘 | ✅ 可用 | `applespi` | 功能键可重映射 |
| 触控板 | ⚠️ 基本可用 | `applespi` + `libinput` | 无 Force Touch 压感 |
| 摄像头 | ✅ 可用 | `facetimehd` DKMS | `/dev/video0`，见 §2.3 |
| 电池/温度/风扇 | ✅ 可用 | `applesmc` + `mbpfan` | 无充电阈值 |
| 睡眠 | ✅ s2idle + TB hook | s2idle | deep 下雷电 resume 约 40s，见 §2.4 |
| 雷电 3 | ✅ 基本可用 | `thunderbolt` + `bolt` | 热插拔 |
| 键盘背光 | ✅ 可用 | `applesmc` | |
| 环境光传感器 | ❌ 不可用 | — | 手动亮度 |
| Touch Bar / Touch ID | — | 本机型没有 | |

## 2. 已知坑与修复

### 2.1 蓝牙：三个"千万不要"

**症状**：`bluetoothctl` 显示 `No default controller available`；`hciconfig` 没有 `hci0`；
`dmesg` 里 `Patch command fc4c failed (-16)` 或 HCI timeout。

| 千万不要 | 原因 |
|---|---|
| `blacklist 8250_dw` / `install 8250_dw /bin/false` | 没有 `ttyS4`，`hci_uart` 无从绑定，蓝牙彻底消失 |
| 安装 `bcm4350-firmware` 并把 `BCM-0a5c-6412.hcd` 链成 `BCM.hcd` | 那是 **C5** 修订的固件，这台是 **C0**，打补丁会令芯片无响应 |
| 热卸载 `hci_uart` 后再 `modprobe 8250_dw` | 已知内核 oops（`dw8250_probe` 空指针），只能重启 |

**正确做法**：

```bash
# /etc/modules-load.d/apple-bluetooth.conf
8250_dw
hci_uart
```

确保 `/etc/modprobe.d/` 里没有禁用 `8250_dw` 的条目（`bootstrap.sh` 会自动检查并备份原文件）。
装完重启，`bluetoothctl show` 应能看到 `Controller 8C:85:90:...`。

> 传闻 CachyOS 安装镜像自带一份 `blacklist-serial.conf`。装完先用
> `grep -r 8250_dw /etc/modprobe.d/` 查一下，有就删掉相关行再重启。

### 2.2 音频：CS8409 需要 DKMS

**症状**：`aplay -l` 有 card，`alsamixer` 推满也没声音；耳机/扬声器都哑。

**原因**：CS8409 是 Apple 定制的 HDA codec，扬声器功放（SSM3515）靠 GPIO/I2C 上电，
主线 `snd-hda-codec-cs8409` 不碰这些线。

**修复**：

```bash
# 需要 paru 或 yay
sudo pacman -S --needed dkms linux-cachyos-headers base-devel
paru -S snd-hda-macbookpro-dkms-git
sudo reboot
# 验证
aplay -l && speaker-test -c2 -twav -l1
```

注意：
- 内核每次大版本升级后 DKMS 会重编；若失败，先 `dkms status` 看日志。
- 该驱动对 6.17+ 的内核源码目录重组做了适配，CachyOS 7.x 理论可用，但**必须实测**。

### 2.3 摄像头：BCM1570 已可驱动

- 固件不在独立的 `AppleCameraInterface.kext` 文件里（macOS 13 只剩壳），但仍嵌在
  `SystemKernelExtensions.kc` 的 `AppleCameraInterface` 二进制内；已从 KC 解出（与 macOS 10.14.6
  的同一固件同哈希），放在 `firmware/facetimehd/firmware.bin`。
- 使用树外 DKMS `facetimehd-dkms 0.7.2`；在 `linux-cachyos 7.3.7` 上已编译、加载并出图：
  `/dev/video0`，1280×720 JPEG 采集成功。
- 安装：
  ```bash
  sudo ./scripts/cachyos/install-facetimehd.sh
  ```
  脚本会安装缓存包、固件、`/etc/modules-load.d/facetimehd.conf`，并尝试加载模块。
- 内核升级后 DKMS 需重编；失败时检查 `dkms status`。
- 成像质量/白平衡可能一般；日常会议仍可优先外置 UVC 摄像头。

### 2.4 睡眠/唤醒

- **本机型默认：s2idle + Thunderbolt/brcmfmac/applespi 三个 sleep hook。**
  - `thunderbolt-unload`：仅 s2idle 时卸载 thunderbolt，恢复后重载；
  - `brcmfmac-unload`：仅 deep 时卸载 `brcmfmac_wcc`/`brcmfmac`，s2idle 下不动；
  - `applespi-reset`：唤醒后重载 applespi，修复触摸板失联/畸形 SPI 包。
- s2idle 实测唤醒约 5 秒，雷电、Wi-Fi、蓝牙均保留；代价是待机耗电高于 deep。
- deep S3 的取舍：
  - 保持 thunderbolt 驱动加载：雷电保留，但唤醒约 **40 秒**
    （`tb_cfg_read -108` / `tb_resume_noirq` 超时）；
  - 睡前卸载 thunderbolt：唤醒快，但 host router 停在 D3cold，
    probe `-EINVAL`，雷电掉线；
  - 因此 deep 不再作为默认。
- 直接 deep 且无 hook 时，BCM4350 恢复后还会出现 `brcmf_* -5`、
  `MMIO read failed: 0xffffffff`；只能彻底断电恢复。
- 切换睡眠模式：
  ```bash
  sudo ./scripts/cachyos/set-mem-sleep.sh s2idle
  sudo ./scripts/cachyos/set-mem-sleep.sh deep
  sudo reboot
  ```
- `pcie_port_pm=off`、`thunderbolt.host_reset=0`、`clx=0` 均已实测无效或会使
  Thunderbolt probe 失败，不要使用。
- 若唤醒后黑屏/花屏：先试 `i915.enable_psr=0`，再试 `acpi_osi=Darwin`（后者影响面大，最后再试）。
- 若唤醒后键盘/触控板失灵且 `dmesg` 出现
  `applespi: Received corrupted packet ... tp-len 48`：`applespi-reset` hook 会在
  唤醒后自动重载驱动；也可手动 `sudo modprobe -r applespi && sudo modprobe applespi`。

### 2.5 风扇与温度

- 默认 SMC 曲线偏"安静优先"，编译时会先烫后转。
- `mbpfan`（AUR `mbpfan-git`）+ 本机型 `config/mbpfan.conf`（55 °C 起转、72 °C 全速）。
- 2017 13" 是双热管单风扇，清灰/换硅脂对十年老机收益很大。

### 2.6 Wi-Fi 延迟抖动

Broadcom 在 Linux 下默认开省电，表现为 ping 抖动、视频会议卡顿：

```bash
# 立即生效
sudo iw dev wlan0 set power_save off
# 持久化：见 ../../configs/NetworkManager/99-macbook-wifi-powersave.conf
```

### 2.7 HiDPI

- 227 PPI，1× 太小、2× 太大。KDE Wayland 用 1.5×（或 1.6×）最舒服。
- XWayland 应用可能模糊：尽量用 Wayland 原生应用；Electron 应用加 `--force-device-scale-factor=1.5`。
- Firefox：`about:config` → `layout.css.devPixelsPerPx = 1.5`。

## 3. 不同 Intel Mac 的差异（复现时注意）

| 世代 | 机型 | Wi-Fi | 音频 | 摄像头 | 键盘/触控板 | 备注 |
|---|---|---|---|---|---|---|
| 2013–2015 | MacBookPro11,x / 12,x | BCM4360（`14e4:43a0`），`brcmfmac` 支持有限，常需 `broadcom-wl-dkms` | CS4208（`snd_hda_codec_cs4208`，主线可用） | BCM1570，`facetimehd` **可用**（固件在老 kext 里） | USB 键盘/触控板，`bcm5974`/`hid-multitouch` | 反而更容易 |
| 2016–2017 | MacBookPro13,x / 14,x | BCM4350，`brcmfmac` 开箱可用 | CS8409，需 DKMS | BCM1570，基本不可用 | SPI，`applespi` | **本项目目标** |
| 2018+ | MacBookPro15,x+ / Air8,x+ | BCM4377/4378/4387 | 视机型 | 视机型 | SPI/USB 混合 | **T2，改用 t2linux** |

复现脚本已按机型做分支：`bootstrap.sh` 检测到 T2 世代会直接退出。

## 4. 验收清单（装完逐项打勾）

```bash
sudo ./scripts/cachyos/verify.sh
```

- [ ] Wi-Fi 能连、`iw dev` 有接口、无 rfkill
- [ ] `bluetoothctl show` 有 controller，能配对鼠标/耳机
- [ ] `aplay -l` 有 card，`speaker-test` 有声，耳机自动切换
- [ ] 键盘、触控板、双指滚动正常；亮度/音量键有反应
- [ ] `sensors` 能看到风扇与核心温度；风扇会随负载起转
- [ ] 合盖睡眠 30 分钟，掉电 < 3%
- [ ] 外接显示器/扩展坞正常
- [ ] `fstrim.timer` 已启用
