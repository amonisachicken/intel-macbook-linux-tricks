# BCM4350（14e4:43a3）5 GHz / 信道 149 跨机型对比

> 2026-12-24。起因：同现场下 MacBook10,1 的第一、第三台（U.S. 键盘）在 Linux 下扫不到
> `Home_5G`（5745 MHz，信道 149），第二台（中文键盘）与 MacBookPro14,1 可以；新入库的
> MacBook9,1 是 **U.S. 键盘 + 国行机身（底部有中文铭牌）**，在 Linux 下可以连接 5745。
> 本文记录同一现场、同一固件下的对照实验，修正此前 `models/macbook10-1/wifi-149-region.md`
> 中“键盘语言 = 销售区域”的推断。本页不含密码、PSK、序列号。
> **2026-12-25 增补**：MacBook8,1 的同口径 Linux 数据，以及各机 macOS `IO80211Locale`
> 的对照（§3.4）。该机经用户确认是**非国行 + 美式键盘**，却能扫到并连接 5745，**销售区域
> 假说因此被反例推翻**。

## 1. 结论

1. **键盘语言不是销售区域的标记。** MacBook9,1 是国行机身 + U.S. 键盘（Apple 对 12 寸
   MacBook 提供键盘语言选配），但它的 BCM4350 在 Linux 下可以看到并连接 5745。
2. **“149 被国家表禁用”不成立。** #1 与 9,1 的 5 GHz 表都把 149/153 列为可主动，但 #1
   在同一现场扫不到 5745 上 -44 dBm 的 AP，9,1 可以。**先前记录的“两机 CN 表完全一致”
   已不能维持**：2026-12-24 晚 9,1 的 `iw phy` 与 #1 早先记录在 100–144、157–165 等项
   逐项不同（§3.1.1、§3.2）；旧 9,1 探针也呈现晚补采的这组 flags。这可能是新的卡级
   差异，也可能涉及 country iovar 成败/扫描时序，需受控复测。
   2026-12-25 的 MacBook8,1 在 `CN` 下得到与 #1 **逐项相同**的信道表，却能扫到并连接
   5745（§3.4），所以信道表的差异不是 #1 失败的原因。
3. **Linux 用户态配置（regdomain / CLM / 内核版本）都已被排除**：
   - 9,1 在 `US`、`CN`、`00` 三种全局域下定向扫描 5745 均能见到 `Home_5G` 与 `Office_5G`；
   - #2 与 #3 用同一个 CachyOS Live ISO、同一内核，结果相反（见 `wifi-149-region.md`）；
   - #1 与 9,1 的 `brcmfmac4350c2-pcie.bin` 版本与 FWID 相同（7.35.180.133，
     `01-c45b39d6`；两机 `linux-firmware` 包版本不同，未逐字节比较）、同样没有 host 侧
     `clm_blob`、同样由 CachyOS 服务设成 `CN`，结果相反；
   - **方法修正（2026-12-24 晚）**：不带 `flush` 的定向扫描会把之前 full scan 的旧 BSS
     一起返回，不能用于“固定频率”判断。9,1 已在 `CN` 下用 `scan flush freq 5745`
     复核，仍能看到 5745（§3.1.1）；#1 的旧定向扫描没有用 `flush`，严格复测见 §4。
4. 因此 #1/#3 的“看不见 5745”是**卡级差异**，不是机型通病，也不是软件配置能修复的。
   #1 的 full scan 从未出现 5745；其旧定向 `freq 5745` 只返回当前 2.4G 信道的 BSS，
   说明 5745 没有被扫到（该次未使用 `flush`，但 full scan 的缺失仍支持“Linux 下不可用”）。
   目前能取得的逐卡字段里，8,1 与 9,1 使用同一份固件、相同的 `boardid`/CLM/`nvramrev`，
   只有固件上报的 `boardrev` 不同（`P175` / `P177`），两者都能看到 5745，说明 `boardrev`
   本身也不是判据。
5. **销售区域不是原因。** 此前“非国行机的 BCM4350 不扫描 5725–5850”的假说已被反例
   推翻：MacBook8,1 经用户确认**底部没有 CCC 标志和中文、美式键盘**（非国行），在 Linux
   下却能扫到并连接 5745（§3.4）。已确认机身的结果如下——非国行：8,1 ✅、10,1 #1 ❌；
   国行：9,1 ✅、Pro14,1 #1 ✅（已确认国行的机器里目前没有不可用的）。
   目前唯一还与结果相关的已知字段是 macOS 记录的 `IO80211Locale`：标为 RoW 的
   （9,1、10,1 #2、Pro14,1）都能用，标为 ETSI 的 10,1 #1、#3 都不能用；但 8,1 同样标为
   ETSI 却能用，所以它也不能单独作判据（§3.4）。
6. 实用结论不变：需要 149 时，AP 侧把 5G 放在 **36/40/44/48** 最稳（#1/#3 已验证可用）；
   给 #1/#3 换 regdomain 或补 host 侧 CLM blob 都不会让它看到 5745（信道表本来就是开放的）。

## 2. 实验方法

- 同一现场（同一组 AP）：`Home_5G`（5745，主 AP）、`Office_5G`（5745）、
  `CMCC-mFx4-5G` / `ChinaNet-JHgR-5G`（5180）等；两台机同时在线。
- 两台机均为 `brcmfmac`，PCI `14e4:43a3` rev05；固件 `brcmfmac4350c2-pcie.bin`
  `7.35.180.133 (r602372) FWID 01-c45b39d6`；`dmesg` 均有
  `brcmf_c_process_clm_blob: no clm_blob available`；`/usr/lib/firmware/brcm/` 没有 4350 的
  `.txt` NVRAM（Linux 没有外部 .txt，板级参数只能来自卡内 OTP/固件默认值；`revinfo` 见
  §3.1.1）。
- 2026-12-24 复核新增了 `flush` 控制：9,1 上不带 `flush` 的 `scan freq 5745` 会把之前
  full scan 的 2.4G/5180 旧结果一起打印；`scan flush freq 5745` 才得到干净的 5745 BSS。
  原始记录与命令见 `models/macbook9-1/hardware/raw/linux-20261224-wifi149-full/scans/README.md`。
- PCI subsystem：9,1 为 `106b:0158`，10,1 为 `106b:0168`（机型板级 ID，三台 10,1 的 macOS
  `boardid` 都是 `0x168`；同型号内仍有一台能扫 149，所以 subsystem/boardid 不是判据）。
- 驱动机制（`brcmfmac/cfg80211.c`）：wiphy 使用 `REGULATORY_CUSTOM_REG`；每个信道的
  `disabled / no IR / radar` 标志来自固件的 `chanspecs` 与 `per_chan_info`；全局 regdomain
  变化时 `brcmf_cfg80211_reg_notifier` 通过 `country` iovar 把国家码下发给固件并重读信道表。
- CachyOS 的 `cachyos-iw-set-regdomain.service` 会在开机和时区变化时按时区把全局 regdomain
  设为 `CN`（Asia/Shanghai）；Live 环境没有这一步，所以早期 Live 测试显示 `country 00`。
  这解释了“Live 下 `iw reg get` 为 00、装机后为 CN”的差异，但不是 149 问题的原因。

## 3. 数据

### 3.1 MacBook9,1（国行，U.S. 键盘，`owner-macbook`，内核 7.3.9，linux-firmware 20261124）

以下为 5 GHz 信道标志（“被动”= `no IR`）。`CN` 行按 2026-12-24 晚补采的
`regulatory/iw-phy` 更新；`US`/`00` 两行是更早的现场记录，**尚未用晚补采相同的
flush 流程重测**。更早记录的 CN 表（100–144 disabled、被动无）与本次 CN 输出不符，
见 §3.1.1。

| 数据时点 | 全局域 | 非禁用信道 | 被动（no IR） | radar | disabled |
|---|---|---|---|---|---|
| 2026-12-24 晚 `iw phy` | `CN` | 36, 40, 44, 48, 52–64, 100–140, 149, 153, 157–165 | 48, 52–64, 100–140, 157–165 | 52–64, 100–140 | 34, 38, 42, 46, 144 |
| 早期，待复核 | `US` | 34–165 全部 | 无 | 52–144 | 无 |
| 早期，待复核 | `00` | 36–165 | 38/40/42/46/48, 52–144, 157/161/165 | 52–144 | 34 |

早期未带 `flush` 的定向扫描在 `US`/`CN`/`00` 分别记录到 `Home_5G` -49/-44/-47 dBm、
`Office_5G` -67/-70/-70 dBm；这些输出会继承旧扫描缓存，只作历史记录（见 §2）。
三种域下连接都保持在 5745；`iw reg get` 全局最终恢复为 `CN`。
早期原始输出见 `models/macbook9-1/hardware/raw/linux-20261224/`（本机）。

### 3.1.1 卡级信息、CLM 与本地备份（2026-12-24 晚补采）

2026-12-24 10:53–10:55 在 9,1 上又做了一次只读采集（root/SSH，不改 regdomain、不重载
驱动）。完整目录：
`models/macbook9-1/hardware/raw/linux-20261224-wifi149-full/`（raw，gitignore），说明见
该目录的 `README.md`。要点：

- **固件上报**（`driver/revinfo`）：`boardid 0x0131`、`boardvendor 0x14e4`、
  `boardrev P177`、`corerev 48`、`nvramrev 00000000`、`driverrev 7.35.180.133`；
  `clmver` 为 API 12.0 / Data 7.9.9 / Creation 2015-11-26。macOS 12.7.6 侧
  `IO80211HardwareVersion` 报 `boardid 0x158`、`boardvendor 0x106b`、`boardrev 0x1177`；
  两边 radiorev `0x2d2069`、chiprev 5、corerev 0x30 一致。
- **OTP/NVRAM 不可直接读**：该 PCI 设备下没有 nvram/otp/eeprom 节点，`ethtool -e/-d`
  不支持，没有 host 侧 `.txt` NVRAM 或 `.clm_blob`；本次没有加载自定义内核模块。因此
  `revinfo` 是当前可得到的最接近卡级默认参数的上报值；Linux 0x131 与 macOS 0x158
  的差异只能作为线索，尚不能直接认定为 149 原因。
- **CLM 并非完全缺失**：`dmesg` 的 `no clm_blob` 只表示没有外部 blob；固件内部
  带有 CLM Data 7.9.9。9,1 与 #1 使用同一份固件，同样没有外部 CLM。
- **CN 表与 #1 早先记录不一致**：本次 9,1 CN 表见 §3.1；#1 早先 CN 的 `iw phy` 为
  34–48 enabled、52–64 radar、100–144 disabled、149–165 enabled（`wifi-probe3-mb101u1.txt`）。
  两机都开放 149/153，但 100–144、157–165、34/38/42/46/144 的 flags 不同。更早的文档曾记
  9,1 的 CN 表与 #1 一致，但本次和旧探针 `wifi-probe2-mb91.txt` 呈现的是另一组；这表明
  CN 表会随状态（例如 country iovar 失败、reg_notifier 时序或扫描/beacon hints）变化，
  或此前比较有误。**在相同步骤下重测前，不应再声称两机 CN 表完全一致。**
- **CN 下 flush 复核**：`scan flush freq 5745` 返回 3 个 5745 BSS（`Home_5G`、
  `Office_5G`、`ChinaNet-eQFn-5G`）；`scan flush freq 5180` 返回 3 个 5180 BSS 加当前
  连接的 `Home_5G`；`scan flush` 全量 25 BSS。扫描期间 `wpa_supplicant` 收到 AP 的
  802.11d `BEACON_HINT`（见 `logs/network-post-scans`）。命令、缓存效应和原始计数见
  `scans/README.md`。
- **macOS 驱动线索**：9,1 的 macOS 12.7.6 驱动是 `AirPortBrcmNIC 1400.1.1` /
  `7.77.111.1 AirPortDriverBrcmNIC-1710.4`；9,1 的 macOS-only 备份未含 IO80211 kext。
  同版本 macOS 12.7.6 的 `AirPortBrcmNIC` 参考副本在
  `models/macbookpro12-1/firmware/macos-only/macos-12.7.6/`（SHA256 `98c3c8a4...`），
  其中有 `Mac-9AE82516C7C6B903` 与 `autocountry_default` 等符号。它说明 macOS 驱动有
  按 board-id 的默认区域表，但 9,1 自身文件尚未直接哈希确认。

同日的 Linux 数据、9,1 既有 macOS 12.7.6 数据与匹配驱动参考另打成一个本地归档：
`models/macbook9-1/hardware/macbook9-1-wifi149-research-20261224.tar.gz`（5.6 MB，内含
`SHA256SUMS`；tar 本身被 `.gitignore` 排除）。2026-12-25 修正了该目录 README 中关于
采集脚本适用范围的说法后重新打包（采集数据本身未改动），当前 tar 的 SHA256：
`5b136c701c400cab3fb34882d99927dc27e807b95f630c5f502b5458fa386752`，校验文件为同目录的
`.tar.gz.sha256`。其中的 `collector.sh` 把网卡写死在 `02:00.0`，只适用于 9,1。

### 3.2 MacBook10,1 #1（U.S. 键盘，**非国行**（底部无 CCC、无中文），`macbook`，内核 7.3.8，linux-firmware 20261019）

- 开机时 CachyOS 服务把全局域设为 `CN`，内核日志没有 `country` iovar 报错。
- 5 GHz 信道表（`CN`，早先记录）：34–48 enabled、52–64 radar、**100–144 禁用**、
  **149–165 enabled**。这与 9,1 晚补采的 CN flags 不同（见 §3.1.1），因此原先“与 9,1
  的 CN 表逐项一致”的结论撤回；两机仍都列出 149/153 enabled。
- 但同现场扫描只看到 5180/5200/5220（36/40/44）上的 AP，**5745 上没有任何 BSS**；
  同时 2.4G 同路由器 `Office` -52 dBm、`CMCC-mFx4-5G`（5180）-54 dBm，与 9,1 收到的电平
  相当，说明不是位置或距离问题。
- root 定向扫描：`iw dev wlan0 scan freq 5745` 只返回当前 2.4G 信道（2462）上的 BSS
  （`Office`、`Home`、`MERCURY_301`、`CMCC-yQ6g`），5745 上没有任何结果；`freq 5745 5180`
  则扫到 2412–2462、5180、5220、5320 上的 AP，唯独没有 ≥5745 的。即固件接受了扫描请求，
  但没有给出 ≥5745 的结果。**注意这两次都没有使用 `flush`**；full scan 也从未发现 5745，
  但“定向请求时是否主动跳过 5725–5850”应在 #1 上做 flush 复测。
- 尝试在全局域 `00` 下重载 `brcmfmac` 读取网卡出厂默认信道表，但全局域会被立即改回
  `CN`（CachyOS 时区服务之外的触发源未查明），**默认域未取到**；`CN` 域下的表与重启前一致。
- 原始输出见 `models/macbook10-1/hardware/raw/linux-20261224-unit1/`（本机，已 gitignore）。

### 3.3 机型库内 BCM4350 机器汇总

| 机器 | 键盘 / 机身 | macOS Locale | Linux 下 5745（149） | 备注 |
|---|---|---|---|---|
| MacBook8,1 | U.S. / **非国行**（无 CCC、无中文，用户确认） | ETSI | ✅ 可扫可连（本机） | 2026-12-25 CN flush 复核可见；信道表与 10,1 #1 相同（§3.4）；销售区域假说的反例 |
| MacBook9,1 | U.S. / **国行** | RoW | ✅ 可扫可连（本机） | 早期三域可见；2026-12-24 CN flush 复核可见（§3.1.1） |
| MacBook10,1 #1 | U.S. / **非国行**（无 CCC、无中文） | ETSI | ❌ | `CN` 下信道表开放；full scan 无 5745（旧定向扫描未 flush） |
| MacBook10,1 #2 | 简体中文 / 疑似国行 | RoW | ✅ | 同一 Live ISO 可扫 |
| MacBook10,1 #3 | U.S. / 机身待确认 | ETSI | ❌ | Live 7.3.5 与 LTS 6.18.68 都不可见 |
| MacBookPro14,1 #1 | **国行**（用户确认） | RoW | ✅ | 可见并连接 5745 |
| MacBookPro14,1 #2 | 机身待确认 | RoW | 5 GHz 已连（信道未记录） | 装机记录只写了“5 GHz 已连接”，未确认是否 5745 |

### 3.4 MacBook8,1（2026-12-25 补采）

MacBook8,1（2015 款 12 英寸，Broadwell）在 CachyOS 7.3.9、`linux-firmware 20261124` 下
做了一次与 9,1 同口径的只读采集（不改 regdomain、不重载驱动；定向扫描带 `flush`）。原始
数据与说明在 `models/macbook8-1/hardware/raw/linux-20261225-wifi149-full/`（raw，
gitignore），本地归档为
`models/macbook8-1/hardware/macbook8-1-wifi149-research-20261225.tar.gz`（908 KB，SHA256
`0cd8007ad2c76cfc204eab6017b769c1fd0a34d0d1c1f0579e07371b6355487f`）。

- **机身**：用户 2026-12-25 确认底部没有 CCC 标志和中文、美式键盘，即**非国行**。
- **结果**：`CN` 域下 `scan flush freq 5745` 返回 `Home_5G`（-43 dBm）与 `Office_5G`
  （-58 dBm），连接速率 866.6 Mbit/s（2 流、80 MHz）。即在 Linux 下 149 可扫可连。
- **固件上报**（`revinfo`）：`boardid 0x0131`、`boardvendor 0x14e4`、`boardrev P175`、
  `nvramrev 00000000`、CLM Data 7.9.9；固件二进制 SHA256 与 9,1 完全相同。PCI 子系统为
  `106b:0131`（9,1 为 `106b:0158`）。
- **`boardrev` 是目前唯一的逐卡差异字段**：8,1 的 `P175`、9,1 的 `P177` 分别等于各自
  macOS 记录里 `boardrev 0x1175` / `0x1177` 的后三位。Linux 没有提供板级 NVRAM，固件却
  读到了各卡的板级版本，它应来自卡内 OTP。两台都能看到 5745，所以它不是判据，但它
  证明“逐卡参数确实会进入固件”，以后比较 #1/#3 时应先对这一项。
- **信道表与 #1 相同却能用**：8,1 在 `CN` 下的 5 GHz flags 为 34–48 可主动、52–64 radar、
  100–144 disabled、149–165 可主动，与 #1 早先的记录逐项一致。因此 #1 看不见 5745 不能
  归因于这张表。
- **macOS 侧**（macOS 10.10.5 既有采集）：`boardid 0x131`、`boardvendor 0x106b`、
  `boardrev 0x1175`、`IO80211Locale = ETSI`、`IO80211CountryCode = CN`，驱动固件
  `7.15.166.24.3`；macOS 下同样连接 149。

**`IO80211Locale` 对照**（取自各机 macOS 的 `ioreg` / `system_profiler` 记录）：

| 机器 | macOS Locale | Linux 下 5745 |
|---|---|---|
| MacBook8,1 | **ETSI** | ✅ |
| MacBook9,1 | RoW | ✅ |
| MacBook10,1 #1 | ETSI | ❌ |
| MacBook10,1 #3 | ETSI | ❌ |
| MacBook10,1 #2 | RoW | ✅ |
| MacBookPro14,1 #1 | RoW | ✅ |
| MacBookPro14,1 #2 | RoW | 5 GHz 已连，信道未记录 |

在 2016–2017 款里，Locale 与结果完全对应（RoW 可用、ETSI 不可用）；2015 款的 8,1 标为
ETSI 却可用，所以该标签不能单独解释差异。8,1 的标签来自 macOS 10.10.5 的旧驱动
（`AirPortBrcm4360 930.37.3`，固件 `7.15.166.24.3`），其余各机来自较新的
`AirPortBrcmNIC`，两代驱动对“Locale”的取值是否同一口径没有验证过，这是 8,1 这个例外
的一种可能解释，但尚无证据。各机在 CN 国家码下列出的“支持信道”完全相同，没有区分度。
Locale 的含义、它与卡内 OTP 的对应关系，以及 8,1 为何例外，都还没有证据，目前只能当作
待验证的线索。

结合机身信息：非国行的 8,1 可用、非国行的 10,1 #1 不可用，国行的 9,1 与 Pro14,1 #1 可用。
**销售区域不是原因。** 不可用的两台（10,1 #1、#3）共同点只剩：同为 MacBook10,1、同为
ETSI 标签；但同为 MacBook10,1 的 #2 可用，且同为 ETSI 的 8,1 可用，所以这两个共同点
也都不是充分条件。

## 4. 仍未确认

1. **差异的真正来源未知。** 销售区域、键盘语言、机型（10,1 内 #2 可用）、Linux 信道表、
   CLM/固件版本、regdomain 都已被排除。不可用的 10,1 #1、#3 与可用的机器之间，目前没有
   找到任何一个能单独区分它们的已知字段。要在机器回到手里时做的区分实验：
   （a）在 #1/#3 上采 `revinfo` 并做带 `flush` 的定向扫描，与 8,1、9,1 的基线比较；
   （b）在 #1/#3 上试 `scan flush freq 5745 passive`，以及指定 BSSID/频率的连接，判断
   是“不扫描”还是“完全收不到”；（c）弄清 macOS `IO80211Locale` 的取值来源，并在条件
   允许时读取卡内 OTP 的 `ccode`/`regrev`。
2. **#1 的出厂默认域**：全局 regdomain 会被自动改回 `CN`，需先找到并停掉该触发源，再在
   `00` 下重载 `brcmfmac` 读取默认信道表（预期：如果默认域像 ETSI，5470–5725 开放而
   5725–5850 禁用）。
3. **#1 的 flush 复测**：重新用 `iw dev wlan0 scan flush freq 5745`（以及组合频段）验证
   旧定向扫描结果；9,1 已证明不带 `flush` 会返回旧缓存。另在 #1/#3/Pro 上采同样 `revinfo`，
   先比较 `boardid`/`boardrev`/`nvramrev`/`clmver`。已有基线：8,1 与 9,1 的 boardid 都是
   0x0131、nvramrev 都是 0、CLM 相同，boardrev 分别为 P175 与 P177（§3.4）。要查清差异的
   来源，还需研究能否安全读取卡内 OTP（`ccode`/`regrev`/`boardflags`），并弄清 macOS
   `IO80211Locale` 由哪一项决定、8,1 为何标 ETSI 却可用。
4. `00` 域下 38/40/42/46 被标被动而 36/44 可主动，来源尚未解释（不影响结论）；扫描时
   AP 的 802.11d `BEACON_HINT` 会改变每信道 flags，需与 `iw reg get` 一起记录。
5. 9,1 的 macOS-only 备份未含 `IO80211FamilyLegacy`；同版本 macOS 12.7.6 的
   `AirPortBrcmNIC` 参考副本在 9,1 备份目录 `macos-reference/`（SHA256 `98c3c8a4...`），
   若以后能进 9,1 的 macOS，应取出自身副本比对。
