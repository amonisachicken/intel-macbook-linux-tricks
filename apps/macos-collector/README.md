# Intel Mac 机型适配实用工具

离线、只读的 macOS 采集应用。目标机不需要 Python、`strings`、Homebrew、Xcode 或管理员密码。
它与项目现有 `ssh` 采集/全量归档流程并行，只负责“装机前本机采集”：

- 读取机型基本信息；
- 只取 Linux 安装真正需要的固件；
- 生成目录和 zip 包，放到桌面。

> 这不是 `dump-all-firmware.sh` 的替代品。新机入库若需要“无论 Linux 是否可用都保存”的全量材料，
> 仍应使用项目现有全量流程；本工具只做装机准备包。

![Intel Mac 机型适配实用工具](<../../docs/macos-collector-window.png>)

## 运行条件

- Intel Mac（x86_64），macOS 10.8+；应用以 10.8 为部署目标编译。
- 普通用户权限；只读，不联网，不写 NVRAM/EFI，不安装驱动。
- 只在本地运行，不建立 SSH 连接。
- 运行时只调用系统自带工具：`system_profiler`、`ioreg`、`sw_vers`、
  `kmutil`（仅 macOS 11+ 摄像头后备路径）和 `ditto`。
- 摄像头 Mach-O 段解析、zlib 解压和 SHA-256 在应用内完成；macOS 11+ 先用系统自带的
  `kmutil inspect` 定位 KernelCollection 中的段，再由应用解压。不调用 `python3`、`strings`
  或其他开发工具。

### 实测环境

- `Macmini8,1`，macOS 12.7.6（21H1320），T2，BCM4364B2 Wi‑Fi。
- 普通用户运行；用 `env -i` 最小环境运行 headless 采集。
- 解析 `MacBookAir8,2` 的 T2 固件样本，Linux 文件名与
  [`models/macbookair8-2/firmware/wifi-map.tsv`](../../models/macbookair8-2/firmware/wifi-map.tsv) 一致。
- 从 macOS 12.7.6 的 `AppleCameraInterface.kext` 与 `SystemKernelExtensions.kc` 解出的
  BCM1570 固件均为 5.60.0，SHA-256
  `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`。
- 用现有 `scripts/cachyos/install-t2-wifi-firmware.sh --dry-run` 验证过本包
  `firmware/` 的 `wifi-map.tsv` 与 `macos-only/` 布局。
- `MacBook10,1`，macOS 13.7.8，非 T2（Wi-Fi `14e4:43a3`，BCM4350C2）：实际运行并生成完整包；
  摄像头固件从 `SystemKernelExtensions.kc` 解出，5.60.0，与仓库既有文件同哈希。
- 1.0.2 在该机上复测：`audio_layout_id=102`、`wifi_chipset=BCM4350C2`、
  `boot_rom_version=529.140.2.0.0`；包内无本机序列号、无无关固件。
- `MacBookPro12,1`，macOS 10.11.6，非 T2（Wi-Fi `14e4:43ba`，BCM43602）：1.0.3 实机复测通过；
  BCM43602 按机型判定为无需板级 NVRAM，蓝牙芯片规范化为 `BCM20703A1`；从旧 kext 解出的
  BCM1570 固件为 S2ISP-01.43.00，被正确标记为 `collected-unverified` 并给出警告。
- `MacBook8,1`，macOS 10.10.5，非 T2（Wi-Fi `14e4:43a3`，BCM4350C2）：2026-12-24 headless
  `--collect` 实机通过；字段与 SSH 原始数据一致（Core M-5Y31 / 8 GiB / HD 5300 / CS4208 layout 100 /
  BCM4350C1 UART）。本机 `AppleCameraInterface 5.36.0` 解出旧 S2ISP-01.40.00，工具正确标记
  `collected-unverified`；`SHA256SUMS` 9/9 通过，包内无序列号/UUID。

> 尚未在真实 macOS 10.8.5 上启动整包（包括 GUI）验收；构建部署目标为 10.8，该机器仍属待真机验收项。
> 非 T2 机型已由 `MacBook10,1` / macOS 13.7.8 与 `MacBookPro12,1` / macOS 10.11.6 验证。

## 应用图标

应用图标采用 MacBook 复活计划品牌主头像（`assets/avatar.svg`，MacBook 轮廓 + 新生闪点），来源为
`amonisachicken/macbook-revived-brand` v1.1.0（commit
`853bc19782e24e97c4bc5055983f42606f995d9a`）。只按 macOS 图标规范加透明安全区和圆角蒙版，
未改色、未重绘 Logo、未加文字或额外描边/阴影。品牌规范见
[`MacBook-Revived-Brand`](https://github.com/amonisachicken/macbook-revived-brand)。

## 收集边界

| 项目 | 是否收集 | 说明 |
|---|---|---|
| 机型标识、macOS 版本/build、T2/T1、CPU、内存、GPU/显示、Boot ROM/系统固件、SMC | 是 | 只写结构化事实，不写完整 `ioreg`，不收集序列号/UUID |
| Wi‑Fi PCI/芯片、蓝牙芯片/传输、音频 codec/layout、摄像头 PCI/传输 | 是 | 用于填写机型库和判断固件需求 |
| T2 Wi‑Fi | 是，按 `ioreg RequestedFiles` | 只取请求的那组 Apple 变体（通常固件/CLM/TxCap/NVRAM 四项），不复制整棵 `/usr/share/firmware/wifi` | 
| BCM1570 FaceTime HD | 是 | 非 T2/UVC 机型；从 `AppleCameraInterface.kext` 或系统 KernelCollection 取 ISP 固件 | 
| 普通非 T2 Wi‑Fi | 否 | 由 `linux-firmware`、内核驱动或 `broadcom-wl` 提供 |
| 蓝牙 `.hex`/`.dfu`/`.hcd` | 否 | Apple 格式通常不能给 Linux 用；部分 T2 机型的特殊蓝牙固件见“已知限制” |
| EFI/SMC、NFC、iBridge、T2 t302、SSD 控制器、完整 KernelCollection | 否 | 与 Linux 安装无关，且很多需要挂载 EFI/提权 |

输出：
- 只有 `RequestedFiles` 明确请求的 T2 文件；
- T2 的 `wifi-map.tsv` 保持现有 `install-t2-wifi-firmware.sh` 的列格式；
- 摄像头写 `firmware/facetimehd/firmware.bin`；
- 每个采集/未采集结论都写入 `firmware/manifest.tsv`。

## 包结构

```text
~/Desktop/MacBook-<slug>-<YYYYMMDD-HHMMSS>/
├── README.md
├── summary.md
├── facts.json
├── SHA256SUMS
├── hardware/                 # summary.md / facts.json 的副本，便于并入 models/<slug>/
├── firmware/
│   ├── manifest.tsv
│   ├── README.md
│   ├── wifi-map.tsv
│   ├── macos-only/t2/requested-files.txt
│   ├── macos-only/share-firmware/wifi/<chip>/<requested files>
│   └── facetimehd/firmware.bin        # 仅适用机型
└── MacBook-<slug>-<time>.zip
```

根目录的 `summary.md` / `facts.json` 与 `hardware/` 内是同一份内容。桌面同时留下目录和 zip；
可以只带 zip，也可以把 `firmware/`、`hardware/` 直接并入 `models/<slug>/`。

### 隐私

- 目录权限为 `0700`；T2 的 NVRAM 源文件和整包 zip 为 `0600`。
- 不写本机序列号或 UUID。T2 的板级 NVRAM **本身含本机 Wi‑Fi MAC**，这是让 Wi‑Fi 工作的必要材料，
  但不能再公开分发或上传。
- 摄像头固件和 `firmware/macos-only/` 是 Apple 版权材料，仅限本机个人使用。

## 构建

只在 macOS 上构建，构建机需要 Command Line Tools；目标机不需要。

```bash
cd apps/macos-collector
./build.sh                       # 默认输出到 cache/macos-collector/
./build.sh --out /tmp/mbc-dist   # 临时输出
```

`build.sh` 会：

1. 用 `clang -mmacosx-version-min=10.8 -arch x86_64` 编译；
2. 用 `AppIcon.iconset` 生成 `AppIcon.icns`；
3. 组装 `Intel Mac 机型适配实用工具.app`；
4. ad-hoc 签名并验证；
5. 用 `ditto` 生成 `Intel-Mac-机型适配实用工具-1.0.3.zip`，解压后再验签名。

## 测试

```bash
# 用当前 Mac 做 headless 采集、校验和、隐私、T2 map 检查
apps/macos-collector/tests/smoke.sh \
  "/path/to/Intel Mac 机型适配实用工具.app" \
  "/path/to/AppleCameraInterface"

# 只验证摄像头 Mach-O 段（不依赖本机摄像头硬件）
"/path/to/App/Contents/MacOS/IntelMacAdapter" \
  --test-camera-direct /path/to/AppleCameraInterface /tmp/camera.bin

# 只验证当前系统的 KernelCollection 路径（macOS 11+）
"/path/to/App/Contents/MacOS/IntelMacAdapter" \
  --test-camera-current /tmp/camera.bin

# 用任意 T2 固件目录和一条 RequestedFiles 记录验证命名规则
"/path/to/App/Contents/MacOS/IntelMacAdapter" \
  --test-t2-plan /path/to/firmware/wifi /path/to/requested-files-line.txt
```

UI 自动化验收使用两个环境变量（默认不设置）：

```bash
open -n --env MB_COLLECTOR_AUTOSTART=1 \
     --env MB_COLLECTOR_OUTPUT_PARENT=/tmp/mbc-ui-test \
     "/path/to/Intel Mac 机型适配实用工具.app"
```

`MB_COLLECTOR_OUTPUT_PARENT` 只用于测试；正常运行时应用固定写桌面。

## 已知限制

- **T2 蓝牙**：MacBookPro15,4、MacBookPro16,3、MacBookAir9,1 在 Linux 上可能还需要 T2 蓝牙固件。
  本工具明确警告并标记 `missing`，但不采集；请另用 t2linux `firmware.sh` 或后续版本。
- **BCM43602 NVRAM**：`MacBookPro11,5` / `12,1` 实测免板级 NVRAM；`MacBookPro13,2` /
  `13,3` / `14,2` / `14,3` 需要含真实 MAC 的 NVRAM；其它机型先提示核对。应用按机型告警，
  但不采集或伪造该 NVRAM。
- **旧 macOS 的摄像头固件**：如 macOS 10.11.6 只提供 S2ISP-01.43.00、macOS 10.10.5 只提供
  S2ISP-01.40.00，而项目验证过的是 5.60.0（S2ISP 1.57.00）。工具仍保留该旧固件作证据，但会标记
  `unverified` 并警告，勿直接替换已验证版本。
- **未做全量备份**：不取 EFI/SMC、NFC、iBridge、t302、无关 Broadcom 固件。
- **只发布 x86_64**：工程只面向 Intel Mac；不提供 arm64 原生切片。
- **签名**：当前构建机没有 Developer ID，因此只有 ad-hoc 签名，未公证。经 USB 拷贝通常可直接运行；
  若经浏览器下载，首次打开可能需右键“打开”，或把应用移到“应用程序”后在系统设置中允许。
  要做到无提示双击，需用 Developer ID 签名并公证（构建时联网，运行时不联网）。
- **摄像头 KC 路径**：依赖系统自带的 `kmutil inspect` 输出格式；macOS 12.7.6 已实测，
  其它系统版本仍需按上面的测试命令复核。

## 源码布局

```text
src/main.m           CLI/调试入口 + 图形程序入口
src/MBAppDelegate.*  AppKit 界面
src/MBCollector.*    探测、决策、文件写入、打包
src/MBT2Wifi.*       RequestedFiles 解析与 t2linux 命名规则
src/MBFirmware.*     Mach-O/KC 摄像头 ISP 固件提取与 zlib 解压
src/MBUtilities.*    工具调用、SHA-256、JSON、文本解析
tests/smoke.sh       在 macOS 上执行的烟雾测试
Info.plist           应用元数据（LSMinimumSystemVersion=10.8）
AppIcon.*            图标源与 iconset
build.sh             构建、ad-hoc 签名、zip 与签名复验
```

## 与仓库现有流程的关系

现有 `ssh` 采集（`scripts/macos/collect.sh`、`extract-firmware.sh`）和目标机完整归档方式保持不变。
本应用只适合“目标机可启动到 macOS 桌面、但无法稳定联网/不想做 SSH 操作”的场景。它不替代
`AGENTS.md` 第 0 条的完整新机入库要求。
