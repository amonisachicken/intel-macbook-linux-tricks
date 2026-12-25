# Pantheon Wi-Fi 密码框“闪一下”本地修复包

> 机器：MacBookPro13,2 / CachyOS；桌面：Pantheon Wayland
> 组件：`wingpanel-indicator-network 8.0.1-3.1`（GTK4 端口）
> 生成：2026-12-09

## 症状

点需要密码的 Wi-Fi，`NMAWifiDialog` 刚弹出时**闪一下/消失再出现**，之后可以输入。
日志里可能有：

```text
io.elementary.wingpanel: Trying to measure NMAWifiDialog ... for height of 288,
but it needs at least 354
```

## 根因

两个问题叠在一起：

1. **Wayland 下 `transient_for` 是异步附着的**。原代码先设 parent 再立刻
   `wifi_dialog.present()`，窗口会先以“无父窗口”映射，然后才被重新定位/附着，
   表现为刚出现时闪一下。
2. GTK4 在 288px 高度反复 measure 需要 354px 的对话框内容（布局循环）。

补丁同时做两件事：

- 去掉 `wifi_dialog.transient_for` / `hidden_dialog.transient_for`，让 NMA 自己居中；
- `set_size_request (480, 420)`，避免 288px measure 循环。

## 文件

| 文件 | 说明 |
|---|---|
| `libnetwork.so` | 已打补丁的 wingpanel 网络插件（643 KB） |
| `libnetwork.so.orig` | 原版插件备份（227 KB） |
| `wingpanel-wifi-no-flash.patch` | 源码补丁 |
| `wingpanel-indicator-network-patched-src.tar.gz` | 打补丁后的完整源码（8.0.1 + GTK4 端口） |
| `fix-wingpanel-network.sh` | 一键安装/恢复补丁插件 |
| `SHA256SUMS` | 校验 |

## 一键修复

```bash
sudo ~/wingpanel-network-patch/fix-wingpanel-network.sh
# 只检查
sudo ~/wingpanel-network-patch/fix-wingpanel-network.sh --dry-run
```

脚本会备份当前 `/usr/lib/wingpanel-9/libnetwork.so`，安装补丁版，然后重启
`io.elementary.wingpanel`。面板会短暂消失再恢复，不会关闭应用窗口。

**前置条件**：Wi-Fi 密码框还需要 `nm-applet` 作为 NetworkManager 认证代理：

```bash
pgrep -a nm-applet || nm-applet --indicator &
```

本机已安装 `network-manager-applet`，并写入系统/用户 autostart。

## 验证

点需要密码的 Wi-Fi：

- 窗口应稳定出现，不再先闪一下；
- 能输入密码并连接；
- 日志里不应再持续出现 `Trying to measure NMAWifiDialog`。

## 系统更新覆盖后

`pacman -Syu` 更新 `wingpanel-indicator-network` 会把插件覆盖回原版，重跑：

```bash
sudo ~/wingpanel-network-patch/fix-wingpanel-network.sh
```

如果新版本 wingpanel 的插件 ABI 变了，补丁 `.so` 可能不兼容，需要从源码重建：

```bash
sudo pacman -S --needed base-devel meson ninja vala gtk4 granite7 libnma-gtk4 \
  libnm networkmanager polkit wingpanel
mkdir -p /tmp/wingpanel-network && tar xf ~/wingpanel-network-patch/wingpanel-indicator-network-patched-src.tar.gz -C /tmp/wingpanel-network
cd /tmp/wingpanel-network
meson setup build --prefix=/usr
ninja -C build
sudo install -m755 build/libnetwork.so /usr/lib/wingpanel-9/libnetwork.so
pkill -u "$USER" -f io.elementary.wingpanel
```

## 恢复原版

```bash
sudo install -m755 ~/wingpanel-network-patch/libnetwork.so.orig /usr/lib/wingpanel-9/libnetwork.so
pkill -u "$USER" -f io.elementary.wingpanel
```

恢复后“刚弹出闪一下”的问题会回来。
