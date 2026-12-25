# NetworkManager Applet 未显示：诊断与修复

> 2026-12-14。现象：XFCE panel 的 systray 在，但没有 Wi-Fi/网络图标。

## 1. 结论

不是包缺失，也不是 panel 没有 systray。

- 已安装：`network-manager-applet 1.36.0-3+b1`
- 未安装的 `network-manager-gnome` 只是过渡包，不是问题
- panel 已加载 `systray` 插件（plugin-22）
- 登录时 `nm-applet` 曾经启动并注册 agent，但随后 **segfault**
- XFCE autostart 不会自动重启崩溃的 applet，所以 panel 里没有图标

日志：

```text
14:44:06 NetworkManager: agent[...org.freedesktop.nm-applet/1000]: agent registered
14:44:10 kernel: nm-applet[1621]: segfault at ... error 14 likely on CPU 0
```

之后 `nm-applet` 进程不存在；手动启动则正常，图标出现在 systray 中，
说明 D-Bus、NetworkManager、panel 托盘都正常。

## 2. 根因判断

这是**登录启动阶段的瞬时崩溃/时序问题**，不是配置缺失。  
由于没有 coredump，无法从日志定位到具体崩溃函数；但从行为看，
panel/systray 尚未完全稳定时 applet 已经注册并崩溃，随后无人重启它。

## 3. 修复

新增延迟启动 + 失败重试：

- `/usr/local/bin/nm-applet-delayed`
  - 先等 5 秒让 panel/systray 稳定
  - `nm-applet` 非 0 退出时最多重试 3 次
  - 正常退出（0）不重试
- 用户级 autostart 覆盖：
  - `~/.config/autostart/nm-applet.desktop`
  - `Exec=/usr/local/bin/nm-applet-delayed`
  - `OnlyShowIn=XFCE;`

手动拉起后当前面板图标已恢复；下次登录由延迟启动脚本接管。

## 4. 仓库文件

- [`configs/apps/nm-applet-delayed`](../../configs/debian/apps/nm-applet-delayed)
- [`configs/autostart/nm-applet.desktop`](../../configs/debian/autostart/nm-applet.desktop)
- [`scripts/debian/install-nm-applet-autostart.sh`](../../scripts/debian/install-nm-applet-autostart.sh)

安装：

```bash
sudo ./scripts/debian/install-nm-applet-autostart.sh
```

## 5. 备注

- 没有改 panel 的 plugin 配置；`systray` 本来就是好的。
- 没有卸载/重装 `network-manager-applet`，因为包和文件都正常。
- 若以后仍出现启动崩溃，下一步应安装 `systemd-coredump` 或用
  `ulimit -c unlimited` 抓 core，定位具体函数。
