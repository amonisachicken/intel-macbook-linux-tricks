# 隐私处理：发布前改写了什么

这些档案是**逐台真机**写出来的：连过哪台机、哪个 IP、谁在验收、电池循环多少。
公开前把"能指到具体某个人/某台设备/某个现场"的部分全部改写了，**技术结论一个没动**。

改写由 `.export/` 下的导出脚本自动完成（不入库，因为映射表本身含真实值），
并在发布前用特征串复扫过一遍，命中数为 0。

## 1. 改写类别

| 类别 | 原文形态 | 发布形态 | 说明 |
|---|---|---|---|
| 家庭/办公 Wi-Fi 名 | 真实 SSID、含号码片段的 SSID | `Home_5G` / `Home` / `Office_5G` / `Office` | 信道、频率（如 5745 MHz / 149）、RSSI、国家表 flags 全部保留——这些才是排查用的信息 |
| AP 与本机 MAC | `XX:XX:…` 真实 BSSID / 网卡 / 蓝牙地址 | `AA:BB:CC:DD:EE:01` 起按出现顺序编号 | 同一文件内同一设备编号一致，可交叉对照；编号表不发布 |
| 内网地址 | 现场 LAN 段与逐台 DHCP 地址 | `192.0.2.0/24`（TEST-NET-1），末段保留 | 保留末段是为了区分"哪台机当时是哪个地址"这一叙事 |
| 管理隧道地址 | WireGuard 管理段与对端 | `198.51.100.0/24`（TEST-NET-2） | 私钥/PresharedKey 原本就没进过任何文档 |
| 机器名 | 含个人名的 mDNS 主机名（`*.local`）与设备昵称 | `mb-pro-06.local` / `mb-air-17` 一类通用名 | 编号只用于区分不同设备，不对应真实名称 |
| 账户名 | 交付机的真实用户名 | `owner` | "谁验收的"这类叙述改成 `owner` / `本机验收`，事实与日期保留 |
| 绝对家目录 | `/home/<真实用户>/…` | `$HOME/…`（脚本）或 `~/…`（文档） | 脚本里改用环境变量，读者可直接跑 |
| 采集临时目录 | `/tmp/mac-all-fw-<名字>` | `/tmp/mac-all-fw-owner` | — |
| 主机名指纹 | 采集清单里的 `host=<工作机名>` | `host=<capture-host>` | — |
| 分区 / 机器 UUID | btrfs UUID、`IOPlatformUUID` | `<uuid-redacted>` | 公开分区 UUID 会让别人以为可以照抄，也泄露机器身份；`fstab` 类配置本来就用占位符 |
| 序列号 | 从未写入任何文档 | — | 原始 `ioreg`/`system_profiler` 落在 `hardware/raw/`，整目录不发布 |
| 分区类型 GUID、上游 Message-ID | `7C3457EF-…`（HFS+ 类型）、lore.kernel.org 的公开 Message-ID | 原样保留 | 这些是标准值/公开引用，不是身份标识 |
| 维护者 GitHub 账号 | 上游仓库地址、脚本默认仓库名 | 原样保留 | 这是有意公开的作者身份 |

## 2. 未删的东西（有意保留）

- **交付机是别人的机器**这件事：档案里写"用户验收/`owner` 手动试听正常"，不写姓名；
  这是逐机型结论可信度的一部分（实测 vs 推断），删掉会让知识失真。
- 电池循环数、设计容量、`Service Battery` 之类状态：属于机型寿命经验，不涉及身份。
- Boot ROM / SMC 版本、`ioreg` 的 `RequestedFiles`、固件 SHA256：这是复现的关键。
- 上游作者与公开链接（kernel 邮件列表、他人博客、发行版 bug 单）：属于出处。
- 时间戳：改为只保留日期与时长，具体到分钟的现场时刻在无技术作用时被简化。

## 3. 加你自己的机型时怎么做

`scripts/new-model.sh` 建出来的目录里，`hardware/raw/` 与 `firmware/macos-only/`
已经在 `.gitignore` 里。剩下要注意三条：

1. `model.conf` 里**不放**序列号、`IOPlatformUUID`、Wi-Fi PSK、密码——
   `scripts/check-model.sh` 会直接按字段名报错（`SERIAL/UUID/PASSWORD/PSK`）。
2. 文档里写网络现场时用你的 SSID 占位名，别贴真实 BSSID；需要区分信道就写信道。
3. 提交前跑一遍：

```bash
./scripts/check-model.sh --all
grep -rniE '([0-9a-f]{2}:){5}[0-9a-f]{2}' --include='*.md' models/ | grep -v 'AA:BB:CC'
grep -rnE '\b(192\.168|10\.[0-9]+\.0)\.[0-9]+\b' --include='*.md' models/ docs/
```

## 4. 如果发现漏了什么

开 issue 或直接 PR，标题带 `privacy`。凡是身份/地址/序列号类的报告，我会按
最高优先级处理并 force-rotate 该次发布——知识可以等，你的机器不能。
