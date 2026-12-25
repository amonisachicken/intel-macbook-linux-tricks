# APT 源：USTC 默认

本仓库所有 Debian 机型默认使用 **USTC** 镜像：

- `http://mirrors.ustc.edu.cn/debian`
- `http://mirrors.ustc.edu.cn/debian-security/`

默认组件是 `main non-free-firmware`（与 Debian 13 安装器默认一致）。  
需要 `b43` / `broadcom-sta-dkms`（`non-free`）时，取消 `sources.list.in` 里
`contrib non-free` 两行的注释，或在安装时用 `--components` 追加。

## 用法

```bash
sudo ./scripts/debian/use-ustc-mirrors.sh --dry-run   # 看会写什么
sudo ./scripts/debian/use-ustc-mirrors.sh             # 写入并 apt update
sudo ./scripts/debian/use-ustc-mirrors.sh --no-update # 只写源
```

脚本会：

1. 从 `/etc/os-release` 读 `VERSION_CODENAME`（如 `trixie`）；
2. 备份 `/etc/apt/sources.list` 与 Debian 自带的 `debian.sources` /
   `debian-security.sources`；
3. 渲染 `sources.list.in` 到 `/etc/apt/sources.list`；
4. 默认执行 `apt-get update`。

> 如果某台机器需要保留第三方源，脚本不会动 `sources.list.d/` 里非 Debian 的文件。

## 版本 pin：Wine 栈

`configs/apt/preferences.d/90-wine-pin` 是全机型共享的 Wine 版本固定配置：

- WineHQ 包只允许 `11.23*`（`winehq-devel` / `wine-devel` / `wine-devel-amd64` /
  `wine-devel-i386`），其余版本优先级 -1；
- Debian Wine 包只允许 `10.0*`（`wine` / `wine64` / `wine32` / `libwine`），其余版本
  优先级 -1；
- 安装到 `/etc/apt/preferences.d/90-wine-pin` 后，仍应在装完 Wine 包时
  `apt-mark hold`，并确认 WineHQ 12.x 的 apt 源未启用。

依据见 [`docs/18-win7-wine-games.md`](../../../docs/debian/18-win7-wine-games.md) 与
[`docs/26-cross-model-conventions.md`](../../../docs/debian/26-cross-model-conventions.md)。
