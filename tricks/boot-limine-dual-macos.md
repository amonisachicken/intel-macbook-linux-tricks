# 引导：Limine + 独立 ESP，并且不碰 macOS 分区

> 适用范围：全部机型（Debian 路径用 GRUB，思路一致）
> 发行版路径：CachyOS
> 状态：已验证（12 台里保留 macOS 双系统的全部走这套分区）

## 分区约定

| 用途 | 建议 | 说明 |
|---|---|---|
| Linux ESP `/boot` | **4 GB FAT32** | 不要用 512 MB：多内核 + initramfs + Limine 快照会撑爆 |
| Linux `/` | btrfs（子卷 `@`、`@root`、`@srv`、`@cache`、`@tmp`、`@log`、`@home`） | 装 Snapper 的前提 |
| swap | **不建**（老机型例外，见低内存配方） | 空间优先给系统；需要时用 zram |
| macOS | 原样保留，**不格式化、不动分区类型** | 交付机必须能回原厂系统 |

实例：`macbook8-1` = `p4` 4 GiB `/boot` + `p5` 183 GiB btrfs `/`，无 swap，Limine 双系统；
`macbook9-1` 保留 macOS 12.7.6 同法。老 Air 的 Debian 侧保留 macOS 10.8.5 + 原 Debian ESP。

## 让 Limine 成为默认引导

```bash
sudo ./scripts/cachyos/install-limine-default.sh
# 修复被别的引导器抢回去的情况：
sudo ./scripts/cachyos/fix-limine-default.sh
```

配套：[`configs/pacman/hooks/99-limine-default.hook`](../configs/pacman/hooks/99-limine-default.hook)、
[`configs/boot/hooks/post.d/80-limine-default`](../configs/boot/hooks/post.d/80-limine-default)。
内核参数（`mem_sleep_default`、`irqpoll`、T2 的 `pm_async`/IOMMU）由
`set-mem-sleep.sh` / `apply-t2-kernel-params.sh` 写入 Limine 配置并做 `b2sum` 校验。

## 装完之后必须查

```bash
limine --version ; ls /boot/EFI
sudo efibootmgr -v                    # 看 NVRAM 里 macOS 条目是否还在
ls /boot/EFI/BOOT /boot/EFI/Linux 2>/dev/null
```

- **Boot ROM 版本影响引导行为**：档案记录过 `macbookair7-2` 第二台 Boot ROM `430`
  与老系统的引导差异（`hardware.md`）；
- 有些机器装完后 **Limine 菜单里没有 macOS 项**（`macbookpro12-1` 第二台即如此），
  这属于待物理验证项，不要当成已修好；
- macOS 侧的 SIP/引导修复不在本仓库范围内（档案里也只记"macOS 可正常启动"这一事实）。

## 已知坑与未解决

- 安装阶段跑 UFW 会把远程安装链路切断：`macbookair5-2` 档案特别写
  "live 安装阶段不要运行 UFW"（§2.10）。
- 远程装机场景下临时凭据必须闭环销毁，见 [MAINTAINING.md](../MAINTAINING.md) §4。
- 双系统的时钟：macOS 把 RTC 当本地时间，Linux 当 UTC；处理办法在
  `docs/02-post-install.md` 与 `configure-ntp.sh`。

## 来源

`docs/01-install.md`、`models/macbook8-1/README.md`、`models/macbook9-1/compatibility.md`
（§最终磁盘与引导）、`models/macbookair5-2/compatibility.md` §2.10、
`models/macbookpro12-1/compatibility.md`、`docs/debian/30-macbookair4-2-baseline.md`、
`docs/debian/34-macbookpro5-1-baseline.md`。
