# MacBookAir3,1 — MacBook Air (11-inch, Late 2010)

> 机型库第 1 号。硬件与全量固件已于 2026-12-11 采集完成；**Debian 13 XFCE 已于同日安装**，
> 桌面已点亮（1366×768），黑屏问题已修复。标「待实测」的项仍需逐项验证。

## 速览

| 项 | 值 |
|---|---|
| 机型标识 | `MacBookAir3,1` |
| 上市 | Late 2010，11.6 英寸 |
| CPU | Intel Core 2 Duo **U9400 @ 1.40 GHz**（2 核 / 3 MB L2 / 800 MHz FSB） |
| 内存 | **2 GB**（板载，最大 4 GB，不可升级） |
| GPU | NVIDIA GeForce 320M（MCP89），256 MB 共享显存，`10de:08a2` |
| 屏幕 | 1366×768，11.6 英寸 |
| 存储 | 128 GB SATA SSD（APPLE SSD SM128C） |
| Wi-Fi | Broadcom **BCM43224**，`14e4:4353`，802.11 a/b/g/n（5 GHz 可用） |
| 蓝牙 | Broadcom **BCM2070**，USB `05ac:821b` |
| 音频 | Cirrus Logic **CS4206**（HDA `1013:4206`，layout-id 99） |
| 摄像头 | FaceTime Camera，USB `05ac:850a`，UVC |
| 键盘/触控板 | Apple Internal Keyboard / Trackpad，USB `05ac:0242` |
| 电池 | SMP bq20z451，4788 / 5000 mAh，**1 循环**（2022 年更换件） |
| 固件 | Boot ROM `MBA31.0061.B01`，SMC `1.67f4` |
| 原系统 | OS X **10.8.5**（12F45）；该机型最高 10.13（保留，未动） |
| 现系统 | **Debian 13 (trixie)**，kernel 6.12.117+deb13-amd64，XFCE 4.20 |
| 引导 | 64-bit EFI；Apple ESP 200 MB（保留）+ Debian ESP 512 MB（sda4）；无 Thunderbolt |

## 这台机器的五个关键结论

1. **Wi-Fi 走 `brcmsmac`，不是 `brcmfmac`/`b43`。**
   `14e4:4353` 是 BCM43224；Linux 侧由 `brcmsmac`（PCIe/bcma）驱动，
   固件 `brcm/bcm43xx-0.fw` + `brcm/bcm43xx_hdr-0.fw` 已在 Debian
   `firmware-brcm80211` 中，**不需要从 macOS 搬 Wi-Fi 固件**。
   这与 2011 MBP 的 BCM4331 完全不同，别套错机型结论。

2. **音频 quirk 是 `model=mbp55`，不是 `mbp8`。**
   内核 `cs420x` quirk 表明确写着
   `10de:0d94 "MacBookAir 3,1(2)" -> CS420X_MBP55`。
   已放在 [`config/modprobe.d/50-macbookair3-1-audio.conf`](distros/debian/config/modprobe.d/50-macbookair3-1-audio.conf)。

3. **摄像头是 USB UVC（`05ac:850a`），走 `uvcvideo`。**
   不是 BCM1570/FaceTime HD PCIe，**不要装 `facetimehd`**。

4. **蓝牙是 USB BCM2070（`05ac:821b`），走 `btusb`。**
   不需要 `8250_dw` / `hci_uart`，也不需要 `.hcd` 固件。

5. **GPU 是 NVIDIA 320M（MCP89），走 `nouveau`，但必须关加速。**
   开 glamor/3D 时，`gst-plugin-scan` 会触发 GR trap（`VRAM_LIMIT`），表现为
   **背光亮、屏幕全黑**。已通过 `nouveau.noaccel=1` + Xorg `AccelMethod none`
   修复；2D 用软件渲染，3D/WebGL/VA-API 不可用。**2 GB 内存是这台机器最大的瓶颈**，
   比 CPU/GPU 更影响日常上网体验。

## 首次装机结果（2026-12-11）

| 项 | 结果 |
|---|---|
| 系统 | Debian 13 (trixie)，kernel 6.12.117+deb13-amd64，XFCE 4.20 |
| 分区 | p1 Apple ESP 200MB（保留） / p2 macOS 37.6GB / p3 Recovery 620MB / **p4 Debian ESP 512MB** / p5 ext4 68.4GB `/` / p6 swap 5.7GB |
| 桌面 | 1366×768，XFCE 面板可见；`nv_backlight` 可调（0–100） |
| GPU | `nouveau.noaccel=1` + `AccelMethod none`；`glamor disabled`；启动后无 GR trap |
| Wi-Fi | `brcmsmac`；当前 5G `Home_5G` 已连；2.4G `Home` 也可见；两者 priority 0，无强制频段 |
| 音频 | CS4206 + `model=mbp55`；用户确认扬声器/耳机/麦克风正常 |
| 电池 | 93%，健康 95.76%，1 循环；AC 充电中 |
| 电源/风扇 | TLP 1.8.0（AC performance / BAT schedutil）；mbpfan 2.4.0（58/74/86）；轻载风机 ~1994 RPM，Core 65/66 °C |
| 内存 | zram **1.3 GB**（75%，lz4，prio 100）；swappiness 100；page-cluster 0；earlyoom 5%/2.5% |
| 软件源 | **USTC**：trixie + updates + security + backports，`main non-free-firmware` |
| 桌面 | legacy-fruit-shell：EasySur-Light / WhiteSur-light / Fruit Plank / Podium / fcitx5 pinyin；顶部面板、全局菜单、壁纸目录已配置 |
| 摄像头 | guvcview 2.2.1 + v4l-utils；v4l2 抓帧、guvcview 预览 PASS |
| 蓝牙 | Blueman 2.4.4 + applet/manager 已运行；扫描正常；尚未配对 |
| 待测 | 蓝牙实际配对、S3 睡眠 |
| 键盘/触控板 | tap-to-click 已开；F3/F4 由 xbindkeys，CapsLock 组合/F9-F11/左 Command 由 keyd；详见 `docs/06` |
| 窗口行为 | 对齐 Mint XFCE：tile/snap 开、`wrap_windows=false`、双击最大化；详见 `docs/08` |
| 键盘背光 | WONTFIX：`applesmc kbd=0`，无 `smc::kbd_backlight` |

> 黑屏原因：nouveau 的 glamor/3D 在 MCP89 上初始化失败（缺 `nouveau/nvaf_fuc084` 固件，
> `gst-plugin-scan` 触发 `PGRAPH` trap / `VRAM_LIMIT`），X 仍在渲染锁屏但扫描输出是黑的。
> 关掉 3D（内核 `nouveau.noaccel=1`）和 glamor（Xorg `AccelMethod none`）后恢复。

## 目录

```text
models/macbookair3-1/
├── model.conf                 # 机型元数据（shell 可 source）
├── README.md                  # 本文件
├── hardware.md                # 逐部件实测 + Linux 对应
├── compatibility.md           # 兼容性矩阵、坑、装机实录、验收清单
├── config/
│   ├── modprobe.d/50-macbookair3-1-audio.conf
│   ├── tlp.d/50-macbookair3-1.conf
│   ├── sysctl.d/99-macbookair3-1-memory.conf
│   ├── mbpfan.conf
│   └── X11/xorg.conf.d/20-nouveau-noaccel.conf
├── firmware/
│   ├── manifest.tsv           # 固件逐项结论（从全量转储复制）
│   ├── README.md              # 固件结论（Linux 要不要、能不能用）
│   └── macos-only/            # 全量转储（Apple 版权，.gitignore；仅本机）
└── hardware/
    ├── summary.md             # collect.sh 摘要
    └── raw/                   # 原始采集（含序列号，.gitignore）
```

## 关键文件

- 固件全量转储：`firmware/macos-only/`（约 79 MB，53 MB tar.gz，`SHA256SUMS` 已校验）
- 固件结论：[`firmware/README.md`](firmware/README.md)
- 兼容性与装机预判：[`compatibility.md`](compatibility.md)
- 采集脚本：`scripts/macos/collect.sh`、`scripts/macos/dump-all-firmware-legacy.sh`

## 当前状态与下一步

- [x] 机型识别、硬件采集、全量固件转储、校验
- [x] 第一版 `model.conf`、音频 quirk、兼容性档案
- [x] Debian 13 XFCE 真机安装（双系统，Apple ESP 未动）
- [x] 桌面点亮：`nouveau.noaccel=1` + Xorg `AccelMethod none`；1366×768；背光可调
- [x] Wi-Fi：5G `Home_5G` 当前已连；2.4G 可见；两者 priority 0；本轮 2.4G 优先设置已撤销
- [x] CS4206 已枚举；电池 93% / 健康 95.76% / 1 循环
- [x] 安装并调优 `mbpfan`、`tlp`、`zram-tools`、`earlyoom`；zram 1.3 GB；Wi-Fi 省电关闭
- [x] USTC 源固化为全仓默认（`configs/apt/` + `scripts/debian/use-ustc-mirrors.sh`）
- [x] 声音：用户确认扬声器/耳机/麦克风正常
- [x] 键盘背光：WONTFIX（Linux 下无 LED 接口）
- [x] tap-to-click：已启用并写入 Xorg 配置
- [x] 键盘映射：F3/F4（xbindkeys），CapsLock/F9-F11/左 Command（keyd）
- [x] 摄像头：guvcview + v4l2 抓帧 PASS
- [x] 蓝牙：Blueman 安装并运行；扫描到设备；实际配对待设备
- [ ] S3 睡眠实测
- [ ] 蓝牙实际配对、S3 睡眠后回填 `compatibility.md`
