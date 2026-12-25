# Pantheon Camera v4l2/RW 补丁包

上游 `pantheon-camera 9.0.0` 在 facetimehd 上通过 PipeWire/GStreamer 设备源取流，
会触发 buffer pool 或 target not found；本包将预览源固定为：

```vala
device = CAMERA_DEVICE（默认 /dev/video0）
io-mode = CAMERA_IO_MODE（rw / mmap）
```

- 源码 tar SHA256：`25b0cbe415b1420f33d778719098d297d3d9c99853e6b5c034b60ced5c456ada`
- 补丁包 SHA256：`03fec2b143e45fb90fc73f5314606fcda9688098c2d57132b751f397e31eee12`
- 补丁：`configs/pantheon/camera/0001-use-v4l2src-rw.patch`（读取机型环境变量）
- 依赖：`gst-plugin-gtk4`（gtk4paintablesink）

安装由 `scripts/cachyos/install-facetimehd.sh` 完成；会先移除原 `pantheon-camera`。
