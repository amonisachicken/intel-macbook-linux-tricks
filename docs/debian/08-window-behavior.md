# 窗口贴靠 / 最大化（对齐 Mint XFCE）

> 2026-12-12。Air: Debian 13 / XFCE 4.20；对照：本机 Mint 22.3 虚拟机（XFCE 4.18）。

## 结论

Air 原来的窗口管理设置里，唯一影响“贴靠/边缘最大化”的差异是：

```text
/general/wrap_windows = true   # Air 原值
/general/wrap_windows = false  # Mint 4.18 实际值
```

`wrap_windows=true` 会在把窗口拖到屏幕边缘时优先做工作区回绕，
从而干扰 xfwm4 的贴靠/平铺。已改为 `false`。

## Mint 虚拟机实测值

从 Mint 22.3（XFCE 4.18）的 `xfwm4` 运行时读取：

| 属性 | Mint 4.18 | Air 4.20 |
|---|---|---|
| `tile_on_move` | true | true |
| `snap_to_border` | true | true |
| `snap_to_windows` | true | true |
| `wrap_windows` | **false** | **false（已改）** |
| `wrap_workspaces` | false | false |
| `double_click_titlebar` | 1 | 1 |
| `double_click_action` | maximize | maximize |
| `borderless_maximize` | true | true |
| `titleless_maximize` | false | false |
| `maximized_offset` | 0 | 0 |
| `mousewheel_rollup` | true | true |
| `snap_width` | 10 | 10 |
| `restore_on_move` | true | **属性不存在（4.20 已移除）** |

说明：`restore_on_move` 在 Xfce 4.20 里已经不再暴露；这是版本差异，无法用 xfconf 写入。
其余可配置项已按 Mint 对齐。

## 当前效果

- 拖动窗口到**左/右边缘**：贴靠为半屏
- 拖动窗口到**顶部**：最大化
- 拖动到**角落**：按 xfwm4 支持范围做贴靠
- 拖动到其他窗口/屏幕边缘：边缘吸附
- **双击标题栏**：最大化/还原
- 拖动已最大化窗口：由 4.20 的默认行为处理（`restore_on_move` 已移除）
- **新窗口默认在屏幕正中**（2026-12-20 起）

## 复现

以桌面用户运行：

```bash
./scripts/debian/set-xfwm4-mint-behavior.sh
```

脚本设置：

- `tile_on_move=true`
- `snap_to_border=true`
- `snap_to_windows=true`
- `wrap_windows=false`
- `wrap_workspaces=false`
- `borderless_maximize=true`
- `titleless_maximize=false`
- `double_click_action=maximize`
- `mousewheel_rollup=true`
- `snap_resist=false`
- `snap_width=10`
- `placement_mode=center`
- `placement_ratio=100`

## 验证

```bash
xfconf-query -c xfwm4 -p /general/wrap_windows   # false
xfconf-query -c xfwm4 -p /general/tile_on_move   # true
xfconf-query -c xfwm4 -p /general/snap_to_border # true
```

`xdotool` 的合成拖拽在 Xfwm4 上不一定能触发真实贴靠；最终请用鼠标实际拖一次确认。

## 新窗口默认居中（2026-12-20，跨机型项目默认）

`xfwm4` 的 `placement_mode=center` 本身只设置“居中”策略；真正决定哪些窗口
居中还是智能放置的是 `placement_ratio`。Debian 13 / XFCE 4.20 默认
`placement_ratio=20`：小于可用屏幕约 20% 的窗口居中，更大的窗口走智能放置，
在 1440×900 上会看起来从左上角出现。项目默认改为：

```text
/general/placement_mode  = center
/general/placement_ratio = 100
```

这样正常大小的新窗口都居中。4,2 上实测：设置前（ratio=20）新开的
`xfce4-terminal` 738×482 位于 `X=2,Y=85`；设置 ratio=100 后同一窗口位于屏幕正中。

- `legacy-fruit-shell/configs/.../xfwm4.xml` 和
  `legacy-fruit-shell/scripts/apply-xfce.sh` 已写入这两个值；
  `apply-xfce.sh` 检测到值变化时会 `xfwm4 --replace`。
- 本仓库 `scripts/debian/set-xfwm4-mint-behavior.sh` 也写入，供执行 Mint
  窗口行为脚本的机型使用。
- 验收：

  ```bash
  xfconf-query -c xfwm4 -p /general/placement_mode   # center
  xfconf-query -c xfwm4 -p /general/placement_ratio  # 100
  ```

  然后用桌面用户新开一个 `xfce4-terminal`，确认位置在屏幕中央而不是左上角。
- 5,1 / 3,1 需要同步更新 `legacy-fruit-shell` 并重跑 `apply-xfce.sh`，或在可达后
  运行同一共享脚本；4,2 已在当前会话中设为 ratio=100 并实测居中。
