# BCM4350 UART 蓝牙：`hci_bcm` 初始化超时，控制器随机消失

> 适用范围：`macbook9-1`、`macbook10-1`（BCM4350 over UART）
> 发行版路径：CachyOS
> 状态：已验证（2026-12-24 配对/传输经 owner 手动验收正常；7.x 内核上仍需本修复）

## 症状

- `hciconfig` / `bluetoothctl list` 偶发看不到 `hci0`；
- dmesg 有 `hci_bcm ... command 0x0c03 ... timed out` 之类的初始化超时；
- 现象随内核版本波动：部分 7.x 内核几乎每次开机都不出现，重启几次又好了。

## 先确认

```bash
journalctl -k -b | grep -iE 'hci_bcm|dw-apb-uart|Bluetooth'
btmgmt info 2>/dev/null || bluetoothctl show
ls /sys/bus/serdev/devices/                 # 应有 UART 从设备
readlink /sys/class/bluetooth/hci0/device/driver 2>/dev/null
```

判定：`/sys/bus/serdev/devices/` 空 → UART 枚举就没成；有设备但 `hci0` 不出现 →
初始化握手超时（本配情的典型形态）。

## 根因

主线 `hci_bcm` 在这批 Apple BCM4350 上的上电/波特率时序不对，初始化窗口内
控制器不回包。社区驱动 `leifliddy/macbook12-bluetooth-driver` 改了 `hci_bcm`
（以及配套 8250 LPSS）时序，可用；但它不是发行版包，且**内核升级后会失效**。

## 修复

```bash
sudo ./scripts/cachyos/install-macbook12-bluetooth.sh       # 双内核 DKMS
sudo ./scripts/cachyos/install-audio-rebuild-hook.sh        # 通用 hook 框架
```

仓库里已带的材料：

- [`configs/bluetooth/macbook12-bluetooth/dkms.conf`](../configs/bluetooth/macbook12-bluetooth/dkms.conf)
- [`configs/bluetooth/macbook12-bluetooth/prepare-kernel.sh`](../configs/bluetooth/macbook12-bluetooth/prepare-kernel.sh)
- [`configs/pacman/hooks/76-macbook12-bluetooth-rebuild.hook`](../configs/pacman/hooks/76-macbook12-bluetooth-rebuild.hook)
- [`scripts/cachyos/rebuild-macbook12-bluetooth.sh`](../scripts/cachyos/rebuild-macbook12-bluetooth.sh)

要点：CachyOS 通常同时装 `linux-cachyos` 与 `linux-cachyos-lts`，DKMS 必须
**两个内核都建**，否则换内核后蓝牙又消失；`BT_REBUILD_HOOK=yes` 就是让
`bootstrap.sh` 自动装 pacman hook。

## 验证

```bash
bluetoothctl list                    # hci0 在
bluetoothctl power on && bluetoothctl scan on | head    # 能扫到设备
sudo systemctl status bluetooth
```

档案的验收口径：**扫到 ≠ 修好**，必须完成一次真实配对 + 传数据（owner 手动验收）。

## 已知坑与未解决

- `macbook8-1` 同为 BCM4350 但走 **LPSS UART 且需要 DSDT/mux**，本配方不够用：
  见 [bt-macbook81-lpss-uart.md](bt-macbook81-lpss-uart.md)。
- **USB 蓝牙机型（老 Air / Pro）不要装这套**：`BCM20702A1` 等是 USB 设备，
  套 UART 配置会让蓝牙彻底不见（[`models/macbookair5-2/compatibility.md`](../models/macbookair5-2/compatibility.md) §2.3）。
- 温重启（不是关机再开）后 Apple USB 蓝牙会挂：见
  [bt-apple-usb-warm-reboot.md](bt-apple-usb-warm-reboot.md)。
- 芯片是 ROM 型，**不需要也不要往 `/lib/firmware` 塞 `.hcd`**（`model.conf` 的 `BT_NOTE` 有记录）。

## 来源

`models/macbook9-1/model.conf`（`BT_*`）、`models/macbook9-1/compatibility.md` §已验收、
`models/macbook10-1/compatibility.md` §2.10、`scripts/cachyos/install-macbook12-bluetooth.sh`、
`docs/02-post-install.md`。
