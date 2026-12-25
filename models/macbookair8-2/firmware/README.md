# MacBookAir8,2 固件结论

> 采集：2026-12-13，macOS 14.8.8 (23J620)，Boot ROM `2103.160.2.0.0`，T2/iBridge `23P6068`。
> 选择性排查：`scripts/macos/extract-firmware.sh`；全量备份：`scripts/macos/dump-all-firmware.sh`（T2 分支）。
> 本目录里 `macos-only/` 是 190 MB 的全量备份（gitignore，仅本机），下面凡带路径的都是它内部的文件。

## 一句话

**这是本项目第一台"真的必须抄固件"的机器**：Wi-Fi（BCM4355）要的 4 个文件在 `linux-firmware`
里没有 apple 变体，只能从 macOS 的 `/usr/share/firmware/wifi/` 取；其余部件（蓝牙/摄像头/音频/键盘触控板）
要么走 T2 的 BCE，要么用芯片 ROM，**不要**从 macOS 抄。

## 结论表

| 部件 | Linux 结论 | 处理 |
|---|---|---|
| Wi-Fi BCM4355（`14e4:43dc`） | ❗ **必须从 macOS 取** | `brcmfmac4355c1-pcie.apple,hawaii.{bin,clm_blob,txcap_blob}` + `hawaii-YSBC-u-4.3.txt`，改名规则见 `wifi-map.tsv` |
| 蓝牙 BCM4355（UART） | ✅ 不需要固件 | 芯片内置 ROM；t2linux 的 `firmware.sh` 明确跳过这类 "older (UART) chips"；**不要**把 `.hex` 转 `.hcd` |
| 摄像头 FaceTime HD | ✅ 不需要固件 | T2 以 UVC 暴露（`05ac:8514`），`uvcvideo` 开箱；**不要装 facetimehd** |
| 音频（T2 音频子系统） | ✅ 无 codec 固件 | 音频经 BCE 暴露；Linux 侧靠 `t2bce` 音频栈 + `apple-t2-audio-config` / `t2-better-audio` 的机型布局 |
| 键盘 / 触控板 / Touch ID | ✅ 不需要固件 | 全部是 T2 的虚拟 USB 设备，靠 `t2bce`；`applespi` 不适用 |
| 风扇 | ✅ 不需要固件 | 由 SMC/T2 管；用 `t2fanrd`，不是 mbpfan |
| SSD（APPLE SSD AP0256N） | 备份 | 控制器固件在 `standalone/t302/`（ANS2 on-flash 镜像，按 NAND 型号分 `.pak`） |
| 雷电控制器 | 备份 | 更新载荷在 ESP `efi/APPLE/UPDATERS/MULTIUPDATER/…-C1_47.5-R0.bin`（本机 TB 固件 47.5） |
| EFI / SMC | 不需要 | 更新胶囊 `efi/Firmware.scap`；Linux 不加载、不能刷 |
| T2 bridgeOS | **不可得** | 23P6068 不在磁盘上；只能靠 macOS 更新或 Apple Configurator DFU |

## 目录

```
firmware/
├── manifest.tsv                  Linux 视角逐组件结论
├── wifi-map.tsv                  macOS 固件 → Linux 文件名的实测对照（含 sha256）
├── README.md                     本文件
├── MACOS-ONLY.md                 全量备份说明（190 MB）
└── macos-only/                   全量备份（gitignore，仅本机）
    ├── efi/                      Firmware.scap + EFI/APPLE（UPDATERS/LOG/CACHES）
    ├── share-firmware/           /usr/share/firmware 整棵：wifi/ bluetooth/ multitouch/ wpan/ isp/ hidfw/
    ├── standalone/               /usr/standalone/firmware 整棵：t302/ S4E/ SLAM/ PFX/ MCDP29XX/ FUD/ nfrestore/ iBridge1_1…
    ├── kexts/                    剩下能拿到的 kext 资源（Sonoma 已基本收进 KernelCollections）
    ├── t2/requested-files.txt    ioreg 里芯片实际请求的 4 个文件名
    ├── info/                     硬件/驱动快照（含 efi-space.txt、df.txt）
    ├── manifest.tsv              全量清单（33 行组件结论）
    └── SHA256SUMS                968 个文件的哈希
```

## Wi-Fi 改名表（本机实测）

本机 `ioreg` 的请求是：

```
Firmware=hawaii.trx  TxCap=hawaii-X2.txcb  Regulatory=hawaii-X2.clmb  NVRAM=P-hawaii-X2_M-YSBC_V-u__m-4.3.txt
```

按 t2linux `firmware.sh` 的改名逻辑（已用它的 renamer 实跑验证）得到：

| Linux 文件名 | 大小 | SHA256 |
|---|---|---|
| `brcmfmac4355c1-pcie.apple,hawaii.bin` | 735,337 | `396d62da…49dee` |
| `brcmfmac4355c1-pcie.apple,hawaii.clm_blob` | 14,241 | `bff2235a…1ad8f` |
| `brcmfmac4355c1-pcie.apple,hawaii.txcap_blob` | 607 | `9d2fd012…4118a` |
| `brcmfmac4355c1-pcie.apple,hawaii-YSBC-u-4.3.txt` | 5,120 | `45f9bc99…923ae` |

完整对照（含另外 3 个候选 NVRAM 与源文件路径）见 [`wifi-map.tsv`](wifi-map.tsv)。

部署（装完 Linux 后，或用 U 盘/EFI 分区中转）：

```bash
# 仓库自带脚本：读本目录的 wifi-map.tsv，apple 变体 + 裸名两套都装，然后重载 brcmfmac
sudo ./scripts/cachyos/install-t2-wifi-firmware.sh --model macbookair8-2
# 手工等价做法：
sudo install -m 644 brcmfmac4355c1-pcie.apple,hawaii* /lib/firmware/brcm/
sudo install -m 644 hawaii.trx /lib/firmware/brcm/brcmfmac4355c1-pcie.bin
sudo modprobe -r brcmfmac_wcc; sudo modprobe -r brcmfmac; sudo modprobe brcmfmac
journalctl -k --grep=brcmfmac | tail
```

> **实测修正（2026-12-13，CachyOS 7.3.8/brcmfmac）**：本机驱动请求的是**裸名**
> `brcm/brcmfmac4355c1-pcie.bin`（dmesg 只有这一条 `Direct firmware load ... failed`），
> 并不会请求 `apple,hawaii…` 变体。只装 apple 名仍然起不来；**两套都装**后 dmesg 出现
> `Firmware: BCM4355/12 wl0: … 9.30.503.0.32.5.87`，5 GHz 实测 5745 MHz / -39 dBm /
> 单流 315 Mbit/s（见 `../compatibility.md` §7）。

期望日志里出现 `Firmware: BCM4355/… wl0: …` 而不是 `Direct firmware load for brcm/… failed`。
**不要用 macOS 的驱动替换 linux-firmware 的 `brcmfmac4355-pcie.bin`**：那是另一套（非 apple 变体）。

## 关键提醒

1. **NVRAM 含本机 MAC**：`P-hawaii-X2_M-YSBC_V-u__m-4.3.txt` 里的 `macaddr=` 是本机 Wi-Fi MAC；
   它已在 `.gitignore` 覆盖的 `macos-only/` 里，不要整份提交到公开仓库（`wifi-map.tsv` 只放哈希）。
2. **`.clm_blob` 不能少**：只给 `.bin` 时能枚举网卡但监管域回退，5G/信道/功率都会异常。
3. **wpa_supplicant 2.11 的坑**：Arch/CachyOS 上 broadcom 芯片加 `brcmfmac.feature_disable=0x82000`
   或改用 `iwd`；本仓库在 `config/modprobe.d/90-brcmfmac-apple.conf` 里已经放好。
4. **Sonoma 的 kext 大多只剩 Info.plist**：`/System/Library/Extensions/IO80211Family.kext` 只有
   `Info.plist`，实体在 `SystemKernelExtensions.kc`（425 MB，非固件，未备份）。
5. **版权**：`macos-only/` 全是 Apple 版权固件/驱动，仅本机备份，不要再分发；
   `models/*/firmware/macos-only/` 已在 `.gitignore` 里。

## 与非 T2 机型的固件差异

| 项目 | Air8,2（T2） | 13,2（T1） | 14,1 / 10,1（非 T1/T2） |
|---|---|---|---|
| Wi-Fi 固件 | **macOS 的 apple 变体（4 个文件）** | linux-firmware + 板级 NVRAM | linux-firmware 开箱 |
| 蓝牙 | UART + ROM，无固件 | UART + ROM，无固件 | UART + ROM，无固件 |
| 摄像头 | T2 UVC，无固件 | iBridge UVC，无固件 | BCM1570 + `facetimehd` 固件 |
| 音频 | T2/BCE，无 codec 固件 | CS8409，无固件 | CS8409 / CS4208，无固件 |
| 键盘触控板 | `t2bce` 虚拟 USB | `applespi` + iBridge | `applespi` |
| 全量备份 | 190 MB（`share-firmware` + `standalone` 两大块） | 152 MB（含 61 MB iBridge） | 26 MB / 仅 bt-hex + facetimehd |
