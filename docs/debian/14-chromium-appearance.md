# Chromium 外观探测（2026-12-12）

> 本轮只探测，未在 Air 上改动 Chromium 外观设置。

## 结论

**当前 Chromium 使用 GTK 外观。**

| 模式 | 状态 |
|---|---|
| GTK | **当前启用** |
| Classic（经典） | 否 |
| Qt | 不支持 |

## 证据

当前用户 profile：

```text
~/.config/chromium/Default/Preferences
extensions.theme = {"system_theme": 1}
browser.theme    = 不存在
```

`extensions.theme.system_theme=1` 表示启用系统主题；在 Linux 上即 GTK 主题。
没有设置 Classic 主题，也没有 `browser.theme` 覆盖。

Debian Chromium 二进制：

```bash
ldd /usr/lib/chromium/chromium | grep -i qt
# no Qt libraries
```

Debian Chromium 是 GTK/Views 构建，不提供 Qt 外观选项。

## 仓库默认配置

- [`configs/chromium/appearance.conf`](../../configs/debian/chromium/appearance.conf)
- [`models/macbookair3-1/config/chromium/appearance.conf`](../../models/macbookair3-1/distros/debian/config/chromium/appearance.conf)

```ini
appearance = gtk
system_theme = true
classic = false
qt = false
qt_supported = false
```

## 截图差异：为什么你的窗口和文档里的不一样

之前文档里的截图来自**临时 profile**（`--user-data-dir=/tmp/...`）。临时 profile
没有 `extensions.theme` 键，Chromium 默认落回 **Classic**，所以显示
X/最小化/最大化三个窗口按钮。

你当前使用的**默认 profile** 有：

```text
extensions.theme.system_theme = 1
```

因此显示 **GTK** 外观：左上角是 EasySur/WhiteSur 的
红/黄/绿交通灯式窗口按钮。

| 当前默认 profile（GTK） | 临时 profile（Classic） |
|---|---|
| ![GTK](assets/chromium-gtk-window.png) | ![Classic](assets/chromium-classic-window.png) |

同一屏幕上的并排取证：

![GTK 与 Classic 对比](assets/chromium-gtk-vs-classic.png)

所以：

- 你看到的窗口：**GTK**（默认 profile）
- 我之前的截图：**Classic**（临时 profile）
- 两者不是同一 profile；不是主题被改坏，也不是 Qt。

## 新机默认 profile

2026-12-16 在 MacBookAir5,1 上首次安装时，Chromium 默认 profile 还不存在。
为了让新机直接采用 macOS 风格，已在首次启动前写入：

```json
{"extensions":{"theme":{"system_theme":1}}}
```

到 `~/.config/chromium/Default/Preferences`，并确认默认 profile 使用 GTK，
窗口按钮在左上。全新 profile 若没有这个键，仍可能回落到 Classic；
需要 GTK 外观时按上面键写入后重启 Chromium。

2026-12-20 在 MacBookAir4,2 上发现一个时序细节：若在首次 profile 初始化前只写
这段 JSON，首次启动可能重写 `Preferences` 并丢掉 `extensions.theme` 键。
profile 初始化后再写入，关闭 Chromium 后复验可以保留；4,2 当前默认 profile
已为 `system_theme=1`。新机首启后若该键为空，按上述键补写并重启/复验即可；
首次启动若弹 “Unlock Login Keyring”，用登录密码解锁或取消后继续。
详见 [`docs/31`](31-macbookair4-2-optional-layer.md)。

## 说明

- 本轮没有修改 Air 上的 `~/.config/chromium/Default/Preferences`、
  系统主题或 Chromium 启动参数。
- 如果以后要固定为 Classic，需要显式关闭系统主题；当前记录只描述现状。
