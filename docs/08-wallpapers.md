# macOS 壁纸注入

## 1. 来源与规模

来自本机 `~/front/macos-wallpaper/`，按 macOS 版本分目录：

| 版本目录 | 说明 |
|---|---|
| `10.1` – `10.15` | Mac OS X 到 macOS Catalina 的默认壁纸 |
| `11` | macOS Big Sur |
| `NaturePatterns` | 自然纹理系列 |

共 **53 张**（37 JPG + 15 PNG + 1 HEIC），**676 MB**，含 5K/6K 分辨率原图。

## 2. 缓存

```text
cache/wallpapers/
├── images/            53 张原图（676 MB，已 .gitignore）
├── manifest.tsv       相对路径 / 大小 / SHA256 / 分辨率
└── checksums.sha256   图片校验
```

Apple 壁纸属于非自由素材且体积大，**不进 Git**。换机器：

```bash
rsync -a cache/wallpapers/ newhost:~/intel-macbook-linux-tricks/cache/wallpapers/
```

## 3. 安装布局

`install-wallpapers.sh` 会：

1. 原样复制到 `/usr/share/backgrounds/macos/<版本>/<文件>`（保留版本分组）；
2. 在 `/usr/share/backgrounds/` 顶层建符号链接 `macos-<版本>-<文件>`。

之所以要顶层链接：Pantheon/GNOME 的壁纸选择器通常只扫 `/usr/share/backgrounds` 这一层，
不递归子目录；有链接才能确保 53 张都出现在列表里。

## 4. 使用

```bash
# 随整机配置（默认）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 跳过
sudo ./scripts/cachyos/bootstrap.sh --no-wallpapers

# 单独安装
sudo ./scripts/cachyos/install-wallpapers.sh
sudo ./scripts/cachyos/install-wallpapers.sh --dry-run
sudo ./scripts/cachyos/install-wallpapers.sh --no-links   # 不建顶层链接
```

装完后：**设置 → 桌面 → 壁纸**，列表里会出现 `macos-*` 系列；也可以直接选
`/usr/share/backgrounds/macos/10.13/...` 下的文件。

## 5. 验证

```bash
find /usr/share/backgrounds/macos -type f | wc -l          # 53
ls /usr/share/backgrounds/macos-* | head
```

## 6. 重新缓存

```bash
./scripts/capture-wallpapers.sh
./scripts/capture-wallpapers.sh --from /path/to/other/wallpapers
```

脚本会复制、生成 manifest/checksums；`images/` 不会进 Git。

## 7. 版权

macOS 壁纸版权归 Apple，仅限个人设备使用，不要公开分发。
