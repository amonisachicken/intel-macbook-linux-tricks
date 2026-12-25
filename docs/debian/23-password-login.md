# 开机密码登录：禁用 LightDM autologin

> 2026-12-14。

## 1. 原始状态

`/etc/lightdm/lightdm.conf` 中有：

```ini
[Seat:*]
autologin-user=apple
```

同时 `apple` 属于 `autologin` 组，因此开机直接进入 XFCE。

## 2. 修改

- 注释主配置里的 `autologin-user` / `autologin-user-timeout`
- 新增 `/etc/lightdm/lightdm.conf.d/60-no-autologin.conf`：

```ini
[Seat:*]
# Password login at boot. Autologin is intentionally not configured.
```

- 新增 `/etc/lightdm/lightdm.conf.d/50-greeter-show-users.conf`：
  覆盖 Debian 默认的 `greeter-hide-users=true`，改为
  `greeter-hide-users=false`，登录界面显示并默认选中本地账号，只需输入密码。
  这与部署主机 CachyOS 的 LightDM 默认行为一致；详见
  [`docs/32`](32-lightdm-greeter-default-user.md)。

- 将 `apple` 从 `autologin` 组移除：

```bash
sudo gpasswd -d apple autologin
```

- 未修改密码；`passwd -S apple` 为 `P`（可用密码）。

## 3. 验收

```bash
lightdm --show-config | grep -E 'autologin|greeter-hide-users|user-session'
```

当前输出：

```text
B  greeter-hide-users=false
C  user-session=xfce
```

不再有生效的 `autologin-user`。注意：`lightdm --show-config` 在 Debian 13
（LightDM 1.32）把结果写到 stderr，检查时必须加 `2>&1`。

## 4. 生效时间

无需重启 LightDM，也不会中断当前 XFCE 会话；**下次开机**由 LightDM
greeter 要求输入密码。

## 5. 仓库文件

- [`configs/lightdm/60-no-autologin.conf`](../../configs/debian/lightdm/60-no-autologin.conf)
- [`configs/lightdm/50-greeter-show-users.conf`](../../configs/debian/lightdm/50-greeter-show-users.conf)
- [`scripts/debian/install-password-login.sh`](../../scripts/debian/install-password-login.sh)
- 机型副本：`models/macbookair3-1/config/lightdm/60-no-autologin.conf`

安装：

```bash
sudo ./scripts/debian/install-password-login.sh
```

脚本会备份 `/etc/lightdm/lightdm.conf`，重复执行是幂等的。

## 6. 备注

- 备份文件仍包含旧的 `autologin-user=apple`，仅作回滚用途，不参与 LightDM 配置。
- `greeter-hide-users=true` 来自 Debian 默认配置；项目现在用
  `50-greeter-show-users.conf` 覆写为 `false`，登录界面显示并默认选中本地账号。
  这是有意的用户可见性取舍，和部署主机 CachyOS 的 LightDM 默认一致。
- 如需回滚，恢复备份并重新把用户加入 `autologin` 组即可；也可删除
  `50-greeter-show-users.conf` 单独恢复 Debian 的“隐藏用户列表”行为。
