# FaceTime HD（BCM1570）摄像头：装好 DKMS 还是黑屏/无设备

> 适用范围：`macbookpro13-2`、`macbookpro14-1`、`macbook9-1`、`macbook10-1`、`macbook8-1`、`macbookair7-2`
> 发行版路径：CachyOS（Debian 侧同理）
> 状态：已验证（多台出图，含长睡眠后复测）；`1675_01XX.dat` 校准文件缺失只算 WARN

## 症状

`/dev/video0` 不存在，或存在但抓帧全黑；`facetimehd` 模块加载后 dmesg 报缺固件。

## 先确认

```bash
lspci -nn | grep -i 'Broadcom\|Camera'      # 期望 14e4:1570
lsmod | grep facetimehd
journalctl -k -b | grep -i facetimehd
v4l2-ctl --list-devices
```

**先分清是哪一类摄像头**，两类完全不同：

| 摄像头 | 机型 | 该用什么 |
|---|---|---|
| BCM1570（PCI `14e4:1570`） | 12" 全系、Pro Retina 2016+、部分 Air | 本配方（`facetimehd` + S2ISP 固件） |
| UVC（USB） | `macbookair3-1`、`macbookair4-2`、`macbookair5-1`、`macbookair5-2`、`macbookair8-2`(T2 走 t2bce) | **不要装 facetimehd**；UVC 需 `mmap` 读法 |

## 根因

BCM1570 的 ISP 固件不随任何 Linux 包分发，它内嵌在 macOS 的
`AppleCameraInterface.kext` 的 `__DATA,ISP_FIRMWARE` 段里（macOS 13 之后驱动只剩
kext 壳，固件在 KernelCollection 里）。没有它，模块能加载但设备不出现。

## 修复

1. **取固件（只能从自己的 macOS）**——本仓库不含固件本体，见
   [NON-FREE.md](../NON-FREE.md)：

```bash
# 方式 A：目标机上跑采集 App（无需开发工具）
#   apps/macos-collector/  -> docs/19-macos-collector.md
# 方式 B：脚本提取
sudo bash scripts/macos/dump-all-firmware.sh /tmp/mac-all-fw
./scripts/fetch-facetimehd-firmware.sh        # 放到 models/<slug>/firmware/facetimehd/firmware.bin
```

   校验：与 `models/<slug>/model.conf` 的 `CAMERA_FIRMWARE_SHA256` 比对。
   已验证版本是 **5.60.0 / 1.57.00**（1,417,220 字节）。采集包里哈希不一致时，
   `facts.json` 会标 `collected-unverified` —— **优先用已验证的 1.57.00，别直接替换**。

2. **装驱动与配置**：

```bash
sudo ./scripts/cachyos/install-facetimehd.sh --model <slug> --user <name>
```

   涉及：[`cache/facetimehd/`](../cache/facetimehd/)（DKMS 0.7.2，需自建，见
   `cache/MANIFEST.md`）、[`configs/modules-load/facetimehd.conf`](../configs/modules-load/facetimehd.conf)、
   [`configs/udev/99-facetimehd-brightness.rules.in`](../configs/udev/99-facetimehd-brightness.rules.in)、
   [`configs/environment.d/90-facetimehd-camera.conf.in`](../configs/environment.d/90-facetimehd-camera.conf.in)。

3. **`io_mode=rw`**：BCM1570 用常规 read/mmap 拿不到数据，必须 rw。`model.conf` 里
   `CAMERA_IO_MODE="rw"`，Pantheon 相机 App 侧的补丁见
   [`configs/pantheon/camera/0001-use-v4l2src-rw.patch`](../configs/pantheon/camera/0001-use-v4l2src-rw.patch)
   与 `cache/pantheon-camera/`。

4. **睡眠后失联**：挂起路径上驱动会关掉 ISP 导致 resume 后设备死掉，补丁与钩子：
   [`models/macbook10-1/firmware/facetimehd/fthd-suspend-shutdown-noop.patch`](../models/macbook10-1/firmware/facetimehd/fthd-suspend-shutdown-noop.patch)、
   [`scripts/cachyos/patch-facetimehd-suspend.sh`](../scripts/cachyos/patch-facetimehd-suspend.sh)。

## 验证

```bash
v4l2-ctl -d /dev/video0 --list-formats-ext | head
ffmpeg -f v4l2 -input_format yuyv422 -video_size 848x588 -i /dev/video0 -frames:v 1 /tmp/c.jpg
ls -l /tmp/c.jpg        # 档案基线：848×588 YUYV，非全黑
```

**必须再测一次长睡眠之后**：macbook9-1 的记录是"长睡眠后复测出图正常"。

## 已知坑与未解决

- 校准数据 `1675_01XX.dat` 拿不到，`verify.sh` 会 WARN；不影响出图（多机验证）。
- 亮度控制走 udev 规则，不是 V4L2 控件；`CAMERA_CTRLS` 里的
  `brightness/contrast/saturation` 是软件侧初值。
- 装错机型是最常见的自伤：老 Air 装 `facetimehd` 会占住模块却永远没有设备。

## 来源

`models/macbook10-1/firmware/facetimehd/README.md`、`models/macbook9-1/compatibility.md`、
`models/macbookair7-2/compatibility.md` §2.5、`models/macbookair8-2/compatibility.md` §2.4、
`models/macbookair5-1/compatibility.md` §2.5、`docs/03-firmware.md`、`docs/19-macos-collector.md`。
