# ImmortalWrt 固件云编译 (Airoha AN758x)

> 源码：[ImmortalWrt](https://github.com/DenzelVincent/ponwrt) | 基于 [ImmortalWrt](https://github.com/immortalwrt/immortalwrt)

本仓库用 GitHub Actions 云编译 Airoha AN758x 平台的光猫固件。本分支当前只有一个编译目标（AN7581 XGS-PON），一份工作流和一份设备配置文件，一趟同时产出 Nokia XG-040G-MD 与 FiberHome HG5382A 两台设备的镜像。

## 免责声明

ImmortalWrt 是一个用于研究和开发的开源光猫固件项目。

刷写固件或修改 PON 相关配置存在风险，可能导致设备无法启动、配置或设备数据丢失、PON 无法注册等问题。操作前请务必备份原厂固件及设备相关数据。

使用者应自行确保相关操作符合当地法律法规及运营商相关规定。请勿将本项目用于未经授权的网络接入、冒用或复制他人设备身份，或干扰运营商网络正常运行。

因刷写、配置或使用本项目产生的设备故障、网络服务异常及其他后果，由使用者自行承担。

## 编译目标一览

配置和脚本共用，只有下面这几处按目标区分。要新增一个编译目标，复制一份工作流改这几个值即可。

| 工作流 | 目标设备 | 源码分支 (`REPO_BRANCH`) | 个性化增量 (`CONFIG_FILE`) | 缓存前缀 (`CONFIG_NAME`) | Profile (`SUBTARGET`) |
| --- | --- | --- | --- | --- | --- |
| `build-an7581-immortalwrt.yml` | Nokia XG-040G-MD + FiberHome HG5382A | `master` | `an7581.config` | `an7581` | `an7581` |

> `REPO_BRANCH` 指向 PonWrt 源码仓库的分支（当前为 `master`）。源码分支写死在工作流的 `env` 段，不由本仓库分支名推导。
>
> `CONFIG_NAME` 是缓存 key 的前缀：key 与恢复键都形如 `CONFIG_NAME-dl-…` / `CONFIG_NAME-ccache-…`，
> 新增编译目标时各前缀必须互不相同，才不会恢复到彼此的缓存。
>
> 同一目标还有一个 `publish-feed-repos.yml`（只编 app 并发布自建源，不产镜像），它的
> `REPO_BRANCH` / `CONFIG_FILE` / `CONFIG_NAME` 与上表逐字相同，才共用得上同一份缓存、同一份包选中集合。
>
> 配置分两层：源码仓库根 `an7581.config` 是能力基线（平台/设备/驱动/基础服务），本仓库同名文件只放个性化增量
> （含云编译追加开启的设备）；工作流用源码树的 `scripts/kconfig.pl +` 合并两份再 `make defconfig`，缓存 key 同时哈希两份配置。

## 支持设备

| SoC | 设备 | Profile | 原厂校准/身份数据分区 |
| --- | --- | --- | --- |
| AN7581 | FiberHome HG5382A | `fiberhome_hg5382a` | `factory` |
| AN7581 | FiberHome HG5585F CT | `fiberhome_hg5585f-ct` | `factory` |
| AN7581 | FiberHome HG5585F CU | `fiberhome_hg5585f-cu` | `factory` |
| AN7581 | Gemtek XG2010G | `gemtek_xg2010g` | `dsd` |
| AN7581 | Nokia XG-040G-MD UBI | `nokia_xg-040g-md-ubi` | `bosa`、`ri` |
| AN7581 | Nokia XG-040G-TF UBI | `nokia_xg-040g-tf-ubi` | `bosa`、`ri` |
| AN7581 | UnionMan UNG00A | `unionman_ung00a` | `reservearea` |
| AN7581 | ZNXT ZN504XG-D | `znxt_zn504xg-d` | `reservearea` |
| AN7581 | ZNXT ZN515XG-D | `znxt_zn515xg-d` | `reservearea` |
| AN7583 | Nokia XG-040G-MF | `nokia_xg-040g-mf`、`nokia_xg-040g-mf-ubi` | `bosa`、`ri` |

云编译配置开启 `nokia_xg-040g-md-ubi` 与 `fiberhome_hg5382a` 两台设备：基线只开 XG-040G-MD，
HG5382A 由本仓库增量补开（`device_label` 与 upload 步骤已登记）。上表是平台支持的完整设备清单：
AN7583 那行只说明 PonWrt 平台支持该设备，本分支不含 AN7583 编译目标（`configs/an7583.config` 仅作参考）。

设备级软件包差异写在 `CONFIG_TARGET_DEVICE_PACKAGES_airoha_an7581_DEVICE_<设备>` 里，不改全局 `=y`；
两台设备的启用与拉回字符串都显式写在增量顶部（基线默认只开 XG-040G-MD）。原因是 `CONFIG_TARGET_PER_DEVICE_ROOTFS` 的基础层装着**所有**
`=y` 包，每台设备都先拿到这一层，设备层只做加减；`=m` 的包编出来但不进基础层，只有某台设备的包列表拉它才装。
HG5382A 无 USB 口，所以存储类 app（`luci-app-samba4` / `luci-app-diskman` / `luci-app-hd-idle` 及各自语言包）
全局降 `=m`，只由 Nokia 那个 profile 的包列表拉回；依赖闭包由设备层 `apk add` 从本地完整包仓库自动补齐，
不需要手写。反过来给 HG5382A 写减号列表是错的：`apk del` 不删孤儿依赖，减完仍会留下 samba4 的依赖包。
USB 内核模块与文件系统模块本来就是 `=m`，且 HG5382A 的 `DEVICE_PACKAGES` 不含它们、设备树里 USB 节点也是
`disabled`，无需额外处理。

## 默认配置

| 项目 | 值 |
| --- | --- |
| 管理地址 | `10.0.0.1` |
| CPU 架构 | `aarch64_cortex-a53` |
| 文件系统 | SquashFS + UBIFS |
| 包管理器 | APK (openssl) |
| 防火墙 | firewall4 + nftables (JSON) |
| DNS/DHCP | dnsmasq-full (DNSSEC、TFTP、Conntrack) |
| SSH | Dropbear |
| Web 服务 | uhttpd + LuCI (简体中文) |
| 网络加速 | BBR 拥塞控制 + CAKE 队列管理 + NFT Offload |
| VPN | WireGuard |
| 编译内核 | Linux 6.18 |

## 预装软件包

### LuCI 应用

| 软件包 | 说明 |
| --- | --- |
| `luci-app-airoha-npu` | Airoha NPU 硬件加速管理 |
| `luci-app-argon-config` | Argon 主题设置 |
| `luci-app-autoreboot` | 定时重启 |
| `luci-app-diskman` | 磁盘分区 / 格式化 / 挂载管理 |
| `luci-app-firewall` | 防火墙管理 |
| `luci-app-hd-idle` | 硬盘休眠管理 |
| `luci-app-lucky` | Lucky 多合一工具（端口转发、DDNS、反向代理） |
| `luci-app-mosdns` | MosDNS 分流 DNS（国内外域名分流、广告拦截、查询日志；同时预装 `mosdns` 核心与 `geo2txt`） |
| `luci-app-openclash` | Clash 代理管理 |
| `luci-app-package-manager` | 软件包管理 |
| `luci-app-pon` | PON 光猫管理 |
| `luci-app-samba4` | Samba 文件共享 |
| `luci-app-ttyd` | Web 终端 |
| `luci-app-upnp` | UPnP 管理 |

> 上表按源码基线 + 本仓库增量合并后的最终 `.config` 实测列出。
> 每个 `luci-app-*` 都配套 `luci-i18n-<app>-zh-cn`（含 `luci-i18n-base-zh-cn`），简体中文界面内置。
> 主题带 `luci-theme-argon`，`luci-theme-bootstrap` 一并保留。
>
> `luci-app-lucky` 由 `add-feed-sources.sh` 追加的 `lucky` feed（pin `b07f65c…`，lucky 3.5.0-r1 / luci-app-lucky 3.0.0-r31）提供，随 feeds 安装自动就位；
> `luci-app-mosdns` 由同一脚本插入的 `mosdns` feed 提供（pin `dbdd91a…` = tag `v5.3.4-r15`），
> 其中 `mosdns` feed 有行序硬约束（必须排在 `src-git packages` 之前，理由见脚本注释）；
> `luci-app-airoha-npu` 由同一脚本追加的 `airoha_npu` feed 提供（本仓库自维护，pin `b7d132e…` = tag `v1.2.2`，
> 发版要走「bump 版本号 → 打 tag → 把 tag 的 commit sha 写进 pin」，理由见下面 `add-feed-sources.sh` 一节）。
> 顺序反了 kconfig 不报错，只会静默不打包该界面；本地编译同样要先跑 `add-feed-sources.sh` 再 `./scripts/feeds update -a`（见下面"本地编译"一节）。
>
> MosDNS 出厂是**关闭**状态（`/etc/config/mosdns` 里 `enabled '0'`、监听 `5335`），不会开机就占住 53 端口；
> 要用时在 LuCI「服务 → MosDNS」里自行启用，统计页读的是 mosdns 的 API 端口，默认 `9091`，开箱即用。
> 「高级设置 → 启用 DNS 广告过滤」这一项依赖 `patch-feed-packages.sh`（见下面"脚本说明"）：上游页面没给
> `ad_source` 写 `rmempty = false`，保留默认值保存时键不落 UCI，而空 `ad_source` 会让 mosdns 开机崩溃循环。
>
> 这些 app 的 feed 官方站不托管，默认源列表里已注释掉；设备端手工升级见「设备端软件源与 app 升级」一节。

### PON 平台组件

| 软件包 | 说明 |
| --- | --- |
| `airoha-ponctl` | PON 控制工具 |
| `airoha-pond` | PON 守护进程 |
| `airoha-pon-debug` | PON 调试工具 |
| `airoha-en7581-npu-firmware` | EN7581 NPU 固件 |

### 内核模块

| 软件包 | 说明 |
| --- | --- |
| `kmod-wireguard` | WireGuard VPN |
| `kmod-tcp-bbr` | BBR 拥塞控制算法 |
| `kmod-sched-cake` | CAKE 队列管理 |
| `kmod-nft-offload` | NFT 硬件卸载 |
| `kmod-nft-tproxy` | NFT 透明代理 |
| `kmod-nft-bridge` | NFT 桥接 |
| `kmod-nf-flow` | 连接跟踪快路径 |
| `kmod-nf-conntrack-bridge` | 桥接连接跟踪 |
| `kmod-tun` | TUN/TAP 虚拟网络设备 |
| `kmod-mt7915e` | MediaTek MT7915 WiFi 驱动 |
| `kmod-usb3` / `kmod-usb-xhci-hcd` | USB 3.0 支持 |
| `kmod-fs-ext4` / `kmod-fs-exfat` / `kmod-fs-vfat` | 文件系统驱动 |
| `kmod-phy-airoha-en8811h` | Airoha EN8811H 2.5G PHY 驱动 |
| `kmod-phy-maxlinear` / `kmod-phy-realtek` | MaxLinear / Realtek PHY 驱动 |
| `kmod-airoha-en7572` / `kmod-airoha-xpon` / `kmod-airoha-paged-bosa` | Airoha PON 驱动 |
| `kmod-zram` / `zram-swap` | zram 压缩交换（438 MB 无 swap 的兜底，把 OOM 随机杀进程换成可控换页） |

> `CONFIG_ZRAM=m` 由源码仓库的 `scripts/package-metadata.pl kconfig` 在配置阶段自动注入，不需要改 `target/linux/airoha/an7581/config-6.18`。
> zram 容量不写在配置里：不设 `zram_size_mb` 时 `/etc/init.d/zram` 按 `MemTotal/2048` 取到 214 MB，刷机后要 `uci set system.@system[0].zram_size_mb='64'`。

## 仓库结构

```
├── .github/workflows/
│   ├── build-an7581-immortalwrt.yml       # AN7581 XGS-PON 固件编译（只产镜像，不发布自建源）
│   └── publish-feed-repos.yml             # 只编 app 并发布自建源，不产固件镜像（自建源的唯一发布入口）
├── an7581.config                  # 个性化增量（与源码树能力基线合并成 .config，两个工作流的 CONFIG_FILE）
├── configs/                       # 上游基线参考配置，工作流不读取
│   ├── an7581.config              # AN7581 全设备配置（menuconfig 完整展开结果）
│   ├── an7583.config              # AN7583 全设备配置（menuconfig 完整展开结果，本分支无对应编译目标）
│   └── release.config             # 发布配置增量
└── scripts/
    ├── firmware/                  # 固件编译脚本（前两个插入点两个工作流共用）
    │   ├── add-feed-sources.sh    # 插入点 1（两个工作流）：feeds update 之前，增删第三方 feed 源
    │   ├── patch-feed-packages.sh # 插入点 2（两个工作流）：feeds install 之后，修 feed 包里的 LuCI 表单缺陷
    │   ├── set-firmware-defaults.sh # 插入点 3（固件编译工作流）：make defconfig 之后，改固件出厂默认值
    │   └── organize-firmware.sh   # 插入点 6（固件编译工作流）：make 之后，按设备归集镜像并输出设备清单
    └── publish/                   # app 发布脚本
        ├── build-feed-packages.sh # 插入点 4（发布工作流）：只编发布集里被选中的 feed 包
        └── publish-feed-repos.sh  # 插入点 5（发布工作流）：把各 feed 的已签名仓库拷成 Pages 站点
```

> 配置分两层：源码仓库根 `an7581.config` 是能力基线（平台/设备/驱动/基础服务），本仓库根同名文件只放个性化增量。
> 工作流执行 `openwrt/scripts/kconfig.pl + openwrt/an7581.config an7581.config > openwrt/.config`（后者覆盖前者），
> 再追加 `CONFIG_CCACHE=y`、`make defconfig` 展开。`configs/` 下的同名文件只是上游参考，不参与编译。
>
> 缓存 key 的 `hashFiles` 同时哈希两份配置（含源码树路径 `openwrt/an7581.config`），任何一份变化都会换 key；
> 按 GitHub 规定哈希参数只能是字面量，所以两份文件名都写死在工作流里。
>
> 本仓库根目录**不放** `feeds.conf.default`（工作流留着 `[ -e ]` 覆盖入口，按需自建）。
> 出厂 overlay 归 ponwrt 源码树的 `files/`，本仓库不持有：两份 overlay 相撞时 `mv` 会把源目录嵌进目标而不是合并。
> 设备端自建源清单在源码树里，只列能力源；`lucky`/`mosdns` 两行由 `add-feed-sources.sh` 构建期追加。

## 脚本说明

六个脚本（`scripts/firmware/` 四个、`scripts/publish/` 两个）对应编译流程里的六个插入点，工作流按 `env` 段的 `SCRIPT_ADD_FEED_SOURCES` /
`SCRIPT_PATCH_FEED_PACKAGES` / `SCRIPT_SET_FIRMWARE_DEFAULTS` / `SCRIPT_BUILD_FEED_PACKAGES` /
`SCRIPT_PUBLISH_FEED_REPOS` / `SCRIPT_ORGANIZE_FIRMWARE` 调用（固件编译工作流用 1/2/3/6，发布工作流用 1/2/4/5）。
文件名写"做什么"，执行阶段写在各脚本的头注释里；各编译目标共用同一批脚本，改动对所有产出生效。

`organize-firmware.sh` 里的 `device_label` 是产物命名的唯一登记处：profile slug → 设备名（大写去品牌），
artifact 名按设备各一个包（`ImmortalWrt_<版本>_<设备>_<时间戳>`），Release 标签与旧 Release 清理的 `delete_tag_pattern` 共用设备名这套字面量。
新增设备必须在此补一行，未登记即报错退出，不静默跳过。它按 `bin/targets/airoha/<subtarget>/profiles.json`
的 `images[].name` 精确名单归集，不用前缀匹配——否则 `nokia_xg-040g-md-ubi` 会把 `-ubi-usb-sfp` 变体的镜像一起吞进来。

### `add-feed-sources.sh`

feeds 更新**前**执行，改 `feeds.conf.default`。源码仓库（PonWrt）只保留默认 feed，第三方 feed 统一在这里增删：

- 三条 feed 一律**锁完整 commit sha**（`^<40位sha>`）：不锁 tag、不跟分支，也不在 CI 里动态取最新 tag（那等于回到 HEAD 漂移）。
  tag 在这条链路上不可靠：`scripts/feeds` 的 `init_commit` 是 `clone --depth 1` → `fetch --depth=1 origin '<ref>'` → `checkout '<ref>'`，
  末步按**名字**检出，而浅克隆只有在该 tag 正好指向被克隆的那个 commit 时才有 `refs/tags/<tag>`；非 tip 的 tag 一律
  `pathspec ... did not match` 失败并让整个步骤退出非 0。完整 sha 按对象取、按对象检出，与 tip 位置无关。
  脚本末尾断言三条 ref 都是 40 位十六进制，手写成 tag 名或短 sha 会先在这里拦住。
  换 pin 后本地要先删 `feeds/<name>/`：带 `^ref` 的 feed 在 `scripts/feeds` 里是"给了 ref 就不 update"。
- `mosdns` feed（`sbwml/luci-app-mosdns`，pin `dbdd91ab8ac8…` = tag `v5.3.4-r15`）用 `sed` **插到 `src-git packages` 之前**，不是追加：
  `immortalwrt/packages` 里也有一个 `net/mosdns`，而 `scripts/feeds` 的 `install_src` 对同名包只认第一个声明的 feed。
  行序反了会装成官方那份，功能集与 `luci-app-mosdns` 自带的 `/etc/init.d/mosdns` 都不一致。脚本插完立刻断言行序
- `lucky` feed（`gdy666/luci-app-lucky`，pin `b07f65c28bb5…`，lucky 3.5.0-r1 / luci-app-lucky 3.0.0-r31）追加到末尾。
  作者的 `v3.3.0`~`v3.3.3` 四个标签全部指向同一个旧 commit（那份 Makefile 里还是 lucky 2.27.2），tag 名与包内容已脱钩，
  所以这条只按 sha 锁内容，不追求对应某个 tag 名。
- `airoha_npu` feed（`DenzelVincent/luci-app-airoha-npu`，pin `b7d132e60378…` = tag `v1.2.2`）追加到末尾。自维护仓库照常打 tag，
  要的是「镜像里预装的那份」与「Pages 发布的那份」必然同源。发版顺序：app 仓库提交 → 推 `main` → 打 tag →
  把该 tag 的 commit sha 写进这里的 pin → 跑 `publish-feed-repos.yml`；打 tag 时必须同步 bump `PKG_VERSION` 或 `PKG_RELEASE`，
  apk 只比版本号不比内容，版本号不动设备端 `apk add` 会判定"已满足"、不升级
- 三条都用 `grep` 判重，重复执行不会写出第二条
- 其余示例（`helloworld`、PassWall）保持注释状态
- feed 名只能用字母数字下划线，带连字符会让 `feeds update` 报 `Syntax error in feeds.conf.default`
- 当 feed 用的仓库必须是 **feed 形态**：包本体放在仓库里一层子目录（如 `luci-app-airoha-npu/`），
  不能直接摊在仓库根。`include/scan.mk` 用 `find -mindepth 1` 扫包，会跳过根目录那份 Makefile，
  结果是 `feeds update` 报成功、扫出 0 个包、`install -a` 什么都不装，`make defconfig` 静默丢界面。

### `patch-feed-packages.sh`

`feeds install -a` **后**、`make defconfig` **前**执行，对 feed 包源码就地打两处补丁，治同一个上游缺陷。

- 根因不在 mosdns：openwrt/luci 的 `974b5864e05e` 往 `CBIAbstractValue.parse()` 的空值判据里加了
  `fval == this.default`，于是"提交值等于控件默认值"和"留空"共用一条 `remove()` 分支。这条判断排在
  `!isEqual(cval, fval)` 之前，与 UCI 现值无关 —— **已经写进去的值，之后每次点"保存并应用"都被重新删一遍**
- 补丁 1 给 `form.js` 只加一个前提 `&& !isEqual(cval, fval)`，即"UCI 现值确实不等于它"才允许删。
  默认值仍不会多余落盘（写不写由第二个分支决定），`#8642` 的原意保住，受益面是全部 LuCI 页面
- 但补丁 1 单独用不住：mosdns 的 `ad_source` 声明了 `o.default = 'geosite.dat'`，全新刷机后不动下拉框直接保存时
  键压根不写，而 init 对空 `ad_source` 的兜底是 `/var/mosdns/disable-ads.txt` —— 该文件只在 `ad_source` 含
  `geosite.dat` 时才由 `geo2txt` 生成，于是 adlist 插件 init 失败、开机崩溃循环（设备实测）。
  全新刷机（UCI 无键）和"选了别的源又选回默认值"两种情况都是 `cval != fval`，照旧走 `remove()`
- 补丁 2 因此给 `ad_source` 补 `o.rmempty = false;`，把"等于默认值即视为空"的捷径整个关掉，让默认值显式写进 UCI。
  这不是我发明的新模式：app 里 `stats_collector`（`o.default = o.enabled`）本来就是这么写的
- 只动这两处，不碰 `Flag.parse()`（5186 行有同款无条件 `remove()`）：布尔开关"无键=关"是约定，
  且 mosdns 里 `default = enabled` 的选项都自带 `rmempty = false`，扩大改动面只会带来新的行为差异
- 载体用内容锚 `sed` + 事后断言，不用 `.patch` 文件、不整文件覆盖：`src-git luci` 没带 `^ref`，每趟取
  immortalwrt/luci 的 tip，基于上下文的 patch 下一提交就 apply 失败；整份覆盖则会在换 pin 时静默吃掉上游改动。
  断言查的是"去空白后的危险写法必须不再存在"（与压缩产物同形态，设备端可用同一条串复核），
  所以"我们打过"和"上游已修"都放行，只有"锚点失配而缺陷仍在"才让编译红；上游真修好后这一段可以直接删
- 补丁落在 `feeds/<name>/` 本体：`package/feeds/<feed>/<pkg>` 只是 `scripts/feeds` 建的软链
  （`ln -sf ../../../feeds/...`），所以再跑一次 `./scripts/feeds update -a` 会把补丁连根冲掉且不报错。
  本地顺序固定 `feeds update -a` → `feeds install -a` → 本脚本
- 发布工作流必须跑同一个脚本：`luci-app-mosdns` 在自建源里发布，那边漏打的话设备 `apk add`／升级会把未修的页面装回去

### `set-firmware-defaults.sh`

`make defconfig` **后**、编译**前**执行，用 `sed` 改源码树里会被装进 rootfs 的文件，
即改固件的出厂默认值。恢复出厂和 `sysupgrade -n` 之后仍是这里的值。当前生效的改动：

- `sed` 改默认 LAN IP 那一行当前**生效**：把源码原生 `192.168.1.1` 改成 `10.0.0.1`。
  改动会让**所有产出的固件一起**改掉默认地址，只想改某一台时不要动这里，
  改各自工作流的 `env` 段另加变量；要恢复原生默认就注释掉该行。
- 可添加其他 `sed` 命令修改 DHCP、主机名等默认配置（DHCP 地址池出厂值是
  `start=100` / `limit=150`，即 `.100`–`.249`，一般不必显式改）

### `build-feed-packages.sh`

`make defconfig` **后**、`make package/index` **前**执行，只编发布集里被 `.config` 选中的 feed 包，
不编内核、不组装镜像。只在 `publish-feed-repos.yml` 里调用。要点：

- 发布集从源码树 `files/etc/apk/repositories.d/customfeeds.list` 解析 feed 名，与 `publish-feed-repos.sh`
  同一个事实来源，工作流里不另写一份包名清单
- 要编哪些包取自 `tmp/.packagedeps` 里 `package-$(CONFIG_PACKAGE_xxx) += feeds/<feed>/<dir>` 这类行，
  用的是**路径**形态（`make package/<路径>/compile` 收的就是路径），不猜包名；选中集合与整镜像编译同出一份配置
- 空集合即失败：某 feed 目录下没有任何被选中的包，说明配置的 `CONFIG_PACKAGE_*` 与清单对不上
- 省掉的是内核与镜像组装，**工具链和依赖（`luci-base`、`lua` 等）省不掉**，缓存命中也要几十分钟

### `publish-feed-repos.sh`

编译**完成后**、上传 Pages **前**执行，把各自定义 feed 已经生成好的仓库（`packages.adb` + `*.apk`）
拷成站点目录 `feed-site/packages/<arch>/<feed>/`。要点：

- 索引和签名不是本脚本做的：构建系统的 `index` 目标对每个 feed 目录跑过
  `apk mkndx --sign private-key.pem`，私钥就是步骤 9 还原的那对，固件 `/etc/apk/keys/` 里是配套公钥，
  所以设备装这里的包**不需要** `--allow-untrusted`。本脚本只搬运，不重签。
- **出厂源清单就是发布清单**：`<arch>` 和 `<feed>` 两级目录都从源码树 `files/etc/apk/repositories.d/customfeeds.list`
  的 URL 逐条解析，不在工作流里另写一份 feed 列表，省掉两处漂移。
- 清单里任何一条在本次产物里没有 `packages.adb` 就直接 `::error::` 失败——Pages 部署是整站替换，
  缺一条等于设备端那条 URL 变 404，发出去一个装不上东西的站点比报错难查。
- 清单里不含 `pon_drivers`：那批是 kmod，与本机内核 vermagic 强绑定，单包 `apk add` 风险最高，
  驱动更新只能整镜像。

## 设备端软件源与 app 升级

三个事实决定了这套口径，改配置前先对齐：

1. **官方下载站不托管本项目 feed**。`%U` 在编译期展开成 `CONFIG_VERSION_REPO`
   （默认 `https://downloads.immortalwrt.org/snapshots`），所有 feed 共用这一个基地址，
   于是 `pon_drivers` / `pon_userspace` / `lucky` / `mosdns` / `video` 的仓库地址必然 404。
2. **`CONFIG_FEED_*` 只管设备端的源列表，不管包编不编进固件**（`include/feeds.mk` 里它只有生成
   `distfeeds.conf` / `repositories.d` 两处消费点）。所以基线与增量里把上述 feed 置 `m`（能力源在源码基线，`lucky`/`mosdns` 在增量）：
   默认源列表只剩官方地址，`apk update` 不再报死链，而 app 照旧预装。**不要**为了"分离"把
   feed 从 `feeds.conf.default` 挪走——`scripts/feeds install -a` 就不拉取它了，包会被
   `make defconfig` 静默跳过（提交 `77684b6` 踩过的那个坑）。
3. **`distfeeds.list` 是构建生成的，`customfeeds.list` 才是给用户改的**。前者每次刷机重写，
   后者由 apk 包安装并登记为 conffile，sysupgrade 保留。自建源一律走后者。

于是分工是：默认源=官方包（可正常 `apk upgrade`），自建源=本项目 feed，站点地址即
源码树 `files/etc/apk/repositories.d/customfeeds.list` 里那几条（`lucky`/`mosdns` 两行由 `add-feed-sources.sh`
在构建期追加到源码树）。自建源只有 `publish-feed-repos.yml` 一个发布入口，
固件编译工作流不碰 Pages；两趟用的是同一份源码基线 + 同一份个性化增量、同一对 cache key、同一把签名私钥，
所以设备端认这个源。app 源码更新的发版顺序是「app 仓库 bump 版本号 → 打新 tag → 推 →
改 `add-feed-sources.sh` 的 pin → 跑 `publish-feed-repos.yml`」，只改 pin 不跑它就只进镜像、不上源。

**升级口径：只手工装单个包，不跑全局升级。** 官方源是每日 snapshot，`apk upgrade -a` 会把
`luci-base`、`libc` 这些依赖拉到与固件编译那天不一致的版本，而自建站点上的包是按编译那天的基线做的。

```sh
apk update && apk add --simulate luci-app-lucky     # 先看会不会连带升级官方包
apk add luci-app-lucky                              # 只列出该包及其缺失依赖时才执行
```

两点补充：`kmod-*`（在 `pon_drivers` 里）根本不在发布清单里——依赖完全一致的内核版本，
单包手装是风险最高的一类，驱动更新只能整镜像；
手装的包只存在于 overlay，`sysupgrade` 与恢复出厂都会回退到固件预装版本——要固化就更新
`add-feed-sources.sh` 里的 feed pin，让它随下趟编译进镜像。站点每次部署整站替换，
只保留最近一趟发布的包，历史版本去对应 run 的 artifact 里找。

### feeds 源

本仓库不带 `feeds.conf.default`，基础 feeds 用源码分支自带的那份。源码 `master` 分支含 `pon_drivers`（Airoha PON 硬件驱动）与 `pon_userspace`（LuCI/ponctl/pond 等用户空间工具）两个 feed，指向上游 `pbs05/openwrt-pon-drivers`、`pbs05/openwrt-pon-userspace`。`bugfix` 分支把这两条改指个人 fork `DenzelVincent/openwrt-pon-drivers`、`DenzelVincent/openwrt-pon-userspace` 并钉完整 commit sha，承载 EN7572 激光稳态判定与 EPON 线路重开、LOID 补零方向可选与链路层原始报文展示等上游尚未合入的修复；`master` 保持上游不钉。换 pin 后本地编译须先删 `feeds/pon_drivers` 与 `feeds/pon_userspace`——带 `^ref` 的 feed 在 `scripts/feeds` 里不会再 update。

默认 feed 的源只改源码仓库那一处；第三方/编译期增量 feed（当前是 `mosdns`、`lucky`、`airoha_npu`）只在 `add-feed-sources.sh` 增删，不写进源码仓库，两边不要互相掺。若确需整体换源，在本仓库根目录新建 `feeds.conf.default`，工作流会 `mv` 到源码目录并计入 `dl/` 缓存 key。

## 云编译

### 签名密钥

自建 feed 源用 ECDSA P-256 签名，密钥一次生成、长期复用，存在本仓库 Actions Secret `PONWRT_APK_PRIVATE_KEY` 里（值 = 私钥 PEM 全文，含 `-----BEGIN/END-----` 两行）。构建系统只在私钥文件缺失时当场随机造一把，CI 容器一销毁就没了，所以这把钥匙只能你自己保存。工作流写 `private-key.pem` 前统一 `tr -d '\r'`（Windows 侧的 CRLF 一并归一化），再用 `-check` 做自洽校验——截断或粘成一行会在这一步直接红。

在 Linux 侧生成（WSL 或编译容器里执行）：

```sh
umask 077
openssl ecparam -name prime256v1 -genkey -noout -out private-key.pem
openssl ec -in private-key.pem -noout -check
openssl ec -in private-key.pem -pubout -out public-key.pem
```

公钥由 `base-files` 打进镜像 `/etc/apk/keys/`，因此顺序固定为：建 Secret → 编固件 → 刷机 → 发布自建源。换密钥等于让手上所有已刷镜像都不再信任 Pages 上的仓库，只能重刷；私钥备份到仓库之外，任何仓库都不要提交。

### 编译流程

`build-an7581-immortalwrt.yml`（固件镜像）：

1. 释放 Runner 磁盘空间 (约 6GB)
2. 检出本仓库配置文件与脚本
3. 安装编译依赖工具链
4. 按工作流 `env.REPO_BRANCH` 克隆 ImmortalWrt 源码到 `/srcdir` (更大磁盘)
5. 缓存 `dl/` 下载目录与 `openwrt/.ccache`（默认启用；key = 工作流 env 里的 `CONFIG_NAME` + `-dl-`/`-ccache-` + 配置内容哈希；`CONFIG_NAME` 与 `CONFIG_FILE` 成对定义，清理开关见下方"触发方式"）
6. 加载 feeds 源（本仓库不带 `feeds.conf.default`，用源码分支自带的那份），执行 `add-feed-sources.sh`
7. 更新并安装 feeds；装完后执行 `patch-feed-packages.sh` 修 feed 包里的 LuCI 表单缺陷（必须排在 install 之后，`feeds update` 会把补丁冲掉）
8. 还原 APK 仓库签名私钥（Secret `PONWRT_APK_PRIVATE_KEY` 必填，缺失或格式非法直接失败：镜像 `/etc/apk/keys/` 里的公钥必须认自建源的签名，生成方式见上方"签名密钥"）
9. 用源码树的 `kconfig.pl` 合并能力基线与增量生成 `openwrt/.config`，无条件追加 `CONFIG_CCACHE=y` → `make defconfig` 展开（展开后自检这一行还在）
10. 执行 `set-firmware-defaults.sh` 修改固件出厂默认参数
11. 预下载软件包源码 (`make download`)
12. 编译固件：全并发 → 同级并发重试 → 才降级 `make -j1 V=s`（ccache 取自步骤 9 写入的 .config，命令行不带参数）
13. `organize-firmware.sh` 按 `profiles.json` 把镜像归集到 `release/<设备>/`，输出设备清单、版本号与时间戳供 `release` job 做 matrix
14. 按设备各上传一个 artifact，命名 `ImmortalWrt_<版本>_<设备>_<年-月-日-时-分>`（一台设备一个包，不另存合并包）
15. `release` job（`release` 开关打开、且源码分支为 `master` 时才跑）：下载本设备的 artifact，各打包一个 `immortalwrt-<设备>.tar.zst` 建一个 Release，
    并清理旧 workflow runs (保留 7 天 / 至少 3 条，整个 run 只清一次) 和旧 Release (本设备标签保留最近 3 个，连 tag 一起删)

步骤 1–14 都是 `build` job，15 是 `release` job；`release` 按 `build` 输出的设备清单做 matrix，
各自只处理一台设备。新增设备要改配置、`device_label` 映射，并在 build job 补一条上传步骤
（`upload-artifact` 不能在单 job 里按运行时设备清单循环，artifact 清单只能静态登记）。

`publish-feed-repos.yml`（自建源的唯一发布入口，只编 app 并发布、不产镜像）：

1. 步骤 1–7 与上面完全相同（本工作流固定 master、不接受分支输入；同一份 `an7581.config`，cache key 同样带分支段，故与固件工作流选 master 时共用缓存）
2. 还原签名私钥（同样必填）：私钥缺失时构建系统会自己 `ecparam -genkey` 造一把随机的，
   索引照签、步骤照绿，但固件里的公钥不认它
3. 合并能力基线与增量 → `make defconfig`（不跑 `set-firmware-defaults.sh`：那是镜像的出厂默认值；overlay 由源码树 `files/` 自带，本工作流不产镜像也用不到）
4. `make download` → 显式编一次 host 版 `apk` 工具（单包 compile 与 `package/index` 都没把它列为前提）
5. `build-feed-packages.sh` 只编发布集里被选中的包 → `make package/index` 生成签名索引
6. `publish-feed-repos.sh` 拷成 `feed-site/` 并对账 → `pages` job 整站部署
   （首次运行前要在 仓库 Settings → Pages 把 Source 设为 **GitHub Actions**；没设好就失败，不静默跳过）

### 触发方式

在 GitHub Actions 页面左侧**先选工作流**，再点 "Run workflow"，按需勾选开关：

两个工作流共有的缓存开关（key 都带源码分支段；发布工作流固定 `master`，故固件工作流选 `master` 时两者逐字相同、命中同一份缓存条目）：

- `clean_dl_cache` — 先清空 `dl/` 下载缓存再编译。改了某个 package 的源码版本或下载地址
  （Makefile 里的 `PKG_VERSION` / `PKG_SOURCE_VERSION` / `PKG_SOURCE_URL`）而缓存里仍是同名旧包时
  勾选；这些字段不在缓存 key 的哈希范围内，改了不会自动失效。
- `clean_ccache` — 先清空 `openwrt/.ccache` 编译对象缓存再编译。怀疑复用到了不对的产物时勾选。

只有固件编译工作流有的输入与开关：

- `repo_branch` — 选 ponwrt 源码分支：`master`（XGS-PON 基线）或 `bugfix`（修复验证），默认 `master`；
  未传时（schedule / API 触发）回落 `master`。缓存 key、restore-keys 与清理前缀都带分支段，两条分支各自独立，
  勾 `clean_*` 只清本分支。发布工作流固定 `master`，不接受分支输入。
  注意 `bugfix` 不只带 PON 修复：它的源码树 `files/` 还多了 mt76 线程亲和性脚本，选它不是纯净的 A/B 对照。
- `release` — 编译成功后按设备各创建一个 GitHub Release（只发该设备的固件镜像压缩包），默认关闭，关闭时只保留 run 的 artifact。
  **只在 `repo_branch=master` 时生效**：标签名不含分支，bugfix 发布会与正式版共用同一设备的 `keep_latest: 3` 名额
  并可能删掉正式版，故 bugfix 只出 artifact。Release 说明里附源码分支与提交 sha 供溯源。

自建 feed 源不再由固件编译工作流发布：固件那趟只管镜像，源的内容变化一律靠
`publish-feed-repos.yml` 显式触发。

`publish-feed-repos.yml` 本身就是发布动作，没有额外的发布开关；但 feed 锁的是 commit sha，所以「app 源码更新 →
直接跑这一条」并不成立，顺序是 app 仓库 bump `PKG_VERSION`/`PKG_RELEASE` → 打新 tag → 推 → 把该 tag 的
commit sha 写进 `add-feed-sources.sh` 的 pin 并提交 → 再跑这条工作流；只推代码不改 pin，发出去的仍是旧 commit 的内容。
**代价要说清楚**：它省掉的是内核与镜像组装，工具链和 `luci-base`、`lua`
这类依赖省不掉，缓存命中也要几十分钟，不是几分钟量级。

两层缓存默认都是启用的：`Cache ...` 步骤没有 if，恒定恢复 + 收尾保存，`CONFIG_CCACHE=y` 由
`Load custom config` 步骤无条件写进 `.config`。勾选清理开关时，对应的 `Clear ... cache` 步骤排在
同层 `Cache ...` 步骤**之前**，先删掉本设备前缀的条目，本趟恢复必然落空 → 全量下载/重编 →
收尾把新条目存回去，一趟冷编译就把缓存重新灌满；没勾选时恒定走缓存。
删完有断言检查同前缀残留，没删净就直接失败，
而不是静默用旧缓存；也可以直接去 仓库 Settings → Actions → Caches 手动删除。

定时编译：编辑对应 workflow 文件取消 `schedule` 注释 (UTC 时间)。

### 自定义配置

- 配置分两层：个性化 app 与设备拉回字符串改本仓库的 `an7581.config` 增量；平台/设备/驱动/基础服务改源码仓库根的同名基线。`configs/` 下的参考配置改了不影响云编译，工作流不读它
- 只给某台设备加减个性化包，改增量里的 `CONFIG_TARGET_DEVICE_PACKAGES_airoha_an7581_DEVICE_<设备>`，别动全局 `=y`（基础层每台设备都会拿到，详见上方"支持设备"）
- 新增同平台设备：在增量里补 `CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_<设备>=y`（源码基线仍只保留 XG-040G-MD；需要预装个性化 app 时再补它的 `CONFIG_TARGET_DEVICE_PACKAGES_...`），到 `organize-firmware.sh` 的 `device_label` 补一行产物名映射，再到 build job 末尾补一条 `Upload firmware <设备>` 步骤（artifact 清单静态登记，不能随设备清单自动增长）
- 改默认 IP、DHCP 等参数改 `set-firmware-defaults.sh`，注意它对所有产出生效
- 要修 feed 包源码里的上游缺陷（不是出厂值，是 LuCI 页面行为本身）改 `patch-feed-packages.sh`，两个工作流都会跑它
- 换源码分支只改对应工作流 `env` 段的 `REPO_BRANCH`，本仓库的分支名不参与推导
- 新增编译目标：复制一份工作流，改 `name:`、`REPO_BRANCH`、`CONFIG_FILE`、`CONFIG_NAME`、`SUBTARGET`，以及两处 cache key 里 `hashFiles` 的配置文件名（含源码基线路径；`CONFIG_NAME` 必须与现有各前缀互不为前缀）

## 本地编译

各目标只是"克隆哪个源码分支 + 哪份基线叠加哪份增量"不同，其余步骤一致：

| 目标 | `git clone --depth 1 -b <分支>` | `.config` 来源（基线 + 增量） |
| --- | --- | --- |
| AN7581 XGS-PON | `master` | 源码根 `an7581.config` + 本仓库 `an7581.config` |

```sh
# 安装编译所需的工具链和库
sudo bash -c 'bash <(curl -s https://build-scripts.immortalwrt.org/init_build_environment.sh)'

# 拉取源码（分支按上表选；浅克隆只取当前快照，需要完整历史/版本号时去掉 --depth 1）
git clone --depth 1 -b master https://github.com/DenzelVincent/ponwrt.git
cd ponwrt

# 增删第三方 feed (mosdns / lucky / airoha_npu 都由编译仓库的 add-feed-sources.sh 统一处理，必须在 feeds update 之前执行)
sh /path/to/ImmortalWrt-firmware-build/scripts/firmware/add-feed-sources.sh

# 更新并安装 feeds（feed 锁的是 commit sha；改过 pin 要先 rm -rf feeds/<name>/，
# 带 ^ref 的 feed 在 scripts/feeds 里是"给了 ref 就不 update"，不删就还是旧 commit 的内容）
./scripts/feeds update -a
./scripts/feeds install -a

# 修 feed 包里的 LuCI 表单缺陷（必须在 install 之后；之后只要再跑一次 feeds update 就被冲掉，要重新跑这步）
sh /path/to/ImmortalWrt-firmware-build/scripts/firmware/patch-feed-packages.sh

# 合并能力基线与个性化增量（kconfig.pl 后者覆盖前者）
./scripts/kconfig.pl + an7581.config /path/to/ImmortalWrt-firmware-build/an7581.config > .config

# 开始编译
make defconfig

make -j$(nproc)
```

固件位于 `bin/targets/airoha/an7581/`。

## 刷入

使用 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) 备份原厂闪存并安装 UBI 布局。启动镜像和 Web 恢复界面由 [AN758x U-Boot](https://github.com/pbs05/uboot-an758x) 提供。

刷入 ImmortalWrt 后，通过 U-Boot Web 或 LuCI 的"网络 → PON → 配置 → PON board data"恢复原厂校准和身份数据。烽火 `factory` 需要先使用 [FiberHome Factory](https://github.com/pbs05/fiberhome-factory) 转换；转换后的烽火数据、`reservearea` 和 `dsd` 写入 PonWrt 的 `factory` 卷；Nokia 的 `bosa` 和 `ri` 写入同名卷。
