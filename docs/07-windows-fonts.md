# Windows 字体注入

## 1. 来源

从本机 Windows 容器（`ssh win`，Windows 10.0.19044）的 `C:\Windows\Fonts` 捕捉：

| 项 | 值 |
|---|---|
| Windows 可用字体 | 151 个（133 `.ttf` + 18 `.ttc`） |
| 体积 | 约 398 MB |
| 排除 | 192 个 `.fon` 位图字体（Linux/FreeType 不加载，约 4.9 MB） |
| 用户字体目录 | 空（没有额外安装的字体） |

覆盖的常见家族：Arial、Times New Roman、Calibri、Cambria、Consolas、Segoe UI、Tahoma、
Verdana、Georgia、Trebuchet MS、Impact、Comic Sans MS、Bahnschrift、Sitka、Yu Gothic、
Microsoft YaHei（微软雅黑）、SimSun（宋体）、SimHei（黑体）、DengXian（等线）、
FangSong（仿宋）、KaiTi（楷体）、Microsoft JhengHei、MingLiU 等。

## 2. 缓存

```text
cache/windows-fonts/
├── fonts/            151 个 ttf/ttc（约 398 MB，已 .gitignore）
├── manifest.tsv      文件、大小、SHA256、fontconfig 家族名
├── checksums.sha256  字体文件校验
└── README.md         本说明的精简版
```

字体二进制**不进 Git**（Windows 字体版权归 Microsoft，且体积大）。跨机器时：

```bash
rsync -a cache/windows-fonts/ newhost:~/intel-macbook-linux-tricks/cache/windows-fonts/
```

## 3. 安装

`bootstrap.sh` 默认注入：

```bash
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 跳过
sudo ./scripts/cachyos/bootstrap.sh --no-windows-fonts
```

单独安装：

```bash
sudo ./scripts/cachyos/install-windows-fonts.sh          # 系统级 /usr/share/fonts/windows
sudo ./scripts/cachyos/install-windows-fonts.sh --user amon  # 仅该用户
sudo ./scripts/cachyos/install-windows-fonts.sh --dry-run
```

脚本会复制 ttf/ttc/otf、跑 `fc-cache -f`，并检查 fontconfig 是否识别到 `Microsoft YaHei`。

## 4. 验证

```bash
fc-list --format '%{family}\n' | grep -i "Microsoft YaHei"
fc-list --format '%{family}\n' | grep -i "Segoe UI"
fc-match "Segoe UI"
fc-match "Microsoft YaHei"
```

在浏览器里打开指定 `font-family: "Segoe UI", "Microsoft YaHei"` 的页面，应直接命中本地字体。

## 5. 重新捕捉

```bash
docker start windows            # 容器需运行
./scripts/capture-windows-fonts.sh
./scripts/capture-windows-fonts.sh --with-fon   # 连 .fon 一起缓存
```

脚本会：SSH → `tar` 打包 `C:\Windows\Fonts` → scp 回本机 → 筛选 → 生成 manifest/checksums。
执行完会删除 Windows 侧的临时 tar。

## 6. 注意

- **版权**：Windows 字体仅限个人设备使用，不要再分发；仓库公开前确认 `fonts/` 未被提交。
- 字体安装是系统级的，卸载：`sudo rm -rf /usr/share/fonts/windows && sudo fc-cache -f`。
- 某些网页会按 `Helvetica`/`Arial` 回退，装完后 Arial 直接可用，渲染会更接近 Windows。
