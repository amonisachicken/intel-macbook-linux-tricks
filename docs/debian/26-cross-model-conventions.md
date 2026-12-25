# 跨机型约定（2026-12-16）

> 这些是本仓库对所有机型（及明确标注的机型例外）的约定；实现处和仓库级细节如下。
> 面向 agent 的简版硬规则见仓库根目录 [`AGENTS.md`](../../MAINTAINING.md)。

## 1. 顶部面板时钟：双排，上日期下时间

- **XFCE 4.20 clock 的 `digital-layout` 值**：
  `0 = Date+Time`（日期在上、时间在下）、`1 = Time+Date`、`2 = Date only`、`3 = Time only`。
- 仓库统一使用 **`digital-layout=0`**，即双排：上日期、下时间。
  之前 `legacy-fruit-shell` 模板和 `apply-xfce.sh` 写的是 `2`（只显示日期），已修正为 `0`。
- 修改位置（`legacy-fruit-shell` 仓库）：
  - `configs/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml`
  - `scripts/apply-xfce.sh`
  - `docs/02-desktop.md` 同步说明。
- 日期和时间格式分别使用 `digital-date-format` / `digital-time-format`；
  旧的 `digital-format` 只保留向下兼容，不能拿它来判断当前布局。
- 适用机型：所有使用 `legacy-fruit-shell` 的机型。当前 MacBookAir5,1 已切到双排并验证。
  MacBookAir3,1 及后续机型在安装/重跑 `apply-xfce.sh` 时自动生效。

## 2. Bootstrap 用 project 克隆放 `/tmp`，用完即删

- 传到目标机用于 bootstrap/配置/验收的 `intel-macbook-linux-tricks` 克隆，
  一律放 **`/tmp/`**（例如 `/tmp/intel-macbook-linux-tricks`），
  **不要放用户 home**，验收完成后删除。
- 需要再次配置/验证时，从部署主机重新同步到 `/tmp`，不要留旧副本。
- **项目默认**所有 Debian 机型都把 `/tmp` bind 到 `/var/tmp`（见 §7）；
  路径仍使用 `/tmp`，验收后仍须清理部署克隆，别把它留在 `/var/tmp`。
- 2026-12-16 已清理 MacBookAir5,1 用户目录下的旧部署副本
  `$HOME/intel-macbook-linux-tricks`；本轮可选层安装改用 `/tmp` 克隆并在完成后删除。

## 3. 第三方专有应用层（本仓库不收录）

> 本节原有的专有桌面应用 / CLI agent 及其分发细则不在本仓库范围内；自有介质与可再分发边界见 [NON-FREE.md](../../NON-FREE.md)。

## 4. 全局菜单与窗口按钮（2026-12-16 补充修复）

- **全局菜单**：每进程只加载一次 appmenu 模块，但来源按应用类型分开：
  - 普通 GTK 应用只从 `~/.config/gtk-3.0/settings.ini` 加载；
  - Chromium 必须由 wrapper 设置 `GTK_MODULES=appmenu-gtk-module` 并使用不含
    `settings.ini` 的私有 `XDG_CONFIG_HOME`；Chromium 从 GTK settings（settings.ini 或
    XSettings）加载该模块会段错误。
  - XSettings `/Gtk/Modules` 必须**删除**，不能保留空字符串；空字符串会覆盖 settings.ini，
    使新启动的 GTK 应用不加载模块。全局登录环境不要设置 `GTK_MODULES`。
  - 提交要求：`xfconf-query -c xsettings -p /Gtk/Modules -r`；
    禁用 `/etc/profile.d/vala-panel-appmenu.sh`；Chromium 统一走 `/usr/local/bin/chromium` wrapper。
  - **AppMenu 位置**：菜单条必须紧贴左侧 Apple 图标，不能居中；
    `xfce4-appmenu-plugin` 25.04 启动时会把内部 `expand` 强制写回 `true`，
    项目用 `patches/vala-panel-appmenu-no-forced-expand.patch` 改为 `false`，
    并且面板模板/`apply-xfce.sh` 也固定 `/plugins/plugin-1/plugins/plugin-1/expand=false`。
    重建/升级插件或重跑桌面脚本后，必须重启面板确认属性仍为 false。
- **窗口按钮**：XFWM4 `button_layout=CHM|`（左：关/最小化/最大化）；
  GTK 客户端装饰同步设 `Gtk/DecorationLayout=close,minimize,maximize:`。
  `legacy-fruit-shell/scripts/apply-xfce.sh` 检测到按钮布局变化时会 `xfwm4 --replace`，
  避免旧 xfwm4 把 `O|SHMC` 写回；已经打开的 GTK 应用需要关闭重开才加载菜单模块。
- 修复记录：2026-12-16 MacBookAir5,1 上验证；`legacy-fruit-shell` 本地提交
  `fdf9e9a` 已包含时钟双排、`Gtk/Modules` 删除、`Gtk/DecorationLayout` 与 xfwm4 重启逻辑。
  Mousepad/新启动的 xfce4-terminal/Thunar 顶部完整菜单，窗口按钮在左上。
- **xfdesktop 桌面菜单**是另一处独立修复：必须使用打过
  `patches/vala-panel-appmenu-desktop-menu.patch` 的插件；stock 插件会只显示单个
  `Xfdesktop`。构建/安装脚本与跨机型规则见 §9。

## 5. Wine 栈版本固定（2026-12-17）

- 与上一机型保持一致的固定组合：**Debian Wine 10.0**（`wine64` / `wine32:i386`）+
  **WineHQ 11.23**（`/opt/wine-devel/bin/wine`，Debian 包版本
  `11.23~trixie-1`）。
- **不要安装更新的 WineHQ（如 12.0-rc2）**；新版 WineHQ 会导致已知游戏兼容问题。
- WineHQ 官方 apt 仓库的 Packages 当前只指向最新版；要回退到 11.23 时，需从
  WineHQ pool（国内可用清华/南京镜像 `wine-builds/debian/pool/main/w/wine/`）取
  `winehq-devel_11.23~trixie-1_amd64.deb`、`wine-devel_11.23~trixie-1_amd64.deb`、
  `wine-devel-amd64_11.23~trixie-1_amd64.deb`、`wine-devel-i386_11.23~trixie-1_i386.deb`
  等固定文件，安装后用 `apt-mark hold` 固定，不要只依赖仓库的当前版本。
- 仓库 pin：`configs/apt/preferences.d/90-wine-pin`（WineHQ 11.23* / Debian Wine 10.0*
  高优先级，其余版本禁止）；WineHQ 12.0 的 apt 源不要保持启用。
- 安装/升级 Wine 前先回归已知游戏；不要无版本地 `apt install winehq-devel`。

## 6. 游戏快捷方式统一放 `~/Games`（2026-12-17）

- 所有机型的桌面游戏快捷方式统一收入 **`~/Games/`**；桌面目录不再放游戏 `.desktop`。
- **应用菜单项必须保留**：`~/.local/share/applications/` 是 Podium X11 的扫描根，
  Podium 不扫 `~/Games/`。只移动桌面副本，绝不能删应用菜单项，否则 Podium 会丢游戏。
- Win7 安装器 `scripts/debian/install-win7games.sh` 在安装后自动把桌面上的
  `wine-*.desktop` 移入 `~/Games/`，同时保留应用菜单项；桌面目录用
  `xdg-user-dir DESKTOP` 获取（兼容中文 `~/桌面`），失败再回退。
- Wine 游戏安装器 `scripts/debian/install-wine-games.sh` 目前只生成应用菜单项，
  不生成桌面图标；脚本也准备了按游戏 `WINEPREFIX` 识别桌面快捷方式并移入 `~/Games/`
  的逻辑，未来生成时自动生效。
- 验收：`ls ~/Games/` 可见游戏快捷方式、`~/桌面` 无游戏图标、
  `podium-x11 scan` 仍列出全部游戏。

## 7. `/tmp` 默认 bind 到 `/var/tmp`（跨机型，2026-12-17 起）

- 项目默认：所有 Debian 机型运行 `scripts/debian/redirect-tmp.sh`，由
  `configs/fstab.d/10-tmp-var-tmp.conf` 提供 fstab 片段：
  `/var/tmp /tmp none bind,nosuid,nodev,nofail,x-systemd.requires-mounts-for=/var/tmp 0 0`。
- 这是跨机型默认，不再只是 2 GB MacBookAir3,1 的可选项；脚本保留 `--revert`，但只在
  明确要求时恢复 tmpfs。
- 修改 `/etc/fstab` 后必须重启，重启后验收 `findmnt /tmp` 应为 `/var/tmp` bind；
  路径仍是 `/tmp`，bootstrap 克隆仍放 `/tmp` 并在验收后删除。
- 因为 `/tmp` 现在落在磁盘 `/var/tmp`，重启不会清空部署副本；清理必须手工确认完成，
  不能依赖 tmpfs 的自动清空。
- 2026-12-17 MacBookAir5,1 已执行并重启验证：`findmnt /tmp` 为
  `/dev/sda5[/var/tmp]` ext4，`tmp.mount` 由 fstab 生成，系统 running、无 failed unit。
- 统一 bootstrap 实现时必须把 `redirect-tmp.sh` 作为基础步骤自动执行，
  不能等各机型手工选择；重启验收后再继续后续安装。

## 8. 水果忍者默认不安装（2026-12-17）

- 所有机型默认不装 **水果忍者（fruitninja）**；不再包含在默认可选层中。
- `install-wine-games.sh` 默认跳过 fruitninja；只有用户显式要求时才能用
  `--include-fruitninja` 或 `--game fruitninja` 安装。
- 保留缓存和安装分支，供明确要求时使用；不得在默认安装流程里顺带装。
- 2026-12-17 已从 MacBookAir5,1 卸载（原因为 HD 4000 不满足 DXVK 3.2 的
  Vulkan 1.3；详见 `docs/18-win7-wine-games.md`）。

## 9. xfdesktop 桌面全局菜单补丁（项目默认）

- stock `xfce4-appmenu-plugin` 在 xfdesktop 窗口上先命中 MENUMODEL，顶部只剩单个
  `Xfdesktop`。修复方法是应用
  `patches/vala-panel-appmenu-desktop-menu.patch`，让 DESKTOP 窗口直接走
  ModelType.DESKTOP。
- 所有 Debian 机型默认运行 `scripts/debian/install-appmenu-desktop-menu.sh`：
  - 安装构建依赖，用 `apt-get source vala-panel-appmenu=<当前插件版本>` 取源码；
  - 应用补丁，`meson` 只构建 xfce 插件，将 `libappmenu-xfce.so` 安装到
    `/usr/lib/<multiarch>/xfce4/panel/plugins/`；
  - 原版插件先备份为 `*.orig-<包版本>.bak`；translator 静态链接在插件内；
  - 不改 Wine/游戏/其他 appmenu 组件；
  - 构建前缀使用 `/usr`，使 localedir 命中 `/usr/share/locale`；中文环境下桌面菜单
    显示“桌面/文件/文档/音乐/图片/视频”。
- apt 升级 `xfce4-appmenu-plugin`（以及重新安装 shell）会覆盖补丁，必须重跑脚本；
  重启 xfce4-panel 或重新登录后验收：桌面顶部显示中文桌面菜单而不是
  `Xfdesktop`，终端等普通应用菜单仍正常。
- 2026-12-17 MacBookAir5,1 上执行并验证；细节见 `docs/10-desktop-global-menu.md`。

## 10. 默认 S3 深睡眠（跨机型）

- 所有 Debian 机型默认合盖/系统挂起使用 **S3 deep**；不默认 s2idle、
  hybrid-sleep 或 hibernate。12 年前老机已验证的稳定路径，未来机型也沿用。
- logind 使用 `HandleLidSwitch=suspend` / `HandleLidSwitchExternalPower=suspend`；
  XFCE 必须释放 `handle-lid-switch` 抑制，让 logind 接管合盖。
- sleep drop-in 使用 `SuspendState=mem` + `MemorySleepMode=deep`。
  systemd 257 已移除 `SuspendMode=`，旧项会报 “has been removed and it is ignored”；
  `MemorySleepMode` 是当前写入 `/sys/power/mem_sleep` 的选项。
- 共享配置在 `configs/systemd/sleep.conf.d/10-deep-suspend.conf`，安装执行
  `scripts/debian/install-lid-suspend.sh`。验收：
  `systemd-analyze cat-config systemd/sleep.conf` 应看到 `MemorySleepMode=deep`，
  `/sys/power/mem_sleep` 应为 `[deep]`，且日志无 `SuspendMode=` 警告。
- MacBookAir5,1 长睡眠 14h18m 与配置修正后的短测记录：
  `docs/28-macbookair5-1-s3-long-sleep.md`。

## 11. Wi-Fi 驱动兜底与 `render` 组（2026-12-20，4,2 实际采用 `wl`）

- 项目默认 Wi-Fi 仍优先 `brcmsmac`；只有在目标机型实测吞吐或稳定性不可接受时，
  才评估 `broadcom-sta-dkms`（`wl`）。MacBookAir4,2 实测 5 GHz `brcmsmac`
  在持续负载下降到 6.5 Mbit/s、LAN 约 0.2 MB/s，2026-12-20 已改 `wl`：
  链路 300 Mbit/s，1.8 GiB 传输 90 秒。5,1 / 3,1 仍为 `brcmsmac`，不要静默切换。
- **BCM4322 例外（2026-12-22 入库；2026-12-24 装机实测）**：MacBookPro5,1 的 BCM4322
  （`14e4:432b`）**不在 `brcmsmac` 支持范围**，不能套用上面的默认。
  实测采用 **`b43` + Debian `firmware-b43-installer`**（来自 `contrib`）：
  安装后 `b43-phy: Loading firmware version 784.2`，`wlan0` 正常出现并可扫描 2.4G/5G。
  **不需要** `wl`/DKMS 或从 macOS 切固件（本机 10.5 驱动也不能被 `b43-fwcutter` 提取）。
  若将来 b43 吞吐不可接受，再按 4,2 的 blacklist 规则评估 `wl`，不要同时加载。
- 使用 `wl` 时必须 blacklist `brcmsmac` / `bcma` / `b43` / `b43legacy` /
  `b44` / `brcm80211` / `ssb`，不要同时加载；`wl` 来自 `non-free`，
  如保留驱动更新需保留 non-free 源（4,2 为 `/etc/apt/sources.list.d/99-broadcom-wl.list`）。
  切换后要重启验证自动加载，并确认 SSH/5 GHz 链路。
- 使用 DRI render 节点的用户应加入 **`render`** 组（`/dev/dri/renderD128` 通常
  为 `root:render 0660`）；图形登录后才生效。4,2 已加 `owner`，但当前已登录
  的 XFCE 会话需要重新登录。
- 细节与回滚注意见 [`docs/31`](31-macbookair4-2-optional-layer.md)。

## 12. LightDM greeter 默认显示用户名与可选背景（2026-12-20）

- 项目默认所有机型 `greeter-hide-users=false`，登录界面显示并默认选中本地账号，
  只需密码。部署主机 CachyOS 的 LightDM 默认即此；Debian 13 包默认
  `greeter-hide-users=true`，必须用项目配置覆盖。共享配置
  `configs/lightdm/50-greeter-show-users.conf`，由
  `scripts/debian/install-password-login.sh` 安装；不要用 `enter-username` 补丁。
- 只有启用 macOS 壁纸可选层且 `10.7/10-7.png` 存在时，
  `scripts/debian/install-macos-wallpapers.sh` 才安装
  `configs/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf`，
  设置 greeter 背景及 `user-background=false`。没启用可选层时不设置。
- 验收 `lightdm --show-config 2>&1 | grep greeter-hide-users` 为 `false`
  （输出在 stderr）。细节见 [`docs/32`](32-lightdm-greeter-default-user.md)。

## 13. XFWM4 新窗口默认屏幕居中（跨机型，2026-12-20）

- 所有机型默认 `placement_mode=center` 与 `placement_ratio=100`。
  Debian 13 / XFCE 4.20 默认 ratio=20，只有较小窗口居中，较大的窗口会智能放置
  而看起来从左上角出现。修改源在 `legacy-fruit-shell` 的 `xfwm4.xml` 和
  `apply-xfce.sh`（发现变化会替换 xfwm4）；本仓库
  `scripts/debian/set-xfwm4-mint-behavior.sh` 也写入。
- 验收 `xfconf-query -c xfwm4 -p /general/placement_ratio` 为 `100`、
  `placement_mode` 为 `center`，并新开窗口确认居中。详见
  [`docs/08-window-behavior.md`](08-window-behavior.md)。

## 14. 明暗模式与壁纸解耦（跨机型，2026-12-23；上游 `8bce312`）

- **上游行为已改变**（`legacy-fruit-shell` `8bce312`，2026-12-23）：
  - `scripts/install-wallpapers.sh` 只把六张壁纸资产安装到
    `/usr/share/backgrounds/legacy-fruit-shell/`，**不设默认壁纸**；
  - `scripts/apply-xfce.sh` 不再写 `xfce4-desktop`，不再有 `--wallpaper`；
    `--mode light|dark` 只改 GTK/XFWM4 主题、图标、面板、Plank；
  - 主题部件左键切换明暗，右键只打开 XFCE 外观设置；没有“启用/选择深色壁纸”；
  - `scripts/theme-ctl.sh` 只保留 `toggle` / `status`，删除
    `dark-wallpaper` / `set-wallpaper`；
  - `~/.config/fruit-shell/dark-wallpaper.conf` 不再读取，`zenity` 也从依赖中移除。
- **本仓库的同步**：
  - `scripts/debian/register-wallpapers.sh` 只做目录软链、GTK 书签和用户目录链接，
    不设置当前/默认壁纸；`docs/05-wallpapers.md` 已按此更新。
  - 不要在部署脚本里重新写“浅色→legacy-day / 深色→legacy-night”的联动；
    需要项目默认壁纸时，必须另行设置成一个**不随明暗变化**的值。
  - 新装系统默认没有项目壁纸：在 XFCE「设置 → 桌面」中选择。上游资产里的
    `day`/`night` 只是文件名，不代表自动跟随主题。
- **目标机升级步骤**（新机安装时直接使用 `8bce312` 或更新版本）：
  1. 将 `~/.local/share/legacy-fruit-shell` 更新到 `8bce312` 或更新版本；
  2. 以桌面用户重新运行上游 `scripts/install-panel-plugin.sh`（面板 C 插件必须重编译）；
  3. 以桌面用户重新运行上游 `scripts/apply-xfce.sh`（`--mode` 按当前主题）；
  4. 重启面板或重新登录，确认主题部件右键菜单只有“打开外观设置…”；
  5. 记录 `xfconf-query -c xfce4-desktop -l | grep '/last-image$'` 的值，切换主题前后应不变；
  6. 旧的 `~/.config/fruit-shell/dark-wallpaper.conf` 不再使用，可备份后删除；
     `zenity` 不再需要，保留也不影响。
- 验收：`theme-ctl.sh status` 只输出 `mode=...`；切换主题后 XFCE 当前壁纸不变；
  桌面设置里的 Legacy Fruit Shell 六张壁纸仍可见。

> 本次（2026-12-23）先同步部署仓库与文档；现有目标机需要按上述步骤逐台升级。
> 新机安装时直接使用新版本，不要先装旧版再改。

## 15. Podium X11 的 Xfce 壁纸识别（跨机型，2026-12-24）

- 问题：`podium-x11` 只解析 `~/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml`；
  xfconfd 在会话里可能不把当前壁纸刷到该 XML（`last-image` 为 `type="empty"`），
  导致回退到 GNOME gsettings 的 `desktop-background.xml`，启动台背景不是实际壁纸。
- 修复：podium-x11 `2b05184` + `30e5a42` 起先用 `xfconf-query -c xfce4-desktop -l`
  找当前壁纸，结果缓存 5 秒，XML 只作回退；属性优先级为
  **workspace 级 `last-image` → `image-path` → 普通 `last-image`**
  （不能再以 `monitor0/last-image` 为先：Xfce 4.20 下它可能一直是发行版默认值）。
- 分发：本仓库 `cache/podium-x11/podium-x11-x86_64-linux.tar.gz` 是修复版构建；
  所有机型运行
  ```bash
  sudo ./scripts/debian/install-podium-x11.sh --user <用户>
  ```
  验收 `sudo -u <用户> .../.local/bin/podium-x11 doctor` 的 `wallpaper:` 应指向
  Xfce 当前壁纸实际文件。
- 上游已发布 `podium-x11 v0.1.2`（asset SHA256 `db72fa…`）；`legacy-fruit-shell`
  提交 `925a9ad` 已把 `PODIUM_URL`/`PODIUM_SHA` 切到 v0.1.2。之后新装机器直接
  从 GitHub 得到修复版（重跑 `install-dock.sh` 也会重新下载）。
  本仓库 `cache/podium-x11/` 同步为官方 asset，供离线部署使用。
- 与壁纸解耦的关系：本修复只影响 Podium 启动台的背景显示，不设置/不切换
  XFCE 壁纸，不改变主题联动规则（§14）。

## 16. 有光驱的机型：目标用户默认加入 `cdrom` 组（跨机型，2026-12-24）

- **规则**：机型带内置光驱（`/dev/sr*`；本仓库当前是 MacBookPro5,1 的 SuperDrive，
  MATSHITA DVD-R UJ-868）时，目标桌面用户默认加入 `cdrom` 组。
  无内置光驱的机型（MacBookAir3,1 / 4,2 / 5,1）不适用。
- 原因：`/dev/sr0` 通常为 `root:cdrom 0660`；不在 `cdrom` 组无法打开光驱设备。
- 自动化：
  ```bash
  sudo ./scripts/debian/ensure-cdrom-group.sh --user <用户>
  sudo ./scripts/debian/ensure-cdrom-group.sh --user <用户> --dry-run
  ```
  脚本检测不到 `/sys/block/sr*` 或 `/dev/sr*` 时自动跳过；用户已在组时幂等。
  加入组后须重新登录/重启桌面会话才生效。
- **Brasero/wodim memlock**：`configs/security/limits.d/90-optical-memlock.conf`
  安装到 `/etc/security/limits.d/`，内容 `@cdrom - memlock 65536`（KB，即 64MB）。
  原因：Brasero 调用的 cdrkit `wodim` 需要 >16MiB 锁定内存（`-fs=16m`），Debian 默认
  8MiB hard limit 会导致 `Cannot get mmap for 16781312 Bytes on /dev/zero` /
  exit 11。`ensure-cdrom-group.sh` 在检测到有光驱时自动安装，需重新登录生效。
- 验收：
  ```bash
  getent group cdrom
  id -nG <用户> | tr ' ' '\n' | grep -qx cdrom && echo OK
  ls -l /dev/sr0
  ulimit -l   # 新登录后至少 65536 KB
  ```
- 2026-12-24 复核：`owner` 已属于 `cdrom`（`cdrom:x:24:owner`），无需改动；
  memlock 已改为 64MB，详见 [`docs/39-macbookpro5-1-brasero-burn.md`](39-macbookpro5-1-brasero-burn.md)；
  修复后 Brasero 与 Xfburn 均已实测成功刻录；
  已在 `models/macbookpro5-1/model.conf` 标记 `OPTICAL="yes"` / `hardware.md` 记录。
