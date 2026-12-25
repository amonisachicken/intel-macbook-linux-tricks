# FaceTime HD (BCM1570) 摄像头固件 — MacBookAir7,2

- `firmware.bin`：1,417,220 字节，SHA256
  `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`
  （`S2ISP-01.57.00`）。
- 本机提取来源：macOS 10.15.7 的
  `/System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface`
  的 `__DATA,ISP_FIRMWARE` 段（gzip）；已复制到 `firmware/macos-only/camera/ISP-firmware.bin`。
- 与 `cache/facetimehd/firmware-1.57.00.bin`、MacBookPro14,1 / MacBook10,1 的备份**同哈希**；
  也就是 Pro 侧称的 1.57.00、12" 侧称的 5.60.0 同一份 ISP 固件。
- 本机以 BCM1570 (`14e4:1570`) 暴露，适用于 `facetimehd-dkms 0.7.2`。
  该组合已在 MacBookPro14,1 上实测出图（1280×720 JPEG）；**本机 2026-12-15 也已实测**：
  `/dev/video0` 支持 YUYV/YVYU 1280×720@30，`v4l2src io-mode=rw` 抓到 198 KB JPEG，画面非黑。

## 安装

```bash
sudo ./scripts/cachyos/install-facetimehd.sh --model macbookair7-2
```

脚本会用 `model.conf` 的 `CAMERA_FIRMWARE_CACHE`（`cache/facetimehd/firmware-1.57.00.bin`）
或本目录的 `firmware.bin` 校验 SHA256 后安装，并配置 `facetimehd`、`facetimehd-data`、
`pantheon-camera-v4l2`（`CAMERA_IO_MODE=rw`）和 `/dev/video0`。

## 版权

固件版权归 Apple Inc.，仅个人设备维修/研究用途，请勿再分发。
