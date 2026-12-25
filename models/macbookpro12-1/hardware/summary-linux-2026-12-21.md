# MacBookPro12,1 第二台 — CachyOS 实装与验收（2026-12-21）

> 机器：`MacBookPro12,1` 第二台（2015 Early 13"，A1502，序列号 `C17R****FVH3`，已脱敏）。
> 目标机：`owner@mb-pro-05.local` / `192.0.2.118`（USB 网卡 AX88179B）。
> 安装日期：2026-12-21 晚；运行中内核 `7.3.9-1-cachyos`，另有 `linux-cachyos-lts 6.18.68-1`。
> macOS 侧采集（安装前）见 [`summary-macos-10.11.6.md`](summary-macos-10.11.6.md)。
> 同型号第一台的逐部件实测与兼容性结论见 [`../hardware.md`](../hardware.md) /
> [`../compatibility.md`](../compatibility.md)；本机硬件 ID 相同，结论沿用。

## 安装结果

本机原先是 **只有 macOS 10.11.6、从未装过 Linux** 的第二台；本次在保留 macOS 的前提下
用 CachyOS 安装器完成双系统，然后按同型号第一台的参数部署：

- 系统：**CachyOS Linux**，运行 `linux-cachyos 7.3.9-1-cachyos`；`linux-cachyos-lts 6.18.68-1`
  同装作为回退；`graphical.target`，`systemctl --failed` 为空。
- 桌面：**Pantheon + LightDM**（Wayland；当前已有 `gala`、`wingpanel`、`Xwayland` 图形会话）。
  Pi `1.10.0`、星火商店 `5.3.6`、WorkBuddy `5.11.8.45417984_2cb2a2cb-1`；
  ChatGPT/Claude/Cursor/Antigravity 桌面应用、Chromium、Wine、Windows 字体/壁纸/
  Wine 游戏/PWA 等按 bootstrap 默认安装。
- 目标机部署临时仓库 `/var/tmp/intel-macbook-linux-tricks` 在验收后已删除（见 `## 清理`）。

## 分区与引导

| 分区 | 大小 | 类型 | 用途 / 状态 |
|---|---:|---|---|
| `sda1` | 200 MB | vfat | Apple 原 EFI；**保留未动**（只给 macOS） |
| `sda2` | 65.5 GB | `cs_fvault2` | **macOS 10.11.6**（CoreStorage / Macintosh HD）保留 |
| `sda3` | 619.9 MB | HFS+ | macOS Recovery HD |
| `sda4` | 4.0 GB | vfat | 新 ESP，挂 `/boot`（`UUID=7859-28A1`）；Limine |
| `sda5` | 42.7 GB | btrfs | CachyOS 根（`@`、`@home`、`@root`、`@srv`、`@cache`、`@tmp`、`@log` 子卷；`/tmp` 与 `/var/tmp` 都在磁盘上） |

- 引导器：**Limine 12.12.0**，NVRAM 中为第一启动项；`/boot/limine.conf` 的
  `default_entry: 1` 指向顶层 `/CachyOS Linux (direct)`，cmdline 含 `mem_sleep_default=deep`。
  `verify.sh` 对 direct 条目的路径/哈希与 `//linux-cachyos` 一致性检查 PASS。
- **Limine 菜单里没有 macOS 项**，只有 CachyOS 与 EFI fallback。macOS 10.11.6 的数据仍在
  `sda2`；重启时按 **Option** 是否仍能启动 macOS 尚未在本机实测。NVRAM 里旧的 `Mac OS X`
  条目（Boot0080/0081）指向分区 4 的 APFS Preboot UUID，而分区 4 现在是新的 4 GB ESP，
  看起来是此前未完成 Monterey 安装留下的旧条目，**不要把它当作 macOS 仍可启动的证据**。
  建议后续做一次 Option 键物理验证；若不可启动，再从 Recovery / 安装盘确认保留策略。
- 分区使用的是原先 macOS 下那块 50.1 GB 的 APFS 容器空间（安装前 10.11.6 无法挂载它，
  应为早先 Monterey 尝试的残留）；没有删除 `sda1`/`sda2`/`sda3`。

## 安装过程记录（可复现）

1. 从部署主机把仓库同步到目标机 `/var/tmp/intel-macbook-linux-tricks`（排除 `.git` 和本机
   数 GB 的 `firmware/unassigned/macos-*`、`models/*/firmware/macos-only/` 等数据）。
2. 系统自带仓库没有 `paru`，先 `sudo pacman -S --needed --noconfirm paru`。
3. 运行与第一台相同的参数：
   `sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd`。
4. **首轮在 `install-ai-apps.sh` 的 WorkBuddy AUR 步骤中止**：无人值守时 `paru` 需要给
   `sudo` 输入密码（`sudo: a terminal is required ...`），而 `bootstrap.sh` 在 `set -e` 下
   直接退出。其余步骤（基础包、CLI、NTP/DNS、`/tmp`、睡眠、Limine、蓝牙/Wi-Fi、
   PPD、mbpfan、keyd、audio、Pantheon、摄像头、字体、壁纸、Wine 游戏、PWA、基础应用、
   CachyOS 仓库的 AI 应用）均已完成。
5. 随后用带 TTY 的会话预缓存 owner 的 sudo 凭据，再以 owner 身份运行
   `paru -S --needed --noconfirm workbuddy`，成功安装 WorkBuddy。
   `install-spark-store.sh`，并 `systemctl daemon-reload`。三者均 RC=0。
7. 重启；Limine 以 direct 条目进入 CachyOS，LightDM 启动，Pantheon 会话可用。
8. 在 `/var/tmp/intel-macbook-linux-tricks` 运行 `verify.sh --model macbookpro12-1`；
   NTP 刚启动时短暂未同步，约 1 分钟后复跑，结果为 **0 FAIL / 0 WARN**。

> 首轮中止是 `paru` 的无人值守限制，不是包安装失败；WorkBuddy 已在第二轮装好。
> 若以后在无人值守下重跑 `bootstrap.sh`，应在 WorkBuddy 安装前先提供 TTY/sudo 凭据，
> 或改为先装 WorkBuddy 再跑 bootstrap。

## 验收结果

- `verify.sh --model macbookpro12-1`：**0 FAIL / 0 WARN**，完整输出见
  [`verify-2026-12-21.log`](verify-2026-12-21.log)（MAC 已脱敏）。
- `systemctl --failed`：空；`thermald`、`power-profiles-daemon`、`mbpfan`、`bluetooth`、
  `keyd`、`apple-bt-recover`、`lid0-wakeoff`、`NetworkManager` 均 enabled（`lid0-wakeoff`
  为启动时运行的一次性服务）。
- 摄像头：`facetimehd-dkms 0.7.2` + `facetimehd-data 5.1.5769-2`；`/dev/video0` 为
  `YUYV/YVYU 1280×720 @ 30 fps`；`v4l2-ctl --stream-mmap --stream-count=1` 抓帧
  **1,843,200 字节**，Y 均值 87.3、标准差 33.1（非黑帧）。
- 音频：CS4208（layout-id 123）由主线 `snd_hda_codec_cs420x` 驱动；440 Hz 扬声器→内置麦
  回环 RMS ≈ 1088/32768，Goertzel 440 Hz / 1000 Hz 分量比 ≈ 34.6，说明 codec、混音、
  扬声器→麦克风链路可用。**低音单元（woofer）问题未在本台单独复测**，沿用第一台的开放结论。
- 电池：`upower` 显示能量满充约 32.7–33.1 Wh / 设计 74.9 Wh（**capacity 约 43.6–44.2%**），
  **298 循环**；安装时状态 charging，之后随供电在 charging/discharging 间变化；macOS 侧报
  **Service Battery**。与第一台（满充约 43%）同量级，装机后仍需评估续航/更换电池。
- Wi-Fi：已连接 **Home_5G**；`iw` 显示 **5745 MHz（5 GHz）、400 Mbit/s、信号 -45 dBm**，
  当前地址 `192.0.2.105`。`brcmfmac` 绑定、`wlan0` 正常；系统没有
  `/lib/firmware/brcm/brcmfmac43602-pcie.txt`，与第一台一样在**没有板级 NVRAM 文件**的情况下
  连上 5 GHz。安装/验收时曾走 USB 有线（`enp0s20u2c2`），后改 Wi-Fi。
- 蓝牙：`hci0` 与 BlueZ 控制器存在，`apple-bt-recover` 已装并启用；未做配对/音频设备测试。
- 睡眠：模型 `SLEEP_MODE="deep"`、`SLEEP_LID_WAKE="off"`；2026-12-21 **合盖进入 deep**
  22:13:33 → 22:39:11 唤醒，**25m38s**，单次 suspend，`suspend_stats success=1 / fail=0`。
  唤醒后 Home_5G 5 GHz 重连、DNS 仍为 Global only、LightDM/图形会话、`/dev/video0`、
  `bcm5974`、蓝牙 `hci0`、CS4208 与 HDMI codec 均在，`systemctl --failed` 为空；无内核
  suspend 失败。AC 全程离线，电量 30% → 29%（charge_now -64 mAh，Service Battery 下 BMS
  读数不稳定，不能用于精确功耗）。完整记录见
  [`sleep-test-lid-2026-12-21.log`](sleep-test-lid-2026-12-21.log)。
- 过夜睡眠：2026-12-21 22:44:26 合盖进入 deep → 2026-12-22 11:50:14 唤醒，**13h05m48s**，
  单次 suspend、同一 boot 未重启；`suspend_stats success=1→2 / fail=0`。唤醒后 Wi-Fi 5GHz、
  DNS Global only、LightDM/图形会话、`/dev/video0`、`bcm5974`、蓝牙 `hci0`、CS4208/HDMI codec
  均恢复，`systemctl --failed` 为空；仅有 Pantheon/gala/dock 的 UI 警告。AC 全程未接
  （用户确认；边界采样 offline）。
  电量读数异常：ACPI `capacity` 28% → 36%，但 `charge_now` 1,822,000 → 2,355,000 µAh
  （+533 mAh，按 charge_full 计约 63.6% → 82.3%），UPower 唤醒时显示约 82–83%；
  Service Battery（capacity 约 43.6%）；用户已确认夜间未插过电源，因此 `charge_now` 上升
  不是充电，而是 bq20z451/UPower 电量计异常，不能用于睡眠功耗。完整记录见
  [`sleep-test-long-2026-12-21.log`](sleep-test-long-2026-12-21.log)。
- NTP/DNS：使用国内 NTP；同步后复跑 verify PASS。DNS 已按仓库配置锁定：
  `180.76.76.76 / 8.8.8.8`（systemd-resolved 全局 + `Domains=~.`），NetworkManager `dns=none`，
  `Home_5G` 与有线连接的 `ipv4/ipv6.ignore-auto-dns=yes`；dispatcher
  `/etc/NetworkManager/dispatcher.d/90-macbook-dns-lock` 已安装。`resolvectl dns` 只有 Global、
  无链路级 DNS；`getent ahostsv4 example.com` 解析正常。
- 桌面：LightDM active，Pantheon Wayland 图形会话（`gala`/`wingpanel`）存在。

## 仍未完成 / 需人工或物理确认

- [ ] **Option 键启动 macOS 10.11.6**（Limine 无 macOS 菜单；NVRAM 旧 Mac OS X 条目可能已失效）。
- [ ] 蓝牙配对、音频外放/耳机/麦克风物理听感；woofer 问题（同第一台）。
- [ ] 触控板手势/Force 压感、雷电 2、读卡器等物理项。
- [ ] 电池 Service 状态下的续航/更换评估（`capacity` 约 43.6–44.2%、298 循环；建议更换电池或保持插电）；
  电量计读数与 ACPI capacity 不一致；用户确认过夜未插电，已排除充电因素；后续功耗结论需先
  校准或更换电池。

## 清理

- `/var/tmp/intel-macbook-linux-tricks` 部署仓库已删除。
- `/var/tmp` 下的 bootstrap/安装/验收/睡眠测试临时日志、摄像头与音频测试原始文件已删除；
  临时 systemd-sleep 测试钩子已从 `/usr/lib/systemd/system-sleep/` 删除。
  验收日志与睡眠测试记录已复制回本仓库 `hardware/verify-2026-12-21.log`、
  `hardware/sleep-test-lid-2026-12-21.log`、`hardware/sleep-test-long-2026-12-21.log`
  （MAC 已脱敏）。
- 目标机常驻内容只有系统组件、`/opt/macbook-revived/<slug>/` 修复材料与
