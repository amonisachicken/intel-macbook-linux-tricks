# FaceTime HD (BCM1570) 摄像头固件

本目录 `firmware.bin` 为 **1,417,220 字节**，SHA256
`240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`
（`S2ISP-01.57.00`）。

## 来源

本机 `MacBookPro12,1`（macOS 12.7.6，21H1320）的
`AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface` 7.9.1
（SHA256 `a9099d3b9f1b3f9ec2b608e6e9d876b7d2350dff6ce366ab748118dc6b7c900f`）
仍带 `__DATA,ISP_FIRMWARE` gzip 段；2026-12-17 解出该固件，与仓库既有文件同哈希。
同一份固件也保存在 `cache/facetimehd/firmware-1.57.00.bin`、
`models/macbook10-1/firmware/facetimehd/firmware.bin` 和
`models/macbookpro14-1/firmware/facetimehd/firmware.bin`。

2026-12-18 在 CachyOS 7.3.9 上复核：`facetimehd-dkms 0.7.2` 已安装，`/dev/video0` 为
1280×720 YUYV/YVYU，`v4l2-ctl` mmap 抓帧 1,843,200 字节成功；深度睡眠后仍可抓帧。

## 安装

不要手动只拷贝固件；使用完整安装脚本：

```bash
sudo ./scripts/cachyos/install-facetimehd.sh
```

脚本会安装固件、传感器校准、DKMS、Camera 补丁包和亮度 udev 规则。

## 版权

该固件版权归 Apple Inc.，此处仅为个人设备维修/研究用途备份，请勿再分发。
