# CS4208 内置扬声器没声（耳机却正常）

> 适用范围：`macbook9-1`、`macbook10-1`、`macbook8-1`（12" Retina 全系）；对比机型 `macbookpro11-5`、`macbookpro12-1`、`macbookair7-2`
> 发行版路径：CachyOS
> 状态：12" 全系已验证（2026-12-18 → 12-25 逐台验收）；Pro11,5 / Pro12,1 的 woofer 仍未解决；Air7,2 主线即可

## 症状

播放有声音路由、`pactl` 显示 sink 正常，但内置扬声器静音或极小声；插耳机则完全正常。
`alsa_info` 里 codec 是 `Cirrus Logic CS4208`。

## 先确认

```bash
lspci -nn | grep -i audio                  # HDA 控制器（12" 在 00:1f.3，MacBook8,1 在 00:1b.0）
cat /proc/asound/card*/codec#* | grep -i 'Codec:'   # 期望 Cirrus Logic 4208
wpctl status                               # 看内置扬声器是否成为默认 sink
dmesg | grep -i cs420                      # 内核是否已用 snd_hda_codec_cs420x 枚举
```

判定要点：**耳机/麦克风走主线 `snd_hda_codec_cs420x` 就够；内置扬声器不够**——它需要
外部功放使能，主线 codec 驱动不控制，所以表现为"有设备、没声音"。

## 根因

Apple 在 CS4208 上把内置扬声器挂在外部功放，需要驱动主动打开。社区驱动
`macbook12-audio-driver` 做了这件事，**不在 AUR**，需要 out-of-tree DKMS 安装。

## 修复

```bash
sudo ./scripts/cachyos/install-cs4208-speaker.sh      # 装 DKMS，按 codec 自动定位声卡
sudo ./scripts/cachyos/install-audio-rebuild-hook.sh  # 内核/头文件升级后自动重建
```

配套材料（已在仓库里）：

- [`configs/pacman/hooks/75-macbook12-audio-rebuild.hook`](../configs/pacman/hooks/75-macbook12-audio-rebuild.hook)
- [`scripts/cachyos/rebuild-macbook12-audio.sh`](../scripts/cachyos/rebuild-macbook12-audio.sh)
- 机型侧字段见 [`models/macbook9-1/model.conf`](../models/macbook9-1/model.conf) 的 `AUDIO_DRIVER` / `AUDIO_REBUILD_HOOK`

内核头文件包名按机型 `model.conf` 的 `CAMERA_KERNEL_HEADERS`/`AUDIO_*` 走 CachyOS 约定
（`linux-cachyos-headers`）。DKMS 依赖内核源码树，脚本会把源码下载源指到 USTC 镜像。

## 验证

```bash
# 1) 回环：录一段 440 Hz 播放，确认链路通（含扬声器）
speaker-test -t wav -c 2 -l 1
# 2) 验收基线
sudo ./scripts/cachyos/verify.sh | grep -i audio
```

回环测试法与期望记录见 [sleep/verify 配方](verify-loopback-and-sleep-test.md)。
最后一步必须**人耳确认**：档案里 12" 三台的结论都写作"由 owner 手动试听正常"。

## 已知坑与未解决

- **`macbookpro11-5` / `macbookpro12-1`（Pro Retina 的 CS4208）：woofer 仍未解决**，
  与本配方不是同一块板子（功放拓扑不同）。见
  [`models/macbookpro12-1/compatibility.md`](../models/macbookpro12-1/compatibility.md) 与
  [`models/macbookpro11-5/compatibility.md`](../models/macbookpro11-5/compatibility.md)。
- `macbookair7-2` 的 CS4208 **主线驱动即可出声**，不要装本配方的 DKMS：
  [`models/macbookair7-2/compatibility.md`](../models/macbookair7-2/compatibility.md) §2.3。
- CS8409（`macbookpro13-2` / `macbookpro14-1`）是另一条路径，用
  [`scripts/cachyos/install-audio-macbook.sh`](../scripts/cachyos/install-audio-macbook.sh)（含 7.x 内核补丁）。
- 音量刻度不对是另一个问题，见
  [audio-cs4208-softvol-when-slider-jumps.md](audio-cs4208-softvol-when-slider-jumps.md)。

## 来源

`models/macbook9-1/compatibility.md`、`models/macbook10-1/compatibility.md` §2.1、
`models/macbook8-1/compatibility.md`、`models/macbookpro11-5/compatibility.md`、
`models/macbookpro12-1/compatibility.md`、`scripts/cachyos/install-cs4208-speaker.sh`、
`docs/02-post-install.md`。
