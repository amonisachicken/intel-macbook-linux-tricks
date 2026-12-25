# 老机型（CS4206 / ALC885）：靠 `model=` 与 layout 而不是第三方驱动

> 适用范围：`macbookair3-1`、`macbookair4-2`、`macbookair5-1`、`macbookair5-2`、`macbookpro5-1`
> 发行版路径：两者（Debian 与 CachyOS 结论一致）
> 状态：已验证（air3-1 / air4-2 / air5-1 / air5-2 / pro5-1 各自实测；机型间不要互相照抄）

## 症状

扬声器无声或只有单边、内置麦克风无效、耳机拔出后不切换；`/proc/asound/card*/codec#*`
显示的是 Cirrus CS4206 或 Realtek ALC885。

## 先确认

```bash
cat /proc/asound/card*/codec#* | grep -iE 'Codec|Vendor'
amixer -c0 contents | head -40
```

## 根因与修复

这些机器**不需要任何 out-of-tree 驱动**：主线 `snd-hda-intel` 认识它们，只是要被告知
"这是哪块 Apple 板子"。机型侧的写法（各自的值不同，**不要互相抄**）：

| 机型 | codec | 需要的提示 | 档案 |
|---|---|---|---|
| `macbookair3-1` | CS4206 | `model=`/layout 组合，见档案 §2.3 | [`models/macbookair3-1/compatibility.md`](../models/macbookair3-1/compatibility.md) |
| `macbookair4-2` | CS4206 | layout 91 | [`models/macbookair4-2/compatibility.md`](../models/macbookair4-2/compatibility.md) §2.4 |
| `macbookair5-1` | CS4206 | 主线 CS420x 即可 | [`models/macbookair5-1/compatibility.md`](../models/macbookair5-1/compatibility.md) §2.3 |
| `macbookair5-2` | CS4206 | layout 86（与 5,1 不同！） | [`models/macbookair5-2/compatibility.md`](../models/macbookair5-2/compatibility.md) §2.4 |
| `macbookpro5-1` | ALC885 | `model=mb5`（扬声器 + 内置麦链路通） | [`models/macbookpro5-1/compatibility.md`](../models/macbookpro5-1/compatibility.md) |

落地方式：`modprobe.d` 里写 options，或走内核参数。通用层的映射规则见
[README 的 config/ 目录映射](../README.md)，机型侧示例：

```text
models/<slug>/config/modprobe.d/50-<slug>-audio.conf
```

Debian 路径下用 [`scripts/debian/`](../scripts/debian/) 里的机型脚本；
CachyOS 路径由 [`scripts/cachyos/bootstrap.sh`](../scripts/cachyos/bootstrap.sh) 按 `model.conf` 决定装不装音频驱动
（`AUDIO_DRIVER=""` 就表示"内核原生，不需要第三方驱动"——这是约定，不要写成 `none`，
见 [`models/README.md`](../models/README.md)）。

## 验证

统一用**回环法**，不靠"听起来好像有"：见
[verify-loopback-and-sleep-test.md](verify-loopback-and-sleep-test.md)。
档案里 5 台老机都记录了 440 Hz / 880 Hz 回环链路与日期。

## 已知坑与未解决

- 同一代模具也可能 layout 不同（Air5,1 vs Air5,2：91 vs 86）。**先测自己的 codec，再抄配置**。
- 耳机插拔检测（jack sense）在部分老机上不工作，需要手动切 port；档案里标为待物理验收。
- `macbookpro5-1` 是 2008 年的机器，ALC885 的内置麦与扬声器不能同时工作于某些采样率组合，
  实测记录见其 `hardware.md`。

## 来源

`models/macbookair3-1/compatibility.md` §2.3、`models/macbookair4-2/compatibility.md` §2.4、
`models/macbookair5-1/compatibility.md` §2.3、`models/macbookair5-2/compatibility.md` §2.4、
`models/macbookpro5-1/compatibility.md`、`docs/02-post-install.md`。
