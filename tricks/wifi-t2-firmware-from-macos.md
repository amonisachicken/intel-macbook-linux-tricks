# T2 机型 Wi-Fi：固件在 linux-firmware 里没有，只能从自己那台的 macOS 抄

> 适用范围：`macbookair8-2`（已验证）；适用于所有 T2 Intel 机型
> 发行版路径：CachyOS（Debian 侧同理）
> 状态：已验证（5 GHz 实测 315 Mbit/s；音频/摄像头/蓝牙正常，桌面待装）

## 症状

`brcmfmac` 加载但 `wlan0` 不出现，或 dmesg 报找不到固件；`/lib/firmware/brcm/` 下
没有对应 T2 的文件。

## 先确认

```bash
journalctl -k -b | grep -iE 'brcmfmac|T2|Apple Fabric'
ls /lib/firmware/brcm/ | head
ls /opt/macbook-revived/<slug>/firmware/ 2>/dev/null   # 修复材料留存位置
```

## 根因

T2 的 Wi-Fi 固件**不在 linux-firmware**，也不在任何 kext 的常规路径下：它只在
macOS 分区的 `/usr/share/firmware/wifi/`。而且 T2 的芯片是按 **`RequestedFiles`** 列表
向 macOS 请求固件的，文件名与常见 `brcmfmac*.bin` 不同。

## 修复

1. 在 macOS 上整棵备份（**这一步不做，装完 Linux 就拿不到了**）：

```bash
sudo bash scripts/macos/dump-all-firmware.sh /tmp/mac-all-fw   # T2 机型会额外抄两棵固件树
# 脚本还会记录 ioreg 的 RequestedFiles，见 docs/03-firmware.md
```

2. 在 Linux 上按"apple 变体 + 裸名"两种文件名同时放置（`brcmfmac` 找哪个取决于版本）：

```bash
sudo ./scripts/cachyos/install-t2-wifi-firmware.sh
```

3. WPA3 / PMF 场景需要 `iwd` 后端；机型侧结论见档案。

机型侧的映射表 [`models/macbookair8-2/firmware/wifi-map.tsv`](../models/macbookair8-2/firmware/wifi-map.tsv)
记录了"macOS 里哪个文件 → Linux 需要哪个名字"。

## 验证

```bash
iw dev wlan0 info
iw dev wlan0 scan | grep -c ESSID
speedtest / iperf3 到本机 AP（档案记录 315 Mbit/s 为可用基线）
```

## 已知坑与未解决

- **蓝牙不要抄 `.hex` / 装 `.hcd`**：BCM4355 的蓝牙走别的机制，见
  [`models/macbookair8-2/compatibility.md`](../models/macbookair8-2/compatibility.md) §2.2。
- 音频不是 CS8409，别装错 DKMS（同档案 §2.3）；摄像头是 UVC 但需要 `t2bce`（§2.4）。
- 睡眠只能 s2idle 且是"部分可用"（§2.6）；风扇只能由 SMC 自动管，不能自定义曲线（§2.7）。
- 固件属于 Apple 版权，本仓库**不发布**，也不给下载地址：
  [NON-FREE.md](../NON-FREE.md)。

## 来源

`models/macbookair8-2/compatibility.md` §2.1–2.7、`models/macbookair8-2/firmware/README.md`、
`docs/03-firmware.md`、`docs/17-t2.md`、`scripts/macos/dump-all-firmware.sh`、
`scripts/cachyos/install-t2-wifi-firmware.sh`。
