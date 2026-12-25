# Chromium 可用性验收（2026-12-12）

> MacBookAir3,1 / Debian 13 / 2 GB RAM / X11 / 软件渲染。

## 结论

**Chromium GUI 和 PWA runtime 都可用。**

| 项目 | 结果 |
|---|---|
| Chromium 版本 | 156.0.8078.149 |
| 普通窗口 | ✅ 可启动、可渲染、可输入地址 |
| PWA runtime | ✅ `webapp-launch file:///...` 打开独立应用窗口 |
| 全局菜单 | ✅ 顶部显示 Chromium 菜单 |
| 沙箱 | ✅ 正常（不带 `--no-sandbox`） |
| GPU | ❌ nouveau/VAAPI 初始化失败；自动回退软件渲染 |
| 首次启动 | 约 15 秒（1.4 GHz Core 2 Duo） |
| 主进程内存 | 约 240 MB RSS；测试时系统 available 约 685 MB |

![Chromium 普通窗口](assets/chromium.png)

![Chromium PWA 窗口](assets/chromium-pwa.png)

## 启动崩溃与修复

最初 Chromium 启动约 1 秒后 `段错误`，无窗口。当时发现
**appmenu-gtk-module 被重复加载**会触发；但 2026-12-16 在 MacBookAir5,1
上进一步复测：

- 即使唯一来源是 `~/.config/gtk-3.0/settings.ini`，Chromium 156 仍段错误；
- 即使唯一来源是 XSettings `/Gtk/Modules`，也会段错误；
- **只有通过 `GTK_MODULES` 环境变量加载一次才稳定。**

因此现在的配置是：

1. 普通 GTK 应用：`~/.config/gtk-3.0/settings.ini` 保留模块；
2. XSettings `/Gtk/Modules` **删除**（属性不存在；空字符串会覆盖 settings.ini）；
3. `/etc/environment`、`environment.d`、`profile.d` 不提供 `GTK_MODULES`；
4. `/usr/local/bin/chromium` wrapper 设置 `GTK_MODULES=appmenu-gtk-module`，
   并把 `XDG_CONFIG_HOME` 指向不含 `settings.ini` 的私有目录；
5. 默认 Chromium profile 仍为 `~/.config/chromium`（wrapper 显式传入/保留）；
6. 桌面文件改用 wrapper。

这样普通 GTK 应用（Mousepad/Thunar/xfce4-terminal）和 Chromium 都只有一个模块来源，
且 Chromium 不再段错误。详见 `docs/04-global-menu.md`。

## 可复现测试

```bash
# 普通窗口
chromium --user-data-dir=/tmp/chromium-test \
  --no-first-run --no-default-browser-check \
  file:///tmp/chromium-test.html

# PWA runtime
webapp-launch file:///tmp/chromium-test.html
```

测试页内容：

```html
<!doctype html><meta charset="utf-8"><title>Chromium Legacy Test</title>
<h1>Chromium 可用性测试</h1>
<p>如果你看到这段文字，Chromium 的 X11 渲染正常。</p>
```

## 已知非阻塞问题

- `nouveau_screen_create ... failed`、`vaInitialize failed`：GPU/VAAPI
  不可用，Chromium 回退软件渲染，不影响显示。
- 用浏览器策略把首页设成 `https://www.hao268.com/` 时，首次启动可能显示
  `Privacy error`（证书/网络问题），不是 Chromium 崩溃。
- 2 GB 机器上同时开很多标签页仍可能吃紧；建议一次少量标签，配合 zram/earlyoom。

## 选型结论

与 Firefox 的对比和最终选型见 [`docs/12-browser-selection.md`](12-browser-selection.md)。

## 低内存机型的 wrapper 参数（2026-12-24）

- `configs/apps/chromium-wrapper` 会读取 `/proc/meminfo`；当 `MemTotal < 2.5 GiB`
  （2 GB 级老机型）时，自动追加：
  `--renderer-process-limit=2 --disable-features=BackForwardCache`。
  目的是降低 Chromium 的渲染进程数与导航后页面缓存占用；4 GB / 8 GB 机型不受影响。
- 已安装的 `/usr/local/bin/chromium` 与仓库源同步（backup:
  `/usr/local/bin/chromium.bak.perf.20261224-145254`，见
  [`docs/38`](38-macbookpro5-1-hdd-performance.md)）。
- 验收：启动 Chromium 后 `pgrep -a -f /usr/lib/chromium/chromium` 的 command line
  中应能看到两个参数；PWA 仍走同一 wrapper。
