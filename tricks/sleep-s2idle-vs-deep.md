# 选 `s2idle` 还是 `deep`：按机型定，且要用时长+掉电证明

> 适用范围：全部机型（这是选型与测量方法，不是某个 bug 的补丁）
> 发行版路径：两者
> 状态：已验证（每台都有实测记录）

## 先确认当前实际用哪种

```bash
cat /sys/power/mem_sleep          # [s2idle] deep = 默认 s2idle；deep [s2idle] = 默认 deep
cat /proc/cmdline | tr ' ' '
' | grep -i mem_sleep
systemctl status sleep.target suspend.target
```

## 各机型的实测结论

| 机型 | SLEEP_MODE | 实测记录（档案） |
|---|---|---|
| `macbook10-1` | **s2idle** | 必须配合禁 NVMe D3cold；deep 曾完全无法唤醒 |
| `macbook9-1` | **s2idle** | 合盖 5h55m53s，电池 98%→91%，唤醒后各服务正常 |
| `macbook8-1` | **s2idle** | 12h16m 恢复成功，但掉电 ~5.4%/h，功耗待优化 |
| `macbookpro13-2` / `14-1` | s2idle | 已配置；部分项待物理验收 |
| `macbookair7-2` | **deep** | 短测通过 + 8h36m 长睡仅掉 2.45% → 选定 deep |
| `macbookair5-2` | **deep** | 合盖短睡 6m28s、长睡 4h30m40s 功能通过；长睡电量读数异常待控电复测 |
| `macbookair5-1` | **deep**（S3） | 3h32m 通过；S3 电量数据异常待复测 |
| `macbookair4-2` | deep | 短测与长睡（13h05m48s 系同代 Pro12,1 记录）通过 |
| `macbookpro12-1` / `11-5` | **deep** | 25m38s / 过夜 13h05m48s 通过 |
| `macbookair8-2`（T2） | 只能 s2idle | 且是"部分可用" |
| `macbookpro5-1` / `macbookair3-1`（Debian） | deep（S3） | 老机器的 S3 是真睡眠，省电明显 |

**没有跨机型通用答案。** BCM4350 系（12"）走 s2idle；老 Air/Pro 普遍 deep(S3) 更好；
T2 只能 s2idle。

## 怎么设

```bash
sudo ./scripts/cachyos/set-mem-sleep.sh                 # 按 model.conf 写进 Limine
sudo ./scripts/cachyos/apply-t2-kernel-params.sh        # T2：s2idle / IOMMU / pm_async（含 b2sum 校验）
```

Debian 路径见 [`configs/debian/systemd/sleep.conf.d/10-deep-suspend.conf`](../configs/debian/systemd/sleep.conf.d/10-deep-suspend.conf)
与 [`scripts/debian/install-lid-suspend.sh`](../scripts/debian/install-lid-suspend.sh)。

## 配套的睡眠钩子（缺了就会假死或掉电异常）

| 钩子 | 解决什么 |
|---|---|
| [`configs/system-sleep/brcmfmac-unload`](../configs/system-sleep/brcmfmac-unload) / [`brcmfmac-s2idle-reload`](../configs/system-sleep/brcmfmac-s2idle-reload) | deep 时卸载、唤醒后重载 Wi-Fi 驱动 |
| [`configs/system-sleep/applespi-reset`](../configs/system-sleep/applespi-reset) | 唤醒后键盘/触控板复位 |
| [`configs/system-sleep/apple-bt-recover`](../configs/system-sleep/apple-bt-recover) | USB 蓝牙恢复 |
| [`configs/system-sleep/thunderbolt-unload`](../configs/system-sleep/thunderbolt-unload) / [`t2-usb4-unbind`](../configs/system-sleep/t2-usb4-unbind) | 雷电/USB4 控制器 |
| [`scripts/cachyos/install-lid0-wakeoff.sh`](../scripts/cachyos/install-lid0-wakeoff.sh) | deep 立刻被自己唤醒 → 关 `LID0` 唤醒源 |
| [`scripts/cachyos/install-thunderbolt-sleep-hook.sh`](../scripts/cachyos/install-thunderbolt-sleep-hook.sh) | 同上，雷电侧 |

## 验证（这才是重点）

只写"睡眠正常"等于没写。要记这几项：

```bash
# 1) 睡前的电量/电压/循环
cat /sys/class/power_supply/BAT0/{capacity,voltage_now,charge_now,cycle_count}
# 2) 挂起前后内核时间戳
journalctl -b | grep -E 'PM: suspend (entry|exit)'
# 3) 唤醒后健康检查
systemctl --failed
sudo ./scripts/cachyos/verify.sh
btrfs device stats /            # 存储类假死看这里
# 4) 合盖时长与掉电（结论按"时长 + 起止百分比 + 掉电速率"记录）
```

判定口径（沿用档案）：
- **短测**：`rtcwake -m <mode> -s 30` 能自己醒、日志有 `entry/exit` 成对；
- **长睡**：合盖 ≥4 小时（更好的是过夜），醒后键鼠/显示/网络/音频全部可用、
  `systemctl --failed` 为 0、Btrfs 计数全 0；
- **掉电**：deep 期望 <1%/h 量级；s2idle 天然更高（MacBook8,1 的 ~5.4%/h 仍是待优化项）。

## 已知坑与未解决

- **电池读数异常**：`macbookair5-1`、`macbookair5-2` 的长睡期间电量百分比出现不连续跳变，
  档案标为"待控电复测"——**不要拿这类数据当掉电速率结论**。
- `macbook8-1` 长睡掉电偏高未解决。
- 睡眠钩子和 Wi-Fi 重连互相影响：一次只改一项，否则无法归因。

## 来源

各机型 `model.conf` 的 `SLEEP_MODE` / `SLEEP_HOOKS` / `SLEEP_NOTE`、
`models/*/hardware/sleep-test-*.log`、`docs/02-post-install.md`、
`models/macbookair8-2/compatibility.md` §2.6、`docs/debian/20-lid-s3-suspend.md`。
