# fcitx5 设置快照

本目录由 `scripts/capture-fcitx5.sh` 生成，安装由 `scripts/cachyos/desktop-fcitx5.sh` 完成。

- 说明与验证：[docs/05-fcitx5.md](../../docs/05-fcitx5.md)
- 重新捕捉：`./scripts/capture-fcitx5.sh`（`--with-history` 连输入历史）
- 安装：`sudo ./scripts/cachyos/desktop-fcitx5.sh --user <用户名>`

`manifest.txt` 记录了捕捉时的 fcitx5 版本、包列表与每个文件的 SHA256。
