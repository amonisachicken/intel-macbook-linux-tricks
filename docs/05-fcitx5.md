# 输入法：fcitx5（复用本机设置）

> 本机捕捉时间 2026-12-04；目标是在新 Mac 上开箱即用同样的中文输入体验。

## 1. 捕捉到了什么

| 项 | 值 |
|---|---|
| fcitx5 | 5.1.25 |
| 默认输入法 | `pinyin` |
| 启用列表 | `keyboard-us`、`pinyin`（默认组 Default / us 布局） |
| 拼音 | 云拼音开启（`CloudPinyinEnabled=True`），其余为默认 |
| 简繁转换 | OpenCC，快捷键默认 |
| 标点 | 默认（半角规则、成对标点关闭） |
| 界面 | default 主题、不跟随系统强调色 |
| 用户词库 | `user.dict`（6.4 KB，已捕捉） |
| 输入历史 | `user.history` 默认**不**捕捉（可用 `--with-history`） |

文件落在 ../configs/fcitx5：

```text
configs/fcitx5/
├── profile                     # 输入法组/默认输入法
├── conf/
│   ├── pinyin.conf
│   ├── punctuation.conf
│   ├── chttrans.conf
│   ├── classicui.conf
│   └── notifications.conf
├── userdata/pinyin/user.dict   # 学到的词频
├── environment.conf            # 需要写入的 IM 环境变量
└── manifest.txt                # 版本、包、文件哈希
```

`cached_layouts`、`crash.log` 属于缓存/日志，不捕捉。

## 2. 新机安装

Pantheon 安装流程默认已包含输入法：

```bash
sudo ./scripts/cachyos/desktop-pantheon.sh --user <用户名>
```

也可以单独装：

```bash
sudo ./scripts/cachyos/desktop-fcitx5.sh --user <用户名>
sudo ./scripts/cachyos/desktop-fcitx5.sh --user <用户名> --dry-run
```

脚本会：

1. 安装 `fcitx5`、`fcitx5-configtool`、`fcitx5-gtk`、`fcitx5-qt`、`fcitx5-chinese-addons`、`fcitx5-lua`、`fcitx5-pinyin-zhwiki`；
   若 profile 里引用了 rime，自动追加 `fcitx5-rime`。
2. 备份旧配置，然后写入 `~/.config/fcitx5/{profile,conf/*}` 与 `~/.local/share/fcitx5/pinyin/user.dict`。
3. 把环境变量写入 `/etc/environment`（原文件备份为 `/etc/environment.fcitx5.bak`）和
   `~/.config/environment.d/90-fcitx5.conf`：
   ```text
   GTK_IM_MODULE=fcitx
   QT_IM_MODULE=fcitx
   XMODIFIERS=@im=fcitx
   SDL_IM_MODULE=fcitx
   ```
4. 重载 fcitx5，并报告当前输入法。

> 想跳过输入法：`desktop-pantheon.sh --no-fcitx`，或 `desktop-fcitx5.sh --no-env`（只装配置、不改环境）。

## 3. 验证

```bash
fcitx5-remote -n          # 应输出 pinyin
fcitx5-remote             # 2 = 已激活
fcitx5-configtool         # 图形化检查输入法列表
```

- 在任意输入框按 **Ctrl+Space** 切换中英；
- **CapsLock 轻按也发送 Ctrl+Space**（keyd `macro(C-space)`），效果与 Ctrl+Space 相同；
- 输入 `nihao` 应出现候选窗；
- 托盘（Wingpanel）里能看到 fcitx 图标。

Wayland 说明：Pantheon 的 Gala 支持 `text-input` 协议，fcitx5 的 Wayland 前端可直接工作；
`GTK_IM_MODULE=fcitx` 主要保证 XWayland/X11 应用（以及部分未走协议的 GTK 程序）也走 fcitx。

## 4. 以后改了设置怎么同步

在旧机上调好输入法后：

```bash
./scripts/capture-fcitx5.sh              # 覆盖 configs/fcitx5/
./scripts/capture-fcitx5.sh --with-history   # 连输入历史一起（注意隐私）
git add configs/fcitx5 && git commit -m "fcitx: update captured settings"
```

`manifest.txt` 会记录 `fcitx5 --version`、包列表和每个文件的 SHA256，便于核对。

## 5. 已知问题

| 现象 | 处理 |
|---|---|
| 应用里不出候选窗 | 环境变量没进会话：注销重登；确认 `echo $GTK_IM_MODULE` 为 `fcitx` |
| Ctrl+Space 无反应 | `fcitx5-remote -n` 看是否在跑；`fcitx5 -r -d` 手动重启 |
| 与 ibus 抢输入 | 卸载 ibus：`sudo pacman -Rns ibus`（本机当前会话的环境仍指向 ibus，重登后按新变量走） |
| 云拼音无结果 | 需要联网；不需要可在 `fcitx5-configtool` 里关闭 |
| Qt 应用不跟随 | 确认 `fcitx5-qt` 已装且 `QT_IM_MODULE=fcitx` 生效 |

## 6. 隐私

`user.dict` 是你输入过的词频统计，`user.history` 是原始输入历史。二者都只用于本机输入法，
但会随仓库提交。默认只带 `user.dict`；若仓库可能公开，提交前确认是否接受。
