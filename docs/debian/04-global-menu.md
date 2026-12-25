# 全局菜单（vala-panel-appmenu / xfce4-appmenu-plugin）

> 2026-12-12；2026-12-16 在 MacBookAir5,1 上修正 appmenu 加载方式。
> MacBookAir3,1 / Debian 13 / XFCE 4.20 / X11。

![XFCE 顶部面板：Apple 菜单 + Mousepad 全局菜单 + 托盘/时钟/主题切换](assets/global-menu.png)

## 结论

顶部面板显示**当前活动窗口的菜单**。实测：

- Mousepad：`Mousepad 文件(F) 编辑(E) 搜索(S) 视图(V) 文档(D) 帮助(H)`
- Chromium：`Chromium 网页浏览器 File Edit View History Tools Profiles Help`
- 桌面：`桌面 文件 文档 音乐 图片 视频`（见 `docs/10-desktop-global-menu.md`）

## 关键原则：appmenu 模块只能加载一次

`appmenu-gtk-module` 必须**每进程只加载一次**。Air 上曾同时存在 3～4 个来源，
Chromium 启动后段错误；但 2026-12-16 在 MacBookAir5,1 上进一步实测发现：
**即使唯一来源是 `settings.ini` 或 XSettings，Chromium 156 仍会段错误；只有通过
`GTK_MODULES` 环境变量加载才稳定。** 因此现在的规则按应用分两类：

- **普通 GTK 应用**：只从 `~/.config/gtk-3.0/settings.ini` 加载；
- **Chromium**：由实现好的 wrapper 设置 `GTK_MODULES=appmenu-gtk-module`，并使用一个
  不含 `settings.ini` 的私有 `XDG_CONFIG_HOME`；详见 §5。
- 不能把普通应用的 `settings.ini` 与 Chromium wrapper 的环境变量叠加到同一进程。

### 1. 普通 GTK 应用：GTK3 settings.ini（唯一模块来源）

`~/.config/gtk-3.0/settings.ini`：

```ini
[Settings]
gtk-modules=appmenu-gtk-module
```

仓库副本：

- [`configs/desktop/gtk-3.0-settings.ini`](../../configs/debian/desktop/gtk-3.0-settings.ini)
- [`models/macbookair3-1/config/gtk-3.0/settings.ini`](../../models/macbookair3-1/distros/debian/config/gtk-3.0/settings.ini)
- MacBookAir5,1 的同名配置在 [`models/macbookair5-1/config/gtk-3.0/settings.ini`](../../models/macbookair5-1/distros/debian/config/gtk-3.0/settings.ini)。

> Chromium 不使用这个文件（wrapper 会隔离它的 GTK 配置），否则会段错误。

### 2. XSettings `/Gtk/Modules` 必须**删除**（不是设空字符串）

```bash
xfconf-query -c xsettings -p /Gtk/Modules -r 2>/dev/null || true
```

**不要**把它设成 `appmenu-gtk-module`；也**不要**保留一个空字符串属性：
XSettings 的空字符串同样会覆盖 `settings.ini` 的 `gtk-modules`，结果是
新启动的 GTK 应用完全不加载 appmenu 模块（顶部只剩窗口标题或单个应用名）。
属性不存在时，GTK 才会回落到 `~/.config/gtk-3.0/settings.ini`。2026-12-16 在
MacBookAir5,1 上实测到这一点，删除空属性后新终端恢复完整菜单。

### 3. 环境变量只保留代理标志

`/etc/environment` 和 `~/.config/environment.d/90-appmenu.conf`：

```text
UBUNTU_MENUPROXY=1
APPMENU_DISPLAY_BOTH=1
```

**不要**再写 `GTK_MODULES=appmenu-gtk-module`。仓库副本：

- [`models/macbookair3-1/config/appmenu/90-appmenu.conf`](../../models/macbookair3-1/distros/debian/config/appmenu/90-appmenu.conf)
- MacBookAir5,1 的副本在 [`models/macbookair5-1/config/appmenu/90-appmenu.conf`](../../models/macbookair5-1/distros/debian/config/appmenu/90-appmenu.conf)。

唯一允许设置 `GTK_MODULES` 的地方是 Chromium 专用 wrapper；它只影响 Chromium 进程，
不进入登录会话环境。

### 4. 禁用 profile.d 的重复注入

系统包自带 `/etc/profile.d/vala-panel-appmenu.sh`，会再次导出
`GTK_MODULES`。Air 上已禁用：

```bash
sudo mv /etc/profile.d/vala-panel-appmenu.sh \
        /etc/profile.d/vala-panel-appmenu.sh.disabled
```

### 5. Chromium 专用 wrapper

`/usr/local/bin/chromium`（[`configs/apps/chromium-wrapper`](../../configs/debian/apps/chromium-wrapper)）：

- 因为 Chromium 156 从 `settings.ini`/XSettings 加载 appmenu 模块会段错误，wrapper 改为
  `GTK_MODULES=appmenu-gtk-module`；
- 同时把 `XDG_CONFIG_HOME` 指向一个**不含 `settings.ini`** 的私有目录，
  这样 Chromium 不会同时读到用户的 GTK 模块配置；
- 默认继续使用 `~/.config/chromium` 作为 profile（传 `--user-data-dir` 时尊重调用方）；
- 只设置 `--lang=zh-CN`，不再 `unset GTK_MODULES`；
- 2026-12-16 在 MacBookAir5,1 上实测：普通窗口、全局菜单、GTK 左侧交通灯按钮均正常，
  不再段错误。

桌面覆盖项：

- [`configs/apps/chromium.desktop`](../../configs/debian/apps/chromium.desktop)
  → `/usr/local/share/applications/chromium.desktop`
- 安装脚本：`scripts/debian/install-chromium-wrapper.sh`

## 验证

```bash
# 活动窗口的菜单
xprop -id "$(xdotool getactivewindow)" | grep -E '_GTK_MENUBAR|_UNITY'

# 模块进程和注册器
pgrep -a appmenu-registrar
pgrep -af libappmenu-xfce.so

# 不应再有 GTK_MODULES；XSettings /Gtk/Modules 应不存在
env | grep GTK_MODULES || echo "no GTK_MODULES"
xfconf-query -c xsettings -p /Gtk/Modules 2>&1 || true
# 已验证：新启动的 xfce4-terminal 映射了 libappmenu-gtk-module.so，
# xprop 有 _GTK_MENUBAR_OBJECT_PATH / _UNITY_OBJECT_PATH，顶部显示完整菜单
```

## 应用支持范围

| 应用类型 | 全局菜单 |
|---|---|
| GTK3 + 传统 `GtkMenuBar`（Mousepad、Thunar、xfce4-terminal 等） | ✅ |
| Chromium（经 wrapper，模块只加载一次） | ✅ |
| 桌面（xfdesktop，配合 `docs/10` 补丁） | ✅ |
| GTK 应用但使用 headerbar/汉堡菜单、没有导出 GtkMenuBar | ❌/部分 |
| Firefox / Electron（Podium 等） | ❌ 不走 GTK 菜单导出 |
| LibreOffice（自绘菜单） | ❌ |
| Qt 应用（未装 appmenu-qt5） | ❌ |

`APPMENU_DISPLAY_BOTH=1` 保留窗口内菜单和顶部全局菜单。若改成 `0`，
Firefox/LibreOffice 这类不导出菜单的应用会失去窗口内菜单，不建议。

### 6. xfdesktop 桌面菜单补丁（项目默认）

- stock `xfce4-appmenu-plugin` 在 xfdesktop 桌面窗口上只显示单个 `Xfdesktop`；
  项目默认必须使用打了 `patches/vala-panel-appmenu-desktop-menu.patch` 的插件。
- 构建/安装统一走 `scripts/debian/install-appmenu-desktop-menu.sh`；所有 Debian 机型
  在安装或升级 `xfce4-appmenu-plugin` 后都要执行。详见
  [`docs/10`](10-desktop-global-menu.md) 与 [`AGENTS.md`](../../MAINTAINING.md) §9。
- 重启面板/重新登录后验证桌面顶部为桌面菜单，不是 `Xfdesktop`。


### 7. AppMenu 位置：菜单条必须紧贴 Apple 图标

2026-12-20 在 MacBookAir4,2 上发现：桌面/终端菜单会出现在顶部面板中间，而不是
紧挨左侧 Apple 图标。

- 根因：`vala-panel-appmenu 25.04` 的 `AppmenuPlugin.construct()` 无条件执行
  `this.set_expand(true);`。因此 `/plugins/plugin-1/plugins/plugin-1/expand`
  在面板启动/重启时会被写回 `true`，AppMenu 占满中间空白。
- 源码修复：新增
  [`patches/vala-panel-appmenu-no-forced-expand.patch`](../../patches/vala-panel-appmenu/vala-panel-appmenu-no-forced-expand.patch)，
  把 `set_expand(true)` 改为 `set_expand(false)`；
  [`scripts/debian/install-appmenu-desktop-menu.sh`](../../scripts/debian/install-appmenu-desktop-menu.sh)
  会同时应用桌面菜单补丁和该补丁并重建插件。
- 面板模板修复：`legacy-fruit-shell` 的
  `configs/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml` 与
  `scripts/apply-xfce.sh` 都把
  `/plugins/plugin-1/plugins/plugin-1/expand` 固定为 `false`
  （对应本地提交 `ffa5c84`）。
- 验证：
  ```bash
  xfconf-query -c xfce4-panel -p /plugins/plugin-1/plugins/plugin-1/expand
  # 必须为 false；重启面板后仍应为 false
  ```
  4,2 上重建插件并重启面板后复查为 `false`，截图见
  [`docs/30`](30-macbookair4-2-baseline.md)。
- 如果 AppMenu 在面板上的插件 ID 不是 1，先
  `xfconf-query -c xfce4-panel -l | grep -E 'plugin-[0-9]+/plugins/plugin-[0-9]+/expand'`
  找到实际路径，再用同样的 false 修复。

## 注意

- 已经运行的 GTK 应用不会热加载模块；关闭重开即可。
- 发现“全局菜单只有窗口标题/单个应用名”时，先检查
  `xfconf-query -c xsettings -p /Gtk/Modules` 是否被设成了空字符串；
  删除该属性后重开应用。
- Chromium 若段错误，先确认不是从 `settings.ini`/XSettings 加载 appmenu；
  当前应只通过 `/usr/local/bin/chromium` wrapper 启动。
- 新启动的 Chromium 若显示 Classic 而不是 GTK，检查默认 profile 的
  `extensions.theme.system_theme=1`（见 `docs/14-chromium-appearance.md`）。
- 如果顶部全局菜单只剩应用名，先看 `pgrep -a appmenu-registrar` 是否在运行；
  该进程由面板启动时拉起，手动杀掉后不会自己复活。重开面板或注销重登可恢复；
  当前会话中启动它：`/usr/libexec/vala-panel/appmenu-registrar --gapplication-service &`。
- Chromium 不要再用 `--no-sandbox` 测试；正常沙箱启动已可用。
- 若重跑桌面安装脚本，先确保旧 `xfce4-panel` 被 `kill -9`，否则旧
  `plugin-ids` 可能覆盖模板（见 `docs/03`）。
