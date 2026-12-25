# BCM4350 扫不到 5 GHz 信道 149（5745 MHz），另一台同型号却可以

> 适用范围：`macbook10-1`（复现）、`macbook8-1` / `macbook9-1`（同芯片但不复现）
> 发行版路径：CachyOS（内核侧结论与发行版无关）
> 状态：已定位为**卡级差异**（未解决）；"销售区域 / 键盘语言"假说已被反例推翻（2026-12-25）

## 症状

同一路由器、同一现场：`iw dev wlan0 scan` 里 **149 信道（5745 MHz）完全不出现**，
连接时报 `The Wi-Fi network could not be found`；旁边另一台同机型（同固件版本）却能扫到并连接。

## 先确认（顺序很重要，跳步会得出错误结论）

```bash
# 1) 内核/固件看到的国家表
iw reg get
iw list | sed -n '/ Frequencies:/,/ ^ /p'      # 149(5745 MHz) 是否 active / no-ibss / disabled

# 2) 定向扫描：必须带 flush！
iw dev wlan0 scan flush freq 5745

# 3) 完整扫描做对照
iw dev wlan0 scan flush | grep -E 'SSID|freq'

# 4) 固件自报字段
dmesg | grep -iE 'brcmfmac|firmware'            # FWID / boardrev / country 相关信息
```

**方法学坑（本项目的原罪）**：不带 `flush` 的定向扫描会把上一次 full scan 缓存的旧 BSS
一起返回，看起来"扫到了"，其实是历史。所有"能不能看见某个信道"的判断都必须
`scan flush freq <MHz>` 复核。

## 根因

已排除的可能性（都在同一现场、同一内核、同一固件版本下对照过）：

- ❌ **国家表禁用 149**：149/153 在能用的机器上是 active，在不能用的机器上信道表也把它列为可主动；
- ❌ **销售区域 / 键盘语言**：MacBook8,1 确认是**非国行机身 + 美式键盘**，却能扫到 5745；
  MacBook9,1 是**国行机身 + 美式键盘**，也能连；推翻"键盘语言 = 销售区域"的推断；
- ❌ **regdomain 设置**：在 `US` / `CN` / `00` 三种全局域下定向扫描结果一致；
- ❌ **host 侧 CLM blob 缺失**：两台都没有 `clm_blob`，结果相反；
- ❌ **固件版本 / FWID**：`brcmfmac4350c2-pcie.bin` 同为 `7.35.180.133`（`01-c45b39d6`）；
- ❌ **`boardrev` 字段**：两机能用的分别是 `P175` / `P177`，说明该字段本身不是判据。

剩下的结论：**不能用的那台是这张卡本身的差异**（同一机型、同一固件下的个体差异），
不是机型通病，也不是软件配置能修复的。

## 修复

**没有通用修复**。可操作的只有两条：

1. 让 AP 在 5 GHz 上也广播一个 149 之外的信道（36–48、153/157/161/165 等），
   这台机器扫那些信道正常；
2. 如果必须在 149 用：换卡/换机，或接受该现场不可用；**不要**为了让它扫到而去改
   内核 reg 规则——档案明确记录了改 regdomain 无效。

机型侧的 Wi-Fi 省电与重连问题（与本配方不同因）见
[`configs/NetworkManager/99-macbook-wifi-powersave.conf`](../configs/NetworkManager/99-macbook-wifi-powersave.conf)。

## 验证

```bash
iw dev wlan0 scan flush freq 5745 | grep -c ESSID   # 0 = 看不见，即复现
iw dev wlan0 scan flush freq 5220 | grep -c ESSID   # 对照组，正常应有结果
```

## 已知坑与未解决

- MacBook10,1 第一台的严格复测仍未做完（需要受控现场、同一路由器、同一次开机）；
- 本结论只覆盖 BCM4350 + `brcmfmac`。BCM4360（`macbookair7-2`，走 `broadcom-wl`）
  与 BCM43224（老 Air，走 `b43`/`brcmsmac`）不要套用本配方。

## 来源

[`docs/20-wifi-bcm4350-5ghz.md`](../docs/20-wifi-bcm4350-5ghz.md)（完整对照数据与推翻过程）、
[`models/macbook10-1/wifi-149-region.md`](../models/macbook10-1/wifi-149-region.md)、
`models/macbook10-1/compatibility.md` §2.3、`models/macbook8-1/compatibility.md`。
