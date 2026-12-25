# spark-store 5.3.6 AUR 构建失败：排查结论与修复

## 现象

```
$ yay -S spark-store
==> 正在验证 source_x86_64 文件，使用 sha256sums...
    spark-store_5.3.6_amd64.deb ... 通过
==> 正在释放源码...
==> 正在进入 fakeroot 环境...
==> 正在开始 package()...
bsdtar: Error opening archive: Failed to open 'data.tar.xz'
==> 错误： 在 package() 中发生一个错误。
```

## 根因

AUR 的 PKGBUILD 把下载地址指到了 **gitlink**，但 gitlink 上根本没有 5.3.6 这个 release：

| 检查项 | 结果 |
| --- | --- |
| `source_x86_64` | `https://www.gitlink.org.cn/shenmo7192/spark-store/releases/download/5.3.6/...amd64.deb` |
| 该 URL 的实际响应 | HTTP **200**，但内容只有 44 字节：`{"status":-1,"message":"接口方法异常"}` |
| gitlink releases API | tag 最高只到 **5.3.5**（5.3.5 / 5.3.4 / 5.3.1 / …），全库搜索 `5.3.6` 命中 0 次 |
| 官方真正的 5.3.6 | 在 **gitee**（`spark-store-project/spark-store`），amd64 deb 91,711,796 字节 |

关键点：那个 44 字节的 JSON 错误页，其 sha256 恰好就是 PKGBUILD 里写的
`3ede2d7c52d877e6ff0930082133f8506115fb840868dc356f849fb335573e64`。
说明维护者是在下载地址**已经坏掉**之后跑了一次 `updpkgsums`，把错误响应的哈希当成了 deb 的哈希。

所以校验会"通过"，打包会一路走到 `package()`，直到 `bsdtar -xf data.tar.xz`
才因为根本没有 `data.tar.xz`（下载到的"deb"其实是 JSON）而失败。

旁证：`sha256sums_aarch64` 和 `sha256sums_x86_64` 完全相同 —— 两个 URL 都返回同一段错误 JSON，
才会算出同一个哈希，arm64 用户同样会挂。

## 修复后构建（已在本机验证通过）

```bash
sudo pacman -U ~/spark-store-fix/spark-store-5.3.6-1-x86_64.pkg.tar.zst
```

不需要联网，deb 已经在目录里了（`spark-store_5.3.6_amd64.deb`，sha256
`44b1f755ab189930b3ac46b1ac4cc778ad0b92fc4e1ef0ef8058df7a53ab72d9`）。

想自己重跑打包：

```bash
cd ~/spark-store-fix && makepkg -si     # makepkg -f 可强制重建
```

其它前提都已满足：18 个依赖全部已安装（含 `amber-package-manager 2.0.5-1`，要求 >=1.2.2），
`base-devel`/fakeroot/gcc 都在。

## 安装后

`spark-store.install` 会启用两个 systemd 单元：

- `spark-update-notifier`（由本包提供，位于 `/usr/lib/systemd/system/`）
- `apm-daily-update`（由 amber-package-manager 提供）

`PKGBUILD` 里 `rm -rf "$pkgdir/lib"` 删的是 deb 里那个空的 `/lib/systemd/` 目录，
不影响的单元文件（都在 `/usr/lib/systemd/system/`）。

## 给上游的修复建议

见 `upstream-fix.patch`：把 source 换回 gitee，并用真实 deb 的 sha256。
（`spark-store_aarch64` 的哈希需要 arm64 机器上重新算，patch 里留了占位符 `UPDATE_ME_arm64_sha256`。）

也可以去 AUR 页面给 `spark-store` 留言或 Flag out-of-date，说明 gitlink 上没有 5.3.6。
