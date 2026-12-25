# 键盘/触控板完全不可用：`applespi` 与 SPI 控制器的 DMA 握手死锁

> 适用范围：`macbook8-1`（必须本配方）；`macbook9-1` / `10-1` / `13-2` / `14-1` 用标准 applespi 即可
> 发行版路径：CachyOS
> 状态：已验证（2026-12-24 实装；owner 确认物理键盘与触控板正常）

## 症状

进入 Linux 后**内置键盘和触控板都不工作**，外接 USB 键鼠正常；开机后 dmesg 每秒刷：

```text
applespi spi-APP000D:00: SPI transfer timed out
```

## 先确认

```bash
journalctl -k -b | grep -iE 'applespi|spi_pxa2xx|APP000D'
cat /sys/bus/spi/devices/*/modalias 2>/dev/null
lsinput | grep -iE 'applespi|bcm5974|Apple'
lspci -nn | grep -i '8086:9ce6\|Serial controller'     # Wildcat Point GSPI
```

## 根因

MacBook8,1 的 GSPI（`8086:9ce6`，Wildcat Point）上，原装 `spi_pxa2xx_pci` 使用 DMA，
**DMA 握手永不完成**，于是 `applespi` 拿不到键盘数据。live 环境和 base 默认内核都复现。

同时：这台机器的蓝牙也挂在同一颗 LPSS 上（见
[bt-macbook81-lpss-uart.md](bt-macbook81-lpss-uart.md)），别把两件事混成一个 bug。

## 修复（三步，缺一不可）

1. 装强制 PIO 的 DKMS：`macbook8-spi-pxa2xx-nodma-dkms`
   （来源 `omacom/omarchy-pkgs` 的 `macbook8-spi-pxa2xx-nodma-dkms`，需自行构建）；
2. blacklist 原生 `spi_pxa2xx_pci`，把 `spi_pxa2xx_pci_nodma` 写进
   `/etc/mkinitcpio.conf` 的 `MODULES=()`，**两套内核都重建 initramfs**；
3. Limine 内核参数追加 **`irqpoll`**（这台机器的 GSPI IRQ 需要轮询处理）。

```bash
sudo ./scripts/cachyos/macbook-key-action.sh     # F3/F4 之类的键位习惯，可选
```

## 验证

```bash
lsmod | grep pxa2xx                    # 期望只有 *_nodma，原生那个不在
journalctl -k -b | grep -c 'SPI transfer timed out'    # 期望 0
lsinput | grep -i applespi             # 键盘/触控板/功能键设备都在
```

然后必须**人眼人手上机确认**：打字、触控板点按与多指、F 键功能。

## 别的机型不要照抄

| 机型 | 键盘路径 | 出处 |
|---|---|---|
| `macbook9-1` / `10-1` | 标准 `applespi`（`KEYBOARD="applespi"`），无 DMA 问题 | `models/macbook9-1/model.conf` |
| `macbookpro13-2` / `14-1` | `applespi` + Touch Bar（`hid-sensor-ibridge` 需 blacklist） | [`models/macbookpro13-2/config/modprobe.d/`](../models/macbookpro13-2/config/modprobe.d/) |
| `macbookair7-2` | **USB `bcm5974`**，不是 SPI（档案特别标注"更正"） | `models/macbookair7-2/compatibility.md` §2.4 |
| `macbookair4-2` / `5-1` / `5-2` / `3-1` | USB TopCase / `bcm5974`，不要装 applespi | 各自 `compatibility.md` |
| `macbookpro5-1`（2008） | USB 键鼠 `bcm5974`；Debian 侧另有 `xbindkeys` + keyd | `models/macbookpro5-1/distros/debian/` |

老机型的键位映射（F3 多任务 / F4 启动器 / 点按 = 实体按下）在
[`configs/keyd/macbook.conf`](../configs/keyd/macbook.conf) 与
[`docs/debian/06-keyboard-mappings.md`](../docs/debian/06-keyboard-mappings.md)。

## 已知坑与未解决

- `irqpoll` 有微小 CPU/延迟代价，但这台机器上无替代方案。
- 修复材料必须常驻目标机 `/opt/macbook-revived/macbook8-1/spi/`（由
  `scripts/cachyos/keep-local-fixes.sh` 放置），否则内核更新后没人知道当初改了什么。
- macOS 10.10.5 分区保留时，跨系统重启会让蓝牙再中一次（见温重启配方）。

## 来源

`models/macbook8-1/compatibility.md` §键盘/触控板、`models/macbook8-1/README.md`、
`models/macbookair7-2/compatibility.md` §2.4、`models/macbookair5-1/compatibility.md` §2.4、
`scripts/cachyos/install-applespi-sleep-hook.sh`、`docs/02-post-install.md`。
