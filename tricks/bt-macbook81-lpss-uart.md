# MacBook8,1 的 BCM4350C0：光有 `hci_bcm` 补丁不够，还得修 UART 本身

> 适用范围：`macbook8-1`（2015 早批 12" Retina）
> 发行版路径：CachyOS
> 状态：已验证扫描（2026-12-25）；配对与 LTS 内核仍待复测

## 症状

装了 `macbook12-bluetooth` 那套 hci_bcm 修复后，`hci0` 依然不出现；
dmesg 里 UART 控制器（`8086:9ce6` LPSS / `\_SB.PCI0.URT0`）没有把 serdev 子设备交给蓝牙协议层。

## 先确认

```bash
lspci -nn | grep -i 'Serial controller|00:15'      # LPSS UART 在 00:15.5
ls /sys/bus/serdev/devices/
journalctl -k -b | grep -iE '8250_lpss|dw-apb-uart|hci_bcm|APP'
acpidump -b 2>/dev/null && iasl -d dsdt.dat 2>/dev/null && grep -A6 URT0 dsdt.dsl | head -30
```

## 根因（三件事叠在一起）

1. ACPI 声明了两个 serdev 子设备，但 **DSDT 描述与该机的实际接法不符**，需要覆盖；
2. `8250_lpss` 对该控制器的 DMA/端口配置需要补丁（与键盘 SPI 的 nodma 问题是同一颗控制器的不同侧面）；
3. 蓝牙芯片电源脚（GPIO36）默认不在"已上电"状态，冷启动时芯片根本没供电，
   需要一个 mux/上电动作 + 一次性上电服务。

## 修复（全部材料已在本仓库）

```bash
sudo ./scripts/cachyos/install-macbook81-bluetooth.sh      # 一键装下面这些
sudo ./scripts/cachyos/install-macbook81-bt-uart-mux.sh    # GPIO36 mux 保险
```

对应文件：

- [`models/macbook8-1/bluetooth/patches/8250_lpss.patch`](../models/macbook8-1/bluetooth/patches/8250_lpss.patch)
- [`models/macbook8-1/bluetooth/patches/hci_bcm.patch`](../models/macbook8-1/bluetooth/patches/hci_bcm.patch)
- [`models/macbook8-1/bluetooth/macbook81-bt.conf`](../models/macbook8-1/bluetooth/macbook81-bt.conf)（modprobe 参数）
- [`models/macbook8-1/bluetooth/macbook81-bt-poweron.service`](../models/macbook8-1/bluetooth/macbook81-bt-poweron.service) + `macbook81-bt-poweron`
- [`configs/udev/rules.d/70-macbook81-bt-uart-mux.rules`](../configs/udev/rules.d/70-macbook81-bt-uart-mux.rules)
- [`models/macbook8-1/config/modules-load.d/apple-bluetooth.conf`](../models/macbook8-1/config/modules-load.d/apple-bluetooth.conf)
- 内核升级后自动重建：[`models/macbook8-1/bluetooth/77-macbook81-bluetooth-rebuild.hook`](../models/macbook8-1/bluetooth/77-macbook81-bluetooth-rebuild.hook)

细节与判读见 [`models/macbook8-1/bluetooth/README.md`](../models/macbook8-1/bluetooth/README.md)。
DSDT 覆盖的做法与原因写在 `models/macbook8-1/compatibility.md` §蓝牙。

## 验证

```bash
journalctl -k -b | grep -i 'BCM4350'      # 期望 chip id 92 被识别
bluetoothctl list                          # hci0 出现
bluetoothctl scan on                       # 能扫到设备（本项目到此为止）
```

冷启动（拔电静置后开机）与温重启都要试：只测一种会漏掉上电时序问题。

## 已知坑与未解决

- **配对与文件传输尚未复测**，`linux-cachyos-lts` 上也还没验证；档案把它记为"扫描正常，
  配对/LTS 待验收"（2026-12-25）。
- 同一颗 LPSS 控制器还影响键盘：`spi_pxa2xx_pci` DMA 握手永不完成，见
  [input-keyboard-applespi-nodma.md](input-keyboard-applespi-nodma.md)。
- 修复材料在目标机常驻于 `/opt/macbook-revived/macbook8-1/`，别只放在部署目录里。

## 来源

`models/macbook8-1/bluetooth/README.md`、`models/macbook8-1/compatibility.md` §蓝牙、
`models/macbook8-1/model.conf`（`BT_TRANSPORT=uart`）、
`scripts/cachyos/install-macbook81-*.sh`、提交记录 `model(macbook8-1): fix internal Bluetooth`。
