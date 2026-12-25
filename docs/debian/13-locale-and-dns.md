# Chromium 中文界面 + 全局 DNS 锁定（2026-12-12）

> MacBookAir3,1 / Debian 13 / XFCE / 2 GB。

## 1. Chromium 中文界面

### 安装

```bash
sudo apt install chromium-l10n
```

此前只装了 `chromium`，`/usr/lib/chromium/locales/` 只有 `en-US.pak`，
所以策略里的 `ApplicationLocaleValue=zh-CN` 没有可用的中文语言包。

### 强制界面语言

`/usr/local/bin/chromium` wrapper：

```sh
#!/bin/sh
unset GTK_MODULES
exec /usr/bin/chromium --lang=zh-CN "$@"
```

这样普通窗口、桌面启动和 PWA `webapp-launch` 都走中文界面。
浏览器策略仍保留：

```json
"ApplicationLocaleValue": "zh-CN"
```

### 实测

窗口菜单为：

```text
文件(F)  修改(E)  视图(V)  历史(S)  工具(T)  个人资料  帮助(H)
```

![Chromium 中文界面](assets/chromium-zh.png)

## 2. 全局 DNS 锁定

### 目标

```text
180.76.76.76
8.8.8.8
```

### 实现

1. **NetworkManager 不再管理 DNS**：

   `/etc/NetworkManager/conf.d/90-dns-lock.conf`：

   ```ini
   [main]
   dns=none
   rc-manager=unmanaged
   ```

2. **静态 `/etc/resolv.conf`**：

   ```text
   nameserver 180.76.76.76
   nameserver 8.8.8.8
   options timeout:2 attempts:2
   ```

3. **文件锁**：

   ```bash
   sudo chattr +i /etc/resolv.conf
   ```

   当前 `lsattr` 显示 `----i---------e-------`。

4. **关闭浏览器 DoH 绕过**：

   - Chromium 策略：`"DnsOverHttpsMode": "off"`
   - Firefox 策略：
     ```json
     "DNSOverHTTPS": { "Enabled": false, "Locked": true }
     ```

### 实测

```text
mirrors.ustc.edu.cn -> 202.141.176.110
www.baidu.com       -> 36.152.44.132
example.com         -> 172.66.147.243
```

NetworkManager 的两个活动连接（USB 网卡 + `Home_5G`）仍在线。

### 注意

- 当前会话没有重启 NetworkManager，避免 SSH 断开；`dns=none` 在下次启动/
  重启 NetworkManager 后完全生效。当前 `resolv.conf` 已被 `chattr +i` 锁定，
  NetworkManager 无法覆盖。
- `8.8.8.8` 在部分网络可能不可达；`180.76.76.76` 是首选，第二个只是备用。
- 恢复：

  ```bash
  sudo chattr -i /etc/resolv.conf
  sudo ./scripts/debian/lock-dns.sh --revert
  ```

- 锁定后若要临时修改 DNS，必须先 `chattr -i`。

## 相关脚本/配置

- [`scripts/debian/lock-dns.sh`](../../scripts/debian/lock-dns.sh)
- [`configs/resolv.conf`](../../configs/debian/resolv.conf)
- [`configs/NetworkManager/conf.d/90-dns-lock.conf`](../../configs/debian/NetworkManager/conf.d/90-dns-lock.conf)
- [`configs/apps/chromium-wrapper`](../../configs/debian/apps/chromium-wrapper)
- ../configs/browsers

## 3. MacBookAir5,1 记录（2026-12-17）

- 运行 `scripts/debian/lock-dns.sh`：`/etc/resolv.conf` 改为
  `180.76.76.76` + `8.8.8.8` 并 `chattr +i`；
  备份 `/etc/resolv.conf.bak.dns-lock.20261217-004554`。
- `/etc/NetworkManager/conf.d/90-dns-lock.conf` 已写入；systemd-resolved 未启用；
  未重启 NetworkManager，当前 SSH 不断。
- Chromium 与 Firefox 的 DoH 关闭策略均已在位；`getent hosts` 与 HTTPS 访问验证通过。
- 恢复：`chattr -i /etc/resolv.conf` 后运行 `lock-dns.sh --revert`。
