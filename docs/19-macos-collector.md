# Intel Mac 机型适配实用工具（装机准备补充）

`Intel Mac 机型适配实用工具` 在待安装 CachyOS 的 Mac 上本地运行，只读采集机型基本信息和 Linux
真正需要的固件，生成目录与 zip 包到桌面。它是现有 `ssh` 采集/全量备份流程的补充，
**不替代**两者。

- 分发包：../cache/macos-collector/Intel-Mac-机型适配实用工具-1.0.3.zip
- 源码与构建说明：[`apps/macos-collector/README.md`](../apps/macos-collector/README.md)
- 适用：Intel Mac，macOS 10.8+（x86_64）；已在 `Macmini8,1` / macOS 12.7.6 / T2、`MacBook10,1` / macOS 13.7.8 / 非 T2、`MacBookPro12,1` / macOS 10.11.6 / 非 T2、`MacBook8,1` / macOS 10.10.5 / 非 T2 上实测。

![Intel Mac 机型适配实用工具](macos-collector-window.png)

## 为什么做它

现有流程从 Linux 通过 `ssh` 下发 `collect.sh` / `extract-firmware.sh`，能够工作，但要求：

- 目标机能联网或至少能建立 SSH 会话；
- 目标机出现问题时依赖远程操作；
- 不想把仓库/脚本部署在目标机上；
- 目标机可能没有 `python3` / `strings` 等开发工具。

这个 App 把“机型信息 + 有选择地取 Linux 固件”做成本地一键操作，离线分发，结果放桌面。
它也刻意不做全收：不取 EFI/SMC、NFC、iBridge、T2 t302、SSD 控制器，也不复制整棵
`/usr/share/firmware`。

## 使用

1. 把 ../cache/macos-collector/Intel-Mac-机型适配实用工具-1.0.3.zip
   拷到目标 Mac，解压出 `Intel Mac 机型适配实用工具.app`。
2. 双击运行。首次从浏览器/网盘下载的应用若被 Gatekeeper 拦截，右键选择“打开”。
3. 点击“开始采集并打包到桌面”。应用只读扫描，不需要管理员密码，不联网。
4. 桌面会出现 `MacBook-<slug>-<时间>/` 与同名 `.zip`。把 zip 带到 Linux 即可。

输出中：

- `summary.md` / `facts.json`：机型与结论；`hardware/` 内有同名副本，方便并入 `models/<slug>/`；
- `firmware/manifest.tsv`：每个组件的“取/不取”结论与 Linux 目标名；
- `firmware/wifi-map.tsv` + `firmware/macos-only/`：T2 Wi‑Fi 的 `RequestedFiles` 集合；
- `firmware/facetimehd/firmware.bin`：BCM1570 摄像头 ISP 固件（仅适用机型）；
- `SHA256SUMS`：包内文件校验和。

校验：

```bash
sha256sum -c SHA256SUMS          # Linux；SHA256SUMS 中的 ./ 路径可直接使用
shasum -a 256 -c SHA256SUMS      # macOS
```

## 采集范围

| 部件 | 处理 |
|---|---|
| 机型 ID、macOS 版本/build、T2/T1、CPU、内存、GPU/显示、Boot ROM/系统固件、SMC | 收集 |
| Wi‑Fi PCI/芯片、蓝牙芯片/传输、音频 codec/layout、摄像头 PCI/传输 | 收集，供机型库判断 |
| T2 Wi‑Fi | 只取 `ioreg RequestedFiles` 请求的 Apple 变体文件 |
| BCM1570 FaceTime HD | 非 T2/UVC 机型，从 kext 或 KernelCollection 解 ISP 固件 |
| 非 T2 普通 Wi‑Fi | 不取；由 `linux-firmware` / 内核驱动 / `broadcom-wl` 提供 |
| 蓝牙 `.hex`/`.dfu`/`.hcd` | 不取；Apple 格式不是 Linux `.hcd` |
| EFI/SMC、NFC、iBridge、t302、SSD 控制器、完整 KC | 不取 |

不收集序列号、UUID，不保存完整 `ioreg` 或 `system_profiler` 原始输出。

T2 的板级 NVRAM 文件含本机 Wi‑Fi MAC，这是 Linux Wi‑Fi 能工作的必要材料，但不要再公开分发或上传。
该文件权限设为 `0600`，包目录为 `0700`，zip 为 `0600`。

## 与现有安装器衔接

把包内 `firmware/` 内容复制到 `models/<slug>/firmware/` 后，现有 CachyOS 脚本可直接使用：

- T2 Wi‑Fi：[`scripts/cachyos/install-t2-wifi-firmware.sh`](../scripts/cachyos/install-t2-wifi-firmware.sh)
  读取 `firmware/wifi-map.tsv` 与 `firmware/macos-only/`，同时安装 apple 变体和裸名；
- 摄像头：[`scripts/cachyos/install-facetimehd.sh`](../scripts/cachyos/install-facetimehd.sh)
  需要机型配置中的 `CAMERA_FIRMWARE` 指向本包固件；
- 非 T2 Wi‑Fi/蓝牙由 `linux-firmware`、内核驱动或 `broadcom-wl` 处理，本包不搬运。

已用 `install-t2-wifi-firmware.sh --dry-run` 验证包内 T2 布局与 `wifi-map.tsv` 可被现有安装器读取。

## 不替代全量归档

根据 [`AGENTS.md`](../MAINTAINING.md) 第 0 条，新机加入时若要进行全量研究归档，仍需把机上与 Linux 可用性无关的
固件材料取回。那件事继续由：

- [`scripts/macos/dump-all-firmware.sh`](../scripts/macos/dump-all-firmware.sh)
- [`scripts/macos/dump-all-firmware-legacy.sh`](../scripts/macos/dump-all-firmware-legacy.sh)

以及现有 `ssh` 流程负责。本 App 的定位是“离线装机准备包”，不是全量备份工具。

## 已知限制

- **T2 蓝牙**：MacBookPro15,4 / MacBookPro16,3 / MacBookAir9,1 在 Linux 上可能还需要额外 T2
  蓝牙固件。本工具会明确警告并记为 `missing`，不采集；请另用 t2linux `firmware.sh` 或等后续版本。
- **BCM43602 板级 NVRAM**：按机型区分；`MacBookPro11,5` / `12,1` 实测不需要，`MacBookPro13,2` /
  `13,3` / `14,2` / `14,3` 需要。macOS 没有 Linux 格式的这一份，工具只告警，不会伪造或混用占位文件。
- **签名**：当前只有 ad-hoc 签名，未做 Developer ID / 公证。经 USB 拷贝通常可直接运行；
  浏览器下载可能需首次右键“打开”。要做到无提示双击需后续用 Developer ID 签名并公证。
- **真机验收范围**：整包 GUI 在 `Macmini8,1` / macOS 12.7.6 /
  T2 上完成过自动启动验收；`MacBook10,1` / macOS 13.7.8 / 非 T2、`MacBookPro12,1` / macOS 10.11.6 /
  非 T2 与 `MacBook8,1` / macOS 10.10.5 / 非 T2 已完成实际采集与字段复测（10.10.5 为 headless
  `--collect`，GUI 未另跑）。真实 macOS 10.8.5 尚需补验收。
- **架构**：只提供 x86_64 切片，目标是 Intel Mac。

## 真机验收补充：MacBook8,1 / macOS 10.10.5（2026-12-24）

目标机是 2015 款 12" MacBook（`MacBook8,1`，Broadwell，非 T2），macOS 10.10.5 (14F2511)，
`AppleCameraInterface 5.36.0`。经 SSH 传到 `/tmp` 后以普通用户运行

```bash
IntelMacAdapter --collect --output /tmp/.../MacBook-macbook8-1-20261225
```

- 工具 1.0.3 正常结束（exit 0），生成目录与 zip；`SHA256SUMS` 9/9 通过；不含序列号/UUID；
- 状态 `partial` 的唯一原因是本机自带的摄像头 ISP 固件为旧的 **S2ISP-01.40.00**
  （1,421,316 字节，`504fcf15…966e`），工具正确保留并警告，没有冒充 5.60.0；
- 字段与 SSH 原始数据一致：`MacBook8,1`、`10.10.5 (14F2511)`、Core M-5Y31 / 8 GiB /
  HD Graphics 5300 / 2304×1440、Boot ROM `MB81.0174.B00`、SMC `2.25f87`、
  Wi-Fi `14e4:43a3`（`BCM4350C2`）、蓝牙 `BCM4350C1` / UART、音频 `CS4208` / layout-id 100、
  摄像头 `14e4:1570`。`model_year` 与 `system_firmware_version` 为 null（10.10 没有后者）。
- 采集工具比 `collect.sh` 更适合直接填 `model.conf`：它把 Pci/芯片/codec/layout 归一化，并解出
  摄像头固件；`collect.sh` 最初在 10.10.5 上的摘要“音频”为空（`SPAudioDataType` 无 codec 字段，
  原始 `hda.txt` 有 `IOHDACodecVendorID` / `layout-id`），本次已加 fallback 从 `hda.txt` 解析。
- 反过来，采集工具按设计不含分区/ESP/电池/键盘/NVMe PCI/NVRAM/kext 信息，也不含全量固件；
  这些由 `collect.sh` 与 `dump-all-firmware-legacy.sh --all-kexts` 补。完整对比见
  [`models/macbook8-1/hardware.md`](../models/macbook8-1/hardware.md) §5。

## 源码与验收

源码、构建脚本、测试和已知限制详见
[`apps/macos-collector/README.md`](../apps/macos-collector/README.md)。
维护者可在 macOS 上执行：

```bash
apps/macos-collector/build.sh
apps/macos-collector/tests/smoke.sh \
  "/path/to/Intel Mac 机型适配实用工具.app" \
  "/path/to/AppleCameraInterface"
```

`tests/smoke.sh` 会检查：

- 应用版本；
- 普通用户、最小环境下的 headless 采集和目录/zip 生成；
- `SHA256SUMS` 自检；
- 不包含本机序列号；
- T2 `wifi-map.tsv` 的源文件都存在；
- 可选：用真实 `AppleCameraInterface` 样本解出 5.60.0 摄像头固件。
