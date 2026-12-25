# MacBookAir5,1 S3 长睡眠实测（2026-12-17）

> 发起人合盖进行测试；全程电池供电、未插电。
> `mem_sleep` 为 `s2idle [deep]`，合盖由 logind 进入 S3 deep。

## 1. 结果摘要

| 项目 | 结果 |
|---|---|
| 合盖/唤醒 | 01:19:33 合盖 → 15:38:22 开盖唤醒 |
| 睡眠时长 | **14 小时 18 分 49 秒** |
| 睡眠状态 | `PM: suspend entry (deep)`；`ACPI: PM: Waking up from system sleep state S3` |
| 电池 | 98% → 96%；`charge_now` 4.889 Ah → 4.761 Ah |
| 能量消耗 | 约 1.75 Wh；平均约 0.12 W |
| 中途唤醒 | 无（测试日志只有一次 pre/post） |
| 唤醒后 Wi-Fi | 15:38:30 重新关联，SSH 可连 |
| 失败单元 | 无 |
| 触控板/键盘 | `bcm5974` 存在；tap-to-click 与自然滚动仍开启 |
| 蓝牙 | `bluetooth` active、`hci0` 存在；发起人此前已报告蓝牙测试通过 |
| 音频 | PipeWire/wireplumber active；CS4206 与 HDMI 设备枚举正常；发起人此前已报告音量测试通过 |
| 桌面 | xfwm4/xfdesktop/xfce4-panel 进程均恢复（面板当前仍为手动重启进程） |

## 2. 关键日志

```text
12月 17 01:19:33 debian-macbook-air systemd-logind[1140]: Lid closed.
12月 17 01:19:33 debian-macbook-air systemd-logind[1140]: Suspending...
12月 17 01:19:34 debian-macbook-air kernel: PM: suspend entry (deep)
12月 17 15:38:22 debian-macbook-air systemd-logind[1140]: Lid opened.
12月 17 15:38:22 debian-macbook-air kernel: ACPI: PM: Waking up from system sleep state S3
12月 17 15:38:23 debian-macbook-air systemd-sleep[10172]: System returned from sleep operation 'suspend'.
12月 17 15:38:23 debian-macbook-air kernel: PM: suspend exit
12月 17 15:38:23 debian-macbook-air systemd-logind[1140]: Operation 'suspend' finished.
```

测试钩子日志（`/var/tmp/s3-test.log`，临时，已归档后删除）：

```text
=== pre suspend 2026-12-17T01:19:34+08:00 ===
mem_sleep: s2idle [deep]
ADP1: type=Mains online=0 status= capacity= charge_now= charge_full= voltage_now= current_now=
BAT0: type=Battery online= status=Discharging capacity=98 charge_now=4889000 charge_full=5180000 voltage_now=8068000 current_now=1126000
=== post suspend 2026-12-17T15:38:23+08:00 ===
mem_sleep: s2idle [deep]
ADP1: type=Mains online=0 status= capacity= charge_now= charge_full= voltage_now= current_now=
BAT0: type=Battery online= status=Discharging capacity=96 charge_now=4761000 charge_full=5180000 voltage_now=7918000 current_now=1400000
```

## 3. 说明与待办

- 已成功；`systemd-suspend.service` 退出状态 0，无 failed units。
- **配置警告（已修复）**：长测时 systemd 257 提示
  `10-deep-suspend.conf:4: Support for option SuspendMode= has been removed and it is ignored`；
  当时进入 deep 是因为本机 `/sys/power/mem_sleep` 默认就是 `[deep]`。
  长测后已按项目默认改用受支持的 `MemorySleepMode=deep`，旧 `SuspendMode=` 已移除。
- 唤醒后 LightDM 重新登录时出现两条非阻塞 PAM 提示
  （`gkr-pam` 找不到 daemon control、greeter 会话释放提示），重新登录成功、桌面可用。
- 蓝牙/音量：发起人 2026-12-17 已报告测试通过；唤醒后控制器和音频设备仍在。
- 临时钩子 `/usr/lib/systemd/system-sleep/90-s3-test.sh` 与目标机测试日志已删除；
  调查用 `/tmp/xfwm4-src` 已删除。

## 4. 短 S3 复验（配置修正后，2026-12-17）

- 项目默认改为 `SuspendState=mem` + `MemorySleepMode=deep` 后，在目标机触发两次
  `systemctl suspend` 短测；两次均进入 `PM: suspend entry (deep)`，
  `systemd-suspend.service` 退出 0，日志无 `SuspendMode=` 警告。
- 两次分别于 15:45:49→15:45:55、15:46:47→15:46:53 完成，均约 6 秒后恢复；
  设定的 90/120 秒 RTC `wakealarm` 未到点，日志无法确认唤醒源（可能是人工输入）。
  所以已验证新配置进入 deep、旧警告消失，但 **RTC alarm 自动唤醒尚未验证**；
  长测的开盖唤醒已验证。
