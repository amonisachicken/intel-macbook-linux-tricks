# 本地缓存清单

> 目的：Pantheon 桌面所需的东西全部可离线安装；GitHub 不稳定时也不影响复现。
> 安装入口：`scripts/cachyos/desktop-pantheon.sh`（或 `bootstrap.sh --desktop pantheon`）。

## 内容

| 组件 | 版本 | 缓存文件 | SHA256 | 校验来源 |
|---|---|---|---|---|
| pantheon-tweaks（源码） | 2.6.0 | `pantheon-tweaks/pantheon-tweaks-2.6.0.tar.gz` | `70cddaf20135c105908df06b41ea5973e0a22df2f056e6436bfffab50f42ad3d` | GitHub tag `2.6.0` |
| pantheon-tweaks（二进制包） | 2.6.0-1 | `pantheon-tweaks/pantheon-tweaks-2.6.0-1-x86_64.pkg.tar.zst` | `c7675ea9ba7c090be0e0d5ebd491d6a947fa1ee9c587747ac3262d109e413f08` | 本机编译 |
| WhiteSur 图标主题 | tag `2026-09-10` | `whitesur-icon-theme/WhiteSur-icon-theme-2026-09-10.tar.gz` | `406c9cd59705583f1754b0eaca96cc48bafda042b88ef143f16d8ae1820ecd95` | GitHub tag |
| EasySur GTK 主题 | v1.1.0（预编译） | `easysur-gtk-theme/EasySur-v1.1.0-themes.tar.xz` | `3337602b367793954f4be7172fcf210b2d60bc3d90dc577d0e94529e8d08497f` | 与上游 `SHA256SUMS` 一致 |
| Podium | v0.1.3（预编译） | `podium/podium-launcher-x86_64-linux.tar.gz` | `e5b177861e366fd7a8e88f793e5f602b97eb86feea582c18dce100f55fe4f532` | 与上游 `.sha256` 一致 |
| Salayatana | v0.2.0（源码） | `salayatana-indicator/wingpanel-indicator-salayatana-v0.2.0.tar.gz` | `24814f164f75316ecccb0bca7ba0196fb27a0aa11a360aca5502e6bf63a7e40f` | GitHub tag `v0.2.0`（git archive） |
| EasySur-Qt | v0.8.0（源码） | `easysur-qt-theme/easysur-qt-theme-v0.8.0.tar.gz` | `ca5c9c65e7d58809fe928680fbc8bb6b787c590680ece246225d4af801c1bdd2` | GitHub tag `v0.8.0`（git archive） |
| wingpanel 蓝牙图标补丁 | 8.0.0/8.0.4 | `pantheon-bluetooth/libbluetooth.so` | `0321767215c9a97c45293f52f2733f0e4bd5287f1e97ed072ee2f510bca27193` | 本机编译（上游 main @ 77bce23 + visible 补丁） |
| FaceTime HD（BCM1570） | facetimehd-dkms 0.7.2 | `facetimehd/facetimehd-dkms-0.7.2-1-any.pkg.tar.zst` | `248df9a9fd0498741479513118e7fff9f613419dd287743502245d3c7ebbfa2d` | 本机构建（AUR 0.7.2） |
| FaceTime HD 校准数据 | facetimehd-data 5.1.5769 | `facetimehd-data/facetimehd-data-5.1.5769-2-any.pkg.tar.zst` | `4f7bbfd90f76c92cc52776413217df513dc0ac0421338833325a31a1390b3866` | AUR 构建 |
| Pantheon Camera v4l2 补丁 | 9.0.0-3 | `pantheon-camera/pantheon-camera-v4l2-9.0.0-3-x86_64.pkg.tar.zst` | `4ea3392cf895f3f04e581f177fc913dabf6ad304a79c76db5c2da85b14e53bce` | 上游 9.0.0 + v4l2/RW 补丁；x86-64-v2 构建（旧 9.0.0-2 为 v3，Sandy/Ivy 报 ISA 错） |
| Pantheon Camera 源码 | 9.0.0 | `pantheon-camera/pantheon-camera-9.0.0.tar.gz` | `25b0cbe415b1420f33d778719098d297d3d9c99853e6b5c034b60ced5c456ada` | 上游 tag 9.0.0（已含 v4l2/RW 补丁） |
| macos-collector（Intel Mac 机型适配实用工具） | 1.0.3 | `macos-collector/Intel-Mac-机型适配实用工具-1.0.3.zip` | `7b3fb8169c3226962243180653ee3209abe3ffae750c11d801e67d0ba83772c8` | 本机构建（`apps/macos-collector/`） |

完整性总表：`cache/checksums.sha256`，校验：

```bash
cd cache && sha256sum -c checksums.sha256
```

## pantheon-tweaks 的编译环境

| 项 | 值 |
|---|---|
| 源码 | GitHub `pantheon-tweaks/pantheon-tweaks` tag `2.6.0` |
| 工具链 | vala 0.56.19、meson 1.12.1、sassc 3.6.6、gcc 16.2.1 |
| 依赖 | gtk4 4.24.2、granite7 7.8.1、switchboard 8.0.3、glib2、pango |
| 包格式 | Arch `pkg.tar.zst`（`makepkg` 产出，含 schema/desktop/图标/metainfo） |

为什么不用 Flatpak：上游 2.0+ 官方只发 Flatpak；Arch/CachyOS 无对应包，旧 AUR 包是 GTK3 的 Switchboard 插件，已不适用。
本项目从源码编译成系统包，避免 Flatpak 运行时依赖，也便于缓存。

重建（一条命令）：

```bash
cd cache/pantheon-tweaks
./build.sh --check-only      # 只看依赖与版本，不编译
./build.sh                   # 编译 -> 冒烟测试 -> 更新 checksums/build-info
```

首次缺依赖时：

```bash
sudo ./build.sh --install-deps   # 装完退出
./build.sh                       # 普通用户编译
```

`build.sh` 会校验缓存源码的 SHA256、检查 GTK/Granite/Switchboard 版本、编译出 Arch 包，
解包跑 `--help` 冒烟测试，并自动更新 `cache/checksums.sha256` 与 `build-info.env`。
升级版本时同步修改 `PKGBUILD` 的 `pkgver`/`sha256sums` 与文件名。

## Intel Mac 机型适配实用工具

`Intel Mac 机型适配实用工具` 是目标机本地运行的装机准备补充工具，源码、构建和测试在
[`apps/macos-collector/`](../apps/macos-collector/README.md)，使用说明见
[`docs/19-macos-collector.md`](../docs/19-macos-collector.md)。

| 组件 | 版本 | 文件 | SHA256 | 说明 |
|---|---|---|---|---|
| Intel Mac 机型适配实用工具 | 1.0.3 | `macos-collector/Intel-Mac-机型适配实用工具-1.0.3.zip` | `7b3fb8169c3226962243180653ee3209abe3ffae750c11d801e67d0ba83772c8` | 2026-12-21 在 `Macmini8,1` / macOS 12.7.6 构建；x86_64，部署目标 10.8；ad-hoc 签名，未公证 |

解包后的 `macos-collector/Intel Mac 机型适配实用工具.app` 与 zip 内容对应；目标机不需要
Python/`strings`/Homebrew/Xcode。重建后同步本文件、`checksums.sha256` 和
`macos-collector/README.md` 中的哈希。

## 第三方专有应用层（本仓库不收录）

> 本节原有的专有桌面应用 / CLI agent 及其分发细则不在本仓库范围内；自有介质与可再分发边界见 [NON-FREE.md](../NON-FREE.md)。

## 其他本地包

| 包 | 版本 | 文件 | SHA256 |
|---|---|---|---|
| spark-store | 5.3.6-1 | `spark-store/spark-store-5.3.6-1-x86_64.pkg.tar.zst` | `f1ddc19ac01caa133e4a59750c608d5afa82f2ef1f33464e7f9a25f5b325ffc3` |
| amber-package-manager | 2.0.5-1 | `spark-store/amber-package-manager-2.0.5-1-x86_64.pkg.tar.zst` | 见 `checksums.sha256` |

星火商店的 AUR 5.3.6 源码地址损坏，本包是用真实 deb 重新打包的；排查记录见
[`spark-store/BUILD-NOTES.md`](spark-store/BUILD-NOTES.md)。

主包 105 MB，属"体积过大"，已从 Git 索引移除（见 `.gitignore`），仅保留本机；
克隆仓库后需 `rsync` 拷回 `cache/spark-store/`，或按 BUILD-NOTES 重新打包。

## 刷新缓存

```bash
# WhiteSur（tag 换成新版本）
curl -fL -o cache/whitesur-icon-theme/WhiteSur-icon-theme-<tag>.tar.gz \
  https://codeload.github.com/vinceliuice/WhiteSur-icon-theme/tar.gz/refs/tags/<tag>

# EasySur（预编译）
curl -fL -o cache/easysur-gtk-theme/EasySur-v<ver>-themes.tar.xz \
  https://github.com/amonisachicken/easysur-gtk-theme/releases/download/v<ver>/EasySur-v<ver>-themes.tar.xz

# Podium（预编译）
curl -fL -o cache/podium/podium-launcher-x86_64-linux.tar.gz \
  https://github.com/amonisachicken/podium/releases/download/v<ver>/podium-launcher-x86_64-linux.tar.gz

# EasySur-Qt（源码）
curl -fL -o cache/easysur-qt-theme/easysur-qt-theme-v<ver>.tar.gz \
  https://github.com/amonisachicken/easysur-qt-theme/archive/refs/tags/v<ver>.tar.gz

# Salayatana（源码；也可 git archive 生成）
curl -fL -o cache/salayatana-indicator/wingpanel-indicator-salayatana-v<ver>.tar.gz \
  https://github.com/amonisachicken/wingpanel-indicator-salayatana/archive/refs/tags/v<ver>.tar.gz
```

然后更新 `MANIFEST.md` 与 `checksums.sha256`。

## 版权

各组件遵循其上游许可（pantheon-tweaks GPL-3.0-or-later、WhiteSur/EasySur 见各自仓库、Podium 见其 LICENSE、Salayatana LGPL-2.1、EasySur-Qt GPL-3.0）。
本目录只是安装缓存，不改变许可；再分发前请确认各上游条款。
