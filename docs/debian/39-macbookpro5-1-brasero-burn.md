# MacBookPro5,1：Brasero 音频 CD 刻录失败分析（2026-12-24）

> 用户日志：`~/桌面/brasero-session.log`（216 KB，2026-12-24 18:26）。
> 刻录目标：14 轨音频 CD（`-audio -pad -dao`），设备 `/dev/sr0`（MATSHITA UJ-868）。

## 1. 失败点

Brasero 实际执行的命令：

```text
wodim -v dev=/dev/sr0 speed=8 driveropts=burnfree -dao fs=16m -audio -pad -useinfo -text \
  /tmp/brasero_tmp_B1JR03.cdr ... /tmp/brasero_tmp_FFZC03.cdr
```

日志末尾：

```text
BraseroWodim stderr: wodim: Operation not permitted. Warning: Cannot raise RLIMIT_MEMLOCK limits.
BraseroWodim stdout: TOC Type: 0 = CD-DA
BraseroWodim stderr: wodim: Resource temporarily unavailable. Cannot get mmap for 16781312 Bytes on /dev/zero.
BraseroWodim process finished with status 11
Session error : 进程“BraseroWodim”终止于错误代码(11)
```

## 2. 根因

- **不是 `/dev/sr0` 权限问题**：`owner` 已在 `cdrom` 组，`/dev/sr0` 是
  `root:cdrom 0660`，可读；`wodim -checkdrive dev=/dev/sr0` 能识别
  `MATSHITA DVD-R UJ-868`。
- `owner` 会话的 `RLIMIT_MEMLOCK` soft/hard 均为 **8,388,608 bytes（8 MiB）**
  （`/proc/<xfce4-session>/limits`），这是 Debian 默认限制。
- Brasero 调用 cdrkit 的 `wodim` 且传 `-fs=16m`；wodim 启动时需要
  `mmap`/锁定约 **16,781,312 bytes（~16 MiB）**，超过 8 MiB 上限，于是
  `Cannot get mmap ... on /dev/zero` 并以状态 11 退出。
  `Operation not permitted. Warning: Cannot raise RLIMIT_MEMLOCK limits` 正是
  软/硬限制太低、无法自行提升的结果。

## 3. 修复

- 新增 `/etc/security/limits.d/90-optical-memlock.conf`：
  ```ini
  @cdrom  -  memlock  65536
  ```
  （limits.conf 的单位是 KB：65536 KB = 64 MiB；组 `cdrom` 覆盖有光驱机型的默认用户）。
- 注意：**用 `prlimit` 临时调整时单位是字节**，应为 `--memlock=67108864:67108864`；
  不要写成 65536（那只有 64 KiB）。本次已确认当前会话
  `/proc/<xfce4-session>/limits` 为 67,108,864 bytes，新登录 shell `ulimit -l` 为
  65536 KB。
- 当前桌面会话已用 `prlimit` 把 `owner` 用户进程临时设为 64 MiB；新登录/重启后
  由 limits.d 持久生效。
- 仓库配置源：`configs/security/limits.d/90-optical-memlock.conf`；
  `scripts/debian/ensure-cdrom-group.sh` 会在检测到 `/dev/sr*` 时同时安装该文件，
  作为**有光驱机型的默认配置**。无光驱机型脚本自动跳过。
- 相关：`owner` 已在 `cdrom` 组（`getent group cdrom` → `cdrom:x:24:owner`）。

## 4. 验证与后续

- 新 SSH 登录 `ulimit -l` == 65536 KB（soft/hard），`ulimit -Hl` == 65536 KB。
- `wodim -checkdrive dev=/dev/sr0` 能识别光驱；当前驱动器中无媒体时提示
  `Cannot load media with this drive!` 属正常。
- **2026-12-24 19:09 用户确认：修复后 Brasero 和 Xfburn 都已成功刻录光盘。**
  这说明根因判断（RLIMIT_MEMLOCK 8MiB → 64MiB）正确，且发射器/光驱本身正常。
  `xfburn 0.7.2` 作为备选也实测通过。
- 不应把本问题误判为“光驱坏了”或“用户不在 cdrom 组”。
