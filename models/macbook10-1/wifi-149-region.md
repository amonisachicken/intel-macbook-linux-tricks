# MacBook10,1 Wi-Fi 149（5 GHz UNII-3）跨机差异复核

日期：2026-12-20  
状态：**未解决；旧“12 寸机型特性”结论已作废**

## 结论

同一 `Home_5G`（5 GHz / 149）在 Linux 下并非所有 MacBook10,1 都不可见。现有证据显示失败跟随**整机销售区域/键盘市场**，而不是 12 寸机型、7.3 内核、LTS、LiveCD、firmware 包、CLM 或 IOMMU：

- 第一台（m3-7Y32）：**U.S. 键盘**；CachyOS 下扫不到 149。
- 第三台（i5-7Y54）：**U.S. 键盘**；CachyOS Live 7.3.5 下能看到 5G 36/40/44，**看不到 149**；`iw reg 00`/US、重载 `brcmfmac` 均无效。
- 第二台（i7-7Y75）：**中文键盘（Simplified Chinese Keyboard）**；同一 LiveCD 下**能扫到 5G**（用户确认）。
- 第一台后续升级到 **macOS Ventura** 后，CachyOS 下**仍扫不到 149**。

因此，旧结论“`Home_5G` 149 不可见是 12 寸机型特性”被推翻。键盘本身不控制射频；~~它是销售区域的标记~~（**2026-12-24 修正**：MacBook9,1 是国行机身 + U.S. 键盘且能扫 149，键盘语言不能代表销售区域，见下文与 [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md)）。当前最可能的是**区域绑定的 BCM4350 网卡 NVRAM/OTP/板级参数或卡批次差异**；第二台为中文键盘/中国区机，第一、第三台为 U.S. 键盘机。由于第二台已不在手边，尚未直接比较卡内 NVRAM 或 `ccode`，这一机制仍是**强候选而非已证明**。

## 键盘语言原始记录

- 第一台：`KeyboardLanguage = "U.S."`（`hardware/raw/mojave/ioreg-pci.txt:2621`）
- 第三台：`KeyboardLanguage = "U.S."`（`hardware/raw/catalina/ioreg-pci.txt:2992`）
- 第二台：`KeyboardLanguage = "Simplified Chinese Keyboard"`（`firmware/macos-only/macos-12.7.6/info/pci.txt:3558`）

三台网卡均为 BCM4350 `14e4:43a3` rev05，`APChipRev=5`，macOS 侧 `boardid=0x168`；macOS `IO80211CountryCode` 都是 CN（这是系统/用户国家码，不是卡内 NVRAM 区域配置）。

## 2026-12-20 对照证据

### 第三台 CachyOS Live（失败）

- LiveCD：与第二台同一个 CachyOS Live；内核 `7.3.5-2-cachyos`；未连接任何网络。
- `iw reg get` 初始为 `country 00`；临时 `iw reg set US` 并卸载/重载 `brcmfmac` 后仍无 149。
- `/sys/kernel/iommu_groups` 数量为 0；无 `clm_blob`；`brcmfmac` 固件 `7.35.180.133`；`dmesg` 只有 `no clm_blob available`。
- root `iw dev wlan0 scan` 可见 5 GHz 36/40/44（CMCC/ChinaNet），**无 149/153/157/161/165**。
- 因此，内核 7.3.5、LiveCD、firmware 包、CLM、IOMMU、全局 regulatory、2.4 已连接状态均不能解释该失败。

### 第二台（成功）与第一台 macOS

- 第二台同一 LiveCD 可扫 5G；其 macOS 12.7.6 记录也连过 `Home_5G` 149。
- 第一、第三台 macOS 记录同样连过 `Home_5G` 149；硬件/天线本身支持 149。
- 第一台升级 macOS Ventura 后，CachyOS 仍失败；因此“较新 macOS 必然更新 NVRAM 并修复”不成立。具体 Ventura 版本、EFI/Wi-Fi 固件以及升级后的 NVRAM 状态待补采。

## 已排除的解释

| 解释 | 排除依据 |
|---|---|
| 12 寸机型硬件不支持 149 | 第二台（中文键盘）同 LiveCD 可扫；三台 macOS 都连过 149 |
| 7.3 / LTS 内核分支 | 第三台 Live 7.3.5 失败；安装 LTS 6.18.68 也失败；第二台同 LiveCD 成功 |
| LiveCD / firmware 包 / CLM | 三台同型号网卡；第三台 Live 与第二台同 ISO；第三台无 CLM 但仍失败 |
| IOMMU / 连接 2.4 状态 | 第三台 Live 未连接、IOMMU groups=0，仍无 149 |
| `iw reg` 全局国家码 | 第三台 Live 在 00 和 US 下都无 149；且 BCM4350 的 country-code 路径本身存在 fallback 缺口 |
| 美版法规禁止 149 | 美国允许 149–165；第一/第三 macOS 也能看到 149 |
| 只是第一台的偶然故障 | 第一、第三都是 U.S. 键盘机，均失败；第二台中文键盘机成功 |

## 仍待确认

1. 第一/第三台是否确为 `LL/A` 美版整机（目前键盘语言为 U.S.，但尚未采集 Model Number）。
2. 第二台是否确为 `CH/A` 中国区整机；其卡内 `ccode`/board flags 与第一/第三是否不同。
3. 第一、第三台升级 Ventura 后的 EFI、macOS Wi-Fi 固件与网卡 NVRAM 状态。
4. 第二/第三台 Live 测试是否严格在同一物理位置、同一 AP；目前未做受控同址记录。
5. BCM4350 的 country-code fallback 缺口与卡内 NVRAM 区域的交互；参考上游补丁（该补丁修 DFS 100–144，不是 149 的直接修复）：
   <https://lore.kernel.org/linux-wireless/20260914200357.1743468-1-arend.vanspriel@broadcom.com/t.atom#1>

## 使用建议

- **AP 5G 仍以 36/40/44/48 为可靠工作区**；第一、第三台已验证能看到这些信道。
- 149 目前没有可靠的 Linux 用户态配置修复；`iw reg`、更换 `linux-firmware`、`no clm_blob` 方向均未奏效。
- 如必须 149：优先换用已知可工作的 BCM4350 卡或确认区域 NVRAM/CLM 配置；不要简单依赖安装 `broadcom-wl` 或复制 macOS kext（项目既有结论仍是 Linux 侧不应直接使用 macOS Wi-Fi blob）。
- 该文件作为 2026-12-07 旧结论的后续研究参考；旧原始记录与当时结论仍保留在 `compatibility.md` §2.3 / `hardware.md` §3。

## 2026-12-24 补充：MacBook9,1（U.S. 键盘）149 可用

- 新入库的 `MacBook9,1`（2016 12"、U.S. 键盘）在 CachyOS 7.3.9 下用 `brcmfmac` 连接到了
  `Home_5G` 5 GHz **5745 MHz（149）**（`iw dev wlan0 link` 显示 freq 5745）；同型号
  `MacBook10,1` 第一/第三台（U.S. 键盘）在 Linux 下不可见 149，形成对照。
- 该机网卡同样是 BCM4350 `14e4:43a3`（rev05），macOS 侧 `KeyboardLanguage=U.S.` 且连过
  `Home_5G` 149。因此“U.S. 键盘/美版整机在 Linux 下必然扫不到 149”不是跨机型规律，
  至少在 MacBook9,1 上不成立；机制仍可能落在具体机/卡的 NVRAM/OTP/板级参数或批次，
  而不是键盘语言本身。
- 尚未比较 MacBook9,1 与 MacBook10,1 U.S. 机器的卡内 NVRAM/ccode。本机结果见
  `models/macbook9-1/compatibility.md`。

## 2026-12-24 对照实验（与 MacBook9,1 同现场）

- 第一台（`macbook`，CachyOS 7.3.8）在 CachyOS 服务设定的 `CN` 域下，5 GHz 信道表为
  34–48 可主动、52–64 radar、100–144 禁用、**149–165 可主动**；但同一现场扫描只看到
  36/40/44 上的 AP，5745 上没有任何 BSS。
- 同现场的 MacBook9,1（国行）在 `US` / `CN` / `00` 三种域下都能扫到 5745 上的
  `Home_5G`（-44 ～ -49 dBm）与 `Office_5G`。两台使用同一份固件、同样没有 `clm_blob`。
- **2026-12-24 晚补采修正**：9,1 的 CN `iw phy` 与第一台早先记录的 CN 表并非逐项一致。
  9,1 当前读到 34/38/42/46/144 disabled、100–140 no IR/radar、157–165 no IR；第一台
  早先读到 34–48 enabled、100–144 disabled、149–165 enabled。更早文档中“两机 CN 表
  完全相同”的说法撤回；两机仍都列出 149/153 enabled，第一台 full scan 看不见 5745 的
  结论不变。差异来自卡级默认参数还是 country iovar/reg_notifier 时序，需要同步骤复测。
- 方法修正：定向扫描必须使用 `flush`；不带 `flush` 会继承旧 BSS。第一台旧记录中的
  定向扫描未带 `flush`，应补做 `iw dev wlan0 scan flush freq 5745`。
- 结论：第一台看不见 5745 不是“149 被信道表禁用”造成的，而是卡级差异；销售区域上，
  第一台为非国行、9,1 为国行、**MacBookPro14,1 #1 已由用户确认国行且 149 可用**，
  只剩第三台机身/铭牌待确认。详见 [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md)。

## 2026-12-25：销售区域假说被反例推翻

- 新入库的 `MacBook8,1`（2015 款 12 英寸）经用户确认**底部没有 CCC 标志和中文、美式键盘**
  （非国行），在 CachyOS 7.3.9 下用 `brcmfmac` 能扫到并连接 `Home_5G` 5745（CN 域下
  `scan flush freq 5745` 复核可见）。
- 因此上文“非国行机的 BCM4350 不扫描 5725–5850”的说法不再成立：非国行的 8,1 可用，
  非国行的第一台不可用；国行的 9,1 与 MacBookPro14,1 第一台可用。销售区域不是原因。
- 8,1 在 `CN` 下的信道表与第一台早先记录逐项相同，所以第一台看不见 5745 也不能归因于
  信道表。
- 各机 macOS 记录的 `IO80211Locale`：8,1、第一台、第三台为 ETSI，9,1、第二台、Pro14,1 为
  RoW。2016–2017 款里它与结果完全对应，但 8,1 标 ETSI 却可用，且其标签来自旧版驱动，
  可比性未验证。这是目前唯一还与结果相关的已知字段，详见
  [`docs/20-wifi-bcm4350-5ghz.md`](../../docs/20-wifi-bcm4350-5ghz.md) §3.4。
- 结论：第一、第三台不可用的原因目前未知；再次拿到这两台时应补做带 `flush` 的定向扫描、
  `revinfo` 采集与被动扫描对照。
