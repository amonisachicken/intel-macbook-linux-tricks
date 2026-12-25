# 唤醒后系统假死：Apple NVMe 进 D3cold，控制器 resume 失联

> 适用范围：`macbook10-1`（已修复）、`macbookpro13-2`（同族问题，含雷电路径）
> 发行版路径：CachyOS
> 状态：已验证（s2idle 与 deep 都中招；修复后 RTC 短测 + 长睡通过）

## 症状

合盖睡下去，屏幕/键盘灯回来得正常，但**整个系统死掉**：键鼠无反应、锁屏不动、
SSH 不通，只能长按电源。约一分钟后可在日志里看到 Btrfs 的 I/O 错误。

## 先确认

```bash
# 上一次启动的尾部：唤醒后有没有存储层报错
journalctl -b -1 -k | grep -iE 'PM: suspend (entry|exit)|nvme|btrfs.*(I/O failure|gone missing)|D3cold'
btrfs device stats /
lspci -nn | grep -i nvme                      # Apple S3X NVMe 常在 01:00.0
cat /sys/bus/pci/devices/0000:01:00.0/power_state 2>/dev/null
```

判据（档案原文）：NVMe `01:00.0` 与它的 PCIe 根端口 `00:1c.0` 一旦进入 **D3cold**，
resume 时控制器失联；随后 Btrfs 报 `I/O failure`、`btrfs_dev id 1 has gone missing`、
`emergency shutdown`。

## 根因

ACPI 电源管理允许该路径切到 D3cold（断电），而 Apple S3X 掉电后不会被正确恢复。
**与 APST 无关**：这块盘的 `apsta=0`，围绕 APST 调参是白费劲。

## 修复

禁止该路径进 D3cold，两条 udev 规则解决：

```bash
sudo ./scripts/cachyos/install-macbook10-d3cold.sh
```

- [`configs/udev/rules.d/60-macbook10-no-d3cold.rules`](../configs/udev/rules.d/60-macbook10-no-d3cold.rules)
- [`configs/system-sleep/macbook-no-d3cold`](../configs/system-sleep/macbook-no-d3cold)

Pro 13,2 是同族问题但 PCI 拓扑不同，规则分开写（NVMe + 雷电各一条）：

- [`models/macbookpro13-2/config/udev.rules/85-mbp132-nvme-d3cold.rules`](../models/macbookpro13-2/config/udev.rules/85-mbp132-nvme-d3cold.rules)
- [`models/macbookpro13-2/config/udev.rules/86-mbp132-thunderbolt-d3cold.rules`](../models/macbookpro13-2/config/udev.rules/86-mbp132-thunderbolt-d3cold.rules)

**先查自己机器的 PCI 地址再抄**：设备位置随模具变化，直接抄别人的规则号等于没修。

## 验证

```bash
cat /sys/power/mem_sleep            # 期望 [s2idle] deep
rtcwake -m s2idle -s 30             # RTC 30 秒短测
journalctl -b | grep -E 'PM: suspend (entry|exit)'
btrfs device stats /                # 修复后应全 0
sudo btrfs scrub start -B /         # 无错误
```

长睡验证方法（要记录哪些数字）见
[verify-loopback-and-sleep-test.md](verify-loopback-and-sleep-test.md)。

## 已知坑与未解决

- 修完之后**不要用 deep**：这台机器的 deep 路径还出现过"完全无法唤醒"；
  `SLEEP_MODE=s2idle` 由 [`scripts/cachyos/set-mem-sleep.sh`](../scripts/cachyos/set-mem-sleep.sh) 写进 Limine。
- 唤醒后 Wi-Fi 重连的抖动来自 `brcmfmac` 的卸载/重载钩子，是另一件事；
  嫌烦可以只回退钩子，**不要回退 D3cold 规则**：
  [`scripts/cachyos/install-brcmfmac-s2idle-reload.sh`](../scripts/cachyos/install-brcmfmac-s2idle-reload.sh)。
- 上游依据（公开讨论与补丁线索）：lore.kernel.org 的 MacBook10,1 S3X resume 线程、
  以及第三方 Ubuntu suspend 复现记录，链接在机型档案里。

## 来源

`models/macbook10-1/compatibility.md` §2.2 与 §2.7、`models/macbookpro13-2/compatibility.md`、
`models/macbook10-1/model.conf`（`SLEEP_*`）、`scripts/cachyos/install-macbook10-d3cold.sh`。
