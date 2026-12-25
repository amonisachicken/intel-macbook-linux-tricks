# MacBook9,1 硬件实测

> 数据来源：目标机本地生成的「Intel Mac 机型适配实用工具 1.0.3」采集包
> `MacBook-macbook9-1-20261223-215646`（2026-12-23 21:56，状态 complete，无 warning），
> 以及 2026-12-23 22:06 经 SSH（`owner@192.0.2.105`，`mb-12-04.local`）
> 用 `scripts/macos/collect.sh` 补采的 `hardware/raw/`（已 gitignore）。
> Linux 侧实装与验收结果见 §5（2026-12-24）。

## 1. 机型与系统

| 项目 | 值 |
|---|---|
| 机型标识 | MacBook9,1 |
| 机型名称（系统值） | MacBook |
| macOS | 12.7.6 (21H1320) |
| 架构 | x86_64 |
| T2 / T1 | 否 / 否 |
| CPU | Intel(R) Core(TM) m3-6Y30 CPU @ 0.90 GHz（4 线程） |
| 内存 | 8 GiB（8,589,934,592 字节） |
| GPU | Intel HD Graphics 515 |
| 显示 | 2304 × 1440 Retina |
| Boot ROM / 系统固件 | 529.120.1.0.0 / 529.120.1.0.0 |
| SMC | 2.35f108 |

## 2. 关键部件

| 部件 | 值 | Linux 侧 |
|---|---|---|
| Wi-Fi PCI / 芯片 | 14e4:43a3 / BCM4350C2 | `brcmfmac`，linux-firmware 已有 `brcm/brcmfmac4350c2-pcie.bin`；macOS 不提供 clm_blob，部分 5 GHz 信道可能受限 |
| 蓝牙 | BCM4350 / UART（dw-apb-uart） | 内核/UART 驱动 + 芯片 ROM，不需要 `.hcd` |
| 音频 | CS4208（`0x10134208`），layout-id **101** | 7.x 内核原生 `snd_hda_codec_cs420x`；内置扬声器需 `macbook12-audio-driver` |
| 摄像头 | 14e4:1570 / BCM1570 `facetimehd` | `facetimehd-dkms` + 5.60.0 固件（已采集） |
| 风扇 | 无 | 不装 mbpfan |
| Thunderbolt | 无 | 不装 Thunderbolt hook |

## 3. 固件采集（采集包结论）

- **T2 Wi-Fi**：不适用
- **FaceTime HD**：已采集，`firmware/facetimehd/firmware.bin`，1,417,220 字节，
  SHA256 `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`，
  与项目已验证的 5.60.0 逐字节一致（采集包自检 `known_hash: true`）
- **蓝牙固件**：不需要（不要从 macOS 复制 `.hex/.dfu/.hcd`）
- **Wi-Fi**：不取，linux-firmware 已含
- **音频**：无固件

采集包明确不含 EFI/SMC、NFC、iBridge、SSD 控制器、全量 `/usr/share/firmware`。
按 `AGENTS.md` 第 0 条做的全量 dump 已于 2026-12-23 22:08 完成：**0 个新增固件哈希**，
详见 `firmware/README.md` 与 `firmware/macos-only/macos-12.7.6/README.md`。

## 4. SSH 补采结果（2026-12-23 22:06）

- 主机名：`mb-12-04.local`；用户 `owner`（admin）；macOS 12.7.6 (21H1320)
- 键盘语言：**U.S.**；`IO80211CountryCode` 显示 CN（系统国家码，不是卡内 NVRAM）
- 电池：Cycle Count 31，Condition Normal，Full Charge Capacity 5236 mAh
- 存储：`APPLE SSD AP0256J`，251.0 GB
- 分区（`diskutil list`）：

| 分区 | 大小 | 类型/卷 | 备注 |
|---|---:|---|---|
| `disk0s1` | 314.6 MB | EFI（FAT32） | 只有 `EFI/APPLE/EXTENSIONS/Firmware.scap` 与 `BOOT-1.LOG`；**不要格式化** |
| `disk0s2` | 40.7 GB | Apple APFS 容器 | macOS 12.7.6；可用约 16 GiB |
| `disk0s4` | 210.0 GB | ExFAT，卷名 `CACHY` | **空卷**（约 11.8 MB 元数据），2026-12-23 21:55 创建，疑为预留给 Linux |

- 没有第二块盘、没有已插入的安装 U 盘；当前**没有 Linux 分区/引导项**。
- Wi-Fi 固件（macOS）7.77.111.1，支持信道含 149–165；蓝牙 v134 c5628。
- 采集时正连着 `Home_5G`（**channel 149,80**，RSSI -50，351 Mbps），说明 macOS 侧 149 可用；
  Linux 侧是否可见仍待装机验证。
- 已安装本机 SSH 公钥（`~/.ssh/authorized_keys`，用户 `owner`），部署主机配置了别名 `mac9`；
  仍保留密码登录。
- Apple ESP 只有 314.6 MB，Limine 需要新的 ≥4 GiB FAT32 `/boot`；
  `disk0s4` 是现成可用的 210 GB 空卷，适合切出 `/boot` + 根分区。
- EFI 当前完整镜像 `MB91.fd` 不在 ESP 上（NVRAM 仍引用），取不到；见
  `firmware/macos-only/macos-12.7.6/README.md`。

## 5. Linux 实装与验收（2026-12-24）

- 系统：CachyOS 双系统；`linux-cachyos 7.3.9-1-cachyos` + `linux-cachyos-lts 6.18.68-1-cachyos-lts`；
  Limine 第一启动项；主机名 `owner-macbook`，用户 `owner`；macOS 12.7.6 / APFS 保留。
- 最终分区：`p1` Apple EFI 未动；`p2` macOS APFS；`p3` 4 GiB vfat `/boot`（ESP2）；
  `p4` 191.6 GiB btrfs `/`（`@/@root/@srv/@cache/@tmp/@log/@home`）。
- 硬件实测：
  - Wi-Fi：`brcmfmac` 连接 `Home_5G` 5 GHz **5745 MHz（149）**；本机为 U.S. 键盘但 149 可用，
    与 MacBook10,1 中 U.S. 机器扫不到 149 的现象不同。
  - 蓝牙：BCM4350 UART；`macbook12-bluetooth` 双内核 DKMS；`hci0` 控制器存在，
    `hci_uart` 为 out-of-tree 模块；原厂 hci_bcm 的 baudrate/BCM.hcd 报错已被取代。
  - 音频：CS4208 codec 枚举、`macbook12-audio` 双内核 DKMS、out-of-tree 模块加载；扬声器/耳机/麦克风经用户手动试听正常。
  - 摄像头：`facetimehd 0.7.2` + 5.60.0 固件；848×588 YUYV 抓帧成功；
    suspend/shutdown no-op 补丁已应用；`1675_01XX.dat` 可选校准缺失仅 WARN。
  - 睡眠：`mem_sleep_default=s2idle` + NVMe 路径禁 D3cold；`rtcwake -m mem -s 30` 进入/退出
    s2idle，唤醒后相机/音频/蓝牙/Wi-Fi 均在；btrfs device stats 全 0。合盖长睡
    2026-12-24 04:40:53→10:36:46（5h55m53s，电池、AC=0）通过：电池 98%→91%，
    charge_now 5160000→4801000 µAh（约 359 mAh），PM suspend entry/exit 正常；唤醒后
    verify 无 FAIL（仅可选 camera 校准 WARN）、failed=0，`applespi`/`facetimehd`/`cs420x`/
    `brcmfmac`/`hci_uart`、相机抓帧、Wi-Fi 5745 均恢复。
  - 蓝牙：`hci0` 正常；配对/传输经用户手动验证正常。
  - 键盘/触控板：`applespi`；keyd 已启用；fcitx5 图形桌面输入切换经用户手动验证正常。
- `verify.sh --model macbook9-1`：无 FAIL；唯一 WARN 为 `facetimehd/1675_01XX.dat`。
  Win7/Wine 游戏、字体/壁纸/PWA）见 `README.md` 的实装与验收节。

## 6. 人工验收与仍待项

- 2026-12-24 用户手动验证：扬声器/耳机/麦克风试听、蓝牙配对/传输、fcitx5 图形桌面输入切换均正常。
- 仍待：Wi-Fi 5 GHz 更长时睡眠假死（5h55m 长睡未复现）、蓝牙控制器长时稳定性、电池阈值、
  触控板手势、USB-C 外接。
