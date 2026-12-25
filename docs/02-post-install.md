# 装完之后：调优与验收

> 桌面环境用 Pantheon（macOS 风格）：见 [04-pantheon.md](04-pantheon.md)。

## 1. 一条命令应用配置

```bash
cd ~/intel-macbook-linux-tricks

# 先看会改什么（不会动系统）
sudo ./scripts/cachyos/bootstrap.sh --dry-run --audio --power ppd --keyd

# 真正执行
sudo ./scripts/cachyos/bootstrap.sh --audio --power ppd --keyd
sudo reboot
```

`bootstrap.sh` 做的事（全部幂等，改前备份 `.bak.<时间戳>`）。
默认在 bootstrap 全程开启**防休眠**（跨机型生效）；需要关闭时用 `BOOTSTRAP_NO_INHIBIT=1 sudo ./scripts/cachyos/bootstrap.sh ...`。

| 步骤 | 内容 |
|---|---|
| 快照 | 若启用了 snapper，先打一个 `pre-macbook-bootstrap` 快照 |
| 防休眠 | bootstrap 全程持有 `systemd-inhibit --what=sleep:idle`，防止多分钟下载/编译期间合盖或空闲睡眠导致远程会话中断；退出后自动释放 |
| 基础包 | `bluez bluez-utils thermald iw` |
| CLI/nvim/zsh | 默认装 Tier A 工具 + `powertop` + `zsh`，并注入 nvim 配置/Lazy 插件、zsh 配置 |
| 蓝牙 | 写 `/etc/modules-load.d/apple-bluetooth.conf`；清掉禁用 `8250_dw` 的黑名单；`BT_DRIVER=macbook12-bluetooth-driver` 时安装 DKMS `macbook12-bluetooth/0.1` 和内核更新 hook；BCM20703A1/A2 USB 机型安装 `apple-bt-recover`（温重启/恢复后端口断电） |
| Wi-Fi | 写 NetworkManager 配置关闭省电并 reload |
| 电源 | `--power tlp` 或 `--power ppd`（二选一） |
| 风扇 | 机型 `FAN_DRIVER=mbpfan` 时自动调用 `install-mbpfan.sh` 安装/启用，并写入 55/72/85 °C 曲线 |
| keyd | `--keyd` 时安装并写入 Cmd→Ctrl、Caps/右 Cmd→Super |
| 音频 | `--audio` 时按 `AUDIO_DRIVER` 调用 `install-audio-macbook.sh` 或 `install-cs4208-speaker.sh`（均用 USTC 内核源码） |
| 睡眠 | 机型的 `SLEEP_MODE` 写入 Limine；`SLEEP_LID_WAKE="off"` 时安装 `lid0-wakeoff.service` 关闭 LID0 唤醒（MacBookPro12,1 deep 立刻唤醒问题） |
| 桌面 | `--desktop pantheon` 时安装 Pantheon；默认隐藏 wingpanel 网络/蓝牙插件，保留 blueman-applet + nm-applet（包不卸载）。详见 [04-pantheon.md](04-pantheon.md) |
| AI 桌面应用 | 安装 `chatgpt-desktop`、`claude-desktop`、`cursor-bin`、`antigravity`、`paru`（CachyOS 仓库）和 `workbuddy`（AUR，用 `paru` 以调用用户身份安装）。见 [18-ai-apps.md](18-ai-apps.md) |

参数说明：

```text
--dry-run        只打印
--audio          装 CS8409 DKMS 音频驱动
--power tlp|ppd  电源策略（tlp 会禁用 power-profiles-daemon）
--keyd           安装 keyd：左 Cmd→Ctrl，Caps/右 Cmd→Super
--no-cli-tools   跳过 Tier A 工具、zsh、nvim 配置/Lazy 插件注入
--no-ai-apps     跳过 ChatGPT/Claude/Cursor/Antigravity/WorkBuddy
--with-pantheon-indicators  保留 Pantheon 自带网络/蓝牙指示器（默认隐藏，只留 blueman/nm-applet）
```

## 1.1 命令行工具、zsh 与 Neovim（全机型）

`bootstrap.sh` 默认安装 Tier A 维护工具：

```text
htop bottom(b tm) neovim nethogs tmux bat 7zip
ripgrep fd fzf jq eza duf lsof sysstat
pciutils usbutils lm_sensors smartmontools nvme-cli btrfs-progs
cpupower exfatprogs udisks2 ethtool bind github-cli powertop
zsh zsh-syntax-highlighting zsh-autosuggestions
```

同时注入：

- **zsh**：`~/.zshrc`，Prompt 为 `PROMPT='%F{cyan}%n@%m%f:%F{yellow}%~%f%# '`；只加载
  `zsh-autosuggestions` 和 `zsh-syntax-highlighting`（后者最后加载）；目标用户默认 shell
  切到 `/usr/bin/zsh`，现有 `.zshrc` 备份为 `.bak.<时间戳>`。
- **Neovim**：`configs/nvim/` → `~/.config/nvim/`（`init.lua`、`lua/plugins/init.lua`、`lazy-lock.json`）；
  `cache/nvim-lazy/lazy.tar.zst` → `~/.local/share/nvim/lazy/`（7 个 lazy.nvim 插件，保留 `.git`）；
  已有配置/插件先备份为 `.bak.<时间戳>`，缓存缺失时回退到首次 `nvim` 联网 `Lazy! sync`。

- **Podium CLI 启动器**：Podium 不处理 `.desktop` 的 `Terminal=true`，直接启动会没有窗口。
  `install-cli-tools` 会给所有 `Terminal=true` 的条目在 `~/.local/share/applications/`
  生成同名覆盖（`Terminal=false`、`Exec=/usr/local/bin/macbook-terminal-run ...`），
  由包装脚本用 `io.elementary.terminal -x` 打开终端；排除 `open-me-in-terminal`、`geoclue-where-am-i`。

跳过整步：`bootstrap.sh --no-cli-tools`。

验证：

```bash
for c in htop btm nvim nethogs tmux bat 7z rg fd fzf jq eza duf lsof iostat mpstat \
         gh smartctl nvme btrfs cpupower mkfs.exfat udisksctl ethtool dig powertop zsh; do
  command -v "$c"
done
getent passwd "$USER" | cut -d: -f7         # /usr/bin/zsh
zsh -lic 'print -r -- $PROMPT'              # 彩色提示符
nvim --headless "+lua print(#require('lazy').plugins())" +qa   # 应输出 7
```

## 2. 音频（唯一必须手动确认的部分）

```bash
# 装完重启后
aplay -l                      # 应看到 card 0: ... (CS8409)
speaker-test -c2 -twav -l1    # 左右声道应出声
alsamixer                     # 确认没有静音、音量不为 0
```

要点：
- 内置扬声器、耳机、麦克风都走这颗 codec；插耳机应自动切换。
- 若 DKMS 编译失败：`dkms status` 看错误；CachyOS 内核头文件包名是 `linux-cachyos-headers`。
- 若只有耳机有声、扬声器无声：说明功放未初始化，确认 `snd-hda-macbookpro` 真的加载了
  （`lsmod | grep macbookpro`），而不是走了主线 `snd-hda-codec-cs8409`。

## 3. 蓝牙

```bash
sudo systemctl status bluetooth
bluetoothctl show            # 应有 Controller
bluetoothctl scan on         # 能扫到设备
modinfo -n hci_uart          # 12"：BT_DRIVER 修复后应指向 updates/dkms/
```

若失败，按顺序查：

```bash
grep -r 8250_dw /etc/modprobe.d/     # 不应有 blacklist/install ... /bin/false
lsmod | grep -E '8250_dw|hci_uart'
dmesg | grep -iE 'hci|bcm|0xfc18|8250'   # 0xfc18 tx timeout 是 12" BCM4350C0 已知问题
ls /dev/ttyS*                # 应有 ttyS4
```

BCM4350C0（MacBook12）出现 `0xfc18 tx timeout`、重启后随机没有 controller 时，按
[`models/macbook10-1/compatibility.md`](../models/macbook10-1/compatibility.md) §2.10 安装
`macbook12-bluetooth-driver`（DKMS `macbook12-bluetooth/0.1`）并重启；`BT_REBUILD_HOOK=yes`
会在内核更新后自动重建。任何情况下都不要安装 C5 修订的 `BCM.hcd`。

> 再强调：不要装 `bcm4350-firmware` 的 C5 hcd，也不要热重载 `8250_dw`（会 oops，只能重启）。

## 4. 键盘与触控板

- **Cmd → Ctrl**：`--keyd` 已配好。左 ⌘→Ctrl、Caps Lock/右 ⌘→Super、物理 Ctrl 保持 Ctrl。
  改键位后 `sudo keyd reload`；恢复默认就删 `/etc/keyd/macbook.conf` 再 reload。
- **macOS 组合键的固有差异**：keyd 只做修饰键重映射，不能按组合键例外。
  因此 Cmd+Tab 会变成 Ctrl+Tab（Linux 切应用仍是 Alt+Tab），Cmd+Space 会触发 fcitx 的
  Ctrl+Space 而不是 Spotlight。想要完整 macOS 行为（Cmd+Tab→Alt+Tab、Cmd+Q→Alt+F4、
  按应用例外），优先考虑 **Toshy**（`xwaykeyz`，官方支持 CachyOS 与 Pantheon Wayland，
  最新 v26.12.0），其次 kinto/xremap。Toshy 会接管键盘，必须停用 keyd；Cmd+Space 与
  fcitx 的 Ctrl+Space 需要实测。
- **F3/F4**：F3 打开多任务视图（等同三指上划），F4 呼出 Podium（未安装则无效果）。
  由 keyd 调 `/usr/local/bin/macbook-key-action`，脚本自动找当前 Wayland 会话；`--keyd` 现在会安装该脚本和 `/etc/keyd/macbook.conf`。
- **Option**：保持 Alt，不模拟 macOS 的 Option 特殊字符；需要时用 Compose 键。
- **功能键（SPI 键盘，applespi）**：`applespi` 默认 `fnmode=1`（媒体键优先，接近 macOS）。
  若更想要 F1–F12：`echo 'options applespi fnmode=2' | sudo tee /etc/modprobe.d/applespi.conf`
  → `sudo mkinitcpio -P` → 重启。也可以用 `keyd` 只改某几个键。
- **功能键（USB 键盘机型，如 MacBookAir7,x / 2013–2015 Pro）**：内置键盘走 `usbhid` + `hid_apple`，
  **不是** `applespi`；参数应写在 `hid_apple` 上：`echo 'options hid_apple fnmode=2' | sudo tee /etc/modprobe.d/hid_apple.conf`
  → `sudo mkinitcpio -P` → 重启。`applespi` 即使加载也会报 “USB interface already enabled” 并退出，
  不要因此以为键鼠走 SPI。
- **触控板**：桌面设置里打开"轻点即点击"和"双指滚动"；三指拖拽在 KDE/GNOME 里都有开关。
  Force Touch 的压感/震动不可用，按压等同普通点击。
- **中键/右键**：双指点按 = 右键（系统默认）；需要中键可在设置里开"三指点按"。

## 5. HiDPI

| 场景 | 做法 |
|---|---|
| Pantheon | 设置 → 显示 → 缩放 **200%**（Pantheon 只支持整数缩放，2560×1600 等效 1280×800） |
| KDE Wayland | 系统设置 → 显示 → 缩放 **150%**（或 160%） |
| GNOME | 缩放 200% + `gsettings set org.gnome.desktop.interface text-scaling-factor 0.85` |
| Firefox | `about:config` → `layout.css.devPixelsPerPx = 1.5` |
| Electron 应用 | 启动参数 `--force-device-scale-factor=1.5` |
| Steam | 设置里选 150% |

若外接 4K 显示器，用混合缩放（每屏独立），不要在全局写死。

## 6. 电源与散热

```bash
# 当前策略
powerprofilesctl get        # 或 tlp-stat -s
# 温度/风扇
sensors | grep -E 'Core|fan'
# 待机类型
cat /sys/power/mem_sleep
```

建议：
- **mbpfan**：`sudo ./scripts/cachyos/install-mbpfan.sh --user <name>`，配置文件用本仓库的 55/72/85 曲线。
- **音频**：MacBookPro14,1 的 AUR 驱动与 7.x 内核不兼容，`install-audio-macbook.sh` 会自动打 jacktbl 补丁并从 USTC 取内核源码；不要直接 `paru -S snd-hda-macbookpro-dkms-git`。**12" 的 CS4208 耳机由内核原生 `snd_hda_codec_cs420x` 驱动；内置扬声器另需 `leifliddy/macbook12-audio-driver`（见 `models/macbook10-1/compatibility.md` §2.1），不要装 CS8409 的 DKMS。** 12" 的 CS4208 驱动会由 `AUDIO_REBUILD_HOOK=yes` 自动安装 pacman hook，内核/headers 升级后重建；内核源码走 USTC，驱动源码留存在 `/opt/macbook-revived/<slug>/speaker/`。
- **thermald**：`bootstrap.sh` 已装并启用，防止长时间编译降频失控。
- **TLP vs PPD**：只选一个。想要"插电性能、电池省电"就用 TLP；想简单就用 PPD。
- **电池**：Pro 健康度 88.6%、41 循环；12" macOS 满充 4879 mAh / 429 循环。Linux 下 `charge_control_end_threshold` 可写；若保留 macOS，可先用 `bclm` 设 80% 上限（SMC 级设置）。
- **睡眠**：默认 **s2idle**（Pro 实测唤醒约 5 秒）。12" MacBook10,1 还必须禁止 Apple S3X NVMe 及根端口的 D3cold，否则 resume 后根文件系统会 I/O 失败；见 `models/macbook10-1/compatibility.md` §2.2。不要切 deep。
- **合盖插电仍周期唤醒**：如果机器合盖插电后约每 40 分钟醒一次，先在 macOS 关闭电能小憩：`sudo pmset -a powernap 0`；Linux 侧长期不用直接关机/休眠，不要整夜合盖插电。可查 `pm_wakeup_irq` 和 `journalctl -k | grep 'PM: suspend'`。

## 7. 维护

### 7.1 时间同步（NTP，全机型）

`bootstrap.sh` 默认调用 `scripts/cachyos/configure-ntp.sh`，安装
`configs/systemd/timesyncd.conf.d/10-timesyncd.conf`，覆盖 CachyOS 默认的
`time.cloudflare.com`（国内常超时）：

```ini
NTP=ntp.aliyun.com ntp.ntsc.ac.cn time.apple.com
FallbackNTP=cn.pool.ntp.org time1.cloud.tencent.com
```

手动应用/检查：

```bash
sudo ./scripts/cachyos/configure-ntp.sh
timedatectl show-timesync --property=SystemNTPServers --value
timedatectl timesync-status
```

不用国内 NTP 可在 bootstrap 加 `--no-ntp`。

如果冷启动后系统时间回到 2024/旧日期，且 NTP 要很久才同步，先检查 RTC 供电；
RTC 电池/主板 RTC 异常时，换 NTP 只能补救，不能根治。

### 7.2 全局 DNS（全机型）

`bootstrap.sh` 默认调用 `scripts/cachyos/configure-dns.sh`，把 DNS 固定为：

```text
180.76.76.76   （百度公共 DNS）
8.8.8.8        （Google Public DNS）
```

实现方式：

- `/etc/NetworkManager/conf.d/90-global-dns.conf`：`dns=none`，NetworkManager
  不再写 `/etc/resolv.conf`，也不把 DHCP/RA 下发的 DNS 推给解析器；
- `/etc/systemd/resolved.conf.d/90-global-dns.conf`：`DNS=` 固定两个服务器，
  `Domains=~.` 让全局 DNS 成为所有域名的默认路由；
- `/etc/resolv.conf` 保持指向 systemd-resolved stub（`127.0.0.53`）。

应用/检查：

```bash
sudo ./scripts/cachyos/configure-dns.sh
resolvectl status
getent ahostsv4 example.com
```

注意：

- 固定 DNS 后**不再使用 DHCP 下发的内网 DNS**；公司内网、VPN 的私有域名可能
  无法解析，需要手动加搜索域或临时改回 `dns=systemd-resolved`。
- 需要恢复 DHCP DNS：
  ```bash
  sudo rm -f /etc/NetworkManager/conf.d/90-global-dns.conf
  sudo rm -f /etc/systemd/resolved.conf.d/90-global-dns.conf
  sudo systemctl reload NetworkManager
  sudo systemctl restart systemd-resolved
  ```
- 不用全局锁定可在 bootstrap 加 `--no-dns`。


```bash
# 内核升级后
dkms status                 # 音频模块应自动重编
sudo pacman -Syu

# 快照回滚（btrfs + snapper）
sudo snapper -c root list
sudo snapper -c root undochange <pre>..<post>

# SSD TRIM
sudo systemctl enable --now fstrim.timer

# 备份 dotfiles
# 本仓库本身就是配置源；个人的桌面配置建议另建 dotfiles 仓库
```

## 8. 已知问题速查

| 症状 | 先查 | 处理 |
|---|---|---|
| 蓝牙消失 / 无 controller | `/etc/modprobe.d` 是否 blacklist `8250_dw`；`dmesg` 是否有 `0xfc18 tx timeout` | 删黑名单；12" 设置 `BT_DRIVER="macbook12-bluetooth-driver"` 并安装/重启 |
| 蓝牙时断时续 | 是否装了 C5 `.hcd`；12" 是否有 `BT_DRIVER` | 删除 `/lib/firmware/brcm/BCM.hcd`，重启；安装 12" hci_bcm 修复 hook |
| 扬声器无声 | `lsmod | grep -iE 'macbookpro|cs420x'` | Pro：装 CS8409 DKMS；12"：装 `macbook12-audio-driver` + soft-mixer |
| 屏幕闪 | `dmesg | grep -i psr` | `i915.enable_psr=0` |
| 唤醒黑屏 | 睡眠类型 / NVMe D3cold | 保持 s2idle；12" 先检查 NVMe 路径 `d3cold_allowed=0`，再试 `i915.enable_psr=0` |
| Wi-Fi 延迟高 | `iw dev wlan0 link` | 关省电（bootstrap 已做） |
| 顶部 panel 的网络/蓝牙图标又回来 | `./scripts/cachyos/wingpanel-indicators.sh status` | 插件包升级可能重写 `.so`；`sudo ./scripts/cachyos/wingpanel-indicators.sh disable` 再隐藏，或重跑 bootstrap |
| 风扇不转/常转 | `sensors`、mbpfan | 调 `mbpfan.conf` 曲线 |
| 时间错 8 小时 | `timedatectl` | `timedatectl set-local-rtc 0` |
| 安装 Pantheon 报 `xf86-video-amdgpu` 与 `xorg-server` ABI 冲突 | `pacman -Q xf86-video-amdgpu xorg-server` | 11,5 等 AMD dGPU 机型；`desktop-pantheon.sh` 已自动移除该可选 DDX；手工可 `sudo pacman -R xf86-video-amdgpu`，Xorg 改用 modesetting |

## 9. 验收

```bash
sudo ./scripts/cachyos/verify.sh
```

全部 PASS（摄像头一项除外）即可日常使用。

## 10. 清理目标机

部署仓库只作为一次性安装源。完成 bootstrap 与上面的验收后，不要在目标机用户 home 保留
`intel-macbook-linux-tricks`；推荐的临时部署路径 `/var/tmp/` 用完也应删除：

```bash
rm -rf ~/intel-macbook-linux-tricks
# 如果部署副本在别处（如 /var/tmp/intel-macbook-linux-tricks），删除对应路径
```

目标机常驻的只应是系统已安装组件、`/opt/macbook-revived/<slug>/` 的修复材料，以及按规范
[README.md](debian/README.md) 的「目标机部署规范」。

> **WireGuard 临时凭据**：若安装过程经 remoteinstall 向目标机注入了 WG 凭据，交付/验收后
> 必须在目标机本地执行已放置的 `/usr/local/bin/finish-bootstrap`（先 `--dry-run`），销毁
> `/etc/wireguard/wg0.conf` 及其 Snapper 快照副本并停用 `wg-quick@wg0`；执行后改用 LAN 管理。
> 详见 [AGENTS.md](../MAINTAINING.md) §3。

## 浏览器默认值

`apply-desktop-prefs.sh` 会写入 Firefox / Chromium / Chrome 策略：

- 主页：`https://www.hao268.com/`
- 默认搜索引擎：**百度**
- 默认界面语言：**中文（zh-CN）**
- Firefox 默认开启**标题栏**和**垂直标签页**（`browser.tabs.inTitlebar=0`、`sidebar.revamp=true`、`sidebar.verticalTabs=true`）

Firefox 需要 `firefox-i18n-zh-cn`（脚本会安装）。策略在浏览器完全退出后重新启动生效。
