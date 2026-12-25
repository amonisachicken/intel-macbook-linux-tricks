# <MODEL_ID> — 机型目录模板

完整流程见 **[CHECKLIST.md](CHECKLIST.md)**；最后用 `./scripts/check-model.sh <slug>` 自检。

复制本目录并改名（目录名 = 机型 slug，例如 `MacBookPro14,1` → `macbookpro14-1`），
或直接运行：

```bash
./scripts/new-model.sh "MacBookPro15,1" "MacBook Pro (15-inch, 2018)"
```

## 填什么

| 文件 | 内容 |
|---|---|
| `model.conf` | 机型元数据：DMI 标识、Wi-Fi/蓝牙/音频/摄像头 ID、所需驱动包 |
| `hardware.md` | 该机硬件实测报告（`collect.sh` 输出 + 人工结论） |
| `compatibility.md` | 该机兼容性与坑 |
| `config/` | **仅该机适用**的配置，按系统目录名放置，见下 |
| `firmware/` | 固件结论与备份（`extract-firmware.sh` 产物） |
| `hardware/` | 采集原始数据 |

## config/ 支持的子目录

`bootstrap.sh` 会把这些目录里的文件按同名映射安装到系统：

| 本目录 | 安装到 |
|---|---|
| `config/modules-load.d/` | `/etc/modules-load.d/` |
| `config/modprobe.d/` | `/etc/modprobe.d/` |
| `config/sysctl.d/` | `/etc/sysctl.d/` |
| `config/keyd/` | `/etc/keyd/` |
| `config/NetworkManager/` | `/etc/NetworkManager/conf.d/` |
| `config/tlp.d/` | `/etc/tlp.d/` |
| `config/udev.rules/` | `/etc/udev/rules.d/` |
| `config/mbpfan.conf` | `/etc/mbpfan.conf` |

通用（所有 Intel Mac 适用）的配置放仓库根的 `configs/`，不要放这里。

## 不要放什么

- 不要把 Apple 固件二进制提交进 Git（`.gitignore` 已排除，但请确认）。
- 不要放序列号、UUID、Wi-Fi 密码。
- 不要放只对某一次安装有效的路径（用户名、home 路径）。
