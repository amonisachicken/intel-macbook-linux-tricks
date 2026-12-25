# MacBook9,1 硬件摘要

- 采集时间：2026-12-23T21:56:46+08:00
- 采集工具：Intel Mac 机型适配实用工具 1.0.3
- 输出包：`MacBook-macbook9-1-20261223-215646`
- 状态：完成

## 机型与系统

| 项目 | 值 |
|---|---|
| 机型标识 | MacBook9,1 |
| 机型名称（系统值） | MacBook |
| macOS | 12.7.6 (21H1320) |
| 架构 | x86_64 |
| T2 / T1 | 否 / 否 |
| CPU | Intel(R) Core(TM) m3-6Y30 CPU @ 0.90GHz |
| 内存 | 8 GiB |
| GPU | Intel HD Graphics 515 |
| 显示 | 2304 x 1440 Retina |
| Boot ROM / 系统固件 | 529.120.1.0.0 / 529.120.1.0.0 |
| SMC | 2.35f108 |

## 关键部件

| 项目 | 值 |
|---|---|
| Wi-Fi PCI | 14e4:43a3 |
| Wi-Fi 芯片 | BCM4350C2 |
| Linux Wi-Fi 提示 | BCM4350C2：linux-firmware 已有固件；macOS 不提供 Linux 可用的 clm_blob，部分 5GHz 信道可能受限 |
| 蓝牙芯片 / 传输 | BCM4350 / uart |
| 音频 codec / layout | CS4208 / 101 |
| 摄像头 PCI / 传输 | 14e4:1570 / facetimehd |

## 固件采集

- **T2 Wi-Fi**：不适用
- **FaceTime HD**：已采集
- **蓝牙固件**：不需要

只收集本机使用、且 Linux 需要的文件；EFI/SMC、NFC、iBridge、SSD 控制器、全量 `/usr/share/firmware` 等不在本包内。

> 本包不包含序列号或 UUID。T2 的板级 NVRAM 含本机 Wi‑Fi MAC，仅限本机使用，勿公开分发。
