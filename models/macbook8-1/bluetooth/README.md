# MacBook8,1 内置蓝牙（BCM4350C0 / LPSS UART）修复记录

目标：2015 Early 12" `MacBook8,1`，Broadcom BCM4350C0 挂在 Intel Wildcat Point-LP
LPSS UART `00:15.5`（ACPI `\_SB.PCI0.URT0`），2026-12-25 排查并修复，`bluetoothctl` 已能看到
`BCM4350C0 UART 37.4 MHz Gamay Murata UHE`（chip id 92），BLE 扫描正常、无解析错误。

## 硬件与 ACPI 事实

- `\_SB.PCI0.URT0` 下同时声明了两个 serdev 子设备：`SSDC`（`_CID apple-uart-ssdc`，SSD 调试口，
  `_DSM baud=1,250,000`）和 `BLTH`（`_HID BCM2E7C`，真实蓝牙，`_DSM baud=3,000,000`，
  带 `BTPU/BTPD/BTRS/BTLP` 电源方法）。Linux serdev 每个 UART 只允许一个子设备，SSDC 会抢占槽位。
- `BTPU/BTPD` 写 EC 寄存器 `BTPC`（EC 偏移 0x03 bit4），`BTLP(0)` 置 PCH GPIO54（BT_WAKE）高，
  `BTLP(1)` 置低。电源位用 `ec_sys` + `/sys/kernel/debug/ec/ec0/io` 可读；GPIO 寄存器在 I/O
  `0x800 + 0x100 + 8*N`（Apple DSDT 的 SystemIO 区，`GD`=bit2 输出、`GI`=bit3 输入）。
- UART `base_baud = 2 764 800`（44.2368 MHz / 16），即主机最高 2,764,800；芯片上电速率与之
  吻合（裸 UART 3 Mbaud 请求下 HCI_Reset / Read_Local_Version 回复完全正确）。
- 主机的 LPSS DMA 控制器（00:15.0，中断 20）在本机不可用，UART/SPI 必须走 PIO。

## 现象与根因（按排查顺序）

1. **没有 hci0**：SSDC 抢占 serdev 槽位（`serial serial0-0: controller busy`）。
   修复：DSDT 覆盖把 `SSDC._STA` 置 0（`acpi_override` hook），BLTH 独占槽位。
2. **hci0 存在但 `HCI_Reset` 超时、CTS 恒低**（裸 UART 测试复现）：芯片 UART 没有起来。
   排查中发现两个会让芯片“装死”的条件：
   - 内核驱动在 probe/open 时自己做 BTPD/BTPU 循环（且在 brcmfmac 还在给组合芯片下载
     固件时进行），之后芯片 CTS 不再拉高；而用 acpi_call 做冷启动（BTPD → 0.7 s →
     `BTLP 0` 紧接 `BTPU`）芯片能稳定应答。原因未完全定位（推测与 EC 上电时序、BT_WAKE
     在上电瞬间的电平有关）；修复见下。
   - PCH GPIO36（Lukas Wunner 指出的 UART mux 选择脚，DSDT 中无人驱动）为高时 UART 接到
     SSD 调试口。本机固件默认已为低（蓝牙），但保留 udev 规则在 00:15.5 出现时把它拉低作保险。
3. **HCI_Reset 有回复，下一条命令丢失**：加上 TX/RX 字节转储后看到主机发 `01 01 10 00`
   （Read_Local_Version），芯片却回 `04 0e 04 01 56 0c 00` 之类的错帧。继续实验发现内核的
   `bcm_gpio_set_power()` 电源循环本身会制造这种“半死”状态（芯片能回 Reset，但后续命令
   全部丢失）；裸 tty 下同样的命令序列完全正常。最终修复：**驱动在这台机器上不再做电源循环**，
   由冷启动服务负责上电。
4. **波特率切换把链路打断**：`hci_uart_setup` 在 HCI_Reset 后调用 `bcm_set_baudrate(oper_speed=3M)`
   发 Broadcom `0xfc18`，这颗 ROM 固件会执行它——Command Complete 回 0 之后两端速率不再一致，
   之后所有 HCI 命令丢失；改为 921 600 也一样。修复：给 `BCM2E7C` 设 `no_early_set_baudrate`，
   保持上电速率（主机 2,764,800 ↔ 芯片上电速率）。

## 最终方案（安装脚本 `scripts/cachyos/install-macbook81-bluetooth.sh`）

| 组成 | 位置 | 作用 |
|---|---|---|
| DSDT 覆盖 | `/etc/initcpio/acpi_override/DSDT.aml` + mkinitcpio `acpi_override` | `SSDC._STA=0`，BLTH 独占 serdev 槽位 |
| DKMS `macbook81-bt/1.0` | `/usr/src/macbook81-bt-1.0`（`patches/hci_bcm.patch`、`patches/8250_lpss.patch`） | serdev 流控+RTS；3 Mbaud 初始速率兜底；`BCM2E7C` 不做 0xfc18；MacBook8,1 不做驱动电源循环；8250_lpss 强制 PIO |
| 冷启动服务 | `macbook81-bt-poweron.service` → `/usr/local/sbin/macbook81-bt-poweron` | 等 brcmfmac 就绪 → acpi_call 冷启动两次 → `modprobe hci_uart`（在 bluetooth.service 之前） |
| 模块黑名单 | `/etc/modprobe.d/macbook81-bt.conf` | `hci_uart`（避免 udev 5 s 时自动加载）、`dw_dmac_pci` |
| UART mux 保险 | `install-macbook81-bt-uart-mux.sh` → udev 规则 + `/usr/lib/udev/macbook81-bt-uart-mux` | 00:15.5 出现时把 PCH GPIO36 拉低 |
| 内核更新重建 | `77-macbook81-bluetooth-rebuild.hook` → `macbook81-bluetooth-rebuild` | 用新内核源码重新打补丁并 dkms build/install |

依赖：`acpi_call-dkms`、`dkms`、`base-devel`、`acpica`、对应内核 headers。

## 验证（2026-12-25）

```text
Bluetooth: hci0: BCM: chip id 92
Bluetooth: hci0: BCM: features 0x2f
Bluetooth: hci0: BCM4350C0 UART 37.4 MHz Gamay Murata UHE
Bluetooth: hci0: BCM (003.001.082) build 1288
Controller AA:BB:CC:DD:EE:05 owner-macbook [default]  Powered: yes  Manufacturer: 0x000f
```

`bluetoothctl scan on` 可持续发现周边 BLE 设备（RSSI/TxPower 正常），dmesg 无
`unknown advertising packet type` / `Frame reassembly failed`。

## 已知限制 / 待办

- 补丁针对 CachyOS 7.x 内核（7.3.9 验证）；`linux-cachyos-lts 6.18` 上补丁上下文不同，当前不构建，
  LTS 启动项下蓝牙不可用（不影响其他功能）。
- s2idle 睡眠/唤醒后的蓝牙状态未实测（驱动在这台机器上不做电源循环，预期芯片保持供电）。
- 配对、连接、音频传输等由用户现场验证。
- 参考：s4ndr0ne/macbook12-bluetooth（流控/PIO/Apple 资源补丁）、omnidecker/macbook81-bluetooth
  （DSDT 与波特率分析）、RikoTM/macbook-bluetooth-patch（DSDT 生成）、Lukas Wunner 在 linux-serial
  上关于 SSDC/BLTH 与 GPIO36 mux 的说明。
