# PWA / Web App：网易云音乐、元宝、豆包、小红书、爱奇艺

## 1. 本机形态

这 5 个应用是 noctalia 的 `webapp-maker` 插件生成的 Web App 快捷方式，本质是：

```text
webapp-launch <URL>  ->  chromium --app=<URL>   # 独立窗口，无地址栏/标签页
```

| 应用 | URL | StartupWMClass |
|---|---|---|
| 网易云音乐 | `https://music.163.com/st/webplayer` | `chrome-music.163.com__st_webplayer-Default` |
| 元宝 | `https://yuanbao.tencent.com` | `chrome-yuanbao.tencent.com__-Default` |
| 豆包 | `https://www.doubao.com/chat/` | `chrome-www.doubao.com__chat_-Default` |
| 小红书 | `https://www.xiaohongshu.com/explore` | `chrome-www.xiaohongshu.com__explore-Default` |
| 爱奇艺 | `https://www.iqiyi.com/` | `chrome-www.iqiyi.com__-Default` |

## 2. 缓存

```text
cache/pwas/
├── manifest.tsv      名称 / URL / 图标名 / WMClass / 图标 SHA256
└── icons/            5 个 256px PNG（.gitignore，不入 Git）
```

图标是网站 Logo（非自由素材），已排除；缺图标时安装脚本回退到 Chromium 图标。
需要完全一致时 `rsync` 本目录。

## 3. 复现方式

不依赖 noctalia：仓库自带一个等价的 `webapp-launch`（安装到 `/usr/local/bin`），
为每个应用生成系统级 `.desktop` 并安装图标。

```bash
# 随整机配置（默认）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 跳过
sudo ./scripts/cachyos/bootstrap.sh --no-pwas

# 单独安装
sudo ./scripts/cachyos/install-pwas.sh
sudo ./scripts/cachyos/install-pwas.sh --dry-run
```

脚本会：

1. `pacman -S chromium`；
2. 写 `/usr/local/bin/webapp-launch`（优先 chromium，回退 chrome/brave/edge/vivaldi）；
3. 按 `manifest.tsv` 生成 `/usr/share/applications/<名称>.desktop`；
4. 安装 `/usr/share/icons/hicolor/256x256/apps/<名称>.png`（缺则用 `chromium` 图标）；
5. 刷新 desktop/icon 缓存。

## 4. 使用与数据

- 应用菜单里出现 5 个图标，点开是独立浏览器窗口。
- 登录状态保存在共享的 Chromium 配置 `~/.config/chromium` 中，和普通 Chromium 共用；
  清空该目录会同时退出这些应用。
- 如需每个应用完全隔离的登录态，可给 `webapp-launch` 增加
  `--user-data-dir=~/.local/share/webapps/<name>`（当前保持与本机一致，未启用）。

## 5. 验证

```bash
ls /usr/share/applications/{网易云音乐,元宝,豆包,小红书,爱奇艺}.desktop
head -8 /usr/share/applications/豆包.desktop
command -v webapp-launch
```

## 6. 重新捕捉

```bash
./scripts/capture-pwas.sh
# 或指定应用
./scripts/capture-pwas.sh --apps "网易云音乐 元宝"
```

脚本读取 `~/.local/share/applications/<名称>.desktop` 的 `Exec`/`Icon`/`StartupWMClass`，
复制图标并重写 `manifest.tsv`。

## 7. 注意

- 爱奇艺的版权视频可能需要 Widevine DRM；Arch 的 `chromium` 默认不带，必要时装
  AUR 的 `chromium-widevine`（仅影响受保护内容）。
- 部分站点会检测浏览器/要求扫码登录，属站点行为，与注入方式无关。
- 图标为各品牌商标，仅作本地快捷方式使用，勿公开分发。
