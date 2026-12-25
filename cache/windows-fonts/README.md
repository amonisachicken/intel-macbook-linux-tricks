# Windows 字体缓存

从本机 Windows 容器（`windows`，Windows 10.0.19044）的 `C:\Windows\Fonts` 捕捉，
供新机 CachyOS 安装时注入。

| 项 | 值 |
|---|---|
| 字体文件 | 151 个（133 `.ttf` + 18 `.ttc`） |
| 体积 | 约 398 MB |
| 清单 | `manifest.tsv`（文件名/大小/SHA256/家族名） |
| 校验 | `checksums.sha256` |
| 未包含 | 192 个 `.fon` 位图字体（Linux/FreeType 不加载，约 4.9 MB） |

包含常见 Windows 字体：Arial、Times New Roman、Calibri、Cambria、Consolas、Segoe UI、
Tahoma、Verdana、Georgia、Microsoft YaHei（微软雅黑）、SimSun（宋体）、SimHei、DengXian、
Microsoft JhengHei、MingLiU 等。

## 安装

```bash
# 随整机配置（默认开启）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 单独安装（系统级）
sudo ./scripts/cachyos/install-windows-fonts.sh

# 只给某个用户
sudo ./scripts/cachyos/install-windows-fonts.sh --user <name>

sudo ./scripts/cachyos/install-windows-fonts.sh --dry-run
```

安装到 `/usr/share/fonts/windows`（用户模式为 `~/.local/share/fonts/windows`），
然后 `fc-cache -f`。

验证：

```bash
fc-list | grep -i "Microsoft YaHei"
fc-list | grep -i "Segoe UI"
```

## 重新捕捉

```bash
docker start windows          # 容器需运行
./scripts/capture-windows-fonts.sh
./scripts/capture-windows-fonts.sh --with-fon   # 连 .fon 一起
```

## 注意

- **版权**：Windows 字体归 Microsoft 所有，仅限个人设备使用，**不要公开分发**。
- 字体文件已在 `.gitignore` 中排除，不会进 Git；跨机器请用 `rsync` 拷贝
  `cache/windows-fonts/fonts/`，或自行打包。
- 若需要与 Windows 完全一致的字体替换（例如网页指定 Segoe UI），安装后 fontconfig
  会按家族名直接匹配，无需额外别名。
