# 蓝牙（Blueman）与摄像头（guvcview）

> 2026-12-12。MacBookAir3,1 / Debian 13 / XFCE 4.20。

## 蓝牙

- 包：**blueman 2.4.4**
- 服务：`bluetooth`、`blueman-mechanism` active
- 组件：
  - `/usr/bin/blueman-applet`（托盘，已运行）
  - `/usr/bin/blueman-manager`（管理器，已运行）
  - `/usr/bin/blueman-tray`
- 系统自启动：`/etc/xdg/autostart/blueman.desktop`
- 适配器：`hci0`，`AA:BB:CC:DD:EE:01`，Powered yes
- 扫描结果：`海带的MacBook Air`（AA:BB:CC:DD:EE:02）
- **尚未配对**（按你的选择“先不配对”）；适配器已恢复
  `Discoverable: no`、`Pairable: no`，需要时在 Blueman 里打开。
- 以后配对：打开 Blueman 管理器 → 让目标设备进入配对模式 → 选择设备 → Pair。
  涉及 PIN/确认码时两端都要确认。

## 摄像头

- 包：**guvcview 2.2.1** + **v4l-utils 1.30.1**
- 设备：`Built-in iSight` UVC
  - `/dev/video0`（采集）
  - `/dev/video1`（metadata）
  - `/dev/media0`
- 支持格式：YUYV 4:2:2，160×120 到更高分辨率；30/25/20/15 fps 等
- 实测：
  - `v4l2-ctl` 在 640×480 YUYV 下成功抓取 1 帧（600 KB）
  - guvcview 窗口正常打开，预览标题显示 `11.20 fps`
- 结论：**摄像头硬件/驱动/应用链路 PASS**
- 启动方式：应用菜单里的 **guvcview**，或命令行 `guvcview`。

### 为什么推荐 guvcview

XFCE 没有官方相机应用。guvcview 是 GTK3 + V4L2，依赖比 cheese 轻，
适合 2 GB 的 MacBookAir3,1；cheese 也能用，但会拉入更多 GNOME/GStreamer 组件。

## 当前剩余

- 蓝牙实际配对（设备到了再配）
- S3 睡眠实测
