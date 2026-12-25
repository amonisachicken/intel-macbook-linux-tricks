# LightDM greeter：默认用户名与可选 macOS 背景（跨机型，2026-12-20）

> 状态：**所有机型默认登录界面显示并选中本地账号，只需输入密码**（必选层）。
> **仅当启用 macOS 壁纸可选层时**，lightdm-gtk-greeter 背景设为
> `/usr/share/backgrounds/macos/10.7/10-7.png`。
> 2026-12-20 已应用到 MacBookAir4,2；共享配置/脚本对后续机型同样生效。
> 已有的 5,1 / 3,1 需在它们上重跑 `install-password-login.sh --user apple`
> 与（若启用可选层）`install-macos-wallpapers.sh` 后生效。

## 1. 默认显示用户名（必选）

部署主机 CachyOS 的 LightDM 没有设置 `greeter-hide-users`，因此使用上游默认值
`false`：登录界面显示本地账号并默认选中，用户名不需要重新输入。Debian 13 的
`lightdm-gtk-greeter` 包在 `/usr/share/lightdm/lightdm.conf.d/01_debian.conf`
里显式设置 `greeter-hide-users=true`，所以要由项目覆盖。

- 共享配置：`configs/lightdm/50-greeter-show-users.conf`
- 安装后：`/etc/lightdm/lightdm.conf.d/50-greeter-show-users.conf`
- 内容：`[Seat:*]` 下 `greeter-hide-users=false`
- 安装入口：`scripts/debian/install-password-login.sh`（与禁用 autologin 同一个
  必选登录脚本，幂等）
- 行为：`lightdm-gtk-greeter` 显示用户列表，默认选中本地账号（首用户或上次用户），
  用户只需输入密码。**这不是把用户名写进一个隐藏列表后的文本框**；它与本机
  CachyOS 的 lightdm 呈现方式一致。用户仍可在列表里选择 “Other…” 输入其他账号。
- 不采用 ALT Linux 的 `enter-username` 私有补丁，不改/不重建 greeter 二进制；
  使用 Debian 上游支持的 `greeter-hide-users=false` 配置。

4,2 上验证：

```text
$ lightdm --show-config 2>&1 | grep -E 'greeter-hide-users|autologin-user'
B  greeter-hide-users=false
```

> `lightdm --show-config` 在 Debian 13 / LightDM 1.32 把内容写到 stderr；
> 脚本中的检查使用 `2>&1`，不能用 `2>/dev/null`。

## 2. macOS 10-7 背景（可选层前提）

- 可选层安装 macOS 壁纸后，`/usr/share/backgrounds/macos/10.7/10-7.png` 存在。
- `scripts/debian/install-macos-wallpapers.sh` 检测到源目录里的
  `10.7/10-7.png` 时，安装：
  - `/etc/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf`
  - 内容：
    ```ini
    [greeter]
    background=/usr/share/backgrounds/macos/10.7/10-7.png
    user-background=false
    ```
- `user-background=false` 防止 AccountsService 的用户背景覆盖指定壁纸。
- **如果未启用 macOS 壁纸可选层，该 drop-in 不安装**，Debian 默认的 greeter
  背景保持不变。
- 本机 CachyOS 使用的路径是 `/usr/share/backgrounds/macOS_Wallpapers/10-7.png`；
  本仓库可选层安装到 `/usr/share/backgrounds/macos/10.7/10-7.png`，使用同一张
  10-7 图。

## 3. 应用与验收

```bash
# 必选：禁用 autologin + greeter 默认显示/选中本地账号
sudo ./scripts/debian/install-password-login.sh --user owner

# 可选层：安装 macOS 壁纸时顺带设置 10-7 背景
sudo ./scripts/debian/install-macos-wallpapers.sh \
  --source /tmp/mac-optional-assets/wallpapers/images --user owner
```

验收：

```bash
lightdm --show-config 2>&1 | grep -E 'autologin-user|greeter-hide-users'
cat /etc/lightdm/lightdm.conf.d/50-greeter-show-users.conf
ls -l /etc/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf
grep -v '^#' /etc/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf
```

- 当前已登录的 XFCE 会话不会中断；新配置在下次 LightDM greeter 启动
  （下次登录/重启）生效。
- 背景 drop-in 的读取路径来自 lightdm-gtk-greeter 2.0.9 源码：
  `/etc/lightdm/lightdm-gtk-greeter.conf.d/*.conf` 与
  `/etc/lightdm/lightdm-gtk-greeter.conf`，由 `/etc/lightdm` 覆盖
  `/usr/share/lightdm` 的 Debian 默认值。

## 4. 相关文件

- `configs/lightdm/50-greeter-show-users.conf`
- `configs/lightdm/lightdm-gtk-greeter.conf.d/50-background-macos-10.7.conf`
- `scripts/debian/install-password-login.sh`
- `scripts/debian/install-macos-wallpapers.sh`
- [`docs/23-password-login.md`](23-password-login.md)
- [`docs/16-pwa-fonts-wallpapers.md`](16-pwa-fonts-wallpapers.md)
