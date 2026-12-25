# 修复配方索引（按症状查）

这里的东西来自 14 个机型的逐台实测。**每条配方都写清楚"在哪台机上验证过、
什么时候、还剩什么没解决"**——Intel MacBook 装 Linux 的坑大多是机型/批次特定的，
没有"通用补丁"。找不到对应配方时，先去 [`models/`](../models/) 看该机的
`compatibility.md`，再回来提 issue。

## 先跑这两个（不是配方，是基线）

| 命令 | 作用 |
|---|---|
| `sudo ./scripts/cachyos/verify.sh` | 按 `model.conf` 断言硬件状态，PASS/WARN/FAIL |
| `./scripts/check-model.sh --all` | 机型档案完整性自检（0 error 才算写完） |

验收方法的正确姿势：**[verify-loopback-and-sleep-test.md](verify-loopback-and-sleep-test.md)**

## 音频

| 症状 | 配方 | 机型 |
|---|---|---|
| 耳机有声、内置扬声器静音 | [audio-cs4208-internal-speaker.md](audio-cs4208-internal-speaker.md) | 12" 全系；Pro11,5/12,1 的 woofer **未解决** |
| 能出声但音量条 10% 就接近最大 | [audio-cs4208-softvol-when-slider-jumps.md](audio-cs4208-softvol-when-slider-jumps.md) | `macbook8-1` |
| 老机器扬声器/麦克风缺这缺那 | [audio-legacy-hda-quirks.md](audio-legacy-hda-quirks.md) | Air3,1/4,2/5,1/5,2、Pro5,1 |

## Wi-Fi / 蓝牙

| 症状 | 配方 | 机型 |
|---|---|---|
| 不知道该用 `brcmfmac`/`b43`/`wl`/`broadcom-wl` | [wifi-driver-choice-broadcom.md](wifi-driver-choice-broadcom.md) | 全部（选型表） |
| 5 GHz 信道 149 扫不到，同型号另一台可以 | [wifi-5ghz-channel-149-bcm4350.md](wifi-5ghz-channel-149-bcm4350.md) | `macbook10-1`（**卡级差异，未解决**） |
| T2 机型根本没有 `wlan0` | [wifi-t2-firmware-from-macos.md](wifi-t2-firmware-from-macos.md) | `macbookair8-2` 及所有 T2 |
| `hci0` 时有时无、`hci_bcm` 初始化超时 | [bt-hci-bcm-init-timeout.md](bt-hci-bcm-init-timeout.md) | `macbook9-1`、`macbook10-1` |
| 12" 初代蓝牙连打了 hci_bcm 补丁也不出现 | [bt-macbook81-lpss-uart.md](bt-macbook81-lpss-uart.md) | `macbook8-1` |
| 从 macOS 重启过来后 USB 蓝牙消失 | [bt-apple-usb-warm-reboot.md](bt-apple-usb-warm-reboot.md) | Pro/Air 的 USB 蓝牙机型 |

## 摄像头

| 症状 | 配方 | 机型 |
|---|---|---|
| 装了 `facetimehd` 仍无 `/dev/video0` / 全黑 | [camera-facetimehd-bcm1570.md](camera-facetimehd-bcm1570.md) | BCM1570 系；**老 Air 是 UVC，别装** |

## 睡眠 / 电源 / 输入 / 引导

| 症状 | 配方 | 机型 |
|---|---|---|
| 唤醒后假死、日志里 Btrfs I/O failure | [sleep-nvme-d3cold.md](sleep-nvme-d3cold.md) | `macbook10-1`、`macbookpro13-2` |
| 不知道该 s2idle 还是 deep、长睡掉电多少算正常 | [sleep-s2idle-vs-deep.md](sleep-s2idle-vs-deep.md) | 全部（含每台实测时长） |
| 内置键盘+触控板全不工作，刷 `SPI transfer timed out` | [input-keyboard-applespi-nodma.md](input-keyboard-applespi-nodma.md) | `macbook8-1`（老 Air 是 USB，别抄） |
| 引导/分区/保留 macOS | [boot-limine-dual-macos.md](boot-limine-dual-macos.md) | 全部 |
| 2 GB 内存 + 机械盘卡顿 | [perf-low-memory-hdd.md](perf-low-memory-hdd.md) | `macbookpro5-1`、`macbookair3-1` |

## 阅读顺序建议

1. 查 [`models/<你的机型>/compatibility.md`](../models/) → 看这台机器的已知坑与验收状态；
2. 上面表里找对应配方 → 按"先确认"判定是不是同一个问题；
3. 要装机走 [`docs/01-install.md`](../docs/01-install.md) +
   [`docs/02-post-install.md`](../docs/02-post-install.md)（Debian 路径看
   [`docs/debian/README.md`](../docs/debian/README.md)）；
4. 缺固件/字体/游戏先看 [NON-FREE.md](../NON-FREE.md)：本仓库一个载荷都不发。

## 这些配方**不是**通用 Linux 教程

只收录"在 Intel Mac 上会踩、在别处不会踩"的东西。键盘映射、TLP 参数、
中文输入法、浏览器策略这类属于通用配置，直接看 `configs/` 与 `docs/`。
