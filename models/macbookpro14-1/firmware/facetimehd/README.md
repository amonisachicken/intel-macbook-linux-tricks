# FaceTime HD (BCM1570) 摄像头固件

本目录 `firmware.bin` 为 **1,417,220 字节**，SHA256
`240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`
（`S2ISP-01.57.00`）。

## 来源

从 macOS 10.14.6 Mojave 的 `AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface`
的 `__DATA,ISP_FIRMWARE` 段（gzip）解压，`scripts/macos/extract-firmware.sh` 已支持。
同一文件也保存在 `models/macbook10-1/firmware/facetimehd/firmware.bin`。

2026-12-15 复核：本机型第二台 macOS 13.6.5 的 `SystemKernelExtensions.kc` 中，
`AppleCameraInterface 7.13.0` 的 `__DATA,ISP_FIRMWARE` 仍是同一份 gzip 固件，解压后哈希与这里
完全一致。因此 macOS 13 上“kext 只剩壳”不等于固件不可得，保存 KC 即可恢复。

MacBookPro14,1 实测：

- 1.43.00（10.11.5 旧镜像）会在 firmware 初始化时报
  `Sensor is null after hNVStorage Validate`，画面全黑；
- 1.57.00 不再报该错误，`/dev/video0` 可采集到实际房间画面；
- 配合 `facetimehd-dkms 0.7.2`、`facetimehd-data`、`gst-plugin-gtk4`
  和 Camera 的 v4l2/RW 补丁，Pantheon Camera 预览可用。

## 安装

不要手动只拷贝固件；使用完整安装脚本：

```bash
sudo ./scripts/cachyos/install-facetimehd.sh
```

脚本会安装固件、传感器校准、DKMS、Camera 补丁包和亮度 udev 规则。

## 版权

该固件版权归 Apple Inc.，此处仅为个人设备维修/研究用途备份，请勿再分发。
