# 新机型 Checklist

> 目标：让一款新 Intel Mac 的目录达到「可复现」标准。
> 最后一步用 `./scripts/check-model.sh <slug>` 自动核对，必须 **0 error**。

## 0. 先确认世代

- [ ] 确认是不是 T2（2018+ 的 `MacBookPro15,x+`、`MacBookAir8,x+`、`Macmini8,x+`、`iMac19,x+` 都是 T2）
      —— **T2 现在也支持**，但走的是另一条路，见 §0b
- [ ] `ssh` 能登录目标 Mac，且系统能跑 `system_profiler`
- [ ] 记录 Vulkan 能力：老 Intel 核显（如 HD 4000）支持不完整时，在 `model.conf` 用
      `WINE_GAMES` 排除 `fruitninja`（水果忍者需要 DXVK/Vulkan），其余 Wine 游戏照常

判断 T2（别只看机型名，`ioreg -l | grep AppleT2` 在 macOS 12+ 已经搜不到）：

```bash
system_profiler SPiBridgeDataType | grep -i "Apple T2"      # 有输出 = T2
ioreg -r -c IOPCIDevice -l -w0 | grep -q "pci106b,180[123]" # T2 的 PCI 桥
```

### 0b. 如果是 T2

先读 [`docs/17-t2.md`](../../docs/17-t2.md)，然后：

- [ ] 内核/引导走 t2linux 或 CachyOS 的 T2 路径，**不是**本项目的 applespi/Limine 路线
- [ ] 固件用 `dump-all-firmware.sh`（T2 分支）：`/usr/share/firmware` + `/usr/standalone/firmware` 两棵整树
- [ ] Wi-Fi 固件按 `ioreg RequestedFiles` 展开成 `brcmfmac<chip><rev>-pcie.apple,…`，产物写进 `firmware/wifi-map.tsv`
- [ ] `AUDIO_DRIVER=""`（T2 音频走 t2bce）、`FAN_DRIVER=""`（用 t2fanrd）、`SLEEP_HOOKS="0"`、`SLEEP_MODE=""`
- [ ] `models/<slug>/config/` 只放 T2 也成立的东西（如 `modprobe.d/` 的 brcmfmac 参数）；
      不要放 `modules-load.d/` 的 `8250_dw`——T2 的蓝牙不走那条路
- [ ] `verify.sh` 的 T2 分支尚未实现（会误报 applespi/8250_dw/mbpfan），验收时人工核对 `compatibility.md` §4

### 0c. 如果是老系统（macOS 10.10 及更早，例如 10.8.5）

- [ ] 先确认 **没有** `/usr/share/firmware`、`/usr/standalone/firmware`（老布局；不是采集失败）
- [ ] 全量备份用 `scripts/macos/dump-all-firmware-legacy.sh --all-kexts`：
      Wi-Fi/蓝牙固件往往内嵌在 `/System/Library/Extensions` 的 kext 里，EFI/SMC 在
      `/usr/standalone/i386` 与 ESP 的 `EFI/APPLE/...`
- [ ] 老机型的 Wi-Fi 不要默认按 2016+ 的 BCM4350/4360 处理：例如 2012 11" Air 是
      BCM43224（`14e4:4353`，走 `brcmsmac`），不需要从 macOS 抄固件
- [ ] macOS 的蓝牙 `.dfu` 不是 Linux `.hcd`；`.hex` 也不要硬转
- [ ] 机器档案用 `models/macbookair5-1/` 作参考；通用研究副本放
      `firmware/unassigned/macos-<版本>/`

## 1. 开目录

```bash
./scripts/new-model.sh "MacBookPro14,1" "MacBook Pro (13-inch, 2017)"
```

- [ ] `models/<slug>/` 已生成，`MODEL_ID`/`MODEL_SLUG`/`MODEL_NAME` 已填
- [ ] 自动生成的 `NEXT-STEPS.md` 留在手边

## 2. 采集硬件

```bash
ssh apple@<host> "bash -s -- /tmp/mac-hw" < scripts/macos/collect.sh
scp -r apple@<host>:/tmp/mac-hw.tar.gz models/<slug>/hardware/
```

- [ ] `hardware/summary.md` 存在
- [ ] `hardware.md` 写清 CPU/GPU/屏幕/存储/Wi-Fi/蓝牙/音频/摄像头/电池
- [ ] 记录每个部件对 Linux 的影响（驱动、已知坑）

## 3. 排查固件

```bash
# 选择性排查（回答"Linux 需不需要"）
ssh apple@<host> "bash -s -- /tmp/mac-fw" < scripts/macos/extract-firmware.sh
scp -r apple@<host>:/tmp/mac-fw.tar.gz models/<slug>/firmware/
# T2 机型额外必做：全量提取（Wi-Fi/BT 固件只能从 macOS 取）
scp scripts/macos/dump-all-firmware.sh <host>:/tmp/
ssh -t <host> "sudo bash /tmp/dump-all-firmware.sh /tmp/mac-all-fw"
scp <host>:/tmp/mac-all-fw.tar.gz .
```

- [ ] `firmware/manifest.tsv` 存在
- [ ] `firmware/README.md` 写清"需要/不需要/不可得"及理由
- [ ] 若需要摄像头固件，已用 `scripts/fetch-facetimehd-firmware.sh` 校验哈希
- [ ] 若用户要求"所有固件都提取"：用 `scripts/macos/dump-all-firmware.sh` 做全量备份

## 4. 填 `model.conf`

| 字段 | 必填 | 说明 | 示例 |
|---|---|---|---|
| `MODEL_ID` | ✅ | DMI `product_name` | `MacBookPro14,1` |
| `MODEL_SLUG` | ✅ | 目录名，由 ID 推导 | `macbookpro14-1` |
| `MODEL_NAME` | ✅ | 人类可读名 | `MacBook Pro (13-inch, 2017)` |
| `T2` | ✅ | `yes`/`no`，脚本会校验世代 | `no` |
| `WIFI_PCI` | ✅ | `vvvv:dddd` 或 `none` | `14e4:43a3` |
| `BT_CHIP` | ✅ | 蓝牙芯片 | `BCM4350C0` |
| `AUDIO_CODEC` | ✅ | HDA codec | `CS8409` |
| `CAMERA_PCI` | ✅ | `vvvv:dddd` 或 `none` | `14e4:1570` |
| `MODEL_YEAR` | 建议 | 4 位年份 | `2017` |
| `CPU` / `GPU` / `DISPLAY` / `KEYBOARD` | 建议 | 速览信息 | `Intel Core i5-7360U` |
| `WIFI_DRIVER` | 建议 | 内核驱动名 | `brcmfmac` |
| `WIFI_FIRMWARE` | 建议 | 需要的固件文件名 | `brcmfmac4350c2-pcie.bin` |
| `BT_TRANSPORT` | 建议 | `uart`/`usb`/`none` | `uart` |
| `BT_DRIVER` | 视情况 | MacBook12/BCM4350C0 需 out-of-tree hci_uart 时填 `macbook12-bluetooth-driver` | `macbook12-bluetooth-driver` |
| `BT_REBUILD_HOOK` | 视情况 | 使用 `BT_DRIVER` 时设为 `yes`（默认）自动安装内核更新 hook | `yes` |
| `AUDIO_DRIVER` | 视情况 | **留空 = 内核原生**；否则填 AUR 包名 | `snd-hda-macbookpro-dkms-git` |
| `AUDIO_REBUILD_HOOK` | 视情况 | 当前用于 `AUDIO_DRIVER="macbook12-audio-driver"`：设为 `yes`（默认）时内核/headers 升级后自动重建 | `yes` |
| `CAMERA_DRIVER` | 视情况 | 摄像头驱动包名 | `facetimehd-dkms-git` |
| `FAN_DRIVER` | 视情况 | 风扇控制 | `mbpfan` |

注意：
- `AUDIO_DRIVER=""` 表示"不需要第三方驱动"，不要填成 `none`。
- 不要写序列号/UUID/密码，脚本会报错。

## 5. 机型专属配置

只把**这台机器才成立**的东西放 `models/<slug>/config/`：

| 子目录 | 用途 |
|---|---|
| `modules-load.d/` | 蓝牙等必需模块（如 `8250_dw`、`hci_uart`） |
| `modprobe.d/` | 模块参数（如 `options applespi fnmode=2`） |
| `sysctl.d/` | 该机需要的 sysctl |
| `keyd/` | 该机键位（一般不用，通用键位在 `configs/keyd/`） |
| `NetworkManager/` | 网络相关覆盖 |
| `tlp.d/` | 电源策略覆盖 |
| `udev.rules/` | 设备规则 |
| `mbpfan.conf` | 该机风扇曲线 |

- [ ] 通用配置没有误放进机型目录
- [ ] 没有未知子目录（`bootstrap.sh` 不会安装未知目录）

## 6. 写文档

- [ ] `compatibility.md`：兼容性矩阵 + 已知坑 + 修复
- [ ] `README.md`：机型速览、关键点、用法
- [ ] 删除 `NEXT-STEPS.md`

## 7. 自动核对

```bash
./scripts/check-model.sh <slug>
```

- [ ] 0 error
- [ ] warning 逐条确认（能解释的就保留，不能解释的就补）

## 8. 真机验收

装完 CachyOS 后：

```bash
sudo ./scripts/cachyos/verify.sh --model <slug>
```

- [ ] Wi-Fi / 蓝牙 / 音频 / 键盘触控板 / 风扇 / 睡眠 / 摄像头 逐项有结论
- [ ] NTP 已切到国内服务器并同步：`timedatectl show-timesync --property=SystemNTPServers --value`；`bootstrap.sh` 默认做，若用了 `--no-ntp` 需补跑 `configure-ntp.sh`
- [ ] 全局 DNS 已固定为 `180.76.76.76 / 8.8.8.8`：`resolvectl status` 可见，且 `NetworkManager` 为 `dns=none`；若用了 `--no-dns` 需补跑 `configure-dns.sh`
- [ ] 冷启动后确认系统时间没有回到旧日期；若回退，记录 RTC/主板问题
- [ ] `findmnt /tmp` 是磁盘上的 `/var/tmp` bind（不是 tmpfs）；`bootstrap.sh` 默认会做，若被 `--no-tmp-disk` 跳过则补跑 `redirect-tmp.sh`
- [ ] 部署用的 `intel-macbook-linux-tricks` 副本已从目标机删除，不在用户 home 保留（`test ! -e ~/intel-macbook-linux-tricks`）；见 [目标机部署规范](../../docs/debian/README.md)

## 9. 提交

```bash
git add models/<slug>
git commit -m "model: add <MODEL_ID>"
```
