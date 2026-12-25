# 键盘映射（keyd + xbindkeys）与触控板点按

> 2026-12-12。MacBookAir3,1 / Debian 13 / XFCE 4.20 / X11。

## 最终按键

| 键 | 功能 | 实现 |
|---|---|---|
| F1 / F2 | 屏幕亮度减 / 加 | 系统原有，不动 |
| F3 | 多任务 / 窗口切换 | xbindkeys → `rofi -show window` |
| F4 | Podium 启动台 | xbindkeys → `podium-x11 toggle` |
| F5 | 无特定功能 | 不映射 |
| F6 / F7 / F8 | 上一首 / 播放暂停 / 下一首 | 系统原有，不动 |
| F9 / F10 / F11 | 静音 / 音量减 / 音量加 | keyd → `mute` / `volumedown` / `volumeup` |
| Caps Lock | 中英文切换 | keyd → `Ctrl+Alt+Shift+F12` → xbindkeys → `fcitx5-remote -t` |
| 左 Command | Ctrl | keyd → `layer(control)` |

右 Command / 右 Super 保持原样；F12 不做映射。

## 为什么不是全部用 keyd

- 本机键盘**只到 F12**，不能把 F3/F4 或 CapsLock 映射到 F13/F14。
- keyd 是按键映射守护进程，不负责启动桌面命令；`rofi` / `podium` /
  `fcitx5-remote` 这类命令交给 xbindkeys。
- 这台 XFCE 会话里 `xfce4-keyboard-shortcuts` 的 custom command 没有实际触发
  （缺少对应的 settings helper 行为），所以 F3/F4/CapsLock 用 xbindkeys 更可靠。

分工：

- **keyd**：F9–F11 音量、左 Command → Ctrl；CapsLock → `Ctrl+Alt+Shift+F12`
- **xbindkeys**：F3、F4；以及上面那个 CapsLock 组合 → `fcitx5-remote -t`

CapsLock 没有直接让 xbindkeys 抓 `Caps_Lock`（X11 下这个 lock 键抓取不稳定），
而是由 keyd 转成一个专用组合 `Ctrl+Alt+Shift+F12`，再由 xbindkeys 执行命令。
这样 CapsLock 不再切换大小写锁定，只做中英文切换。

## 文件

Air 上：

```text
/etc/keyd/default.conf
~/.xbindkeysrc
~/.config/autostart/xbindkeys.desktop
/etc/X11/xorg.conf.d/30-bcm5974-tapping.conf
```

仓库副本：

- [`models/macbookair3-1/config/keyd/default.conf`](../../models/macbookair3-1/distros/debian/config/keyd/default.conf)
- [`models/macbookair3-1/config/xbindkeys/xbindkeysrc`](../../models/macbookair3-1/distros/debian/config/xbindkeys/xbindkeysrc)
- [`models/macbookair3-1/config/autostart/xbindkeys.desktop`](../../models/macbookair3-1/distros/debian/config/autostart/xbindkeys.desktop)
- [`models/macbookair3-1/config/X11/xorg.conf.d/30-bcm5974-tapping.conf`](../../models/macbookair3-1/distros/debian/config/X11/xorg.conf.d/30-bcm5974-tapping.conf)

## 触控板 tap-to-click

已启用：

```text
libinput Tapping Enabled: 1
libinput Tapping Button Mapping Enabled: 1, 0
libinput Natural Scrolling Enabled: 1
```

- 立即生效：`xinput set-prop 'bcm5974' 'libinput Tapping Enabled' 1`
- 永久生效：上面的 Xorg InputClass 配置，下次登录继续生效。
- 手感需要你实际轻点、双指右键、双指滚动确认；软件侧只能确认属性已开。

## 备注

- keyd 在 Debian 的二进制名是 `keyd.rvaiya`（避免与 onak 的 `keyd` 冲突），
  服务名仍是 `keyd`。
- F3 的“多任务”目前用 `rofi -show window` 做窗口切换；如果你要的是
  Mission Control 式缩略图，需要另外装 `skippy-xd` 一类工具。
- 中英文切换用 `fcitx5-remote -t`，直接调用 fcitx5 的切换接口，不依赖
  Ctrl+Space 热键是否在焦点窗口内生效。
- F3/F4 已用 XTEST 验证；CapsLock 组合已用 keyd `do` 验证；物理按键手感和
  F9–F11/左 Command 仍需你实际按一次确认。
- `xbindkeys` 已加入 `~/.config/autostart/xbindkeys.desktop`，重启/重登后自动启动。
