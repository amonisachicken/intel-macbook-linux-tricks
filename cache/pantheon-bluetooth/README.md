# pantheon-bluetooth 面板图标补丁

## 为什么需要

CachyOS 的 `wingpanel 8.0.4` + `wingpanel-indicator-bluetooth 8.0.0` 组合下，
右上角蓝牙图标可能不显示（蓝牙本身功能正常）。

原因不是图标主题，而是 indicator 的 `visible` 在启动竞态中没有被置为 `true`。
本补丁基于上游 `elementary/panel-bluetooth` 源码做了最小修改：

1. `Wingpanel.ServerType` → `Wingpanel.IndicatorManager.ServerType`
   （匹配 wingpanel 8.0.4 的 vapi）；
2. 在 `Indicator.construct` 中补 `visible = true`。

## 文件

| 项 | 值 |
|---|---|
| 文件 | `libbluetooth.so` |
| 大小 | 232,088 字节 |
| SHA256 | `0321767215c9a97c45293f52f2733f0e4bd5287f1e97ed072ee2f510bca27193` |
| 来源 | `elementary/panel-bluetooth` main @ `77bce233ec3153e96702780011d6f3df648b11af` |
| 许可 | GPL-2.0（与上游一致） |

构建：

```bash
git clone https://github.com/elementary/panel-bluetooth
cd panel-bluetooth
# 应用上述两处修改
meson setup build --prefix=/usr --buildtype=release
ninja -C build
DESTDIR=/tmp/bt-install ninja -C build install
```

## 安装

```bash
sudo ./scripts/cachyos/install-bluetooth-indicator.sh
sudo ./scripts/cachyos/install-bluetooth-indicator.sh --dry-run
```

脚本会：

- 把现有 `/usr/lib/wingpanel-9/libbluetooth.so` 备份到 `/var/backups/macbook-revived/`；
- 安装补丁版；
- 把插件目录里误放的 `libbluetooth.so.*`（`.bak`、`.so.24px` 等）移出插件目录。

> **重要**：不要把 `.bak` / `.so.*` 备份留在 `/usr/lib/wingpanel-9/`。
> wingpanel 会把它们也当作插件加载，重复注册同一个 indicator，导致面板崩溃。

## 恢复原版

```bash
sudo pacman -S wingpanel-indicator-bluetooth
```

或从 `/var/backups/macbook-revived/` 找回备份。
