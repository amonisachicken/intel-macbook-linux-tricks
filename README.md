# Intel MacBook Linux Tricks

把 2008–2019 年的 Intel MacBook 当日常机器用，需要的**逐机型适配知识**：哪颗芯片、
哪个驱动、哪个固件只能从自己机器里抄、睡眠会怎么假死、扬声器为什么没声、
以及每一条结论是在哪台机、哪一天、用什么方法验过的。

**这里没有**：Apple 固件、Windows 字体、macOS 壁纸、游戏、专有应用——任何 non-free
载荷一个字节都没有（[NON-FREE.md](NON-FREE.md)）。也**没有**真实姓名、SSID、内网地址、
序列号（[PRIVACY.md](PRIVACY.md)）。

> 内容来自两个内部工作区（CachyOS 路径 + Debian 路径）的一次性脱敏归档，
> 今后以本仓库为准。维护约定见 [MAINTAINING.md](MAINTAINING.md)。

## 30 秒上手

```bash
git clone https://github.com/amonisachicken/intel-macbook-linux-tricks.git
cd intel-macbook-linux-tricks

# 1) 找到自己的机型标识（DMI product_name）
cat /sys/class/dmi/id/product_name         # macOS 上：system_profiler SPHardwareDataType | grep Model

# 2) 打开对应档案，看"已知坑"和验收状态
$EDITOR models/macbook10-1/compatibility.md

# 3) 装机流程
less docs/01-install.md            # CachyOS + Pantheon（2015+ 机型）
less docs/debian/README.md         # Debian 13 + XFCE（2008–2012 机型）

# 4) 装完后一次性配置 + 自检（CachyOS 路径）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon --audio --power ppd --keyd
sudo ./scripts/cachyos/verify.sh
```

缺固件/字体/游戏时不要来 issue 里要文件——按 [NON-FREE.md](NON-FREE.md) 从自己的介质取，
缓存目录与校验和都已经备好：

```bash
./scripts/fetch-cache.sh --list          # 自由上游组件重建
./scripts/fetch-cache.sh --non-free      # 需要从自有介质抄什么、放哪里
```

## 机型总表

14 个机型标识，覆盖 2008 到 2019 的 MacBook / MacBook Air / MacBook Pro / MacBook(12")。
若干机型有 2–3 台实物对照——**同型号不同批次行为不一致，正是这个仓库存在的理由**。

| 机型标识 | 年份 | 发行版路径 | Wi-Fi 驱动 | 音频 | 睡眠 | 档案 |
|---|---|---|---|---|---|---|
| `MacBookPro5,1` | 2008 | Debian 13 + XFCE | `b43`（`brcmsmac` 不支持） | ALC885 `model=mb5` | deep(S3) | [models/macbookpro5-1](models/macbookpro5-1/README.md) |
| `MacBookAir3,1` | 2010 | Debian 13 + XFCE | `brcmsmac` | CS4206 | deep(S3) | [models/macbookair3-1](models/macbookair3-1/README.md) |
| `MacBookAir4,2` | 2011 | **两条都走过** | `wl` | CS4206 layout 91 | deep | [models/macbookair4-2](models/macbookair4-2/README.md) · [Debian 记录](models/macbookair4-2/distros/debian/README.md) |
| `MacBookAir5,1` | 2012 | **两条都走过** | `wl`（不是 `brcmsmac`） | CS4206 | deep | [models/macbookair5-1](models/macbookair5-1/README.md) · [Debian 记录](models/macbookair5-1/distros/debian/README.md) |
| `MacBookAir5,2` | 2012 | CachyOS | `brcmsmac`（与 5,1 相反！） | CS4206 layout 86 | deep | [models/macbookair5-2](models/macbookair5-2/README.md) |
| `MacBook8,1`（12"） | 2015 | CachyOS | `brcmfmac` | CS4208 + 软音量 | s2idle | [models/macbook8-1](models/macbook8-1/README.md) |
| `MacBookPro11,5` | 2015 | CachyOS | `brcmfmac` | CS4208（woofer 未解决） | deep | [models/macbookpro11-5](models/macbookpro11-5/README.md) |
| `MacBookPro12,1` | 2015 | CachyOS | `brcmfmac` | CS4208（woofer 未解决） | deep | [models/macbookpro12-1](models/macbookpro12-1/README.md) |
| `MacBookAir7,2` | 2015/2017 | CachyOS | `broadcom-wl` | CS4208（主线即可） | deep（8h36m 掉 2.45%） | [models/macbookair7-2](models/macbookair7-2/README.md) |
| `MacBook9,1`（12"） | 2016 | CachyOS | `brcmfmac` | CS4208 | s2idle（5h55m 通过） | [models/macbook9-1](models/macbook9-1/README.md) |
| `MacBookPro13,2` | 2016 | CachyOS | `brcmfmac` | CS8409 | s2idle | [models/macbookpro13-2](models/macbookpro13-2/README.md) |
| `MacBook10,1`（12"） | 2017 | CachyOS | `brcmfmac` | CS4208 | s2idle + 禁 NVMe D3cold | [models/macbook10-1](models/macbook10-1/README.md) |
| `MacBookPro14,1` | 2017 | CachyOS | `brcmfmac` | CS8409 | s2idle | [models/macbookpro14-1](models/macbookpro14-1/README.md) |
| `MacBookAir8,2`（**T2**） | 2019 | CachyOS | `brcmfmac`（固件须自取） | T2（不是 CS8409） | s2idle（部分可用） | [models/macbookair8-2](models/macbookair8-2/README.md) |

状态一律以各档案里的 `verify.sh` 结果与"待物理验收"清单为准——表格是索引，不是承诺。

## 目录结构

```text
.
├── README.md · NON-FREE.md · PRIVACY.md · MAINTAINING.md · LICENSE
├── tricks/                    ★ 按症状组织的修复配方（先查这里）
├── models/<slug>/             逐机型档案
│   ├── model.conf             元数据（脚本据此装驱动 / verify.sh 据此断言）
│   ├── README.md  hardware.md  compatibility.md
│   ├── config/                仅该机型的配置（按系统目录名，bootstrap 照搬）
│   ├── firmware/              manifest.tsv + 结论 + 补丁（无固件本体）
│   ├── hardware/              summary.md + 实测日志（无原始采集）
│   └── distros/debian/        Debian 路径的机型记录与配置
├── docs/                      通用流程（安装、post-install、固件方法、桌面、T2、专有层做法…）
│   ├── debian/                Debian 13 路径的 39 篇记录
│   └── guide-en/              英文 PDF 用户指南（可离线交付给异地用户）
├── configs/                   通用层配置 + Arch/CachyOS 侧
│   └── debian/                Debian 侧对应物（同名文件即发行版差异点）
├── scripts/
│   ├── lib/model.sh           DMI → slug 的机型识别
│   ├── macos/                 macOS 侧只读采集与全量固件备份
│   ├── cachyos/               装机后配置（bootstrap / verify / 各硬件修复）
│   ├── debian/                Debian 装机后配置
│   ├── new-model.sh  check-model.sh  fetch-cache.sh  capture-*.sh
├── patches/                   上游代码补丁（vala-panel-appmenu 等）
├── apps/macos-collector/      目标机本地跑的只读采集 App（Objective-C 源码）
└── cache/                     只有清单与校验和，没有载荷
```

## 两条发行版路径怎么选（实测结论）

| 机器年代 | 选 | 为什么 |
|---|---|---|
| 2008–2012（2–4 GB 内存、无 Retina 或早期 Retina） | **Debian 13 + XFCE** | CachyOS 的现代栈在这些机器上是负担；XFCE 能保留经典 macOS 式桌面。对比结论见 [`docs/debian/README.md`](docs/debian/README.md) |
| 2015–2017 非 T2 | **CachyOS + Pantheon** | 需要较新内核（applespi、cs420x、brcmfmac 修复）与 systemd 侧新特性 |
| 2018+ T2 | CachyOS，但**按 T2 单独走** | 引导、固件、Wi-Fi/音频/摄像头路径全都不一样，见 [`docs/17-t2.md`](docs/17-t2.md)；本仓库不重造 t2linux 的轮子 |

## 常见"这是什么坑"直达

- 唤醒后假死 / Btrfs 报错 → [sleep-nvme-d3cold](tricks/sleep-nvme-d3cold.md)
- 扬声器没声但耳机正常 → [audio-cs4208-internal-speaker](tricks/audio-cs4208-internal-speaker.md)
- 键盘+触控板全灭、刷 `SPI transfer timed out` → [input-keyboard-applespi-nodma](tricks/input-keyboard-applespi-nodma.md)
- 5 GHz 149 信道扫不到 → [wifi-5ghz-channel-149-bcm4350](tricks/wifi-5ghz-channel-149-bcm4350.md)
- 蓝牙 `hci0` 随机消失 → [bt-hci-bcm-init-timeout](tricks/bt-hci-bcm-init-timeout.md) / [bt-apple-usb-warm-reboot](tricks/bt-apple-usb-warm-reboot.md)
- 摄像头无设备/全黑 → [camera-facetimehd-bcm1570](tricks/camera-facetimehd-bcm1570.md)
- T2 机型没网 → [wifi-t2-firmware-from-macos](tricks/wifi-t2-firmware-from-macos.md)
- 全部索引 → [tricks/README.md](tricks/README.md)

## 加一款机型

```bash
./scripts/new-model.sh "MacBookPro15,1" "MacBook Pro (15-inch, 2018)"
# 采集 → 取全量固件 → 填 model.conf → 写 compatibility.md → 自检
./scripts/check-model.sh macbookpro15-1 --all
```

流程与硬规则见 [`models/README.md`](models/README.md) 与 [`MAINTAINING.md`](MAINTAINING.md)。
提 PR 前请跑 [MAINTAINING.md 第 7 节](MAINTAINING.md) 的发布前门禁（隐私特征串必须 0 命中）。

## 免责

这些是**在特定批次、特定内核、特定现场**得到的经验。照抄配置可能弄坏你的机器，
尤其是引导、分区、DSDT/udev 电源规则。动手前请先备份，并理解每条命令在做什么。
固件与驱动的合法性由你自己负责——本仓库只写"怎么从你拥有的设备里取"。

## 许可

代码、脚本、补丁、配置与文档以 **MIT** 发布（[LICENSE](LICENSE)）。
许可不覆盖任何第三方内容：Apple 固件、微软字体/游戏资产、上游 GPL/OFL 组件各自遵循其条款。
