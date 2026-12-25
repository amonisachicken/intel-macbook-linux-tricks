# 合盖睡眠：默认 S3（项目默认，跨机型）

> 2026-12-12。按机器实际睡眠测试结果，合盖默认使用 **deep S3**；
> 不默认使用 hybrid-sleep 或 hibernate。最初在 MacBookAir3,1 验证，
> MacBookAir5,1 于 2026-12-17 复验并作为未来机型默认。

## 1. 配置

### systemd-logind

`/etc/systemd/logind.conf.d/10-legacy-air-lid.conf`：

```ini
[Login]
HandleLidSwitch=suspend
HandleLidSwitchExternalPower=suspend
HandleLidSwitchDocked=ignore
LidSwitchIgnoreInhibited=yes
```

### systemd-sleep

`/etc/systemd/sleep.conf.d/10-deep-suspend.conf`：

```ini
[Sleep]
SuspendState=mem
MemorySleepMode=deep
```

systemd 257 已移除旧的 `SuspendMode=`，现在用 `MemorySleepMode=deep` 写入
`/sys/power/mem_sleep`。

`/sys/power/mem_sleep` 当前：

```text
s2idle [deep]
```

### XFCE Power Manager

XFCE 4.20 默认会持有 `handle-lid-switch` 抑制，使 logind 无法接管合盖。
已设置：

```text
/xfce4-power-manager/logind-handle-lid-switch = true
/xfce4-power-manager/lid-action-on-ac = 1        # Suspend
/xfce4-power-manager/lid-action-on-battery = 1   # Suspend
```

设置后 XFCE 的 inhibitor 只剩：

```text
handle-power-key:handle-suspend-key:handle-hibernate-key
```

不再包含 `handle-lid-switch`，合盖由 logind 处理。

## 2. 验收

```bash
systemd-analyze cat-config systemd/logind.conf | tail -12
systemd-analyze cat-config systemd/sleep.conf | tail -8
cat /sys/power/mem_sleep
systemd-inhibit --list | grep xfce4-power-manager
```

预期：

```text
HandleLidSwitch=suspend
HandleLidSwitchExternalPower=suspend
SuspendState=mem
MemorySleepMode=deep
s2idle [deep]
inhibitor 不含 handle-lid-switch
```

## 3. 行为

| 动作 | 行为 |
|---|---|
| 合盖（AC） | S3 suspend |
| 合盖（电池） | S3 suspend |
| 合盖（docked） | 忽略，不睡眠 |
| hybrid-sleep | 不再作为默认 |
| hibernate | 保留手动入口，不作合盖默认 |

## 4. 仓库与安装

- [`configs/logind/10-legacy-air-lid.conf`](../../configs/debian/logind/10-legacy-air-lid.conf)
- [`configs/systemd/sleep.conf.d/10-deep-suspend.conf`](../../configs/debian/systemd/sleep.conf.d/10-deep-suspend.conf)
- [`scripts/debian/install-lid-suspend.sh`](../../scripts/debian/install-lid-suspend.sh)
- 机型副本：
  - `models/macbookair3-1/config/logind/10-legacy-air-lid.conf`
  - `models/macbookair3-1/config/systemd/sleep.conf.d/10-deep-suspend.conf`

安装：

```bash
sudo ./scripts/debian/install-lid-suspend.sh
```

脚本会装入 drop-in、设置 XFCE 释放 lid 抑制，并 reload `systemd-logind`；
它**不会主动触发睡眠**。

## 5. 备注

- 这次只改合盖默认，不改电源键；电源键仍按原设置。
- 若以后需要合盖 hibernate，只改 `HandleLidSwitch=hibernate`，不要动 S3 的
  `MemorySleepMode=deep`；两者互斥。
- hybrid-sleep 仍可手动执行，但不会成为默认。


## 6. MacBookAir5,1 长睡眠实测（2026-12-17）

- 电池供电、未插电；合盖 14 小时 18 分 49 秒，`PM: suspend entry (deep)`，
  开盖后 `ACPI: PM: Waking up from system sleep state S3`，正常恢复。
- 电池 98% → 96%（4.889 Ah → 4.761 Ah，约 1.75 Wh；平均约 0.12 W）；
  Wi-Fi 在唤醒后约 8 秒重新关联，蓝牙控制器、CS4206 音频、bcm5974 触控板均恢复。
- 完整记录、日志与剩余注意事项：
  [`docs/28-macbookair5-1-s3-long-sleep.md`](28-macbookair5-1-s3-long-sleep.md)。
- 长测时旧配置 `SuspendMode=deep` 已被 systemd 257 忽略，本次 deep 来自内核
  `/sys/power/mem_sleep` 默认值。长测后已把项目默认改为 `MemorySleepMode=deep`，
  并完成短 S3 复验；旧 `SuspendMode=` 不再写入。

## 7. 短 S3 复验（2026-12-17）

- 目标机改用 `MemorySleepMode=deep` 后，以 `systemctl suspend` 触发两次短测；
  均进入 `PM: suspend entry (deep)`，`systemd-suspend.service` 退出 0，
  日志不再出现 `SuspendMode=` 警告。
- 两次都在约 6 秒后恢复，而不是等待设定的 90/120 秒 RTC alarm；日志无法确认
  唤醒源（可能是人工输入）。因此本次验证了“新配置确实进入 S3 deep、旧选项警告消失”，
  但尚未验证 RTC alarm 自动唤醒；长测的开盖唤醒已通过。
