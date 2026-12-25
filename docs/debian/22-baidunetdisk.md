# 百度网盘 Linux 客户端无法启动：诊断记录

> 2026-12-14。官方 `baidunetdisk_8.11.2_amd64.deb`。

## 1. 结论

**是缺少依赖导致的。**

安装包处于“已解包但未配置”状态：

```text
Status: install ok unpacked
Depends: libgtkmm-2.4-1v5
```

Debian 13 的 GTKmm 2.4 已改为 t64 包名，`dpkg -i` 时依赖没有满足，
`baidunetdisk` 没有被配置完成。Electron 子进程能启动，但主窗口/login
初始化不完整；用户重复点击后留下多个没有主窗口的进程。

## 2. 修复

```bash
sudo apt-get -f install
```

这会安装：

```text
libsigc++-2.0-0v5
libglibmm-2.4-1t64
libatkmm-1.6-1v5
libcairomm-1.0-1v5
libpangomm-1.4-1v5
libgtkmm-2.4-1t64
```

并完成：

```text
Setting up baidunetdisk (8.11.2) ...
```

修复后包状态：

```text
Status: install ok installed
```

## 3. 验收

清理之前没有主窗口的残留进程后重新启动：

```bash
/opt/baidunetdisk/baidunetdisk --no-sandbox
```

结果：

- 主窗口出现，标题「百度网盘」
- 登录页出现：扫码登录 / 账号登录 / 短信登录
- `netdisk_service` 启动
- 不再是一堆只有 renderer、没有主窗口的进程

## 4. 备注

- `libappindicator3-1` 只是 Recommends；Debian 13 使用 Ayatana 实现，
  不作为启动必需依赖。
- 官方桌面项：
  `/usr/share/applications/baidunetdisk.desktop`
  `Exec=/opt/baidunetdisk/baidunetdisk --no-sandbox %U`
- 如果以后再次用 `dpkg -i` 升级，先执行 `sudo apt-get -f install`，
  或直接使用 `sudo apt install ./baidunetdisk_*.deb` 让 apt 解析依赖。
