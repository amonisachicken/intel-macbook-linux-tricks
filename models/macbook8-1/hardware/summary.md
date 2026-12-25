# MacBook8,1 硬件摘要

- 采集时间：2026-12-25T01:39:46+13:00
- 采集工具：Intel Mac 机型适配实用工具 1.0.3
- 输出包：`MacBook-macbook8-1-20261225`
- 状态：部分完成（有警告）

## 机型与系统

| 项目 | 值 |
|---|---|
| 机型标识 | MacBook8,1 |
| 机型名称（系统值） | MacBook |
| macOS | 10.10.5 (14F2511) |
| 架构 | x86_64 |
| T2 / T1 | 否 / 否 |
| CPU | Intel(R) Core(TM) M-5Y31 CPU @ 0.90GHz |
| 内存 | 8 GiB |
| GPU | Intel HD Graphics 5300 |
| 显示 | 2304 x 1440 Retina |
| Boot ROM / 系统固件 | MB81.0174.B00 / 未知 |
| SMC | 2.25f87 |

## 关键部件

| 项目 | 值 |
|---|---|
| Wi-Fi PCI | 14e4:43a3 |
| Wi-Fi 芯片 | BCM4350C2 |
| Linux Wi-Fi 提示 | BCM4350C2：linux-firmware 已有固件；macOS 不提供 Linux 可用的 clm_blob，部分 5GHz 信道可能受限 |
| 蓝牙芯片 / 传输 | BCM4350C1 / uart |
| 音频 codec / layout | CS4208 / 100 |
| 摄像头 PCI / 传输 | 14e4:1570 / facetimehd |

## 固件采集

- **T2 Wi-Fi**：不适用
- **FaceTime HD**：已采集（未验证）
- **蓝牙固件**：不需要

只收集本机使用、且 Linux 需要的文件；EFI/SMC、NFC、iBridge、SSD 控制器、全量 `/usr/share/firmware` 等不在本包内。

## 警告

- BCM1570 摄像头固件未通过项目已验证的 5.60.0（S2ISP 1.57.00）哈希校验（实际 SHA-256：504fcf1565bf10d61b31a12511226ae51991fb55d480f82de202a2f7ee9c966e）。本包保留该文件仅供排查，装机时请优先使用已验证的 1.57.00，不要直接替换。

> 本包不包含序列号或 UUID。T2 的板级 NVRAM 含本机 Wi‑Fi MAC，仅限本机使用，勿公开分发。
