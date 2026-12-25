# pacman 镜像源：中科大 USTC

依据：

- <https://telecom.mirrors.ustc.edu.cn/help/archlinux.html>
- <https://telecom.mirrors.ustc.edu.cn/help/cachyos.html>

## 1. 使用的地址

| 仓库 | 地址 |
|---|---|
| Arch | `https://telecom.mirrors.ustc.edu.cn/archlinux/$repo/os/$arch` |
| Arch 兜底 | `https://mirrors.ustc.edu.cn/archlinux/$repo/os/$arch` |
| CachyOS | `https://telecom.mirrors.ustc.edu.cn/cachyos/repo/$arch/$repo` |
| CachyOS v3 | `https://telecom.mirrors.ustc.edu.cn/cachyos/repo/$arch_v3/$repo` |
| CachyOS v4 | `https://telecom.mirrors.ustc.edu.cn/cachyos/repo/$arch_v4/$repo` |

`telecom.` 子域不可用时自动回落到 `mirrors.ustc.edu.cn`。

## 2. 脚本做了什么

`scripts/cachyos/use-ustc-mirrors.sh`：

1. 备份并改写：
   - `/etc/pacman.d/mirrorlist`
   - `/etc/pacman.d/cachyos-mirrorlist`
   - `/etc/pacman.d/cachyos-v3-mirrorlist`（如果 pacman.conf 引用了）
   - `/etc/pacman.d/cachyos-v4-mirrorlist`（如果引用了）
2. 把 USTC 两行放到每个文件**最顶部**，保留原有镜像作为后备；
3. **停用 `cachyos-rate-mirrors.timer`**——它每周会重写 mirrorlist，不停会把 USTC 覆盖掉；
4. `pacman -Syy` 刷新数据库。

## 3. 用法

```bash
# 随 bootstrap 自动执行（默认）
sudo ./scripts/cachyos/bootstrap.sh --desktop pantheon

# 跳过
sudo ./scripts/cachyos/bootstrap.sh --no-ustc

# 单独执行
sudo ./scripts/cachyos/use-ustc-mirrors.sh
sudo ./scripts/cachyos/use-ustc-mirrors.sh --dry-run

# 临时保留 rate-mirrors 定时器（不推荐）
sudo ./scripts/cachyos/use-ustc-mirrors.sh --keep-rate-mirrors
```

## 4. 验证

```bash
grep -m2 '^Server' /etc/pacman.d/mirrorlist
grep -m2 '^Server' /etc/pacman.d/cachyos-mirrorlist
systemctl is-enabled cachyos-rate-mirrors.timer   # 应为 disabled
sudo pacman -Syy
```

`pacman -Syy` 成功即说明 USTC 仓库可访问。首次同步会下载新的数据库。

## 5. 回退

脚本备份后缀为 `.bak.<时间戳>`：

```bash
ls /etc/pacman.d/*.bak.*
sudo cp -a /etc/pacman.d/mirrorlist.bak.<时间戳> /etc/pacman.d/mirrorlist
sudo cp -a /etc/pacman.d/cachyos-mirrorlist.bak.<时间戳> /etc/pacman.d/cachyos-mirrorlist
sudo systemctl enable --now cachyos-rate-mirrors.timer   # 如需恢复自动测速
sudo pacman -Syy
```

## 6. 注意

- 只影响 **pacman 仓库**；AUR（paru/yay 的 git 源）、npm 仓库不受影响。
- CachyOS 的 `$arch_v3` / `$arch_v4` 是 CachyOS 自己的变量，保持原样即可。
- 如果 USTC 不可达，pacman 会继续尝试 mirrorlist 里原有的镜像；脚本本身也会在 `pacman -Syy` 失败时报错。
- 12" CS4208 扬声器驱动构建时下载的 Linux 内核源码也走 USTC 的 `kernel.org` 镜像；
  由 `install-audio-rebuild-hook.sh` 留存驱动源码并安装内核升级后的自动重建 hook，见 `models/macbook10-1/compatibility.md` §2.1。
- 12" 蓝牙 hci_bcm 修复的 `prepare-kernel.sh` 同样从 USTC 取内核源码，缓存
  `/var/cache/macbook12-bluetooth/`，并复用扬声器修复已经下载的同名 tarball；见同文件 §2.10。
