# 桌面全局菜单：xfdesktop 显示桌面菜单（Desktop / Files / …）

![桌面全局菜单](assets/desktop-global-menu.png)

> 2026-12-12 首次在 MacBookAir3,1 上修复；2026-12-17 成为项目默认并在
> MacBookAir5,1 上重新构建验证。适用于所有 Debian + XFCE 机型。
> 桌面菜单条目的语言随系统/会话 locale；本机为中文，显示
> 桌面 / 文件 / 文档 / 音乐 / 图片 / 视频。修复的关键是恢复整组桌面菜单，
> 而不是单个 `Xfdesktop`。

## 现象

- 刚登录、没有活动窗口时，全局菜单正确显示：
  ```text
  桌面  文件  文档  音乐  图片  视频
  ```
- 点击桌面后，变成单个 **Xfdesktop**（或 xfdesktop）条目，桌面菜单丢失。
- MacBookAir5,1 修复前实测顶部只显示 `Xfdesktop`；修复后显示
  `桌面  文件  文档  音乐  图片  视频`。

## 根因

`vala-panel-appmenu` 的 `lib/appmenu-wnck.vala` 中，`lookup_menu()` 的判定顺序是：

1. DBusMenu
2. **MENUMODEL**（窗口有 `_GTK_UNIQUE_BUS_NAME` 就命中）
3. DESKTOP

xfdesktop 窗口带有 `_GTK_UNIQUE_BUS_NAME`，但没有可用的 menubar 路径，因此先命中
MENUMODEL，显示一个只有应用名的 **Xfdesktop** 条目，而不会走 DESKTOP 分支。

## 修复

在 `lookup_menu()` 最前面加一个判断：如果活动窗口类型是
`Wnck.WindowType.DESKTOP`，直接使用 `ModelType.DESKTOP`，不再尝试 MENUMODEL。

补丁：

- [`patches/vala-panel-appmenu-desktop-menu.patch`](../../patches/vala-panel-appmenu/vala-panel-appmenu-desktop-menu.patch)

## 项目默认实施（跨机型）

补丁本身只改插件源码；**项目默认通过构建脚本安装**，不再手工编译：

```bash
sudo ./scripts/debian/install-appmenu-desktop-menu.sh
# 只查看步骤
sudo ./scripts/debian/install-appmenu-desktop-menu.sh --dry-run
```

脚本（`scripts/debian/install-appmenu-desktop-menu.sh`）会：

1. 确保安装 `xfce4-appmenu-plugin`，并用 `apt-get build-dep` 补齐构建依赖；
2. 用 `apt-get source vala-panel-appmenu=<当前插件版本>` 获取 Debian 源码
   （MacBookAir5,1 为 `25.04+dfsg-1`，上游 meson 版本 24.02）；
3. 应用补丁；
4. 用 `meson` 只构建 xfce 插件（other panels/registrar/gtk module disabled）；
   构建前缀固定为 `/usr`，使 GETTEXT localedir 指向 `/usr/share/locale`，命中系统翻译；
5. 备份原插件为
   `/usr/lib/<multiarch>/xfce4/panel/plugins/libappmenu-xfce.so.orig-<包版本>.bak`；
6. 安装新的 `libappmenu-xfce.so`。当前构建把 translator 静态链接进插件，
   不需要额外替换 `/usr/local/lib` 的共享库；
7. 只替换该插件，不改 Wine、游戏、面板配置和其他 appmenu 组件。

安装后需要**重启 xfce4-panel 或重新登录**；桌面顶部应从单个 `Xfdesktop`
变为桌面菜单。普通应用菜单（Mousepad、xfce4-terminal、Thunar 等）仍应正常。

### MacBookAir5,1 验收（2026-12-17）

- 修复前截图：顶部全局菜单为 `Xfdesktop`。
- 执行脚本并重启面板后：顶部为
  `桌面 文件 文档 音乐 图片 视频`；
- 同时打开 xfce4-terminal 验证：仍显示
  `Xfce 终端 文件(F) 编辑(E) 视图(V) 终端(T) 标签(A) 帮助(H)`；
- appmenu 插件与 `appmenu-registrar` 正常加载，未影响 Chromium/GTK 菜单规则。
- 备份：`libappmenu-xfce.so.orig-25.04+dfsg-1.bak`。

![MacBookAir5,1 桌面全局菜单（桌面激活）](assets/macbookair5-1-desktop-menu.png)

## 注意与恢复

- **apt 升级 `xfce4-appmenu-plugin` 或重新安装桌面 shell 会覆盖补丁插件**；
  升级后重新运行 `install-appmenu-desktop-menu.sh`。
- 脚本依赖 `deb-src`；项目默认 APT 源包含 `deb-src`（见 `configs/apt/`）。
- 恢复原版（版本号按实际包）：
  ```bash
  sudo cp -a /usr/lib/<multiarch>/xfce4/panel/plugins/libappmenu-xfce.so.orig-<包版本>.bak \
          /usr/lib/<multiarch>/xfce4/panel/plugins/libappmenu-xfce.so
  pkill -x xfce4-panel
  xfce4-panel &   # 或重新登录
  ```
- 这是**项目默认**，不是 MacBookAir3,1 专用；MacBookAir5,1 已按此实现。
  多机型规则见 [`AGENTS.md`](../../MAINTAINING.md) §9 与
  [`docs/26`](26-cross-model-conventions.md#L131)。
