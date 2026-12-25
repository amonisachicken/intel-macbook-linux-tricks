# cache/ — 本地二进制与源码缓存

Pantheon 桌面所需的上游产物都放在这里，安装脚本只读本地文件，不依赖网络。

```text
cache/
├── MANIFEST.md                 版本、来源、SHA256、编译环境
├── checksums.sha256            完整性总表
├── pantheon-tweaks/            源码 + 本地编译的 .pkg.tar.zst + PKGBUILD
├── whitesur-icon-theme/        官方 tag 源码包
├── easysur-gtk-theme/          官方 release 预编译主题包
├── podium/                     官方 release 预编译二进制
├── salayatana-indicator/       wingpanel SNI 托盘指示器源码
├── easysur-qt-theme/           EasySur-Qt（Kvantum/qt6ct）源码
├── spark-store/                星火商店 5.3.6 + amber 依赖（本地包）
├── windows-fonts/              Windows 字体（fonts/ 约 398MB，不入 Git）
├── wallpapers/                 macOS 壁纸（images/ 676MB，不入 Git）
├── win7games/                  Windows 7 小游戏（92MB 包，不入 Git）
├── wine-theme/                 Wine Embedded 主题（msstyles 不入 Git）
├── pwas/                       Web App/PWA 清单与图标（icons 不入 Git）
├── macos-collector/            Intel Mac 机型适配实用工具（源码在 apps/，产物 .app + zip）
├── nvim-lazy/                  LazyVim/lazy.nvim 插件树（lazy.tar.zst，7.1MB）
├── pantheon-bluetooth/         wingpanel 蓝牙图标补丁（libbluetooth.so）
└── wine-games/                 PvZ/愤怒的小鸟/水果忍者（包不入 Git）
```

安装：`sudo ./scripts/cachyos/desktop-pantheon.sh`
校验：`cd cache && sha256sum -c checksums.sha256`
刷新：见 [MANIFEST.md](MANIFEST.md#刷新缓存)。
