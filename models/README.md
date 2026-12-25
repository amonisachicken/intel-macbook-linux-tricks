# 机型库

一台机器一个目录，目录名 = DMI `product_name` 的 slug：

```text
MacBookAir3,1  ->  macbookair3-1
MacBookPro8,1  ->  macbookpro8-1
```

## 必备文件

```text
models/<slug>/
├── model.conf          # 机型元数据（shell 可 source）
├── README.md           # 速览
├── hardware.md         # 逐部件实测 + Linux 对应
├── compatibility.md    # 兼容性矩阵、坑、验收清单
├── config/             # 该机型的发行版主路径配置（按系统目录名，bootstrap 照搬）
├── firmware/           # manifest.tsv + README.md + wifi-map.tsv + 补丁（无固件本体）
├── hardware/           # summary.md + facts.json + 实测日志（无原始采集）
└── distros/debian/     # 另一条发行版路径：记录 + config/（CachyOS 脚本不会读它）
```

## 一台机器两条发行版路径

`macbookair4-2` 与 `macbookair5-1` 都先在 Debian 13 + XFCE 上跑通、后来又装了
CachyOS + Pantheon（同一台实物，盘上保留 macOS + Debian）。规则：

- **机型根目录 = 当前主路径**（这两台是 CachyOS 记录），结论互相引用的地方写清是哪条路径；
- 另一条路径的档案与机型配置整体放在 `distros/debian/` 下，不与主路径混写；
- 只在 Debian 上验证过的结论（例如 `xbindkeys` 键位、X11 `xorg.conf.d` 触控板选项、
  ALC885 `model=mb5`）**必须**留在 `distros/debian/`，不要提升到根目录。

Debian 侧 4 台机型的完整记录见 [`../docs/debian/README.md`](../docs/debian/README.md)。

## `model.conf` 约定

- 值用双引号；可被 bash `source`。
- 不放序列号、UUID、密码、Wi-Fi PSK。
- `MODEL_SLUG` 必须与目录名一致。
- `AUDIO_DRIVER=""` 表示“内核原生，不需要第三方驱动”；不要写成 `none`。
- `T2` 只对 2018+ 有意义；老机型写 `"no"`，后续用 `GENERATION` / `EFI_BITS` 表达世代。
- `OPTICAL="yes"` 的机型目标用户默认加入 `cdrom` 组（`scripts/debian/ensure-cdrom-group.sh`）；
  无内置光驱机型写 `"no"`。当前 MacBookPro5,1 为 `yes`（SuperDrive），三台 Air 为 `no`。

当前使用的字段（v2）：

```text
# 身份
SCHEMA_VERSION MODEL_ID MODEL_SLUG MODEL_NAME MODEL_YEAR GENERATION T2 EFI_BITS

# 计算/显示
CPU RAM RAM_MAX GPU GPU_PCI GPU_DRIVER GPU_SWITCH DISPLAY
KEYBOARD TRACKPAD BACKLIGHT KBD_BACKLIGHT

# 无线
WIFI_PCI WIFI_CHIP WIFI_DRIVER WIFI_FIRMWARE WIFI_NOTE
BT_CHIP BT_TRANSPORT BT_USB_ID BT_NOTE

# 音频/摄像头
AUDIO_CODEC AUDIO_DRIVER AUDIO_MODEL AUDIO_LAYOUT AUDIO_NOTE
CAMERA_PCI CAMERA_ID CAMERA_BUS CAMERA_DRIVER CAMERA_NOTE

# 电源/存储/固件
SLEEP_MODE SLEEP_HOOKS SLEEP_NOTE
FAN_DRIVER FAN_NOTE
STORAGE OPTICAL MACOS_INSTALLED MACOS_MAX BOOT_ROM SMC_VERSION
KERNEL_CMDLINE PARTITION_NOTE
```

## `config/` 映射

`config/` 下的子目录按系统目录名放置，后续 `bootstrap` 会照搬：

| 本仓库 | 安装到 |
|---|---|
| `config/modules-load.d/` | `/etc/modules-load.d/` |
| `config/modprobe.d/` | `/etc/modprobe.d/` |
| `config/sysctl.d/` | `/etc/sysctl.d/` |
| `config/keyd/` | `/etc/keyd/` |
| `config/NetworkManager/` | `/etc/NetworkManager/conf.d/` |
| `config/tlp.d/` | `/etc/tlp.d/` |
| `config/udev.rules/` | `/etc/udev/rules.d/` |
| `config/X11/xorg.conf.d/` | `/etc/X11/xorg.conf.d/` |
| `config/mbpfan.conf` | `/etc/mbpfan.conf` |
| `config/systemd/` | `/etc/systemd/system/`（单元与 drop-in 按原名） |
| `config/lightdm/`、`config/logind/` | `/etc/lightdm/`、`/etc/systemd/logind.conf.d/` |

Debian 机型的对应目录在 `distros/debian/config/`，映射规则相同，但由
`scripts/debian/` 下的独立脚本手工施加（本仓库没有统一的 Debian bootstrap）。

跨机型通用的配置放仓库根的 `configs/`，不要放机型目录。

## 固件与证据

- `firmware/manifest.tsv`：逐组件 `ref` / `missing` / `none` + SHA256 + 结论。
- `firmware/README.md`：人读结论，“Linux 要不要、能不能用、怎么用”。
- `firmware/wifi-map.tsv`：macOS 里的固件文件 → Linux 需要的文件名（T2 机型必备）。
- `firmware/MACOS-ONLY.md`：全量转储的**做法与清单结论**；转储本体（`macos-only/`）是
  Apple 版权，只在本地，被 `.gitignore` 排除，见 [../NON-FREE.md](../NON-FREE.md)。
- `hardware/raw/`：原始采集（`ioreg`/`dmidecode`/`ifconfig`），可能含序列号与真实 MAC，
  同样只在本机；发布的是脱敏后的 `summary.md` 与 `facts.json`，
  改写口径见 [../PRIVACY.md](../PRIVACY.md)。

## 新建机型

1. 在 macOS 上跑 `scripts/macos/collect.sh` 和
   `scripts/macos/dump-all-firmware-legacy.sh --all-kexts`（全量取回，含无关/
   在 Linux 上不可用的固件容器）；只想要已知容器时可去掉 `--all-kexts`。
2. 复制 `models/macbookair3-1/` 的结构，改 `model.conf`。
3. 按 `compatibility.md` 的模板写预判；装完 Linux 后逐项回填 PASS/WONTFIX。
4. `scripts/check-model.sh` 做 0-error 校验（含敏感字段拦截）：

```bash
./scripts/check-model.sh <slug>        # 单机型
./scripts/check-model.sh --all         # 全部
./scripts/check-model.sh --all --json  # CI 用
```
