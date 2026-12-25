# MacBook10,1 兼容性

## 结论

> 说明：本文的 Linux 实测以**第一台（m3-7Y32，macOS 10.14.6）**为准。同型号第二台（i7-7Y75，macOS 12.7.6）
> 已安装 CachyOS + Pantheon（2026-12-16），`verify.sh` 无 FAIL；除 CPU/固件版本外硬件相同，
> 仍沿用这些结论，并继续做物理项复验。

这台 2017 12" MacBook 在 Linux 下整体可用，但它的难点和 MacBookPro14,1 **不一样**：

- 音频走 **7.x 内核原生的 `snd_hda_codec_cs420x`**，不需要 CS8409 那套 DKMS；
- 无风扇、无 Thunderbolt，少两个大坑；
- 但 Omarchy 实机暴露了两个必须复验的问题：**合盖唤醒后扬声器掉驱动（每次）**、**Wi-Fi 偶发掉驱动**；
- 当时“只支持 2.4G”不是硬件限制，macOS 已证明 5 GHz 可用。

| 功能 | 状态 | 说明 |
|---|---|---|
| Wi-Fi | ⚠️ 2.4G 正常；5G 149 区域差异未解 | `brcmfmac` 已连 2.4G；5180/5220/5240 AP 可见；第二台中文键盘同 LiveCD 可扫 149，第一/第三 U.S. 键盘不行；旧“机型特性”结论已作废，见 §2.3 与 [wifi-149-region.md](wifi-149-region.md) |
| 蓝牙 | ✅ | `hci0` 走 `dw-apb-uart` + `hci_uart`；芯片 ROM，无需 `.hcd`；7.x 需 `macbook12-bluetooth-driver`，见 §2.10 |
| 音频 | ✅ 扬声器/耳机 | 耳机/麦克风主线原生；内置扬声器用 `macbook12-audio-driver` + WirePlumber soft-mixer，已出声；见 §2.1 |
| 摄像头 | ✅ | `/dev/video0` 已出图；5.60.0 固件 + facetimehd-dkms 0.7.2，Pro/12 同款 |
| 键盘/触控板 | ✅（applespi） | 主线 `applespi`；未装 `macbook12-spi-driver`，实际可用 |
| 风扇 | — | 无风扇，不要装/启用 mbpfan |
| 电池阈值 | ✅ | `charge_control_end_threshold` 可读写 |
| 存储 | ✅ | APPLE SSD AP0256J；需禁止 NVMe 路径 D3cold，见 §2.2 |
| 睡眠 | ✅ s2idle | 已用 NVMe D3cold 修复；`PM: suspend exit`、`btrfs device stats` 全 0、scrub 无错误；不要用 deep |
| T2 | — | 无 T2，标准驱动栈 |
| 双系统 | ⚠️ | EFI 314.6 MB；CachyOS Limine 要 4 GB，需新建 ESP，见 §2.8 |

## 1. 与 MacBookPro14,1 的差异

| 项目 | MacBook10,1 | MacBookPro14,1 |
|---|---|---|
| 音频 | CS4208，内核原生 | CS8409，DKMS |
| 摄像头固件 | 5.60.0（Pro/12" 同款） | 同款 5.60.0（1.57.00） |
| 风扇 | 无 | mbpfan |
| 键盘/触控板 | applespi（可选 DKMS） | applespi（主线） |
| 存储 | Apple SSD AP0256J | KIOXIA（第三方） |
| 雷电 | 无 | Thunderbolt 3 |
| EFI | 314.6 MB | 原 209.7 MB（Pro 已重分区为 2 GB 单系统） |

## 2. 已知坑与修复

### 2.1 音频：耳机原生，扬声器需要 out-of-tree CS4208 驱动

**结论：主线 `snd_hda_codec_cs420x` 只能让耳机出声；内置扬声器必须装 `leifliddy/macbook12-audio-driver`。**

- 7.x 内核自带 `snd_hda_codec_cs420x`，模块别名覆盖 CS4208（Vendor `0x10134208`），耳机/麦克风正常；
- 但主线只做了通用 auto-config：扬声器 pin `0x1d` 是 Fixed/Internal/Speaker，`wcaps` 为 8-Channels Digital，只能连数字转换器 `0x0a`；主线把模拟 PCM 接到它，物理上到不了扬声器；
- 功放使能、`0x0a` 的 S/PDIF 控制字、vendor 系数（node `0x24`）这一整套 A1534 初始化序列，主线都没有，userspace `hda-verb` 也补不出来；
- 正确方案是 out-of-tree 驱动 [`leifliddy/macbook12-audio-driver`](https://github.com/leifliddy/macbook12-audio-driver)（DKMS），probe 时重放 `setup_a1534()`/`play_a1534()`，并在 PCM open 时按耳机插拔切模拟/数字通路；
- 内置扬声器没有可用硬件音量，必须加 WirePlumber 软件音量配置，否则音量滑块无效。

安装：

```bash
sudo ./scripts/cachyos/install-cs4208-speaker.sh
# 会 clone 驱动、DKMS 安装、装 WirePlumber soft-mixer、拉满 Master/Line Out，
# 并调用 install-audio-rebuild-hook.sh 留存源码、安装内核更新后的自动重建 hook
sudo reboot   # 旧 codec 模块被 snd_hda_intel 占用，必须重启
```

> **2026-12-16 更新**：12" 机型在 `linux-cachyos` 系统更新后曾再次出现外放失效，重新构建驱动即可恢复。
> 现在 `model.conf` 的 `AUDIO_REBUILD_HOOK="yes"` 会让 bootstrap 安装
> `/etc/pacman.d/hooks/75-macbook12-audio-rebuild.hook`（以及 `/usr/local/bin/macbook12-audio-rebuild`）：
> 内核/headers/dkms 升级后自动对所有已装内核做 `dkms install --force -k <krel>`。
> 驱动源码留存在 `/opt/macbook-revived/macbook10-1/speaker/`；内核源码下载默认走
> `https://mirrors.ustc.edu.cn/kernel.org/linux/kernel/`（可用 `MACBOOK12_AUDIO_KERNEL_MIRROR` 覆盖）。
> 手动重建：`sudo /usr/local/bin/macbook12-audio-rebuild`；日志 `/var/log/macbook12-audio-rebuild.log`。

验证：

```bash
modinfo -n snd_hda_codec_cs420x   # 应指向 /lib/modules/$(uname -r)/updates/dkms/
lsmod | grep cs420x              # 新模块约 94 KB；内核 stub 只有 16 KB
pactl list cards | grep soft-mixer   # true
```

参考：用户仓库 [`omarchy-tricks/macbook10-1-cs4208-speaker.md`](https://github.com/amonisachicken/omarchy-tricks/blob/main/macbook10-1-cs4208-speaker.md)（完整排查、路由、WirePlumber 0.5/0.4 配置、内核升级维护）。

`models/macbook10-1/model.conf` 已把 `AUDIO_DRIVER` 设为 `macbook12-audio-driver`、`AUDIO_REBUILD_HOOK="yes"`，`bootstrap.sh --audio` 会调用上面的安装脚本；首次构建从 USTC 镜像下载对应内核源码（约 160 MB），缓存在 `/var/cache/macbook12-audio-driver/`。所有使用该驱动（存在 A1534 CS4208 扬声器问题）的机型都会安装这个重建 hook。

### 2.2 睡眠：s2idle + 禁止 NVMe 路径 D3cold（已修复）

**2026-12-07 实机结论：** Apple S3X NVMe（`01:00.0`）和它的 PCIe 根端口（`00:1c.0`）一旦进入 **D3cold**，resume 时控制器失联；约 60 秒后 Btrfs 报 `I/O failure`、`btrfs_device id 1 has gone missing`、`emergency shutdown`。表现就是“屏幕回来了、键鼠/锁屏/SSH 全死，只能长按电源”。s2idle 和 deep 都会中招；deep 还出现过无法唤醒。

**修复（三件套，均已落地）：**

1. **睡眠模式固定 s2idle**：`/etc/systemd/sleep.conf.d/10-macbook10-s2idle.conf` + Limine `mem_sleep_default=s2idle`。不要再用 deep。
2. **udev 禁止 NVMe 路径 D3cold**：`/etc/udev/rules.d/60-macbook10-no-d3cold.rules`
   ```udev
   ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:00:1c.0", ATTR{d3cold_allowed}="0"
   ACTION=="add", SUBSYSTEM=="pci", KERNEL=="0000:01:00.0", ATTR{d3cold_allowed}="0"
   ```
3. **sleep hook 兜底**：`/usr/lib/systemd/system-sleep/macbook-no-d3cold`，每次挂起前强制 `s2idle` 并再次把两条 NVMe 路径设为 `d3cold_allowed=0`，post 阶段写 `/var/log/macbook-sleep.log`。

**额外补丁：** `facetimehd` 0.7.2 的 `fthd_pci_suspend()`/`shutdown` 会调用 `fthd_hw_deinit()`，在这台机器上会挂死。补丁把 suspend/resume/shutdown 改成 no-op（`models/macbook10-1/firmware/facetimehd/fthd-suspend-shutdown-noop.patch`），由 `scripts/cachyos/patch-facetimehd-suspend.sh` 应用并重建 DKMS。摄像头在 s2idle 恢复后仍可用（`/dev/video0` 保留）。

**验证结果：** `PM: suspend exit` 正常；`/var/log/macbook-sleep.log` 有 `post ... resumed OK`；`btrfs device stats /` 全 0；`btrfs scrub` 无错误；Wi-Fi、音频 codec、摄像头都还在。

**上游依据：** [MacBook10,1 Apple S3X NVMe resume 失联，D3cold 修复](https://lore.kernel.org/linux-acpi/FB73E91E-BD39-4EB5-9914-9B63D769E490@donnerluetjen.de/#r#1)、[MacBook 12-inch Ubuntu suspend 复现记录](https://fumitoiriya.fluctum.app/en/blog/macbook12_ubuntu_suspend/)。

#### 唤醒后扬声器掉驱动（Omarchy 观察）

**现象**：Omarchy 下 deep 睡眠唤醒后内置扬声器无声；重载音频栈可恢复。CachyOS 切到 s2idle 后 codec/PCM 仍在，听感待复验。

**可能原因**：`snd_hda_codec_cs420x` 在 resume 后没有重新执行 CS4208 的功放上电序列。macOS 的 AppleHDA `layout102` 里有明确的 GPIO/延时配置（见 `hardware.md` §2.2）：

- `USDFETControl.DfetGPIO = 5`
- `CHDFETControl.DfetGPIO = 4`
- `IntSpeaker.AmpPreDelay = 75` / `AmpPostDelay = 12`

若 s2idle 唤醒后仍无声：记录 `dmesg | grep -iE 'cs4208|hda'`，再考虑在 `/usr/lib/systemd/system-sleep/` 的 `post` 阶段重载 `snd_hda_intel`（注意 PipeWire 占用），或用 `hda-verb` 重放功放 GPIO；不要套用 Pro 的 `snd-hda-macbookpro-dkms-git`（CS8409）。

### 2.3 Wi-Fi：5 GHz 与偶发掉线

> **2026-12-20 复核更新：** 旧结论“12 寸机型特性、149 不可见”已被跨机对照推翻；第二台中文键盘/中国区机可在同一 LiveCD 扫 149，第一、第三台 U.S. 键盘机不能；第一台升级到 macOS Ventura 后 CachyOS 仍扫不到。详见 [wifi-149-region.md](wifi-149-region.md)。下文 2026-12-07 记录保留为历史。

**5 GHz 不是硬件限制，但当前对 `Home_5G`（149）不可见**：

- macOS `system_profiler` 显示支持 `802.11 a/b/g/n/ac`，信道包含 36–64、149–165，实际连在 **Channel 149 / 867 Mbps**；
- CachyOS 下 `iw phy` 列出 5 GHz 信道，`iw scan` 能看到 5180 MHz 的 5G AP；但 `Home_5G`（5745/149）扫不到；
- `dmesg` 有 `brcmf_c_process_clm_blob: no clm_blob available (err=-2), device may have limited channels available`；
- Pro 用同一颗 BCM4350 + linux-firmware 能连 5745 MHz，说明不是“硬件只支持 2.4G”。

**2026-12-07 复测 + Pro 对照：**

- 12 寸：`iw reg set US` 只让 `iw phy` 列出 5745 MHz [149]，`iw dev wlan0 scan` 仍扫不到 5745（5180/5220/5240 正常）；
- **Pro（MacBookPro14,1）使用同一颗 `14e4:43a3`、同一份 `brcmfmac4350c2-pcie.bin` 7.35.180.133、同样没有 `clm_blob`、同样 country CN，却能看到并连接 `Home_5G` 5745（还能看到另一个 149 AP）**；
- 所以 **CLM 缺失不是 149 不可见的充分原因**，Pro 上也没有可复制的 CLM/板级文件（无 `brcmfmac4350c2-pcie.clm_blob`、无 modprobe 覆盖）。12 寸更像是固件扫描状态/板级/距离或 BSSID 关联问题；
- 2026-12-07 18:07 实测：用 2.4G 同 PSK + BSSID `AA:BB:CC:DD:EE:03` 建固定 BSSID 的 `Home_5G`，仍报 `The Wi-Fi network could not be found`，随后回退 `Home`；说明 NetworkManager/固件仍找不到 149，不是隐藏 SSID/凭据问题。固定 BSSID 配置已删除。
- ~~**2026-12-07 决定：作为 12 寸机型特性接受。**~~ **2026-12-20 已被推翻：这不是 12 寸机型通病；第二台中文键盘机同 LiveCD 可扫 149，第一、第三台 U.S. 键盘机不能，第一台升级 Ventura 后仍失败。**
- 可再试：重启或重载 `brcmfmac` 后靠近 AP 扫描；
- 最稳仍是将 AP 5G 改到 **36/40/44/48**（China 允许，12 寸已证明能扫到 5180/5220/5240）。

排查：

```bash
iw reg get
iw phy phy0 channels | grep -A2 5745
iw dev wlan0 scan | grep -E 'freq:|SSID:'
dmesg | grep -i brcmfmac
```

- 首选：给 `/lib/firmware/brcm/` 补 `brcmfmac4350c2-pcie.clm_blob`（linux-firmware 当前没有 4350 的 clm_blob；需要从其他来源取，确认来源/许可后再放）。
- 次选：把 AP 的 5G 信道改到 36–48，避开 149；当前 5180 的 5G AP 可见。
- 已确认 `iw reg get` 为 country CN；`iw reg set CN` 不改变 149 不可见的问题。

**2026-12-20 复核（跨机）**：第一、第三台为 U.S. 键盘；第二台为中文键盘。第二台同一 LiveCD 能扫 149，第三台同一 LiveCD 只能看到 36/40/44、`country 00` 与 US 均无 149（未连接、IOMMU 关闭、无 CLM）；第一台升级 macOS Ventura 后 CachyOS 仍失败。已排除 7.3/LTS/LiveCD/firmware/CLM/IOMMU/全局 iw reg；更可能是区域绑定的 BCM4350 NVRAM/OTP 或卡批次差异。详见 [wifi-149-region.md](wifi-149-region.md)。

**已确认策略**：用户接受每次 s2idle 前卸载 Wi-Fi、post 重载；`model.conf` 记录 `SLEEP_WIFI_RELOAD="s2idle"`。

**s2idle 长睡后 Wi-Fi 假死（2026-12-07 实测）**：11:52–12:31 约 39 分钟 s2idle 恢复后，内核报
`brcmf_msgbuf_process_ring_status: Firmware reported ring 0 error: 3`，随后约 2 分钟
`brcmf_msgbuf_query_dcmd: Timeout on response`，Wi-Fi 完全失联；这次最后重启了机器。
短的 s2idle（13:36–13:44）恢复干净，没有该错误。已把 `macbook-no-d3cold` hook 扩展为：
**s2idle pre 卸载 brcmfmac_wcc/brcmfmac，post 重新加载**；deep 仍由 `brcmfmac-unload` 处理，避免重复。
下次睡眠生效；如果每次唤醒后 Wi-Fi 重连让你觉得烦，可以回退这个 hook，只保留 D3cold 设置。

**偶发掉驱动**：先查 `dmesg | grep -i brcmfmac`、`journalctl -b -u NetworkManager`；临时恢复用 `sudo modprobe -r brcmfmac_wcc brcmfmac && sudo modprobe brcmfmac`。本机没有 Thunderbolt，不需要 TB hook。

### 2.4 摄像头：已出图

- 固件 **5.60.0**（1,417,220 字节，SHA256 `240ef2e9…4330`）可直接从 Mojave 的 `AppleCameraInterface.kext` 的 `__DATA,ISP_FIRMWARE` 段解出，已与仓库现有文件比对一致；
- 驱动包：`facetimehd-dkms 0.7.2` + 5.60.0 固件，2026-12-07 在 12" 上装好，**`/dev/video0` 已出图**（YUYV 848×588@30）；
- Camera 应用：`pantheon-camera-v4l2`（替换 Pantheon 自带的 `pantheon-camera`，二者冲突，安装器会先 `-Rdd` 原包）。
- **安装**：`install-facetimehd.sh` 已改为读取 `models/<slug>/model.conf`；12" 的 `CAMERA_*` 已按 Pro 同款填好（同一固件/包），可直接
  `sudo ./scripts/cachyos/install-facetimehd.sh --model macbook10-1 --user <name>`，或让 `bootstrap.sh` 的摄像头步骤自动调用。
- 装不上就按“无摄像头”使用外置 UVC。

**已确认可共用**：Pro 与 12" 使用同一份 5.60.0（Pro 侧称 1.57.00，hash 相同）；2026-12-06 实测 Pro 出图，12" 安装后复验即可。

### 2.5 键盘/触控板：applespi 优先

- 主线 `applespi` 绑定 ACPI `APP000D`；Omarchy 下 `applespi` 在，且同时装了 `macbook12-spi-driver-dkms`，无法从旧数据判断谁在 bind。
- CachyOS 上先只看主线：`lsmod | grep applespi`、`libinput list-devices`。
- 若键盘/触控板不工作，再装 AUR `macbook12-spi-driver-dkms`，并检查 `dkms status`；不要同时保留两套驱动。

### 2.6 无风扇

- `FAN_DRIVER=""`，不要安装或启用 mbpfan。
- `verify.sh` 已按 `FAN_DRIVER` 跳过无风扇机型；睡眠检查也已改为 s2idle 优先。
- 长时间编译会降频，属正常。

### 2.7 存储：Apple SSD AP0256J

- 251 GB，PCIe x2 / 8 GT/s，Apple 主控；Omarchy 已在这块盘上装过 LUKS + btrfs，说明 `nvme` 基本可用。
- Apple S3X 的 APST 实际不支持（`apsta=0`），不要围绕 APST 调参；resume 损坏的根因是 D3cold，修复见 §2.2。
- 启用 `fstrim.timer`。

### 2.8 双系统：已安装（2026-12-07）

macOS 保留，CachyOS 已装到新 ESP/root。当前实际布局（Linux 名字）：

| 分区 | 大小 | 文件系统 | 用途 |
|---|---|---|---|
| `nvme0n1p1` | 314.6 MB | vfat | Apple EFI，macOS 启动文件 |
| `nvme0n1p2` | 125.3 GB | apfs | macOS 根（未动） |
| `nvme0n1p3` | 8 GiB | swap | Linux swap（安装器创建） |
| `nvme0n1p4` | **4 GiB** | vfat，卷名 `CACHY_EFI` | **`/boot`，Limine** |
| `nvme0n1p5` | 134.2 MB | hfsplus | Apple_Boot |
| `nvme0n1p6` | 104.6 GiB | btrfs | `/`（`@`、`@home`、`@root`、`@srv`、`@cache`、`@tmp`、`@log`） |

说明：

- 安装器把原计划的 4 GB 空闲区 + 部分 `CACHY_ROOT` 重组为 8 GiB swap，root 从 116.9 GB 变为 104.6 GiB；
  这是正常的安装器行为，macOS 的 p1/p2/p5 未被格式化。
- macOS 启动项 `Boot0080` 仍在；CachyOS 的 Limine 在 **p4**（`Boot0002`，当前启动项）。
  p1 上还有一份 Limine（`Boot0001`），是安装/前次尝试留下的冗余；想清理可删 p1 的 `EFI/limine` 和 `Boot0001`，但先确认 p4 能独立启动。
- 默认内核已切到 **`linux-cachyos` 7.3.7**；`deckify` 内核已移除，`lts` 保留作 fallback。
- Limine 默认项已改为**顶层 `CachyOS Linux (direct)`**（`default_entry: 1`、`remember_last_entry: no`），
  子菜单和 Snapshots 仍保留。`scripts/cachyos/install-limine-default.sh`（供 `bootstrap.sh` 调用）
  安装 fix 脚本、`99-limine-default.hook` 和 `/etc/boot/hooks/post.d/80-limine-default`；post hook 在每次
  `limine-mkinitcpio` 之后刷新 direct 的 BLAKE2b 路径哈希。仅靠只监听内核包的 99 hook 不足：
  2026-12-20 17:09 曾因 `facetimehd-dkms` 重装触发 initramfs 重建而 direct 哈希过期，导致选择
  direct 启动 panic；见 §5 和 research 的 `limine-direct-hash-incident.md`。
  第一/第二台若只装了旧的 99 hook 而没有 `/etc/boot/hooks/post.d/80-limine-default`，建议重跑
  `sudo ./scripts/cachyos/install-limine-default.sh` 补上（并在下次启动前确认 direct 哈希）。
- 启动参数含 `mem_sleep_default=s2idle`，`/sys/power/mem_sleep` 为 `[s2idle] deep`；NVMe D3cold 修复后挂起/唤醒已正常（见 §2.2）。
- `/boot` 是 p4 的 4 GiB FAT32，当前约 244 MB 已用，空间足够。

如果以后决定不保留 macOS：直接抹盘，单系统 4 GiB ESP + btrfs + Limine，和 Pro 一致。

### 2.9 电池

- macOS 满充 4879 mAh，429 循环，Condition Normal；Omarchy 下 `charge_full` 4731 mAh（85.2%），两次读数有差异，属正常估算。
- Linux 下 `charge_control_end_threshold` 可读写；若保留 macOS，可先用 `bclm` 把上限设到 80%（SMC 级设置，Linux 也受益）。

### 2.10 蓝牙：BCM4350C0 的 hci_bcm 初始化竞争

- **现象**：部分启动后 `hci0` 仍在 sysfs，但 `bluetoothctl list` 显示 `No default controller available`，`btmgmt info` 为 0 个 controller。
  内核日志：

  ```text
  hci_uart_bcm serial1-0: No reset resource, using default baud rate
  Bluetooth: hci0: command 0xfc18 tx timeout
  Bluetooth: hci0: BCM: failed to write update baudrate (-110)
  Bluetooth: hci0: BCM: Reset failed (-110)
  ```

  有的启动又能读到芯片 ID 并注册控制器；因此是间歇性初始化失败，不是硬件或 `.hcd` 缺失。
- **原因**：BCM4350C0 的 UART 内部 ROM 固定 115200；这台机器的 ACPI 没有 reset GPIO，`hci_bcm` 把
  `oper_speed` 设为与 `init_speed` 相同，随后仍对所有内核发 `0xfc18` 设置波特率。命令成功时返回
  `-EBUSY`，失败时超时；超时后 controller 注册失败。主线 `hci_bcm.c` 这个行为在 6.18/7.x 上都能看到。
- **修复**：
  - `model.conf` 的 `BT_DRIVER="macbook12-bluetooth-driver"` 安装 DKMS `macbook12-bluetooth/0.1`；
    源码基于 [`leifliddy/macbook12-bluetooth-driver`](https://github.com/leifliddy/macbook12-bluetooth-driver)，
    在 `scripts/cachyos/install-macbook12-bluetooth.sh` 里叠加 `configs/bluetooth/macbook12-bluetooth/` 的
    `prepare-kernel.sh`：去掉 Apple wakeup 调用，并把无 reset GPIO 分支的 `oper_speed` 置 0，
    不再发送 `0xfc18`。
  - 源码留存 `/opt/macbook-revived/macbook10-1/bluetooth/macbook12-bluetooth-driver/`，
    重建器 `/usr/local/bin/macbook12-bluetooth-rebuild`。
  - `BT_REBUILD_HOOK="yes"` 安装 `/etc/pacman.d/hooks/76-macbook12-bluetooth-rebuild.hook`；
    内核/headers/dkms 升级后会对所有已装内核强制 `dkms build --force` + `dkms install --force`。
  - 内核源码走 USTC；缓存 `/var/cache/macbook12-bluetooth/`，并复用扬声器修复已下载的
    `/var/cache/macbook12-audio-driver/` 同名 tarball。
- **验证**：

  ```bash
  sudo reboot           # 新 hci_uart 必须重启才会加载
  modinfo -n hci_uart   # 应指向 /lib/modules/$(uname -r)/updates/dkms/
  bluetoothctl list     # 应显示 Controller AA:BB:CC:DD:EE:04
  sudo dmesg | grep -E 'hci0|hci_uart_bcm'   # 不应再有 0xfc18 tx timeout
  ```

- 没有 `BCM.hcd` 是正常的；**不要**从 macOS 拷贝 `BCM.hcd`（C5 固件会让 C0 芯片更不稳定）。
- 目标机已在 2026-12-16 验证重启后控制器恢复，并重装 `dkms` 触发 hook，两个内核都重建成功。

## 3. 安装建议

```bash
# 12" 单系统（与 Pro 一致）
# 安装器：4 GB FAT32 /boot + btrfs /，Limine

sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd
# --audio 安装 CS4208 扬声器驱动；BT_DRIVER=macbook12-bluetooth-driver 会自动安装蓝牙 hci_bcm 修复
sudo ./scripts/cachyos/verify.sh
```

- 睡眠固定 `s2idle`，并安装 NVMe D3cold 修复；不要切 deep；
- 摄像头：`CAMERA_*` 已按 Pro 同款配置好；`sudo ./scripts/cachyos/install-facetimehd.sh --model macbook10-1 --user <name>`（或直接跑 `bootstrap.sh`，默认含摄像头）；固件/包已缓存在 `cache/facetimehd/`、`cache/facetimehd-data/`、`cache/pantheon-camera/`；
- 不要装 mbpfan；
- Wi-Fi 先确认 5 GHz 与监管域，再谈省电/漫游；
- 双系统场景见 §2.8。

## 4. 验收清单

- [ ] Wi-Fi 2.4/5 GHz 都能连，`iw dev wlan0 link` 显示 5 GHz 时速率正常
- [x] 蓝牙 controller 可用（2026-12-16 修复后重启验证，BlueZ 1 个 controller）
- [ ] 蓝牙配对/传输
- [ ] 扬声器、耳机、麦克风正常
- [x] s2idle 挂起/唤醒短测通过（`PM: suspend exit`）；建议再合盖 30 分钟复验扬声器
- [x] 唤醒后 Wi-Fi 不掉（s2idle，SSID Home）
- [x] 摄像头 `/dev/video0`（s2idle 后仍在；app 出图已验）
- [ ] 键盘、触控板、亮度键正常
- [ ] 无风扇机型温度/降频可接受
- [ ] `fstrim.timer` 已启用
- [ ] 双系统时 Option 键能同时看到 macOS 与 Limine

## 5. 第三台（i5-7Y54）安装记录（2026-12-20）

- 分区：`p1` Apple EFI、`p2` macOS 10.15.7、`p5` Boot OS X 保留；新建 `p3` `/boot`（4G vfat）、`p4` `/home`（200G btrfs）、`p6` `/`（109.6G btrfs）、`p7` swap（32.7G）。Limine 默认 direct 条目。
- 全量 `bootstrap.sh` 在 `install-win7games.sh` 末尾的 `~/Desktop` 检查处返回 1：第三台桌面目录为 `~/桌面`，脚本已改为兼容两类目录；Win7 小游戏本身已在中断前安装成功，剩余组件随后逐项补齐。
- 2026-12-20 17:09 发现 direct 启动 panic：04:14 的 `facetimehd-dkms` 重装触发 `90-mkinitcpio-install.hook` 重建 initramfs 并更新子菜单，但 99 hook 只监听内核包，direct 的 initramfs BLAKE2b 仍为旧值 `317eda…`（当前 `13b9bc…`）。已补 `post.d/80-limine-default`（每次重建后刷新 direct）、扩展 99 targets；`bootstrap.sh` 现调用 `install-limine-default.sh`，`verify.sh` 增加 direct 一致性/BLAKE2b 检查。临时 direct-only marker 重启确认 direct 可启动，最终配置已恢复。
- 2026-12-20 17:15 出现 LightDM 两个重复 `owner` 登录项：根因是 **root 在 greeter 显示期间通过 SSH 建立 systemd-logind 会话**，AccountsService 因此新增系统账号 `User0`；`lightdm-pantheon-greeter 8.1.2` 监听 `user_added` 后重跑 `load_users()` 却不清空旧卡片，于是 `User1000` 被再次追加。对照 macbookw（Haidaide MacBook）同为 `lightdm-pantheon-greeter 8.1.2-3.1`、相同 `/etc/lightdm` 配置，但它没有 root 会话，也未出现重复。最终按用户决定**不保留 root SSH**：新增 `/etc/ssh/sshd_config.d/00-disable-root-ssh.conf`（`PermitRootLogin no`）、删除 `/root/.ssh/authorized_keys`，改由普通用户 `owner` 的 SSH key 管理；临时 PAM 绕过已撤回，`/etc/pam.d/system-login` 恢复原样。17:40 重启后验证：root SSH `Permission denied`、owner 可登录、`loginctl` 无 root 会话、AccountsService 无 User0；不需要重编译 greeter。
- `set-mem-sleep.sh` 原先只匹配 `KERNEL_CMDLINE[default]+=`；第三台 `/etc/default/limine` 为 `KERNEL_CMDLINE[default]=`。已支持两种写法，`fix-limine-default` 后顶层 direct 也带上 `mem_sleep_default=s2idle`。
- `model.conf` 的 `SLEEP_WIFI_RELOAD="s2idle"` 原先未被 `bootstrap.sh` 消费（脚本只看 `BRCMFMAC_S2IDLE_RELOAD`）；已改为两者都支持，并已为第三台安装 `/usr/lib/systemd/system-sleep/brcmfmac-s2idle-reload`。
- 蓝牙首次构建因 USTC 对 `linux-7.3.9.tar.xz` 返回 403 失败；预缓存内核源码后重跑成功。音频 LTS 版本由 `macbook12-audio-rebuild` 补充构建，现音频/蓝牙/摄像头双内核均已安装。
- AI 桌面：`paru` 在无交互 root bootstrap 中无法取得 `owner` 的 sudo 密码；WorkBuddy 用 AUR PKGBUILD 手动 `makepkg` 后 `pacman -U` 安装。`install-ai-apps.sh` 已改为 workbuddy 已安装时跳过 AUR 步骤；其余五包由脚本安装完成。
- 验证：`verify.sh` 无 FAIL（仅 facetimehd 可选校准文件 `1675_01XX.dat` 缺失 WARN）；RTC s2idle 短测 `PM: suspend entry (s2idle)` → `PM: suspend exit` 成功，`/var/log/macbook-sleep.log` 记录 resumed OK，`btrfs device stats /` 全 0；s2idle 后摄像头 848×588 YUYV 抓帧（YAVG 75）及音频 codec/brcmfmac 均在。
- 第三台摄像头当前只枚举 848×588 YUYV/YVYU（与第一/第二台的 1280×720 记录不同）。
- 待用户物理验收：扬声器/耳机/麦克风试听、蓝牙配对/传输；当前 `wlan0` 未连接，Wi-Fi 需另行确认。
