# FaceTime HD（BCM1570）DKMS 包缓存

`facetimehd-dkms-0.7.2-1-any.pkg.tar.zst` 从 AUR `facetimehd-dkms 0.7.2`
构建（源码 `https://github.com/patjak/facetimehd.git`，tag `0.7.2`），用于
MacBookPro14,1 的 Broadcom BCM1570 摄像头。

- 包 SHA256：`248df9a9fd0498741479513118e7fff9f613419dd287743502245d3c7ebbfa2d`
- 已在 `linux-cachyos 7.3.7` 上编译并加载成功，`/dev/video0` 可出图（1280×720）。
- 固件由 `models/macbookpro14-1/firmware/facetimehd/firmware.bin` 提供，
  SHA256 `e3e6034a67dfdaa27672dd547698bbc5b33f47f1fc7f5572a2fb68ea09d32d3d`。
- 安装：`sudo ./scripts/cachyos/install-facetimehd.sh`

## 固件

- `firmware-1.57.00.bin`：1,417,220 字节，SHA256
  `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`
- 13" 上 1.43.00 会报 `Sensor is null`，1.57.00 不再报错。
