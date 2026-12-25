# facetimehd firmware（MacBook10,1）

- `firmware.bin`：1,417,220 字节，SHA256 `240ef2e9…4330`
- 适用：BCM1570（MacBook10,1 / MacBookPro14,1 同款；Pro 侧称 1.57.00）
- 获取（任选其一）：
  1. **Mojave kext（2026-12-06 已复核）**：从 macOS 10.14.6 的
     `AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface` 的
     `__DATA,ISP_FIRMWARE` 段（gzip）解压，`scripts/macos/extract-firmware.sh` 已支持；
  2. `facetimehd-firmware-fetcher`（从 Apple macOS 10.12.6 Combo 更新按范围提取）。
- 安装目标：`/usr/lib/firmware/facetimehd/firmware.bin`
- 不要再分发；`.gitignore` 已排除 `models/*/firmware/facetimehd/firmware.bin`

**已确认**：MacBookPro14,1 也使用同一份固件（Pro 侧称 1.57.00，hash 相同）；不再限制机型。

## suspend/shutdown 补丁（MacBook10,1 必需）

- 0.7.2 的 `fthd_pci_suspend()` 调 `fthd_pci_remove()` → `fthd_hw_deinit()`，在本机 deinit 会挂死；`.shutdown` 同样。
- 补丁：`fthd-suspend-shutdown-noop.patch`，把 suspend/resume 改 no-op，并给 shutdown 空实现。
- 应用：`sudo ./scripts/cachyos/patch-facetimehd-suspend.sh`（会重建 DKMS；旧模块加载中时只能重启/强制断电生效）。
- 没有这个补丁，s2idle 挂起和正常关机都可能卡在 `fthd_hw_deinit`。
