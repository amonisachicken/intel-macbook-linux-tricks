# FaceTime HD (BCM1570) 摄像头固件

本目录 `firmware.bin` 为 **1,417,220 字节**，SHA256
`240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`
（`S2ISP-01.57.00`）。

## 来源

本机 `MacBookPro11,5`（macOS 11.6，20G165）的
`AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface` 7.6.0
（SHA256 `24d272703a5f5485d61ec91323ab7d750901c85b5c4e549c5b5ccbb0c80ddce2`）
仍带 `__DATA,ISP_FIRMWARE` gzip 段；2026-12-18 解出该固件，与仓库既有文件同哈希。
同一份固件也保存在 `cache/facetimehd/firmware-1.57.00.bin`、
`models/macbook10-1/firmware/facetimehd/firmware.bin`、
`models/macbookpro14-1/firmware/facetimehd/firmware.bin` 与
`models/macbookpro12-1/firmware/facetimehd/firmware.bin`。

## 安装

不要手动只拷贝固件；使用完整安装脚本：

```bash
sudo ./scripts/cachyos/install-facetimehd.sh
```

脚本会安装固件、传感器校准、DKMS、Camera 补丁包和亮度 udev 规则。

## 版权

该固件版权归 Apple Inc.，此处仅为个人设备维修/研究用途备份，请勿再分发。
