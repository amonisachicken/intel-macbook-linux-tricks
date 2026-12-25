# 精选 GUI 应用（legacy 适配）

按 2026-12-12 的决定，只移植以下应用；其余 GUI 应用不再纳入：

- Chromium（PWA runtime，`chromium-l10n`，中文界面）
- VLC
- Remmina + RDP/VNC/SPICE/X2Go/WWW/EXEC 插件
- FocusWriter
- KCalc
- Noto CJK
- Liberation（Debian 用 `fonts-liberation2`）

Chromium 额外需要：

- `configs/apps/chromium-wrapper` → `/usr/local/bin/chromium`
- `configs/apps/chromium.desktop` → `/usr/local/share/applications/chromium.desktop`
- 普通 GTK 应用的全局菜单模块只由 `~/.config/gtk-3.0/settings.ini` 提供一次；
  Chromium 则由专用 wrapper 通过 `GTK_MODULES` 加载并隔离 `XDG_CONFIG_HOME`，
  避免 Chromium 156 从 GTK settings 加载 appmenu 时段错误；详见 `docs/11-chromium.md`。

不包含：OBS、Pinta、Pantheon Screenshot、共享盘客户端、Firefox 额外安装等。
Firefox ESR 已经在 Air 上；浏览器策略仍会写入 Firefox。
