# legacy-fruit-shell 安装记录（MacBookAir3,1）

> 2026-12-11。Debian 13 / XFCE 4.20 / X11；源仓库
> [`legacy-fruit-shell`](https://github.com/amonisachicken/legacy-fruit-shell/blob/main/README.md)。

## 结果

- 主题：**EasySur-Light**（Xfwm4/GTK）
- 图标：**WhiteSur-light**
- 壁纸：`/usr/share/backgrounds/legacy-fruit-shell/` 六张自由壁纸
- Dock：**Plank Reloaded 0.11.179**，Fruit-Light 主题，running
- 启动台：**Podium X11**，用户级，running
- 输入法：**fcitx5 + pinyin**，running
- 面板：**已修复**。实际 `plugin-ids = 27,1,21,22,23,24,25,29,26`；
  `plugin-27 = applicationsmenu`、`plugin-29 = fruit-theme-toggle`，面板已重启并加载。

## 网络与资产预取

Air 上访问 GitHub release 超时，所以在本机预取后 scp 到 Air：

| 资产 | 缓存路径 | SHA256 |
|---|---|---|
| EasySur-XFCE v1.0.0 | `/var/cache/legacy-fruit-shell/EasySur-XFCE-v1.0.0-themes.tar.xz` | `9f293667…b4494` |
| WhiteSur 2026-09-10 | `/var/cache/legacy-fruit-shell/WhiteSur-icon-theme-2026-09-10.tar.gz` | `406c9cd5…0ecd95` |
| Plank Reloaded deb | `~/.cache/legacy-fruit-shell/plank-reloaded/…0.11.179-1_amd64.deb` | `6437ab65…e577e` |
| Podium X11 | `~/.cache/legacy-fruit-shell/podium-x11-x86_64-linux.tar.gz` | `cd345a76…dcd3f` |

注意：**WhiteSur 的 codeload tarball 不是字节稳定的**（两次下载 SHA 不同，且可能被截断）；
本次使用上游缓存的稳定归档（SHA 与安装器期望的
`406c9c…` 一致）。安装器副本的 `WHITE_SHA` 已恢复为该值。

## 安装过程中修补的坑

1. **`libxfce4ui-2-dev` 缺失**
   - 现象：`install-panel-plugin.sh` 报 `缺少 libxfce4panel-2.0-dev`。
   - 原因：`libxfce4panel-2.0.pc` 有 `Requires.private: libxfce4ui-2`；
     `pkg-config --exists` 会检查 private 依赖，而 Debian 的
     `libxfce4panel-2.0-dev` 没有把 `libxfce4ui-2-dev` 拉进来。
   - 修复：`apt install libxfce4ui-2-dev`。建议源安装器的 `install-apps.sh` 补上。

2. **`~/.config/autostart` 不存在**
   - 现象：`install-dock.sh` 写 `plank.desktop` 时报目录不存在。
   - 修复：Air 副本在写自启动前 `install -d "$HOME/.config/autostart"`；
     `install-fcitx5.sh` 同样补了。建议上游在脚本里建目录。

3. **面板插件列表不完整（已修复）**
   - 第一次 `apply-xfce.sh` 后，旧面板在退出/重启时把自己的旧 `plugin-ids`
     （1,3–10）写回了 XML，覆盖了新模板；所以重启后仍是旧面板。
   - 修复：`kill -9` 旧面板和 xfconfd，安装模板 XML，清空会话缓存，再启动面板；
     实测 `plugin-ids = 27,1,21,22,23,24,25,29,26`，主题部件已加载。
   - 注意：以后重跑 `apply-xfce.sh` 时，先确保旧面板被 `-9` 杀掉，别让它把旧数组写回。

4. **dbus 升级**
   - apt 升级了 dbus 1.16.6，提示建议重启以替换运行中的 dbus-daemon。
   - 重启还能让音频 quirk（`model=mbp55`）和 fcitx5 的 `/etc/environment` 完全生效。

## 待办

- [x] 面板已变为新布局（应用菜单、托盘、时钟、主题部件）。
- [x] Plank/Podium/fcitx5 已运行；自启动文件已写入。
- [ ] 若 Podium 对 `Terminal=true` 有问题，再跑
      `sudo ./scripts/debian/install-terminal-wrapper.sh --user apple --with-desktop`
      （本仓库的 wrapper，默认关闭）。
- [ ] 2 GB 下如果合成器/Podium 模糊太慢，关闭 xfwm4 合成器或降低 Podium 模糊。


## 2026-12-12 同步上游设置管理器图标修复

- 上游 `legacy-fruit-shell` 已更新到 `2bbb2af`（Unify all Settings Manager icons to the WhiteSur gear）。
- Air 副本此前停在 23:50 的版本，已同步：
  - `configs/applications/xfce-settings-manager.desktop`
  - `configs/icons/fruit-settings-{48,64,128,256}.png`
  - `configs/icons/org.xfce.settings.manager.svg`
  - `scripts/install-dock.sh`
- 重跑 `install-dock.sh` 并重启 Plank；`xfce-settings-manager` 的固定/运行图标现在统一为 WhiteSur 齿轮。
- 验证：hicolor 四个尺寸、WhiteSur / WhiteSur-light / WhiteSur-dark 的
  `preferences/32` 与 `apps/scalable` 全部指向同一齿轮 SVG；Plank dock launcher
  指向用户级 desktop，`dock-items` 包含 `xfce-settings-manager.dockitem`。
- 截图：`docs/assets/plank-settings-gear.png`。

## 2026-12-23 同步上游明暗模式与壁纸解耦（`8bce312`）

- 上游 `legacy-fruit-shell` 已更新到 **`8bce312`**（Decouple theme switching from wallpaper entirely）。
- 行为变化：
  - `install-wallpapers.sh` 只安装六张壁纸资产，**不设默认壁纸**；
  - `apply-xfce.sh` 不再写 `xfce4-desktop`，也没有 `--wallpaper`；主题切换只改
    GTK/XFWM4 主题、图标、面板和 Plank；
  - 主题部件右键只打开外观设置，不再有深色壁纸开关/选择器；
    `theme-ctl.sh` 只保留 `toggle` / `status`，`dark-wallpaper.conf` 不再读取；
  - `zenity` 不再作为安装依赖。
- 本仓库已同步：
  - [`docs/05-wallpapers.md`](05-wallpapers.md) 改为“壁纸资产/目录注册”，
    明确不设置当前/默认壁纸；
  - `scripts/debian/register-wallpapers.sh` 只注册目录/书签，不设置当前壁纸；
  - 跨机型约定见 [`docs/26`](26-cross-model-conventions.md) §14，
    硬规则见 [`AGENTS.md`](../../MAINTAINING.md) §13。
- 本次只同步部署仓库，未在目标机上重跑新版本；Air 3,1 / 4,2 / 5,1 需逐台确认并更新
  `~/.local/share/legacy-fruit-shell` 到 `8bce312`，重跑
  `install-panel-plugin.sh` 与 `apply-xfce.sh`，再验证主题切换不改壁纸。
  新机安装时直接使用 `8bce312` 或更新版本。
