# 验收怎么做才叫"验过"：自检脚本、回环法、长睡法

> 适用范围：全部机型
> 发行版路径：两者
> 状态：已验证（12 台机的验收记录都是按这套模板写的）

## 1. 机器可读的基线

```bash
sudo ./scripts/cachyos/verify.sh          # CachyOS 路径，按 model.conf 断言
./scripts/check-model.sh --all            # 机型档案完整性（0 error 才算写完）
```

`verify.sh` 输出 `PASS` / `WARN` / `FAIL`。判读规则：

- **`FAIL` 必须清零**才算装完；
- 已知无害的 `WARN` 要在机型档案里点名（例：`facetimehd/1675_01XX.dat` 校准文件缺失）；
- 每次跑完把日志留下，命名沿用 `models/<slug>/hardware/verify-<日期>.log`。

## 2. 音频：440 Hz 回环，不靠耳朵

思路：**播放 → 录音 → 校验频率能量**，把"有没有声"变成可自动判定的事。

```bash
# 播放 440 Hz 的同时录回环（具体设备名用 `wpctl status` 查）
sox -n -r 48000 -c 2 /tmp/play.wav synth 3 sine 440 &
parecord --channels=2 --file-format=wav /tmp/rec.wav &
sleep 4; kill %1 %2
sox /tmp/rec.wav -n stat | sed -n '1,20p'
```

回环能过 → 链路（codec、路由、采样率）通；**内置扬声器是否真响仍需人耳**，
档案因此一律写"由 owner 手动试听正常"。老机型（CS4206/ALC885）用 880 Hz 变体，
记录见 `models/macbookair7-2/hardware/audio-loopback-2026-12-18.log`。

## 3. 摄像头：抓帧并检查非全黑

```bash
sudo ./scripts/cachyos/verify.sh | grep -i camera
ffmpeg -f v4l2 -video_size 848x588 -i /dev/video0 -frames:v 1 /tmp/c.jpg
python3 - <<'PY'
# 简单判黑：像素均值 > 8 认为有画面（阈值按现场调）
PY
```

BCM1570 必须 `io_mode=rw`，否则抓出来是空/黑：见
[camera-facetimehd-bcm1570.md](camera-facetimehd-bcm1570.md)。

## 4. 睡眠：短测 + 长睡 + 唤醒后健康检查

```bash
# 短测：能自己醒，entry/exit 成对
sudo rtcwake -m "$(cat /sys/power/mem_sleep | tr -d '[]' | awk '{print $1}')" -s 30

# 长睡：合盖 ≥4h（最好过夜），睡前记下电池
cat /sys/class/power_supply/BAT0/{capacity,voltage_now,charge_now,cycle_count}

# 醒来后
journalctl -b | grep -E 'PM: suspend (entry|exit)'
systemctl --failed
sudo ./scripts/cachyos/verify.sh
btrfs device stats /            # 存储假死的第一现场
```

记录格式沿用档案：**时长 + 起止电量 + 掉电速率 + 唤醒后功能清单**，
例如"合盖 5h55m53s，98%→91%，唤醒后 Wi-Fi 149 恢复、相机抓帧正常、failed=0"。

⚠️ 已知陷阱：部分机型的电池百分比在长睡期间读数不连续（`macbookair5-1`、`macbookair5-2`
都记了"待控电复测"）——这种数据不能用来算掉电速率。

## 5. 网络：定向扫描必须带 flush

`iw dev wlan0 scan flush freq <MHz>`；不带 `flush` 会返回历史 BSS，导致误判。
完整判读见 [wifi-5ghz-channel-149-bcm4350.md](wifi-5ghz-channel-149-bcm4350.md)。

## 6. 什么才算"待物理验收"

需要人手人耳/现场条件的项（耳机插拔、扬声器响度、键盘手感、macOS 能否启动、雷电口、
光驱刻录、SD 卡），在 `compatibility.md` 的清单里保持未勾，写 `待物理验收`，
**不要**为了让表格好看而勾上。本仓库的档案里这类项相当多，这是诚实而不是缺陷。

## 来源

`scripts/cachyos/verify.sh`、`scripts/check-model.sh`、`models/*/hardware/*.log`、
`models/*/compatibility.md` 的验收清单、`docs/02-post-install.md`、
`docs/debian/28-macbookair5-1-s3-long-sleep.md`。
