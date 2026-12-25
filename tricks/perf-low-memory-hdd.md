# 2 GB 内存 + 机械硬盘的老 Mac：不装新硬件也能日常用

> 适用范围：`macbookpro5-1`（2 GB / HDD 实测）、`macbookair3-1`（2 GB）；对其他 ≤4 GB 机器同样适用
> 发行版路径：Debian（CachyOS 侧同样思路）
> 状态：已验证（2026-12-24 调优，当日实测前后对比）

## 症状

开机后磁盘灯常亮、切窗口卡顿、浏览器一开就 swap 到 HDD、`kswapd` 长期占用 CPU。

## 先确认

```bash
free -h; swapon --show; cat /proc/sys/vm/{swappiness,page-cluster}
blockdev --getro /dev/sda 2>/dev/null; cat /sys/block/sda/queue/{rotational,scheduler}
systemd-analyze blame | head -15
```

## 调优（顺序按收益从高到低）

1. **zram 拉到内存的 75%**（默认 50% 在 2 GB 上不够）：
   `/etc/default/zramswap` 的 `PERCENT=75` → lz4 → `systemctl restart zramswap`，
   并把 HDD swap 的 priority 降到 `-2`，让它只做兜底。
2. **让内核更愿意压页而不是等 OOM**：`vm.swappiness=100`、`vm.page-cluster=0`
   （HDD 上批量预读反而拖慢换入）。见
   [`models/macbookpro5-1/distros/debian/config/sysctl.d/90-hdd-performance.conf`](../models/macbookpro5-1/distros/debian/config/sysctl.d/90-hdd-performance.conf)
   与 [`models/macbookpro5-1/distros/debian/config/udev.rules/60-hdd-ioscheduler.rules`](../models/macbookpro5-1/distros/debian/config/udev.rules/60-hdd-ioscheduler.rules)
3. **BFQ + 适度预读**：`read_ahead_kb=256`（档案实测段里从 128 起步），
   modules-load 里确保 `bfq`：[`.../config/modules-load.d/bfq.conf`](../models/macbookpro5-1/distros/debian/config/modules-load.d/bfq.conf)
4. **`noatime`**：`/` 与 `/tmp`（`/tmp` bind 到 `/var/tmp` 的通用做法见
   [`scripts/debian/redirect-tmp.sh`](../scripts/debian/redirect-tmp.sh)）；
5. **砍掉后台噪声服务**：档案停用了 `localsearch`、`NetworkManager-wait-online`、
   `cups*`、`ModemManager`、`iio-sensor-proxy`、`e2scrub_reap`，并把
   `blueman-mechanism` 改成按需；对 `apt-daily*`、`logrotate`、`anacron` 加 IO 优先级
   （`config/systemd/*.service.d/10-io-priority.conf`）；
6. **Chromium 低内存参数**：见
   [`docs/debian/35-macbookpro5-1-chromium-wine.md`](../docs/debian/35-macbookpro5-1-chromium-wine.md)
   与 `configs/debian/browsers/` 的策略文件；
7. 光驱机型（SuperDrive）需要 `@cdrom` 组 + `memlock`：
   `scripts/debian/ensure-cdrom-group.sh`、[`.../config/security`](../configs/debian/security/limits.d/90-optical-memlock.conf)。

## 验证

```bash
systemd-analyze                          # 启动时间对比
free -h                                  # zram 已用、HDD swap 应为 0
iostat -x 2 5                            # %util 与 await 显著下降
```

档案口径：调优前后都留了同一组读数，写进 `docs/debian/38-…-hdd-performance.md`，
**别只写"变流畅了"**。

## 已知坑与未解决

- 2 GB 机器装不动现代桌面：本项目对 ≤2012 机型的结论是 **Debian 13 + XFCE**，
  Pantheon/CachyOS 那套留给 2015+（见 `docs/debian/README.md`）。
- **无完整 Vulkan 的机型不要装依赖它的应用**（`macbookair5-1` 明确因此不装某款游戏）。
- 电池老化让 CPU 降频，性能问题有时是电源问题：先查 `/sys/class/power_supply/BAT0/*`。

## 来源

`docs/debian/38-macbookpro5-1-hdd-performance.md`、`models/macbookpro5-1/distros/debian/config/**`、
`docs/debian/09-selected-apps.md`、`models/macbookair5-1/compatibility.md` §2.8、
`README.md`（当前已登记）。
