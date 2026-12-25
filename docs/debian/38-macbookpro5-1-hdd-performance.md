# MacBookPro5,1：机械硬盘 / 2 GB 内存性能调优（2026-12-24）

> 调查与实施记录。目标是**不改动硬件**，只做软件层面的 HDD 与内存优化。
> 调查时用户正在安装/使用 WPS Office，瞬时 load 与 I/O 压力不代表空闲基线；
> 静态配置与启动耗时数据仍然有效。全部改动有备份和回退命令。

## 1. 调查发现（只读阶段）

- **启动**：`systemd-analyze` = 58.6s（kernel 7.4s + userspace 51.1s），图形桌面 49.8s。
  关键项：`blueman-mechanism` 20.6s、`NetworkManager-wait-online` 13.6s、
  `e2scrub_reap` 12.2s、`dev-sda5` 11.7s、`udisks2` 9.8s、`upower` 8.4s、
  `wtmpdb-update-boot` 8.3s、`NetworkManager` 8.3s；`cups-browsed` 在等 `network-online`。
- **内存/交换**：zram0 859 MiB（50% 内存，lz4，priority 100）已用约 633 MiB；
  HDD swap `/dev/sda4`（5.3 GiB，priority -2）0 使用；`vm.swappiness=60`，
  `vm.page-cluster=3`。
- **磁盘 I/O**：`/` 与 `/tmp` 都是 ext4 `relatime`；调度器 `mq-deadline`；
  `read_ahead_kb=128`；磁盘 `rotational=1`；BFQ 模块存在。
  SMART PASSED，2230 小时，1 个重映射扇区、0 待处理。
- **后台**：`localsearch-3`（tracker 索引器）被启用，CPU 约 1%，
  `~/.cache/tracker3` 105 MB；XFCE 不需要它。`tumblerd` 只有 1% CPU，保留。
- **服务**：`blueman-mechanism` 有 D-Bus 激活文件，可取消开机常驻；
  `cups`/`cups-browsed`/`cups.socket`/`cups.path` 全部启用；`ModemManager` 启用；
  `iio-sensor-proxy` 是 static（被 ACPI 光传感器设备拉起），本机可停用。
- **其他**：`/var/cache/apt` 935 MB（可清理）；XFCE 合成器已开（Podium 必需，保留）；
  `$HOME/.cache/tracker3` 已清理；用户资料/回收站未动。

## 2. 已实施（2026-12-24 14:52 起）

备份（同目录）：

- `/etc/fstab.bak.perf.20261224-145254`
- `/etc/default/zramswap.bak.perf.20261224-145254`
- `/usr/local/bin/chromium.bak.perf.20261224-145254`

### 2.1 内存 / 交换

- `/etc/default/zramswap`：`PERCENT=50` → **`75`**（1.3 GiB，lz4，priority 100）；
  已 `systemctl restart zramswap`（HDD swap 的临时溢出也已清回）。
- `/etc/sysctl.d/90-hdd-performance.conf`：
  `vm.swappiness=100`、`vm.page-cluster=0`，已 `sysctl --system`。

### 2.2 磁盘 I/O

- `/etc/modules-load.d/bfq.conf`（`bfq`）。
- `/etc/udev/rules.d/60-hdd-ioscheduler.rules`：
  对 `rotational=1` 的 `sd[a-z]` 设 `bfq`、`read_ahead_kb=256`。
- 运行时已确认：`scheduler=none mq-deadline [bfq]`、`read_ahead=256`。
- `/etc/fstab`：根分区 `errors=remount-ro,noatime`；
  `/tmp` bind 行追加 `noatime`；已 remount 并 `systemctl daemon-reload`。
  `findmnt` 显示 `/` 与 `/tmp` 都是 `noatime`。

### 2.3 后台与启动服务

- 用户 `localsearch-3.service`：`systemctl --user disable --now` + mask
  （同时 mask `localsearch-writeback-3.service`）；删除 `~/.cache/tracker3`。
  **2026-12-24 重启后发现它仍会启动**：实际拉起它的是
  `/etc/xdg/autostart/localsearch-3.desktop`（不是 systemd user unit），
  会重新生成 181 MB tracker 缓存并占用 15–18% CPU / 高 I/O。
  已加 `~/.config/autostart/localsearch-3.desktop`（`Hidden=true`）覆盖，
  杀掉进程并再次删除缓存；下次启动验证。对应文件在模型配置
  `config/autostart/localsearch-3.desktop`。
- 系统服务停用（按用户确认：不保留打印/WWAN/传感器/蓝牙常驻）：
  - `NetworkManager-wait-online.service`（联网不受影响）
  - `blueman-mechanism.service`（保留 D-Bus 激活，使用蓝牙管理时按需启动）
  - `ModemManager.service`
  - `cups-browsed.service`、`cups.service`、`cups.socket`、`cups.path`
  - `e2scrub_reap.service`（普通 ext4 分区，无需开机清理快照）
  - `iio-sensor-proxy.service`：停止并 **mask**
- 保留 `bluetooth.service`、NetworkManager、XFCE 合成器、Podium、Plank。

### 2.4 Chromium 低内存参数

- `configs/apps/chromium-wrapper`（共享源）与 `/usr/local/bin/chromium`（已安装）：
  当 `/proc/meminfo` 的 `MemTotal < 2.5 GiB` 时追加
  `--renderer-process-limit=2 --disable-features=BackForwardCache`；
  4 GB / 8 GB 机器不受影响。
- 已实测：wrapper 启动的 Chromium 进程参数包含这两项，窗口正常出现。

### 2.5 其他清理

- `apt-get clean`：`/var/cache/apt` 935 MB → 64 KB。
- `/etc/systemd/journald.conf.d/90-size.conf`：`SystemMaxUse=100M`、`RuntimeMaxUse=50M`；
  当前日志 32.6 MB / 52 MB，未做强制清空。

## 3. 验证（未重启，运行时）

- `free -h`：1.7 GiB 总内存，可用约 0.7 GiB（用户当时开着 WPS / Chromium）；
- `zramctl`：`/dev/zram0` 1.3 GiB，lz4；`swapon --show` 中 `/dev/sda4` 使用 0 B；
- `vm.swappiness=100`、`vm.page-cluster=0`；
- `findmnt /`、`findmnt /tmp` 均为 `noatime`；
- `systemctl --failed` 无 failed unit；`cups*`/`ModemManager`/`iio-sensor-proxy`/
  `blueman-mechanism`/`e2scrub_reap`/`NetworkManager-wait-online` 均已停用，
  `NetworkManager`/`bluetooth` active；
- `localsearch-3` 无进程，用户服务已 mask；
- `podium-x11 doctor`：`wallpaper: /usr/share/images/desktop-base/default`，
  `applications: 105`（WPS 安装后）。
- **重启验证（2026-12-24 17:44，用户重启后）**：`systemd-analyze time` =
  7.810s (kernel) + 41.023s (userspace) = **48.833s**（此前 58.576s），
  `graphical.target` 40.207s（此前 49.767s）；约节省 10s。
  当前剩下的大项：`dev-sda5.device` 15.8s、`lircd-setup.service` 14.5s、
  `udisks2` 13.7s、`upower` 12.8s、`accounts-daemon` 12.4s、
  `systemd-journal-flush` 7.7s；`lircd-setup` 仍在启动关键链上。
  另：`localsearch` 由 XDG autostart 重新启动的问题已按上条修正，待下次重启确认。

## 4. 回退

```bash
# fstab / zram / chromium wrapper
sudo cp -a /etc/fstab.bak.perf.20261224-145254 /etc/fstab
sudo cp -a /etc/default/zramswap.bak.perf.20261224-145254 /etc/default/zramswap
sudo cp -a /usr/local/bin/chromium.bak.perf.20261224-145254 /usr/local/bin/chromium
sudo systemctl daemon-reload && sudo systemctl restart zramswap

# 内存/I/O 调优文件
sudo rm -f /etc/sysctl.d/90-hdd-performance.conf \
           /etc/modules-load.d/bfq.conf \
           /etc/udev/rules.d/60-hdd-ioscheduler.rules
echo mq-deadline | sudo tee /sys/block/sda/queue/scheduler
echo 128 | sudo tee /sys/block/sda/queue/read_ahead_kb

# localsearch（用户级）
runuser -u owner -- env HOME=/home/owner XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  systemctl --user unmask localsearch-3.service localsearch-writeback-3.service
runuser -u owner -- env HOME=/home/owner XDG_RUNTIME_DIR=/run/user/1000 \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  systemctl --user enable --now localsearch-3.service

# 系统服务
sudo systemctl enable --now NetworkManager-wait-online.service blueman-mechanism.service \
  ModemManager.service cups-browsed.service cups.service cups.socket cups.path \
  e2scrub_reap.service
sudo systemctl unmask iio-sensor-proxy.service && sudo systemctl start iio-sensor-proxy.service
```

> 备注：其他机型（3,1 / 4,2 / 5,1）是 SSD，本页的 BFQ/noatime/zram 75%/服务停用
> 是本机 HDD 专属优化；只有 `configs/apps/chromium-wrapper` 的“<2.5 GiB 内存时限制
> 渲染进程”是共享源变更，对其他 2 GB 机型也适用。
> `/etc/fstab` 的 `noatime` 是本机手工改动；共享 `configs/fstab.d/10-tmp-var-tmp.conf`
> 未变，若以后重跑 `redirect-tmp.sh` 需要重新补上 `/tmp` 的 `noatime`。

## 5. 第二轮 I/O 优化（2026-12-24 17:54，用户确认后）

用户确认：Apple IR 遥控器不用、接受 journald 不持久化、暂不做 `ext4 commit=30`。

- **lirc**：`lircd-setup.service`、`lircd.service`、`lircd.socket` 全部 disable + mask
  （此前 `lircd-setup` 启动 14.5s，`lircd` 在启动关键链上；无 `/dev/lirc*`）。
- **网络服务**：停用 `networking.service`（`/etc/network/interfaces` 只有 `lo`，
  实际由 NetworkManager 管理）；wired `enp0s10` 仍正常。
- **定时任务**：停用 `e2scrub_all.timer`、`fstrim.timer`（HDD 不需要 TRIM；无 LVM）。
- **journald**：`/etc/systemd/journald.conf.d/90-size.conf` 增加
  `Storage=volatile`（保持 `SystemMaxUse=100M`、`RuntimeMaxUse=50M`），
  `systemctl restart systemd-journald` 生效；新日志写入 `/run/log/journal`（tmpfs），
  旧 `/var/log/journal` 保留作历史。重启后日志不再持久化。
- **后台任务 I/O 优先级**：对 `apt-daily.service`、`apt-daily-upgrade.service`、
  `anacron.service`、`logrotate.service` 加 drop-in：
  `Nice=19`、`IOSchedulingClass=idle`、`IOWeight=50`、`CPUWeight=50`
  （验证 `systemctl show` 显示 `Nice=19`、`IOSchedulingClass=3`、`IOWeight=50`）。
- **Tumbler 缩略图限制**：从 `/etc/xdg/tumbler/tumbler.rc` 生成
  `~/.config/tumbler/tumbler.rc`，设置：
  - 图片/文档缩略图 `JPEG/Raw/Pixbuf/Poppler/Odf/Epub`：`MaxFileSize=26214400`（25 MB）
  - 视频缩略图 `Ffmpeg/Gst`：`MaxFileSize=52428800`（50 MB）
  - `CoverThumbnailer` 保持禁用；`Font/Desktop` 保持 0；
  - 重启 `tumblerd.service` 后 active。
- 备份目录：`/var/backups/perf-round2-20261224-175446/`（至少含旧 journald 配置）。
- 验证（未重启）：`lircd*`/`networking` 无进程，`systemctl is-active` 相应为
  inactive/active 正常；NetworkManager/wired 正常；`journalctl --disk-usage` 38.9M
  （旧日志 + 新 `/run` 日志）；无 failed unit；`tumblerd` active；zram 1.3GiB；
  `free` 可用约 870MiB。
- 预期启动收益：去掉 `lircd-setup`（14.5s）与 `networking`（2s）后下次启动
  `systemd-analyze` 应继续下降；`systemd-journal-flush` 在 volatile 下不再刷盘。

### 仍未做 / 可选

- `ext4 commit=30`：用户暂不做（掉电数据风险）。
- `vm.dirty_background_bytes`/`dirty_bytes` 尚未改（当前 10%/20%）；可先做一次大文件
  复制前后对比再决定。
- `read_ahead_kb` 256 vs 512、`vm.vfs_cache_pressure=50` 未测。
- Chromium `--disk-cache-size` 或 tmpfs 缓存未做（2 GB 内存下需权衡）。
- `Podium`/`Plank` 常驻内存（Podium service RSS 约 145MB）可进一步权衡预加载与内存。

### 第二轮重启复核（2026-12-24 18:00）

- `systemd-analyze time`：**42.176s**（kernel 7.421s + userspace 34.755s），
  `graphical.target` **33.640s**；此前 48.833s / 40.207s，最初 58.576s / 49.767s。
- `lircd-setup.service`、`lircd.service`、`lircd.socket`：masked；
  `networking.service`、`e2scrub_all.timer`、`fstrim.timer`：disabled；
  无 lircd 进程，NetworkManager/wired 正常。
- `localsearch`：不再随桌面启动（XDG autostart `Hidden=true` 生效），
  `~/.cache/tracker3` 不存在；无 localsearch/tracker 进程。
- `systemd-journald`：`Storage=volatile`，新日志在 `/run/log/journal`，
  旧 `/var/log/journal` 仍保留历史；无 failed unit。
- zram 1.3GiB（重启后 0 使用）；HDD swap 0；BFQ + `read_ahead_kb=256`；
  `/` 与 `/tmp` 均 `noatime`；`swappiness=100`、`page-cluster=0`。
- `apt-daily` / `apt-daily-upgrade` / `anacron` / `logrotate` 均为
  `Nice=19`、`IOSchedulingClass=idle`、`IOWeight=50`；
  `tumblerd` 使用 25MB（图片/文档）/50MB（视频）缩略图上限。
- `podium-x11 doctor`：`wallpaper: /usr/share/backgrounds/macos/10.7/10-7.png`
  （用户又换了壁纸，仍能正确识别）、`applications: 105`。
- 当前开机 1 分钟 load 仍高（tumblerd 首次扫描 GStreamer 插件等），
  属启动后瞬时负载，不代表空闲基线。
