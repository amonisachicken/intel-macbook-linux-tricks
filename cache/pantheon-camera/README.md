# Pantheon Camera v4l2/RW 补丁包

上游 `pantheon-camera 9.0.0` 在 facetimehd 上通过 PipeWire/GStreamer 设备源取流，
会触发 buffer pool 或 target not found；本包将预览源固定为：

```vala
device = CAMERA_DEVICE（默认 /dev/video0）
io-mode = CAMERA_IO_MODE（rw / mmap）
```

- 源码 tar SHA256：`25b0cbe415b1420f33d778719098d297d3d9c99853e6b5c034b60ced5c456ada`
- **当前包：`pantheon-camera-v4l2-9.0.0-3-x86_64.pkg.tar.zst`**
  SHA256：`4ea3392cf895f3f04e581f177fc913dabf6ad304a79c76db5c2da85b14e53bce`
- 补丁：`configs/pantheon/camera/0001-use-v4l2src-rw.patch`（读取机型环境变量）；
  **源码 tar 已经包含该补丁**，此 patch 文件仅作参考，构建时不要再 `patch`，
  否则会报 `Reversed (or previously applied) patch detected`。
- 依赖：`gst-plugin-gtk4`（gtk4paintablesink）
- 安装由 `scripts/cachyos/install-facetimehd.sh` 或
  `scripts/cachyos/install-camera-app.sh` 完成；会先移除原 `pantheon-camera`。

## 构建（必须用 x86-64-v2，不能 -march=native/v3）

旧 `9.0.0-2` 包是在 x86-64-v3 宿主上按 `-march=native` 构建的；在 Sandy Bridge /
Ivy Bridge（x86-64-v2）上执行 `/usr/bin/io.elementary.camera` 会直接报
`CPU ISA level is lower than required`。`9.0.0-3` 用 `-march=x86-64-v2` 重建，
在 v2 与 v3 机器上都能运行。

```bash
cd cache/pantheon-camera
sed 's/-march=native/-march=x86-64-v2/' /etc/makepkg.conf > /tmp/makepkg-v2.conf
makepkg --config /tmp/makepkg-v2.conf --noconfirm
```

`PKGBUILD` 已放在本目录；`pkgrel=3`，`provides/conflicts=pantheon-camera`。
构建机需要 `meson`、`ninja`、`vala`。可用
`readelf -n usr/bin/io.elementary.camera` 核对：不应出现 `x86-64-v3` 必需项。
