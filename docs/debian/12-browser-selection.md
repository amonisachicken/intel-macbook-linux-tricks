# 浏览器选型：Chromium vs Firefox（2026-12-12）

> MacBookAir3,1 / Debian 13 / 2 GB RAM / X11 / 软件渲染。

## 结论

**最终选型：Chromium 156 作为默认浏览器和 PWA runtime。**

Firefox ESR 保留为兼容性备用浏览器，但**不作为默认浏览器，也不作为 PWA runtime**。

## 实测数据

测试条件：

- 同一个本地静态页 `file:///tmp/bench-idle.html`
- 窗口统一 1024×700
- 全新 profile；关闭侧栏/首次引导
- 窗口出现后等待 20 秒，再采样 12 秒
- 按**进程组 PSS** 汇总内存，CPU 按进程组 `utime+stime`
- 同一时间只运行一个浏览器

| 场景 | 启动到窗口 | PSS 内存 | 进程数 | 空闲 CPU（单核%） |
|---|---:|---:|---:|---:|
| Firefox ESR 153.5.1，默认 | 8.9 s | 531.7 MB | 10 | **70.6%** |
| Firefox ESR 153.5.1，调优* | ~8.8 s | **506.7 MB** | 8 | **23.7%** |
| Chromium 156，普通窗口 | **4.0 s** | **422.3 MB** | 10 | **8.3%** |
| Chromium 156，PWA `--app` | **2.9 s** | **372.5 MB** | 9 | **3.4%** |

\* Firefox 调优：`dom.ipc.processCount=1`、`fission.autostart=false`、
`gfx.webrender.*=false`、`layers.acceleration.disabled=true`、
`layout.frame_rate=30`。

Firefox 打开默认侧栏时更差：同一页面空闲 CPU 约 **89%**。关闭侧栏后仍有
70.6%，说明不只是侧栏动画的问题。

> 注：`RSS` 相加会重复计算共享库，所以上表用 PSS；PSS 更接近实际增量内存。

## Firefox 能作为 PWA runtime 吗？

### 原生 Firefox：不能

- Firefox 桌面版没有 Chromium 的 `--app=URL` 独立应用窗口模式。
- Firefox 的 Site Specific Browser（SSB）/PWA 支持在 **Firefox 86** 已被移除。
- 当前 Firefox 153 的 `--help` 只有 `--kiosk`，没有 `--app` 或 `--ssb`。
- `--kiosk` 只是全屏 kiosk，不是 PWA：没有独立 profile/桌面项/应用窗口管理，
  退出和日常使用都不合适。

参考：

- [Mozilla Support：Firefox 能否像 Chrome 一样“安装网页为应用”](https://support.mozilla.org/ko/questions/1457384)
- [OpenPWA：Firefox 桌面 Linux 没有 manifest 安装流程](https://openpwa.net/reference/platforms/firefox/#desktop-firefox-on-macos-and-linux)

### 第三方 FirefoxPWA：技术上可以，但不选

[FirefoxPWA / PWAsForFirefox](https://github.com/filips123/PWAsForFirefox) 是
第三方项目，通过 native connector + WebExtension 让 Firefox 打开独立 PWA 窗口。
它确实支持 Linux，较新版本也支持把 Firefox ESR 作为 linked runtime。

但在这台机器上不选它：

1. 不是 Mozilla 官方功能，多一层 native runtime + 扩展；
2. 需要额外维护 Firefox 版本与 runtime 的兼容性；
3. Firefox 本身的 CPU/PSS 已经高于 Chromium；
4. Chromium 的 `--app` 原生、已验证、零额外组件。

## 最终判断

| 用途 | 选择 |
|---|---|
| 默认浏览器 | **Chromium 156** |
| PWA / Web App runtime | **Chromium `--app`** |
| 兼容性备用 | Firefox ESR（保留，不默认） |
| FirefoxPWA | 不采用 |

Chromium 在这台 2 GB 机器上仍然有 GPU/VAAPI 报错，但软件回退可用；
PWA 模式约 372 MB PSS，是当前最轻的可用方案。Firefox 即使调优也约
507 MB PSS、23.7% 单核空闲 CPU，且没有原生 PWA。

## 默认浏览器落地

已执行：

```bash
xdg-settings set default-web-browser chromium.desktop
xdg-mime default chromium.desktop x-scheme-handler/http
xdg-mime default chromium.desktop x-scheme-handler/https
xdg-mime default chromium.desktop text/html
xdg-mime default chromium.desktop application/xhtml+xml
```

当前 `xdg-settings get default-web-browser` 为 `chromium.desktop`。
仓库脚本：[`scripts/debian/set-default-browser.sh`](../../scripts/debian/set-default-browser.sh)。

## 相关记录

- [`docs/11-chromium.md`](11-chromium.md)
- [`docs/04-global-menu.md`](04-global-menu.md)
