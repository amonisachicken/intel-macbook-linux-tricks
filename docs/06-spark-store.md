# 星火商店（spark-store）

## 1. 这是什么

[星火商店](https://www.spark-app.store/) 是社区版应用商店（源自 deepin/UOS 生态），
通过 `aptss`/`amber-package-manager` 在 Arch 上安装/运行 deb 包。

它**不是**官方仓库软件，属于第三方；本项目把它作为默认应用之一注入安装流程。

## 2. 本地缓存

| 文件 | 大小 | 说明 |
|---|---|---|
| `spark-store-5.3.6-1-x86_64.pkg.tar.zst` | 105 MB | 主程序（展开约 337 MB） |
| `amber-package-manager-2.0.5-1-x86_64.pkg.tar.zst` | 799 KB | AUR 依赖（bwrap 容器运行 deb） |
| `PKGBUILD` / `spark-store.install` | — | 构建与安装脚本 |
| `upstream-fix.patch` | — | 给上游的 source 修复补丁 |
| `BUILD-NOTES.md` | — | AUR 5.3.6 构建失败的排查结论 |

主包 105 MB 体积过大，已从 Git 索引移除（仅本机缓存）；换机器需 `rsync` 或重新打包。

来源：`~/spark-store-fix`（AUR 的 5.3.6 下载地址指向的 gitlink 没有该 release，
维护者把 44 字节错误 JSON 的哈希当成了 deb 哈希；已改用 gitee 的真实 deb 重新打包）。
细节见 [BUILD-NOTES.md](../cache/spark-store/BUILD-NOTES.md)。

## 3. 安装

```bash
# 默认随整机配置安装
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 单独安装
sudo ./scripts/cachyos/install-spark-store.sh
sudo ./scripts/cachyos/install-spark-store.sh --dry-run
```

脚本会：

1. 先装 `amber-package-manager`（本地包）；
2. 用 `pacman -T` 检查 `spark-store` 的 18 个依赖，缺的从仓库补；
3. `pacman -U` 安装 `spark-store`；
4. 校验主程序、桌面项与两个 systemd 服务。

不想装：`bootstrap.sh --no-spark-store`。

## 4. 服务与自动更新

安装后默认启用：

| 服务 | 作用 |
|---|---|
| `spark-update-notifier` | 星火商店自身更新提示 |
| `apm-daily-update` | amber 的每日更新检查 |

不想后台更新：

```bash
sudo systemctl disable --now spark-update-notifier apm-daily-update
# 或安装时直接：./install-spark-store.sh --no-auto-update
```

## 5. 验证

```bash
pacman -Q spark-store amber-package-manager
spark-store --version 2>/dev/null || true
ls /opt/durapps/spark-store/bin/spark-store
systemctl status spark-update-notifier --no-pager
```

应用菜单里应出现「星火商店」。首次打开需要联网获取应用列表。

## 6. 卸载

```bash
sudo pacman -Rns spark-store
sudo systemctl disable --now spark-update-notifier apm-daily-update
# amber 若不再需要
sudo pacman -Rns amber-package-manager
```

用户数据在 `~/.config/spark-union/` 与 `~/.local/share/spark-store/` 等位置，按需删除。

## 7. 大应用安装失败（以 WPS 为例）

所有机型都建议把 `/tmp` 放到磁盘（8 GB 内存的 Mac 尤其明显）：`/tmp` 默认是 tmpfs，只有约 3.9 GB。星火安装大 deb 时，
deb 下载和解包都在 `/tmp`，WPS Office 的 `Installed-Size` 约 **4.06 GiB**，
必然出现：

```text
xz: (stdout)：写入错误：设备上没有空间
[ERROR]: wps-office: deb 解包失败
提示：apm ssinstall 执行失败，可能是您的 APM 版本过低（需要 1.2.2+）。
```

最后那句 APM 版本提示是误导，实际是 `/tmp` 空间不足。

把临时目录换到磁盘上的 `/var/tmp` 即可：

```bash
# 已经下载到 APM 缓存时
sudo env TMPDIR=/var/tmp apm ssinstall \
  /var/lib/apm/apm-conf/cache/wps-office_*_amd64.deb

# 或让 APM 自己下载并安装
sudo env TMPDIR=/var/tmp apm install wps-office
```

验证：

```bash
apm list | grep wps-office
df -h /tmp /var/tmp
```

注意 `spark-store` GUI 通过 pkexec 调 APM，环境变量不一定能传进去；
大包建议用上面的 CLI 方式，或把用户会话的 `TMPDIR` 设为 `/var/tmp` 后重登。
不要用 8G tmpfs 硬撑——8 GB 内存机器会挤占 RAM。

项目的 `bootstrap.sh` 对**所有机型**默认执行
[`redirect-tmp.sh`](../scripts/cachyos/redirect-tmp.sh)，把 `/tmp` 从 tmpfs
改为 `/var/tmp` 的 bind mount（`nodev,nosuid,nofail`）；不区分机型，未来新增机型同样生效。已有机器可手动执行：

```bash
sudo ./scripts/cachyos/redirect-tmp.sh
sudo reboot
```

恢复 tmpfs：

```bash
sudo ./scripts/cachyos/redirect-tmp.sh --revert
sudo reboot
```

不想改：`bootstrap.sh --no-tmp-disk`。

## 8. 注意

- **第三方软件源**：星火商店安装 deb 时使用自己的 apt 源与容器方案，信任模型与 Arch 官方不同。
- **磁盘占用**：包本身 105 MB，展开约 337 MB；再加上下载的应用会更多。
- **网络**：应用列表与安装都需要联网，离线只保证程序本体可装。
- **Qt5 / XWayland**：商店界面是 Qt5，Pantheon Wayland 下会走 XWayland，属正常现象。
- **重建**：`cd ~/spark-store-fix && makepkg -f`（deb 已在目录内，无需联网）。
