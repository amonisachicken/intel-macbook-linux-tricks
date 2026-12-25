# 兼容性矩阵与已知坑 — MacBookAir8,2（T2）

> 机型：MacBook Air (Retina, 13-inch, 2019)，`MacBookAir8,2`，i5-8210Y / 8 GB / 256 GB。
> macOS 14.8.8 实机采集：2026-12-13。**状态：尚未装 Linux**——本文件把"会发生什么、怎么绕"先写清楚，
> 装完按 §4 打勾，并在 §5 记实测结果。
>
> 结论来源：t2linux wiki（state / preinstall / arch / audio）、CachyOS 官方 T2 指南、本机实测。

## 1. 总表

| 部件 | Linux 支持 | 上游与否 | 本机需要做什么 |
|---|---|---|---|
| 内置 SSD（AP0256N） | 🟢 可用 | 🟢 内核 5.4+ | 无；`nvme` 直接识别。**注意分区别选错** |
| 屏幕 / 核显 UHD 617 | 🟢 可用 | 🟡 部分 | `i915`；`intel_iommu=on iommu=pt pm_async=off` |
| USB / 雷电 3 | 🟢 可用 | 🟢 | 若 TB 异常加 `pcie_ports=native` |
| 键盘 / 触控板 | 🟢 可用（靠 t2bce） | 🔴 树外 | 需要 `t2bce`；**没有它就完全不能用内置键鼠** |
| Wi-Fi BCM4355 | 🟢 可用（要 macOS 固件） | 🟢 brcmfmac | 4 个 apple 变体固件；iwd 或 `feature_disable=0x82000` |
| 蓝牙 BCM4355（UART） | 🟡 部分 | 🟢 | 不需要 `.hcd`；实机待验证 |
| 摄像头 FaceTime HD | 🟢 可用（靠 t2bce） | 🔴 树外 | `uvcvideo`；设备由 t2bce 暴露 |
| 音频（扬声器/耳机/麦克风） | 🟢 可用 | 🔴 树外 | `t2bce` 音频 + `t2-better-audio`/`apple-t2-audio-config` |
| 风扇 | 🟢 可用 | 🔴 树外 | `t2fanrd`（**不是** mbpfan） |
| 睡眠 | 🟡 部分可用 | 🟢 + t2bce | 只能 `s2idle`；BCE/音频/VHCI 的挂起恢复由 t2bce 管 |
| Touch ID | 🟡 部分可用 | 🔴 树外 | `kait2en`；只能用 macOS 里已注册的手指 |
| 环境光传感器 | 🟡 | 🔴 | 挂在 T2 上，走 t2bce；自动亮度不必期待 |
| T2 视频编码器（Sidecar） | 🔴 不可用 | — | macOS 专属 |

**一句话**：这台机器的可用性 90% 取决于 `t2bce` 这套树外驱动和 `linux-t2` 系列的补丁，
而不是本项目里的机型配置。所以装机路线是 **t2linux/CachyOS 负责内核与引导，本仓库负责桌面/应用层与机型档案**。

## 2. 已知坑与修复

### 2.1 Wi-Fi：固件必须从 macOS 取（本项目第一例）

`linux-firmware` 里有 `brcmfmac4355-pcie.bin`（非 apple 变体），但 T2 机器的芯片会因为板级 OTP
去请求 **`brcmfmac4355c1-pcie.apple,hawaii-YSBC-u-4.3.bin`** 这一类文件名，加载失败后：
网卡能枚举、`wlan0` 存在、但扫不出任何网络（或只有 2.4G / 握手失败）。

本机 `ioreg` 已经给出确切请求：

```
Firmware=hawaii.trx  TxCap=hawaii-X2.txcb  Regulatory=hawaii-X2.clmb  NVRAM=P-hawaii-X2_M-YSBC_V-u__m-4.3.txt
```

三个办法，任选一个：

**A. 用本仓库已经提取好的产物（推荐，已验证哈希）**

```bash
# 本机（Linux 侧）上，从本仓库拷 4 个文件
cd models/macbookair8-2/firmware/macos-only/share-firmware/wifi/C-4355__s-C1
sudo install -m 644 \
  hawaii.trx   /lib/firmware/brcm/brcmfmac4355c1-pcie.apple,hawaii.bin
sudo install -m 644 \
  hawaii.clmb  /lib/firmware/brcm/brcmfmac4355c1-pcie.apple,hawaii.clm_blob
sudo install -m 644 \
  hawaii.txcb  /lib/firmware/brcm/brcmfmac4355c1-pcie.apple,hawaii.txcap_blob
sudo install -m 644 \
  P-hawaii-X2_M-YSBC_V-u__m-4.3.txt \
  /lib/firmware/brcm/brcmfmac4355c1-pcie.apple,hawaii-YSBC-u-4.3.txt
sudo modprobe -r brcmfmac_wcc; sudo modprobe -r brcmfmac; sudo modprobe brcmfmac
journalctl -k --grep=brcmfmac | tail
```

对照表与 sha256 见 [`firmware/wifi-map.tsv`](firmware/wifi-map.tsv)。

> ✅ **2026-12-13 已在本机打通**（CachyOS 7.3.8-1-cachyos + iwd）：
> 关键坑是**必须同时装裸名**。dmesg 显示本机驱动只请求 `brcm/brcmfmac4355c1-pcie.bin`，
> 从不请求 `apple,hawaii…` 变体（OTP 板型串没解出来）。两套名字都装后：
> `Firmware: BCM4355/12 wl0: … version 9.30.503.0.32.5.87`，连上 5 GHz
> （5745 MHz / -39 dBm / rx 780 tx 650 Mbit/s），单流实测 **315 Mbit/s**。
> 一条命令复现：`sudo ./scripts/cachyos/install-t2-wifi-firmware.sh --model macbookair8-2`。

**B. 用 t2linux 的脚本**（在 macOS 上把固件塞进 ESP，进 live 环境再取）

```bash
# macOS
curl -sL https://wiki.t2linux.org/tools/firmware.sh | bash -s copy_to_efi
# Linux live
sudo mount /dev/nvme0n1p1 /tmp/e && bash /tmp/e/firmware.sh get_from_efi && sudo umount /tmp/e
```

**C. 装 `apple-bcm-firmware` 包**（Arch/CachyOS，来自 arch-mact2 仓库）

```bash
curl -O https://mirror.funami.tech/arch-mact2/os/x86_64/apple-bcm-firmware-14.0-1-any.pkg.tar.zst
sudo pacman -U apple-bcm-firmware-14.0-1-any.pkg.tar.zst
```

（C 的镜像地址以 CachyOS 指南当下给的为准；本仓库不缓存这个包。）

**还有第二个坑**：`wpa_supplicant 2.11` 起 broadcom 芯片有回归（2024-08），表现是"密码对了也连不上"。
CachyOS 指南的做法是 **NetworkManager 换 iwd 后端**；本仓库的替代方案是
`config/modprobe.d/90-brcmfmac-apple.conf`（`options brcmfmac feature_disable=0x82000`）。

### 2.2 蓝牙：不要抄 `.hex`，也不要装 `.hcd`

- 本机蓝牙是 BCM4355、`Transport: UART`、`v77 c5338`，与 Wi-Fi 同芯片。
- macOS 的 `/usr/share/firmware/bluetooth/BCM4355-*.hex` 是 Apple 的升级格式，
  t2linux 的 `firmware.sh` 对这类 "older (UART) chips" 直接 `continue`（跳过）→ **不需要导固件**。
- 13,2 的经验同样适用：给 4350/4355 硬塞 `.hcd` 会让蓝牙失联。清理残留：
  `ls /lib/firmware/brcm/*.hcd`，若出现 `BCM.hcd` 之类先删掉。
- 实机待验证：能否配对、A2DP、休眠后恢复。

### 2.3 音频：不是 CS8409，别装错 DKMS

- 本机 `layout-id = 00000000`、`audio-codec-info = 00000000`，没有 CS8409/CS4208 那种 HDA codec；
  音频经 T2（BCE）暴露，Linux 侧需要 `t2bce` 的音频通道 + 机型 speaker 布局。
- 装法（t2linux 官方）：

```bash
sudo git clone https://github.com/kekrby/t2-better-audio.git /tmp/t2-better-audio
cd /tmp/t2-better-audio && sudo ./install.sh && sudo rm -r /tmp/t2-better-audio
```

- CachyOS 侧对应包是 `apple-t2-audio-config`（arch-mact2 仓库），二选一即可。
- 先自检：`sed -n "s/.*\(AppleT2.*\) -.*/\1/p" /proc/asound/cards` 应输出 `AppleT2xN`
  （只有 `AppleT2` 说明 t2bce 栈太旧）。
- **不要**装 `snd-hda-macbookpro-dkms-git`：那是 CS8409 机型的。
- 麦克风音量偏小是硬件特性（没有 macOS 的 DSP），不可修。

### 2.4 摄像头：UVC，但需要 t2bce

- FaceTime HD 是 T2 虚拟总线上的 UVC 设备（`05ac:8514`）；没有 t2bce 时**连设备节点都没有**。
- 有 t2bce 后 `uvcvideo` 开箱，`/dev/video0` 出现；**不要装 facetimehd**（那是 BCM1570 机型）。
- ✅ **2026-12-13 已修**：上游 `pantheon-camera` 走 PipeWire 设备源，而本机 `wpctl` 里**没有 Video Device**
  → 黑屏/卡死。换成 `pantheon-camera-v4l2` 补丁包（v4l2src）后页面正常，但还有一个关键参数：
  - 本机 v4l2 **只支持 NV12/YUYV，且 io-mode=1(rw) 会 `not-negotiated`**；必须 **io-mode=2(mmap)**。
    补丁把 `CAMERA_IO_MODE=mmap` 映射成 2；**不设环境变量**会退回 1(rw) → 日志里是
    `The driver of device '/dev/video0' does not support the IO method 1`，LED 不亮。
  - 因此除了 `~/.config/environment.d/` 与桌面项覆盖，安装脚本还写了一份**系统级**
    `/etc/environment.d/90-macbook-camera.conf`，从菜单/dock/终端启动都生效。
- 亮度/对比度用 `v4l2-ctl` 调，和 13,2 一样。

### 2.5 键盘 / 触控板 / Touch ID

- 全部是 T2 的虚拟 USB 设备 → `applespi`、`apple_ibridge` 都**不适用**。
- 需要 `t2bce`；7.2 内核起拆成 `t2bce_dma`/`t2bce_core`/`t2bce_vhci`（旧的 `apple_bce` 名字消失）。
- 装系统时**必须先准备 USB 键鼠**：live 环境里如果没有 t2bce，内置键鼠完全不能用。
  （CachyOS 官方 ISO 自带补丁，一般没问题；用别的发行版 ISO 就必须外接。）
- Touch ID：`kait2en` 守护进程，只能使用 macOS 里已注册的手指，Linux 侧不能增删。

### 2.6 睡眠：只能 s2idle，且是"部分可用"

- ✅ **2026-12-13 已修**：本机出厂时 `mem_sleep = s2idle [deep]`（默认 deep，T2 上会睡死），
  已用 `scripts/cachyos/apply-t2-kernel-params.sh` 写入 `mem_sleep_default=s2idle`，
  重启后 `/sys/power/mem_sleep` = `[s2idle] deep`，`cat /proc/cmdline` 可见：
  `mem_sleep_default=s2idle intel_iommu=on iommu=pt pm_async=off`。
  IOMMU 也已生效（`DMAR: IOMMU enabled`、`Default domain type: Passthrough`）。
- ⚠️ **2026-12-13 实测：合盖后难以唤醒**。日志（boot -1）显示：
  ```
  WARNING: drivers/thunderbolt/ctl.c:1130 at tb_cfg_read (tb_resume_noirq)
  xhci_hcd 0000:06:00.0: Controller not ready at resume -19
  xhci_hcd 0000:06:00.0: PM: failed to resume: error -19
  t2bce_vhci: [81] data URB unexpected completion state=7 ...（内置键鼠失联）
  ```
  即 **Titan Ridge 的 NHI(05:00.0) + USB 控制器(06:00.0) 在 s2idle 恢复时挂掉**，
  屏幕不亮、键鼠无响应；第二次合盖直接挂死（20:03:44 后再无日志）。
- 修法（已装，待复测）：两个 system-sleep hook 一起用
  - `thunderbolt-unload`：s2idle 前卸载 `thunderbolt` 模块（NHI）；
  - `t2-usb4-unbind`（本项目新增）：s2idle 前把 `0000:06:00.0` 从 `xhci_hcd` unbind，唤醒后 bind。
  - 两者都只在 `[s2idle]` 下动作；手动跑 pre/post 已验证（解绑→重绑成功）。
- T2 机型没有 deep S3 可用路径；`mem_sleep` 用 `s2idle`。
- BCE/VHCI/音频的挂起恢复由 t2bce 处理；剩下的机型相关坑见 t2linux issue #53。
- 本机的三个睡眠 hook（thunderbolt/brcmfmac/applespi）都是**非 T2 机型**的，**不要装**：
  `SLEEP_HOOKS="0"` 就是为了这个。
- 唤醒后如果 Wi-Fi/音频/键盘失灵：先 `journalctl -b -1 -k | tail -50` 看 t2bce 报错，再考虑
  `modprobe -r brcmfmac && modprobe brcmfmac`。

### 2.7 风扇 / 温度：只能由 SMC 自动管（t2fanrd 与曲线都不行）

- ✅ `sensors` 能看到风扇：`macsmc_hwmon` → `Fan 0: 2700–8000 RPM`（本机空闲约 2700，CPU 47–53 ℃）。
- ❌ `t2fanrd` r12 **不兼容**：它找老布局 `/sys/devices/.../APP0001:00/fan*`，
  本机是 `.../APP0001:00/macsmc-hwmon/hwmon/hwmon4/fan1_*` → 启动即 `Error: Fan not found`
  并每 2 秒重启。已 `disable`。
- ❌ 自己写 `fan1_target` 也**不行**：属性权限是 `rw`，但写入返回 `EOPNOTSUPP`
  （`echo 4500 > /sys/class/hwmon/hwmon4/fan1_target` → `Operation not supported`），
  回写当前值也一样。说明这个内核的 macsmc 驱动只读，风扇完全由 SMC 自己管。
- 仓库里仍保留 `configs/t2-macsmc-fan` + `scripts/cachyos/install-t2-fan.sh`
  （温度折线 50/65/80/90 ℃ → 最低/4000/6000/最高），**脚本会先试写一次**，
  写不进去就拒绝安装——等以后内核支持写 `fan1_target` 或 t2fanrd 支持 macsmc 再启用。
- `mbpfan` 在 T2 上不适用（本项目 `FAN_DRIVER=t2-macsmc`）。

### 2.8 安装 / 双系统 / EFI

关键差异（相对 13,2）：

| 项目 | 本机（T2） | 13,2（T1） |
|---|---|---|
| Secure Boot | **必须关**（Recovery → Startup Security Utility → No Security + 允许外置启动） | 无关 |
| ESP | `disk0s1` 314 MB，**空 296 MB，直接用**；也可以另建独立的 4 GB ESP（见下） | 需要另建 4 GB ESP |
| 引导 | `grub-install --removable` → `EFI/BOOT/BOOTX64.EFI`，在启动管理器里显示为 "EFI Boot" | Limine + 独立 ESP |
| 分区 | 已有 `disk0s4` "LEO" 196 GB 空白分区可用（**先确认没数据**） | 缩 APFS |
| 内核参数 | `intel_iommu=on iommu=pt pm_async=off`（CachyOS 的 chwd 会自动加） | `intel_iommu` 非必需 |

**要不要另建一个独立的 4 GB ESP？** 可以，但不是必须。

t2linux 官方文档里就有 [Using separate EFI partitions](https://wiki.t2linux.org/guides/windows/#using-separate-efi-partitions)
一节，T2 上这样做是被支持的：

- macOS 的 Disk Utility 用 **Add Partition**（不是 Add Volume）建一个 **4 GB、MS-DOS (FAT)** 分区，
  卷标**不要叫 `EFI`**（叫 `EFI2` / `LINUX` 之类，避免在启动管理器里和 Apple 的 ESP 混淆）；
- 安装器里把这块**设成 ESP / EFI System Partition** 并挂 `/boot/efi`；
  ⚠️ 别让安装器默认把 `/dev/nvme0n1p1`（Apple 的 ESP）设成 ESP；
- 引导用 `grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB --no-nvram --removable`。

| | 用 `disk0s1`（314 MB，空 296 MB） | 另建 4 GB ESP |
|---|---|---|
| 前置操作 | 无 | 得先删掉 `LEO` 再建分区（Disk Utility 不能缩 FAT32，只能删了重加） |
| 容量 | GRUB + 几个内核/initramfs（约 100 MB 起）够用 | 想把 `/boot`、UKI、多内核都塞进 ESP 时才需要 |
| 与 macOS 隔离 | 和 `EFI/APPLE` 同盘，不冲突但混在一起 | 干净，Apple ESP 保持原样 |
| 启动管理器 | 一个 "EFI Boot" | 可能出现两个 "EFI Boot"，分不清就挨个试 |
| 容易踩的坑 | 基本没有 | ①分区类型没标成 ESP（只是 MS-DOS）；②卷标又叫 `EFI`；③格式成 APFS/HFS+ |

两个 T2 专属注意点：

- **别把新 ESP 格式成 APFS / HFS+**：t2linux 明确提到从这类分区启动会弹
  "A software update is required to use this startup disk"。
- 4 GB FAT32 没问题（macOS 的 MS-DOS(FAT) 上限是 32 GB）。如果 macOS 侧建出来的是
  "Microsoft Basic Data"（type `0B`），在 Linux 里补一条 `sudo sgdisk -t <N>:ef00 /dev/nvme0n1`
  改成 ESP 类型（只改 GPT 类型，不动数据），再 `mkfs.vfat -F32` 即可。

**我的建议**：想把 `/boot` 或 UKI 放 ESP、或想和 Apple 的 ESP 彻底隔离，就建 4 GB；
否则 296 MB 空闲足够，走 `disk0s1` 少一步折腾、也少一个 "EFI Boot" 歧义。

步骤（CachyOS 路线，2026-12 时点的官方指引）：

1. macOS 里先备份（Time Machine 或至少把 `~/` 拷走），本机的 `LEO` 分区确认是空的。
2. Recovery（⌘R）→ 启动安全性实用工具 → **无安全性** + **允许从外部或可移除介质启动**。
3. macOS 里把 Wi-Fi 固件塞进 ESP（§2.1 办法 B），这样 live 环境能直接上网。
4. 写 CachyOS ISO 到 U 盘；开机按住 ⌥ → 选橙色 "EFI Boot"。
5. 安装器里**手动分区**，别用自动分区；EFI 挂 `/boot/efi`——用 `/dev/nvme0n1p1`，
   或者你在 macOS 里另建的 4 GB ESP（二者都行，别两个都挂）；Linux 根分区选 `disk0s4` 那块空间（或新建）。
6. 装完第一次启动：`EFI/BOOT/BOOTX64.EFI` 会出现在启动管理器；按住 ⌥ 可回 macOS。
7. 进系统后按 §2.1 A/C 装 Wi-Fi 固件、§2.3 装音频、§2.7 装风扇。

**已知风险**

- 内核 7.2 起 `apple_bce` 改名拆分为 `t2bce_dma/core/vhci`，CachyOS 曾出现"live ISO 装到 T2 上失败"的
  回归（[linux-cachyos#1004](https://github.com/CachyOS/linux-cachyos/issues/1004)）。装不上时：
  换 LTS 内核的 ISO，或改用 t2linux 的 [archiso-t2](https://github.com/t2linux/archiso-t2/releases/latest)。
- **不要彻底删 macOS**：T2 的固件更新、Recovery、DFU 恢复都依赖它；CachyOS 指南同样强调保留。
- FileVault 现在是关的；如果之后打开，务必保存恢复密钥，否则双系统出问题时很麻烦。

### 2.9 显示 / HiDPI

- 2560×1600 在 i915 下默认可能是 1x 缩放（字很小）；Pantheon 需要在"显示"里设 200% 或 1.5x。
- 亮度调节（F1/F2）在 T2 上走 `applesmc`/BCE 通道，**待实测**；无效就先手动
  `brightnessctl set 50%` 验证内核接口是否存在。

### 2.10 其他

- **只有 2 个 USB-C**：装系统要 USB-C U 盘或转接器；一个口给 U 盘，另一个给有线网/供电。
- 8 GB 内存：`/tmp` 在 tmpfs 只有 ~3.8 GB，本项目默认把 `/tmp` 重定向到 `/var/tmp`（`redirect-tmp.sh`），
  装 WPS 这类 4 GB+ 包需要它。
- 磁盘 256 GB：macOS 占 ~55 GB，Linux 分到 196 GB 已经很宽裕。
- 电池 81%：长期插电用更稳妥。

## 3. 与 13,2 / 14,1 的复现差异

| 项目 | Air8,2（T2） | 13,2（T1） | 14,1（非 T1/T2） |
|---|---|---|---|
| 键盘触控板 | `t2bce` | `applespi` + iBridge | `applespi` |
| Wi-Fi | macOS apple 变体固件 | linux-firmware + NVRAM | linux-firmware 开箱 |
| 音频 | T2/BCE + t2-better-audio | CS8409 DKMS | CS8409 DKMS |
| 摄像头 | T2 UVC（t2bce） | iBridge UVC | BCM1570 + facetimehd |
| 风扇 | t2fanrd | mbpfan | mbpfan |
| 引导 | GRUB `--removable` 到同一 ESP | Limine + 独立 ESP | Limine |
| 本项目 bootstrap | **仅通用层**（见 §5） | 全部 | 全部 |

**绝对不要**把 13,2/14,1 的 `applespi`/`8250_dw`/`mbpfan`/`CS8409`/`facetimehd` 结论套到这台机器上。

## 4. 验收清单（装完逐项打勾）

- [ ] 启动管理器里能看到 "EFI Boot"，能进 Linux，也能按 ⌥ 回 macOS
- [x] 内置键盘 + 触控板可用（`t2bce_core/dma/vhci` 已加载，`Apple Internal Keyboard / Trackpad`）
- [x] Wi-Fi：`journalctl -k --grep=brcmfmac` 显示 `Firmware: BCM4355/12 wl0: … 9.30.503.0.32.5.87`
- [x] Wi-Fi 连上 5 GHz（5745 MHz / -39 dBm / rx 780 Mbit/s）；单流实测 315 Mbit/s
- [ ] Wi-Fi 断线重连、漫游到 2.4G（`Home`）实测
- [x] 蓝牙 `hci0` 存在（MAC `AA:BB:CC:DD:EE:07`）
- [x] 蓝牙真实配对（iPhone `AA:BB:CC:DD:EE:08`，BR/EDR `Paired/Bonded/Trusted: yes`，-47 dBm；
      断开后 `connect` 重连成功）——A2DP 音频回放待有耳机时补测
- [ ] 扬声器出声（`speaker-test -c2 -twav -l1`），3.5 mm 耳机可切换
- [ ] 麦克风录音有波形（音量偏小属正常）
- [x] 摄像头设备在（`/dev/video0,/dev/video1`，UVC `usb-t2bce_vhci-2`）
- [x] 摄像头出流与录像：`v4l2src io-mode=2 ! NV12 1280x720@30 ! x264 ! mp4` → 10.0 s / 300 帧 / 2.5 MB，
      平均灰度 98–118（非全黑）；Pantheon Camera（补丁包）用户确认可用
- [x] 风扇转速可见（`sensors` → `Fan 0`，2700–8000 RPM）
- [x] 风扇控制结论：t2fanrd 与 `fan1_target` 都不可用（§2.7），由 SMC 自动 —— 这条不是待办，是结论
- [ ] 亮度 F1/F2 有效（无效则记录）
- [x] 睡眠（短）：合盖 → s2idle 31 s → 唤醒；两 hook 正常，无 `tb_cfg_read`/`Controller not ready`
- [x] 睡眠（长，2026-12-13 23:21 → 00:22）：合盖 **61 分 23 秒** → 开盖唤醒（`Lid opened`），
      同一 boot 未重启；`sleep_errs=0`；掉电 38%→37%（≈0.4 Wh ≈ 0.4 W，1 小时粒度有限）
- [x] 亮度键 F1/F2（用户实测正常）
- [ ] 更长睡眠测精确掉电（3–4 h，可把 0.4 W 量级算准）
- [ ] `/tmp` 是磁盘（`findmnt /tmp` 指向 `/var/tmp`）
- [ ] NTP/DNS 生效（`timedatectl show-timesync --property=SystemNTPServers --value`、`resolvectl status`）
- [x] `sudo ./scripts/cachyos/verify.sh --model macbookair8-2` → **没有致命项**（T2 分支已实现）
- [ ] `./scripts/check-model.sh macbookair8-2` 0 error

## 5. 本仓库脚本在这台机器上的适用性

| 脚本 / 配置 | T2 上是否适用 | 说明 |
|---|---|---|
| `use-ustc-mirrors.sh` | ✅ | 纯 pacman 源 |
| `configure-ntp.sh` / `configure-dns.sh` | ✅ | 纯 systemd |
| `redirect-tmp.sh` | ✅ | 8 GB 机器尤其需要 |
| `desktop-pantheon.sh` + `cache/` | ✅ | 与 CPU 世代无关 |
| `install-audio-macbook.sh`（CS8409/CS4208 DKMS） | ❌ | T2 不是这两颗 codec |
| `install-mbpfan.sh` | ❌ | 用 `t2fanrd` |
| `install-facetimehd.sh` | ❌ | T2 是 UVC |
| `install-touchbar.sh`（T1） | ❌ | 本机没有 Touch Bar |
| `install-applespi-sleep-hook.sh`、`install-thunderbolt-sleep-hook.sh`、`install-brcmfmac-sleep-hook.sh` | ❌ | 都是非 T2 机型的 hook；本机 `SLEEP_HOOKS="0"` |
| `set-mem-sleep.sh`（改 Limine） | ❌ | 本机用 GRUB，且 s2idle 是默认 |
| `install-camera-app.sh` / `pantheon-camera-v4l2` | ⚠️ 待实测 | UVC 机型可能需要，装完看是否有画面再定 |
| `verify.sh` | ✅ **已加 T2 分支**（2026-12-13） | 按 `T2=yes` 走 t2bce/AppleT2x2 声卡/macsmc 风扇，实测全 PASS |
| `keep-local-fixes.sh` | ✅ 已用 | 把补丁包/脚本留存到 `/opt/macbook-revived/<slug>/`（含 `reapply.sh`、`FIXES.md`），并把包写进 `IgnorePkg` 防更新覆盖 |
| **`apply-t2-kernel-params.sh`** | ✅ 已用 | 写 `mem_sleep_default=s2idle intel_iommu=on iommu=pt pm_async=off`（Limine/GRUB，自带 b2sum 校验） |
| **`install-t2-wifi-firmware.sh`** | ✅ 已用 | 读 `firmware/wifi-map.tsv`，apple 名 + 裸名都装，重载 brcmfmac |
| **`install-t2-fan.sh`** | ⚠️ 自检拒绝 | macsmc 的 `fan1_target` 写入 `EOPNOTSUPP`；脚本试写失败即退出，等内核/t2fanrd 支持 |

`bootstrap.sh` 在 `T2=yes` 时进入**受限模式**：通用层照跑，`--audio`/风扇/摄像头驱动/睡眠 hook 自动跳过（见 `docs/17-t2.md` §5）。

## 6. 实机实测（2026-12-13，装机当天）

| 阶段 | 结果 |
|---|---|
| 安装 | CachyOS（Limine 12.11，独立 4 GB ESP `nvme0n1p3` 挂 `/boot`；btrfs `@/@home/@log…`；8.3 G swap + zram）；macOS 的 APFS 分区保留，⌥ 里仍有 macOS |
| 首次启动 18:52 | 键盘/触控板（t2bce）、音频（AppleT2x2）、摄像头（`/dev/video0`）、蓝牙（`hci0`）全部正常；**Wi-Fi 无固件**；`mem_sleep=deep`；无桌面 |
| Step 0 | 内核参数写入并重启生效：`mem_sleep=[s2idle]`、`DMAR: IOMMU enabled`、`Passthrough` 域；内核从 deckify 切回 `7.3.8-1-cachyos`。t2fanrd 报 `Fan not found`（macsmc 布局不兼容），`fan1_target` 写入 `EOPNOTSUPP` → 风扇交回 SMC |
| Step 1 | 固件按 **apple 名 + 裸名** 两套装好 → `Firmware: BCM4355/12 wl0: … 9.30.503.0.32.5.87`；NetworkManager 换 iwd；连 `Home_5G`（5745 MHz，-39 dBm，rx 780 / tx 650 Mbit/s） |
| 测速 | 单流 `curl` 下载 200 MB：**39.4 MB/s = 315 Mbit/s**（3 次稳定 39.2–39.4 MB/s；受 python http.server 单流限制，非链路上限） |
| 重启后复验 | Wi-Fi 固件自动加载、`wlan0` 用真实 MAC `AA:BB:CC:DD:EE:09`、音频/摄像头/蓝牙均在；只有 `intel-lpss ... IRQ index 0 not found` 与 `hci0 baudrate (-16)` 两条无害告警 |
| 睡眠（20:09–20:10） | 合盖 → `PM: suspend entry (s2idle)` → 31 s 后 `PM: suspend exit`；`thunderbolt-unload` 与 `t2-usb4-unbind` 的 pre/post 都执行；**无** `tb_cfg_read` WARNING、**无** `Controller not ready -19`、**无** `t2bce_vhci` URB 异常 |
| 蓝牙配对（20:18） | 与 iPhone（`AA:BB:CC:DD:EE:08`）完成 BR/EDR `Paired/Bonded/Trusted: yes`，RSSI -47 dBm；`disconnect` → `connect` 重连成功 |
| 相机录像（20:18） | `v4l2src device=/dev/video0 io-mode=2 ! video/x-raw,format=NV12,1280x720@30 ! x264enc ! mp4mux`：10.0 s、300 帧、2.5 MB，平均灰度 98–118（非全黑） |
| 相机 App | 补丁包 `pantheon-camera-v4l2` + 系统级 `CAMERA_IO_MODE=mmap` 后正常出画面（用户确认） |
| 亮度键 | F1/F2 正常（用户实测） |
| **长睡眠（23:21–00:22）** | 合盖 **61 分 23 秒**；唤醒源 `systemd-logind: Lid opened`；同一 boot（`99628387…`，未重启，up 2h21m）；两 hook pre/post 均执行；**恢复期无任何 error**（只有 `usb 5-1: reset … t2bce_core` 正常重枚举、efivarfs 清理、`iwd: invalid HE capabilities` 这类无害行）；唤醒后 Wi-Fi 866/866 Mbit、`hci0`、`Apple T2 Audio`、键盘 2 条、`/dev/video0` 全在 |
| 睡眠掉电 | 38% → 37%（14.64 → 14.72 Wh，**能量计唤醒后会重算**，按 1% ≈ 0.39 Wh / 1.02 h ≈ **0.4 W** 估算；唤醒瞬间 `power_now=-1.79 W`，醒着负载下 -14.8 W） |

## 7. 参考

- t2linux 状态表：<https://wiki.t2linux.org/state/>
- t2linux 装机前：<https://wiki.t2linux.org/guides/preinstall/>
- t2linux Wi-Fi/蓝牙固件：<https://wiki.t2linux.org/guides/wifi-bluetooth/>（含 `firmware.sh`）
- t2linux 音频：<https://wiki.t2linux.org/guides/audio-config/>
- CachyOS 官方 T2 指南：<https://wiki.cachyos.org/installation/installation_t2macbook/>
- CachyOS 7.2 安装回归：<https://github.com/CachyOS/linux-cachyos/issues/1004>
- 本仓库固件结论：[`firmware/README.md`](firmware/README.md)、[`firmware/wifi-map.tsv`](firmware/wifi-map.tsv)
