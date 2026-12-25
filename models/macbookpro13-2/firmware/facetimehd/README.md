# facetimehd firmware（MacBookPro13,2 备份）

- `firmware.bin`：1,417,220 字节，SHA256 `240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330`
- 版本：5.60.0（Pro 侧称 1.57.00）；与 MacBookPro14,1 / MacBook10,1 同款
- 来源：macOS 10.14.6 (18G103) 的
  `/System/Library/Extensions/AppleCameraInterface.kext/Contents/MacOS/AppleCameraInterface`
  的 `__DATA,ISP_FIRMWARE` 段（gzip，602,903 字节）；解压后即上文件。
- 提取方式：`scripts/macos/extract-firmware.sh` / `dump-all-firmware.sh` 已支持。

## 本机需要吗？

**不需要。** MacBookPro13,2 是 Touch Bar 机型，FaceTime HD 走 iBridge 的 UVC 接口
（`05ac:8600`），Linux `uvcvideo` 直接驱动；没有 `14e4:1570` BCM1570 PCI 设备。

保留这份固件的原因：

- 它和 14,1/10,1 的 BCM1570 固件是同一份 hash，可给那些机型备用；
- 如果将来在 13,1（无 Touch Bar）或别的 BCM1570 机器上装 Linux，可直接复用；
- 作为"从 Mojave kext 解 ISP_FIRMWARE"的可复现样本。

## 安装（仅 BCM1570 机型）

```bash
sudo install -Dm644 firmware.bin /usr/lib/firmware/facetimehd/firmware.bin
# 然后安装 facetimehd-dkms；13,2 不要执行这一步
```

## 版权

Apple 版权固件，仅个人设备备份，不要再分发；`.gitignore` 已排除
`models/*/firmware/facetimehd/firmware.bin`。
