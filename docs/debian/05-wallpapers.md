# 桌面壁纸资产与目录注册（legacy-fruit-shell）

> 2026-12-12 建立；2026-12-23 同步上游 `legacy-fruit-shell 8bce312`。
> XFCE 4.20 / Debian 13。

![XFCE 桌面设置：Legacy Fruit Shell 壁纸目录与六张壁纸](assets/legacy-wallpapers-settings.png)

> **2026-12-23 起上游把明暗主题与壁纸彻底解耦：**
>
> - `install-wallpapers.sh` 只把六张壁纸资产安装到
>   `/usr/share/backgrounds/legacy-fruit-shell/`，**不设定默认壁纸**；
> - `apply-xfce.sh` 不再写 `xfce4-desktop`，也没有 `--wallpaper` 选项；
> - 主题切换只改 GTK/XFWM4 主题、图标、面板和 Plank，**不切换壁纸**；
> - 主题部件右键只保留“打开外观设置…”，没有深色壁纸开关/选择器；
>   `~/.config/fruit-shell/dark-wallpaper.conf` 不再被读取；
> - `theme-ctl.sh` 只保留 `toggle` / `status`，不再有
>   `dark-wallpaper` / `set-wallpaper`。
>
> 因此本仓库的 `register-wallpapers.sh` **只注册壁纸目录/书签，不设置当前壁纸**。
> 当前壁纸完全由 XFCE「设置 → 桌面」决定；切换明暗主题不应改变它。

## 问题

`legacy-fruit-shell/scripts/install-wallpapers.sh` 只把图片写到：

```text
/usr/share/backgrounds/legacy-fruit-shell/
```

但 XFCE 的“桌面设置 → 背景”通过一个**文件夹选择器**工作，默认系统目录是
`/usr/share/backgrounds/xfce`。所以这个子目录不会自动出现在默认列表里。

## 处理

1. **系统壁纸目录**：把六张图软链到 `/usr/share/backgrounds/xfce/`：
   ```text
   /usr/share/backgrounds/xfce/legacy-day.jpg
   ... legacy-night / rose / olive ...
   ```
   这样在背景设置里选择系统壁纸文件夹时，XFCE 壁纸和 Legacy 壁纸会一起出现。

2. **GTK 书签**：在 `~/.config/gtk-3.0/bookmarks` 中加入：
   ```text
   file:///usr/share/backgrounds/legacy-fruit-shell Legacy Fruit Shell
   ```
   背景设置的文件选择器侧栏因此有 “Legacy Fruit Shell”，可直接进入原目录。

3. **用户壁纸目录链接**：
   ```text
   ~/.local/share/backgrounds/legacy-fruit-shell -> /usr/share/backgrounds/legacy-fruit-shell
   ```

4. **不设置当前壁纸**：本脚本不修改 `xfce4-desktop` 的
   `image-path` / `last-image` / `last-single-image`；当前壁纸由 XFCE 桌面设置
   独立决定，也与明暗主题无关。不要在部署流程里为了“默认外观”重新把
   壁纸和主题切换绑在一起。

## 结果

桌面设置里：

- 目录显示 **Legacy Fruit ...**
- 六张壁纸缩略图全部可见
- 当前壁纸保持 XFCE 桌面设置里原来的值（不再假定是 `legacy-day`）

> 上游 8bce312 之后，**新装系统不会自动获得默认壁纸**。请在
> XFCE「设置 → 桌面」里自行选择。当前仓库不把 `legacy-day.jpg` 当成强制默认；
> 若发起人以后要求固定默认壁纸，应由项目另行设置一个**不随明暗主题变化**的值，
> 而不是重新引入 `dark-wallpaper.conf` 一类联动。

## 复现

```bash
sudo ./scripts/debian/register-wallpapers.sh --user apple
sudo ./scripts/debian/register-wallpapers.sh --user apple --dry-run
```

> 以后重跑 `legacy-fruit-shell/install-wallpapers.sh` 只会重写
> `/usr/share/backgrounds/legacy-fruit-shell`，不会删除这些软链；
> 但若删除/重装该目录，需要再跑一次本脚本。
>
> 验收“主题与壁纸解耦”可在桌面会话中记录
> `xfconf-query -c xfce4-desktop -l | grep '/last-image$'` 对应值，
> 切换主题前后该值应保持不变；主题部件右键菜单应只有“打开外观设置…”。
