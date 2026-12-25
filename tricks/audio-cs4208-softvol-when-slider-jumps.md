# 音量滑块很不可用：10% 就已经接近最大音量

> 适用范围：`macbook8-1`（已验证）；机制上适用于 HDA 控制器不在 `00:1f.3` 的 CS4208 机型
> 发行版路径：CachyOS（PipeWire + WirePlumber）
> 状态：已验证（2026-12-25，owner 手动试听通过）

## 症状

装了 CS4208 扬声器驱动后能出声，但桌面音量条几乎"一推就满"：约 10% 时内置扬声器已接近最大，
再往下只是瞬间断掉。

## 先确认

```bash
wpctl status                       # 看 sink 是否带 HW_VOLUME_CTRL flag
lspci -nn | grep -i 'audio controller'    # MacBook8,1 的 HDA 在 00:1b.0，不在 00:1f.3
aplay -l
```

判定关键：如果 sink 仍带 `HW_VOLUME_CTRL`，说明 PipeWire 在用硬件 Master 调音量，
而这个 codec 的硬件 Master **不衰减内置扬声器**，于是滑块只在"满音量/静音"之间跳。

## 根因

社区音频驱动附带的软音量规则按 PCI 路径匹配：

```text
alsa_card.pci-0000_00_1f.3      # 匹配 MacBook9,1 / 10,1
```

MacBook8,1 的 HDA 控制器挂在 `00:1b.0`，规则不命中 → 没启用 soft-mixer。
叠加第二个问题：安装脚本原来固定 `amixer -c0`，而本机 `card0` 是 HDMI，
真正的 CS4208 是 `card1`，硬件增益从未被设到 100%。

## 修复

两处，缺一不可：

1. **WirePlumber 软混音**（仓库已带）：
   [`configs/wireplumber/wireplumber.conf.d/51-macbook8-cs4208-softvol.conf`](../configs/wireplumber/wireplumber.conf.d/51-macbook8-cs4208-softvol.conf)
   匹配 `alsa_card.pci-0000_00_1b.0` 并设 `api.alsa.soft-mixer=true`；
2. **按 codec 找声卡再设增益**：[`scripts/cachyos/install-cs4208-speaker.sh`](../scripts/cachyos/install-cs4208-speaker.sh)
   已改为自动定位 CS4208 声卡，设 `Master` / `Line Out` / `PCM` = 100%，再 `alsactl store`。

```bash
sudo ./scripts/cachyos/install-cs4208-speaker.sh
systemctl --user restart wireplumber
```

## 验证

```bash
wpctl status | grep -i 'HW_VOLUME_CTRL'   # 期望：无输出（音量已交给 PipeWire 软件控制）
wpctl set-volume @DEFAULT_AUDIO_SINK@ 20% && speaker-test -t wav -c 2
alsamixer -c 1                             # Master/Line Out/PCM 应固定 100%
```

之后**用桌面音量或 `wpctl set-volume` 调音量**；`alsamixer` 的 Master 不再代表实际扬声器响度。

## 已知坑与未解决

- 别的机型若 HDA 也在非 `00:1f.3` 路径（部分老 Pro），需要复制这份 conf 改 PCI 地址，
  而不是期待它自动生效——本仓库只在 `macbook8-1` 上验证过。
- 只重启 PipeWire 不重启 WirePlumber，规则不会重读。

## 来源

`models/macbook8-1/compatibility.md`（§音量/扬声器，2026-12-25）、
`configs/wireplumber/wireplumber.conf.d/51-macbook8-cs4208-softvol.conf`、
`scripts/cachyos/install-cs4208-speaker.sh`。
