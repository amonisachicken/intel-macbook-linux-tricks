# 都是 Broadcom，到底该用 `brcmfmac` / `b43` / `wl` / `broadcom-wl`？

> 适用范围：全部机型（这是选型表，不是修复步骤）
> 发行版路径：两者
> 状态：已验证（每台都是装完实测回填的，不是理论推导）

## 结论表

`lspci -nn | grep -i network` 拿到 PCI ID，再对照机型档案：

| 机型 | 驱动（实测） | 芯片 | 备注 |
|---|---|---|---|
| `macbook8-1` / `9-1` / `10-1` | `brcmfmac` | BCM4350C0 / C2 (`14e4:43a3`) | 固件 `brcmfmac4350c2-pcie.bin` 在 linux-firmware 里已含 |
| `macbookpro11-5` / `12-1` | `brcmfmac` | BCM43602 / BCM43a0 | 5 GHz 实测免改 NVRAM |
| `macbookpro13-2` / `14-1` | `brcmfmac` | BCM43x0 | 14-1 见 149 配方 |
| `macbookair8-2`（**T2**） | `brcmfmac` | BCM4355 | 固件**必须**从本机 macOS 抄，见下一配方 |
| `macbookair7-2` | `broadcom-wl` | BCM4360 | 必须用 wl，不要用 brcmfmac |
| `macbookair5-1` | `wl` | BCM43224 (`14e4:4353`) | CachyOS/chwd 实际选的是 `wl`，不是 `brcmsmac` |
| `macbookair5-2` | `brcmsmac` | BCM43224 | 同一颗芯片代号，实装后走的是 `brcmsmac` —— 与 5,1 相反 |
| `macbookair4-2` | `wl`（预期） | BCM43224 | 档案明确写"先让安装器/chwd 自己选，别照抄 Air5,1" |
| `macbookair3-1` | `brcmsmac` | BCM43224 | 连 5 GHz 正常 |
| `macbookpro5-1` | `b43` | BCM4322 | `brcmsmac` **不支持** BCM4322；Debian 用 `firmware-b43-installer` |

## 判定流程

```bash
lspci -nn | grep -i network
nmcli -f DEVICE,TYPE,STATE,CONNECTION device
journalctl -k -b | grep -iE 'brcmf|b43|wl:|bcma'
readlink /sys/class/net/wlan0/device/driver      # 真正在跑的驱动
```

1. 先看内核**实际**绑定了什么（`readlink` 那条），不要看包管理器装了什么；
2. 若内核自动挑了 `brcmsmac` 而档案说这台应该 `wl`，说明缺固件或缺 `bcma` 支持；
3. 装完必须跑 `verify.sh`，它按 `model.conf` 的 `WIFI_DRIVER` 断言，不一致会 FAIL。

## 已知坑与未解决

- **同芯片代号 ≠ 同结论**：`macbookair5-1` 与 `macbookair5-2` 都是 BCM43224，一个用 `wl`
  一个用 `brcmsmac`；`macbookpro5-1` 的 BCM4322 干脆两个都不行，只能 `b43`。
- **不要跨机型抄 `modprobe` 黑名单**：老 Air 的 UART 蓝牙配置套到 USB 蓝牙机型上会让蓝牙消失
  （见 [`models/macbookair5-2/compatibility.md`](../models/macbookair5-2/compatibility.md) §2.3）。
- Wi-Fi 省电默认关闭（`99-macbook-wifi-powersave.conf`）：Apple 的 Broadcom 卡在省电下会偶发掉线。

## 来源

各机型 `model.conf` 的 `WIFI_PCI` / `WIFI_DRIVER` / `WIFI_FIRMWARE` 字段；
`models/macbookair4-2/compatibility.md` §2.2、`models/macbookair5-1/compatibility.md` §2.1、
`models/macbookair5-2/compatibility.md` §2.2、`models/macbookair7-2/compatibility.md` §2.1、
`models/macbookair3-1/compatibility.md` §2.1、`models/macbookpro5-1/compatibility.md`、
`docs/03-firmware.md`。
