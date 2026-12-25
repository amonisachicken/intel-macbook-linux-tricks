# Apple USB 蓝牙温重启后消失（`05ac:8290` / `05ac:8294`）

> 适用范围：`macbookpro11-5`、`macbookpro12-1`、`macbookair7-2` 等 USB 蓝牙机型
> 发行版路径：CachyOS（机制与发行版无关）
> 状态：已验证（pro11-5 记录"蓝牙温重启恢复"通过，2026-12-18）

## 症状

冷开机正常；**从 macOS 重启进 Linux，或 Linux 下 reboot** 之后 `hci0` 不见了，
`lsusb` 里那颗 Apple 蓝牙要么不存在，要么处于未配置状态。拔电静置一会儿又好了。

## 先确认

```bash
lsusb | grep -i 05ac              # 8290 / 8294 是否在
journalctl -k -b | grep -i btusb
bluetoothctl list
systemctl status bluetooth
```

## 根因

Apple 的 USB 蓝牙在 warm reset 时不会被彻底断电，固件停留在半初始化状态，
`btusb` 探针拿不到端点。解法不是等，而是**对它做一次 USB reset**（等效于热插拔）。

## 修复

```bash
sudo ./scripts/cachyos/install-apple-bt-recover.sh
```

它安装：

- [`configs/system-sleep/apple-bt-recover`](../configs/system-sleep/apple-bt-recover)（睡眠/唤醒路径上做一次恢复）
- [`configs/systemd/apple-bt-recover.service`](../configs/systemd/apple-bt-recover.service) +
  [`configs/apple-bt-recover/apple-bt-recover`](../configs/apple-bt-recover/apple-bt-recover)（开机后自愈）

手工救急（不改系统，先确认思路对不对）：

```bash
sudo bluetoothctl power off        # 先停
# 对 05ac:8290/8294 的 bus/dev 做一次 authorized=0 -> 1
echo 0 | sudo tee /sys/bus/usb/devices/<bus>-<dev>/authorized
echo 1 | sudo tee /sys/bus/usb/devices/<bus>-<dev>/authorized
sudo systemctl restart bluetooth
```

## 验证

```bash
reboot            # 必须走"温重启"路径复现，不要只测冷开
bluetoothctl list # 期望无需任何手工干预就有 hci0
```

档案里 pro11-5 的验收还包含"配对与传输"，本配方只保证**控制器存在**。

## 已知坑与未解决

- 12" 机型的 BCM4350 是 **UART** 蓝牙，本配方的 USB reset 对它无效，见
  [bt-hci-bcm-init-timeout.md](bt-hci-bcm-init-timeout.md)。
- 与 `LID0` 唤醒源、`brcmfmac` 卸载钩子是同一类"上电时序"问题，但互相独立，
  不要为了修蓝牙去关 Wi-Fi 钩子。

## 来源

`models/macbookpro11-5/compatibility.md`、`models/macbookpro11-5/hardware/bluetooth-recover-2026-12-18.log`、
`models/macbookpro12-1/compatibility.md`、`scripts/cachyos/install-apple-bt-recover.sh`。
