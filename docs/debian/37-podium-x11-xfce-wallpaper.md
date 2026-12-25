# Podium X11：修复 Xfce 壁纸识别（跨机型，2026-12-24）

> 本页记录两次修复：第一版让 Podium 从 xfconf 读 Xfce 当前壁纸；随后用户反馈仍读到
> Xfce 默认壁纸，第二版修正了 Xfce 4.20 的属性优先级。
> 影响所有使用 Xfce 的机型（3,1 / 4,2 / 5,1）。

## 1. 原始问题：只读 XML 缓存

`podium-x11` 原来的 Xfce 壁纸探测只读：

```text
~/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml
```

但 Xfce 的真正状态在 xfconfd 守护进程内，XML 只是可能尚未刷写的缓存；新会话里
`last-image` 可能是空的 `type="empty"`。探测失败后回退到 GNOME gsettings 的
`/usr/share/images/desktop-base/desktop-background.xml`，而不是实际壁纸。

### 修复 v0.1.1（提交 `2b05184` / 版本提交 `0a879fe`）

- `xfce_background()` 先调用 `xfce_xfconf_background()`，XML 仅作回退；
- 用 `xfconf-query -c xfce4-desktop -l` 列出属性，再用
  `xfconf-query -c xfce4-desktop -p <prop>` 读取值，只接受文件存在的路径；
- 查询结果缓存 5 秒，避免 2 秒轮询反复启动进程；
- 发布 GitHub release `v0.1.1`（曾同步到 `legacy-fruit-shell 0d6c5f2`）。

## 2. 第二次问题：读到的仍是 Xfce 默认壁纸

用户通过 XFCE 桌面设置选择 `/usr/share/backgrounds/macos/10.6/10-6.png` 后，
Podium 仍显示 `/usr/share/images/desktop-base/default`。检查 `xfconf-query`：

```text
/backdrop/screen0/monitor0/image-path                       = /usr/share/backgrounds/macos/10.6/10-6.png
/backdrop/screen0/monitor0/last-image                       = /usr/share/images/desktop-base/default
/backdrop/screen0/monitor1/image-path                       = /usr/share/images/desktop-base/default
/backdrop/screen0/monitor1/last-image                       = /usr/share/images/desktop-base/default
/backdrop/screen0/monitorLVDS-1/workspace0/last-image       = /usr/share/backgrounds/macos/10.6/10-6.png
```

Xfce 4.20 把实际每个 monitor/workspace 的壁纸放在
`monitor<名字>/workspace<N>/last-image`（本机是 `monitorLVDS-1/workspace0/last-image`），
同时更新 `monitor0/image-path`；而旧的 `monitor0/last-image`/`monitor1/last-image`
仍是发行版默认值。v0.1.1 的排序是“先 `last-image`，再 `image-path`”，于是先命中
了过期的 `monitor0/last-image`。

### 修复 v0.1.2（提交 `30e5a42`；release 资产 SHA256 `db72fa…`）

`crates/podium-ui/src/wallpaper.rs`：

1. 属性优先级改为：**workspace 级 `last-image` → `image-path` → 普通 `last-image`**；
   同组内 numeric monitor 优先（`monitor0` 先于具名/其他 monitor）；
2. XML 回退不再只按行找 `last-image`：解析 `<property>` 层级得到完整属性路径，
   再按相同优先级选择，避免 XML 里的 `monitor0/last-image` 旧默认值抢先；
3. 新增单测：
   - `xfce_xml_prefers_workspace_last_image_over_monitor0_last_image`
   - `xfce_properties_prefer_workspace_then_image_path_then_last_image`

版本号 `0.1.2`（提交 `30e5a42`）；AUR packaging 提交 `9548eb2`；
GitHub release `v0.1.2` 资产
`podium-x11-x86_64-linux.tar.gz` SHA256
`db72faf81e2d9ac3ef51dd5719d763350f75ca00feaa683ecc8ede78e2fe3d03`。

### 验证

- `cargo test -p podium-ui wallpaper`：相关用例通过；
- `cargo build --release --locked -p podium-x11`；
- 真机（MacBookPro5,1）当前 `xfconf-query` 两种属性都指向 `10-6.png`：
  - 旧 0.1.1 `doctor` → `wallpaper: /usr/share/images/desktop-base/default`（错误）
  - 新 0.1.2 `doctor` → `wallpaper: /usr/share/backgrounds/macos/10.6/10-6.png`（正确）
- 已用官方 v0.1.2 asset 覆盖安装到 `~/.local/bin/podium-x11` 并重启服务；
  `podium-x11 --version` → `podium-x11 0.1.2`，
  `doctor` → `applications: 105`、`wallpaper: /usr/share/backgrounds/macos/10.6/10-6.png`。

## 3. 跨机型分发

- 修复版缓存：`cache/podium-x11/podium-x11-x86_64-linux.tar.gz`
  （官方 v0.1.2 asset，SHA256 `db72fa…`；校验见 `.sha256` 与
  `cache/FREE-ASSETS.sha256`）。
- 跨机型脚本 `scripts/debian/install-podium-x11.sh`：
  ```bash
  sudo ./scripts/debian/install-podium-x11.sh --user <用户>
  ```
  安装 `~/.local/bin/podium-x11`、桌面项、图标、自启动并重启服务，
  打印 `doctor` 的 `wallpaper:` 行。
- 上游 `legacy-fruit-shell`（提交 `925a9ad`）已把 `install-dock.sh` 的
  `PODIUM_URL` 指向 `v0.1.2`、`PODIUM_SHA` 更新为上述 SHA256；之后新装机器
  直接从 GitHub 下载到修复版。
- **其余三台（3,1 / 4,2 / 5,1）本次未能远程操作**：当前部署主机无法解析它们的
  mDNS 主机名，网络中也未发现它们。可达后执行：
  ```bash
  sudo ./scripts/debian/install-podium-x11.sh --user apple   # 或 owner
  ```
  并验收 `podium-x11 doctor` 的 `wallpaper:` 指向当前 Xfce 壁纸实际文件。
- 关联记录：`docs/26` §15、`AGENTS.md` §14。
