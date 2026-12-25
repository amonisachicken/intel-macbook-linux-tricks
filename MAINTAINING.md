# 维护规范

面向**给这台机器之外的人做适配**的工作方式。完整背景见 [README.md](README.md)，
发布边界见 [NON-FREE.md](NON-FREE.md) 与 [PRIVACY.md](PRIVACY.md)。

## 0. 这个仓库怎么来的

内容来自两个内部工作区（CachyOS 路径与 Debian 路径各一套），由一个**不入库**的导出脚本
一次性筛选 + 脱敏后搬过来：Apple/微软载荷、专有应用层、原始采集数据被排除，
SSID / MAC / 内网地址 / 真实用户名 / 分区 UUID 被改写成占位值。

因此：

- 未来新增机型、新结论，**直接在本仓库提交**，不要再依赖源工作区；
- 本仓库是自足的：`scripts/`、`configs/`、`models/` 里不引用任何仓库外路径；
- 若要从头复现这次导出，需要在源工作区重做一次筛选，映射表按本仓库的
  [PRIVACY.md](PRIVACY.md) 重新填写——不要指望有备份。

## 1. 目录约定

| 位置 | 放什么 |
|---|---|
| `docs/` | 跨机型的通用流程（安装、post-install、固件方法、桌面、镜像源、T2、专有层做法） |
| `docs/debian/` | Debian 13 + XFCE 路径的记录（2008–2012 机型） |
| `tricks/` | **按问题组织**的修复配方：症状 → 判定 → 根因 → 修复 → 验证 |
| `models/<slug>/` | 按机型归档的档案与仅该机型适用的配置 |
| `configs/` | 通用层配置（+ Arch/CachyOS 侧）；`configs/debian/` 是 Debian 侧对应物 |
| `scripts/{macos,cachyos,debian,lib}/` | 采集 / 两套发行版的装机后配置 / 公共库 |
| `patches/` | 上游代码补丁（内核模块、桌面组件） |
| `apps/macos-collector/` | 目标机本地跑的只读采集 App 源码 |

硬规则：**只对某一台机器成立的东西进 `models/<slug>/`，跨机型通用的进 `configs/`**。
同名文件即代表发行版差异点，不要靠"再改一版脚本"绕过。

## 2. 新机型入库

```bash
./scripts/new-model.sh "MacBookPro15,1" "MacBook Pro (15-inch, 2018)"
```

然后按 [`models/_template/CHECKLIST.md`](models/_template/CHECKLIST.md)：

1. **先只读采集**：macOS 上跑 [`scripts/macos/collect.sh`](scripts/macos/collect.sh)
   （或在目标机本地用采集 App，见 `docs/19-macos-collector.md`）；
2. **取回全量固件**，无论 Linux 用不用得上：macOS 10.12+ 用
   `scripts/macos/dump-all-firmware.sh`，≤10.11 用 `dump-all-firmware-legacy.sh --all-kexts`；
   T2 机型必须整棵抄 `/usr/share/firmware` 与 `/usr/standalone/firmware`，
   并记录 `ioreg` 的 `RequestedFiles`；
3. 与已知机型比对哈希：新增哈希进 `models/<slug>/firmware/manifest.tsv`，
   与本机无关的通用材料暂按未指派管理（本地保留，见 `NON-FREE.md`）；
4. 填 `model.conf`（`MODEL_SLUG` 必须等于目录名；不写序列号/UUID/PSK）；
5. 写 `hardware.md`（逐部件实测）与 `compatibility.md`（矩阵 + 坑 + 验收清单）；
6. 自检到 0 error：

```bash
./scripts/check-model.sh macbookpro15-1
./scripts/check-model.sh --all          # 全部机型
./scripts/check-model.sh --all --json   # CI 用
```

结论冲突时**并列写**，不要抹平——"同一颗 BCM4350 在 A 机能连 149、在 B 机扫不到"
这类事实是本仓库最值钱的部分。

## 3. 目标机上不要留部署副本

目标机是交付物，仓库是部署源，两件事不要混：

- 临时部署克隆放 `/var/tmp/`（老机型用 `/tmp/`），**不要在用户 home 里常驻**；
- 验收完成后删除本次部署副本，需要再配置时重新同步；
- 允许常驻的只有：系统里已安装的组件、`/opt/macbook-revived/<slug>/` 下的修复材料
  （由 `scripts/cachyos/keep-local-fixes.sh` 放置，防包更新覆盖）、以及用户自己的配置。

## 4. 远程安装：临时凭据必须闭环

经远程安装流程（异地装机）装过、并向目标系统注入过 WireGuard 之类临时凭据的，
**必须配套放置销毁脚本**，形成"注入 → 管理 → 销毁"闭环：

- 目标机路径 `/usr/local/bin/finish-bootstrap`（`root:root`、`0755`）；
- 放置后至少跑一次 `--dry-run` 核对清理范围；
- 销毁内容：停止并禁用隧道服务、删除配置及其备份、清理快照里的副本（保留快照本身）、
  校验接口/服务/配置/快照均已不存在；
- 执行时机：优先切回局域网后执行；经隧道执行会断线，需交给 systemd 临时单元收尾；
- 销毁只处理**目标侧**凭据；要让旧密钥真正失效，还必须在管理侧撤销/轮换 peer；
- **任何情况下都不要把私钥、PresharedKey、密码、`*.conf` 正文写进文档、日志或提交**。
  文档里只描述"做了什么、结果如何"。

SSH 侧同理：交付时关掉 root 登录、删掉临时 authorized_keys，把管理权交还给机器所有人。

## 5. 验收记录怎么写

- 每项明确 `PASS` / `WARN` / `FAIL` / `待物理验收`，`verify.sh` 的输出是唯一客观基线；
- 睡眠类结论必须带**时长与掉电**（如"s2idle 合盖 5h55m53s，98%→91%"），
  只写"睡眠正常"等于没写；
- 需要人耳/人眼确认的（扬声器、耳机切换、摄像头实拍、键盘手感）标 `由 owner 手动验收`，
  不冒充自动化结论；
- 记录日期，并在结论被后续实测推翻时**保留推翻过程**（例：`docs/20-wifi-bcm4350-5ghz.md`
  里"销售区域假说被反例推翻"那一节）。

## 6. 提交信息

沿用源项目的约定：

```text
docs(<机型 slug>): <档案回填了什么实测结论>
model(<机型 slug>): <该机型的入库/状态变化>
fix(<子系统或机型>): <修好了什么硬件问题>
scripts: / configs: / chore:
```

一次提交只做一件事：档案回填与代码修复分开，方便日后回溯"这条结论是哪天、
因为什么改动写下的"。

## 7. 发布前门禁（改完任何文档/脚本都跑一遍）

```bash
# 1) 语法
for f in $(find . -name '*.sh' -not -path './.export/*'); do bash -n "$f" || echo "FAIL $f"; done
# 2) 机型档案
./scripts/check-model.sh --all
# 3) 断链
python3 - <<'PY'
import os,re
L=re.compile(r'(\[[^\]]*\]\()([^)\s]+)(\))')
bad=0
for dp,dn,fn in os.walk('.'):
    dn[:]=[d for d in dn if d not in ('.export','.git')]
    for f in fn:
        if not f.endswith('.md'): continue
        p=os.path.join(dp,f); t=open(p,encoding='utf-8').read()
        for m in L.finditer(t):
            tg=m.group(2)
            if re.match(r'^(https?:|mailto:|#)',tg): continue
            r=os.path.normpath(os.path.join(os.path.dirname(p),tg.split('#')[0].strip('<>')))
            if not os.path.exists(r): print("MISSING",p,tg); bad+=1
print("broken links:",bad)
PY
# 4) 隐私与载荷
grep -rniE '([0-9a-f]{2}:){5}[0-9a-f]{2}' --include='*.md' --include='*.log' models/ docs/ \
  | grep -vE 'AA:BB:CC:DD:EE|8C:85:90:00:00:00' | head
grep -rnE '\b192\.168\.[0-9]+\.[0-9]+' --include='*.md' --include='*.sh' . | head
find . -path ./.export -prune -o \( -name '*.bin' -o -name '*.hex' -o -name '*.dat' \
  -o -name '*.ttf' -o -name '*.msstyles' -o -name '*.pkg.tar.zst' \) -print
```

第 4 项三条命令的输出必须为空（最后一条只允许出现在被 gitignore 的本地缓存路径）。
