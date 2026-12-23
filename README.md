# ImmortalWrt 固件云编译

> MT7981 源码：[Hanwckf's ImmortalWrt](https://github.com/hanwckf/immortalwrt-mt798x)（AX3000T）
> AN7581 源码：[ImmortalWrt](https://github.com/DenzelVincent/ponwrt)
> ZX279133 源码：[ZWRT](https://github.com/DenzelVincent/ZWRT)（ZTE ZX279133/ZX279132 机型）

本项目利用 GitHub Actions 编译 ImmortalWrt 固件，支持 MT7981、AN758x 与 ZX279133 平台。

## 分支结构

| 分支 | 说明 | 配置文件 |
|---|---|---|
| `master` | 总览分支，存放所有工作流模板（不存放设备配置） | — |
| `AN7581` | AN758x 平台编译目标（AN7581 XGS-PON） | `an7581.config` |
| `MT7981` | MT7981 平台的 AX3000T 固件 | `ax3000t.config` |
| `ZX279133` | ZTE ZX279133 平台编译目标（ZWRT 源码，Skyworth SK-D840N） | `zwrt.config` |

> 新增编译目标时配置各留一份、不合并（各工作流只读自己那份配置，cache key 的 `hashFiles` 参数是字面量，
> 并一会让改一台设备连带失效另一台的缓存）。要编哪台设备，在 Actions 页面选对应工作流。

## 编译工作流

| 工作流 | 所在分支 | 说明 | 触发方式 |
|---|---|---|---|
| `build-ax3000t-immortalwrt.yml` | MT7981 / master | 编译小米 AX3000T 固件（源码 hanwckf `openwrt-21.02`；standard / stock / AN8855 变体按配置勾选） | 手动触发 (`workflow_dispatch`) |
| `build-an7581-immortalwrt.yml` | AN7581 / master | 编译 AN7581 平台光猫固件 (XGS-PON)，源码分支由 `repo_branch` 输入决定（`master` 基线 / `bugfix` 修复验证，默认 `master`）；只产镜像，不发布自建 feed 源。`release` 开关只在选 `master` 时生效 | 手动触发 (`workflow_dispatch`) |
| `build-zx279133-immortalwrt.yml` | ZX279133 / master | 编译 ZWRT 固件（源码 `DenzelVincent/ZWRT` 的 `master`，目标平台 `zte/zx279133`，设备 Skyworth SK-D840N）；无源码分支输入，缓存 key 前缀 `zwrt`，`release` 开关控制是否建 Release | 手动触发 (`workflow_dispatch`) |
| `publish-feed-repos.yml` | AN7581 / master | 自建 feed 源的唯一发布入口：只编 AN7581 发布集里的 app 包并签名发布到 Pages，不产固件镜像；用于 app 打过新 tag、`add-feed-sources.sh` 的 pin 已跟上之后的单独发版 | 手动触发 (`workflow_dispatch`) |

> `REPO_URL` 写死在各工作流的 `env` 段（AN758x 指向 PonWrt 源码仓库，MT7981 指向 hanwckf 的
> `openwrt-21.02`，ZX279133 指向 ZWRT 仓库的 `master`），不由本仓库分支名推导；`REPO_BRANCH` 只有
> `build-an7581-immortalwrt.yml` 改成由 `repo_branch` 输入求值（`${{ inputs.repo_branch || 'master' }}`，
> 未传时回落 master），其余工作流仍写死。这些副本留在 master 是因为非默认分支的工作流必须先在默认分支存在才能手动运行。
> 源码仓库只保留默认 feed，`mosdns` / `lucky` / `airoha_npu` 等增量 feed 由各分支的 `add-feed-sources.sh` 统一追加。
>
> `publish-feed-repos.yml` 与 `build-an7581-immortalwrt.yml` 用同一份 `an7581.config`，两条 cache key
> 都带源码分支段、源码 SHA 与配置哈希；发布工作流固定 `master`，故固件工作流选 `master` 时两者逐字相同（共用同一份 `dl/` 与 `.ccache`），
> 选 `bugfix` 时天然隔离。选中哪些包也由同一份配置决定；发布工作流省掉的是内核与镜像组装，
> 工具链和 `luci-base`、`lua` 这类依赖省不掉，缓存命中也要几十分钟。
>
> `release` 门控到 `master` 的原因：Release 标签名不含源码分支，bugfix 发布会与正式版共用同一设备的
> `keep_latest: 3` 名额并可能删掉正式版，故 bugfix 只出 artifact。门控读 `needs.build.outputs.src_branch`
> 而非 `env.REPO_BRANCH`——job 级 `if` 的可用上下文只有 `github`/`needs`/`vars`/`inputs`，写 `env.` 会恒假。
> Release 说明里附源码分支与提交 sha 供溯源。

## MT7981 平台默认配置

- **默认 LAN IP**: `10.0.0.1`
- **DHCP 范围**: `10.0.0.100` – `10.0.0.249`（dnsmasq 出厂模板的 `start=100` / `limit=150`；`set-firmware-defaults.sh` 里把池扩满整个 /24 的两行 `sed` 处于注释状态，无需显式配置）

## AN758x 平台默认配置

- **默认 LAN IP**: `10.0.0.1`（`AN7581` 分支 `set-firmware-defaults.sh` 里改 IP 的 `sed` 行生效，把源码默认 `192.168.1.1` 改成 `10.0.0.1`）
- **包管理器**: APK (openssl)，文件系统 SquashFS + UBIFS
- **编译内核**: Linux 6.18

## ZX279133 平台默认配置

- **默认 LAN IP**: `10.0.0.1`（`ZX279133` 分支 `set-firmware-defaults.sh` 改源码 `config_generate` 的兜底值；升级不勾「保留配置」时 `/etc/config/network` 每次重新生成，直接生效）
- **默认 WAN**: `network.wan`（device `pon`，proto `pppoe`，`ipv6=auto`（netifd 动态生成 `wan_6`，不建静态段）、`keepalive=5 1`（断线重拨）、`norelease=1`（重启保持 IPv6 前缀）；不预置账号密码）；由 ZWRT 源码 `board.d/02_network` 依 DT 的 `pon` 节点声明成 `proto=none` 的 wan 桩（不生成账号密码占位与静态 wan6），首次开机 `uci-defaults/20_zte-default-wan` 再落成 PPPoE；路由机型与用户已配置的 wan 不动
- **包管理器**: APK，`/etc/apk/repositories.d/` 只含官方源（lucky/mosdns 属纯内置，设备端不追加自建 Pages 源、不需要签名私钥）
- **编译内核**: Linux 7.3.7（ZWRT 源码 `kernel-7.3` 锁版本与哈希）
- **默认主题**: Argon（由 `zwrt.config` 选中安装；首次开机 `uci-defaults/99-zx279133-theme` 把 `mediaurlbase` 设为 argon；Bootstrap/Design 仍保留在主题下拉框可选，源码默认包不动）
- **默认语言**: 简体中文（`luci.main.lang=zh_Hans`，首次开机写入；升级保留配置时会把旧镜像写入的 `zh_cn` 自动迁移）

## MT7981 平台预装插件

| 插件 | 说明 |
|---|---|
| `luci-app-openclash` | OpenClash 代理客户端（LuCI 界面，内核需首次启动后下载） |
| `luci-app-ttyd` | 网页终端（浏览器访问路由器 Shell） |
| `luci-app-autoreboot` | 定时自动重启 |
| `luci-app-turboacc-mtk` | MTK Turbo ACC 网络加速（仅 AX3000T，hanwckf 专有） |
| `luci-app-eqos-mtk` | MTK QoS 带宽控制（仅 AX3000T，hanwckf 专有） |
| `luci-app-mtwifi-cfg` | MTK WiFi 配置（hanwckf 专有） |
| `luci-app-upnp` | UPnP 自动端口映射 |
| `luci-app-lucky` | Lucky 多合一工具（端口转发、DDNS、反向代理） |
| `luci-app-smartdns` | SmartDNS 并发 DNS 解析（同时预装 `smartdns` 核心；出厂监听 6053 挂 dnsmasq 上游、`enabled` 为 `0` 需手动启用） |
| `luci-theme-argon` | Argon 主题与 `luci-app-argon-config` 配置界面（AX3000T 另保留 `luci-theme-bootstrap-mod`） |

## AN758x 平台预装插件

AN7581 XGS-PON 编译目标的插件清单如下，NPU 固件包为 `airoha-en7581-npu-firmware`。

| 插件 | 说明 |
|---|---|
| `luci-app-airoha-npu` | Airoha NPU 硬件加速管理（同时预装 `airoha-en7581-npu-firmware`） |
| `luci-app-argon-config` | Argon 主题设置界面 |
| `luci-app-autoreboot` | 定时自动重启 |
| `luci-app-diskman` | 磁盘分区 / 格式化 / 挂载管理 |
| `luci-app-firewall` | 防火墙管理 |
| `luci-app-hd-idle` | USB 硬盘自动休眠 |
| `luci-app-lucky` | Lucky 多合一工具（端口转发、DDNS、反向代理） |
| `luci-app-mosdns` | MosDNS 分流 DNS（国内外域名分流、广告拦截、查询日志；同时预装 `mosdns` 核心与 `geo2txt`） |
| `luci-app-openclash` | OpenClash 代理客户端（LuCI 界面，内核需首次启动后下载） |
| `luci-app-package-manager` | 软件包管理 |
| `luci-app-pon` | PON 光猫管理（同时预装 `airoha-ponctl` / `airoha-pond` / `airoha-pon-debug`） |
| `luci-app-samba4` | Samba4 文件共享服务 |
| `luci-app-ttyd` | 网页终端（浏览器访问路由器 Shell） |
| `luci-app-upnp` | UPnP 自动端口映射 |
| `luci-theme-argon` | Argon 主题（`luci-theme-bootstrap` 一并保留） |

> 上表中 `luci-app-lucky` 由 `add-feed-sources.sh` 追加的 `lucky` feed（pin `b07f65c…`）提供，
> `luci-app-mosdns` 由同一脚本插入的 `mosdns` feed（pin `dbdd91a…` = tag `v5.3.4-r15`）提供，`luci-app-airoha-npu` 由同一脚本追加的
> `airoha_npu` feed（本仓库自维护，pin `b24b50a…` = tag `v1.2.1`）提供，随 feeds 安装就位；其余来自源码分支自带的 feeds。
> 三条 feed 一律锁完整 commit sha：不锁 tag、不跟分支，也不在 CI 里动态取最新 tag（那等于回到 HEAD 漂移）；自维护仓库的发版顺序是
> 「app 仓库 bump `PKG_VERSION`/`PKG_RELEASE` → 打 tag → 推 → 把该 tag 的 commit sha 写进这里的 pin → 跑发布工作流」，
> 版本号不 bump 的话 apk 只比版本不比内容，设备端 `apk add` 会判定"已满足"、不升级。
> 源码仓库的 `feeds.conf.default` 不写入增量 feed。
> 增量包一律做成 feed 声明、不 clone 进 `package/`：clone 进去的包按 `include/package-dumpinfo.mk`
> 的 `Repository: $(if $(FEED),$(FEED),base)` 归进 base 仓库，与源码树自带包混在一起，既不能单独发布
> 也不能单独 `apk add`；声明成 feed 才落进 `bin/packages/<arch>/<feed>/`。声明本身也不能挪出
> `feeds.conf.default`——`scripts/feeds` 只读那两个文件，少一条 `src-git` 就是 `install -a` 不装、
> `make defconfig` 静默丢包。当 feed 用的仓库还必须是 feed 形态（包在本仓库里
> 一层子目录），否则 `include/scan.mk` 的 `find -mindepth 1` 会跳过根目录那份 Makefile，扫出 0 个包。
> 清单以各设备配置文件里的 `CONFIG_PACKAGE_luci-app-*=y` 为准，本地编译时同样要先跑
> `add-feed-sources.sh` 再 `./scripts/feeds update -a`。
>
> 每个 `luci-app-*` 都配套 `luci-i18n-<app>-zh-cn`，简体中文界面随镜像内置。
> MosDNS 出厂是**关闭**状态（监听 `5335`），不会开机就占住 53 端口，要用时在 LuCI「服务 → MosDNS」里自行启用。

> **AN7581 上这些预装 app 后续怎么升级**：官方下载站不托管本项目 feed，`an7581.config` 把它们的
> `CONFIG_FEED_*` 置 `m`，设备默认源列表 `distfeeds.list` 因此只留官方地址（`=m` 只影响源列表，
> 不影响包是否编译预装进固件）。发布到 Pages 的是 `pon_userspace` / `lucky` / `mosdns` / `airoha_npu`
> 四个 feed，仓库由 make 用固件同一把私钥签名生成，发布只有一条路径：`publish-feed-repos.yml`
> （只编 app 并发布、不产镜像；feed 锁 commit sha，所以要先走完上面那串「bump 版本号 → 打 tag → 把 sha 写进 pin」）。
> 固件编译工作流不再顺带发布，它仍还原同一把私钥，为的是镜像里的公钥认这个源。这把私钥就是本仓库的
> Actions Secret `PONWRT_APK_PRIVATE_KEY`；生成命令与「建 Secret → 编固件 → 刷机 → 发源」的固定顺序，
> 见 `AN7581` 分支 README 的「签名密钥」一节。
> **发布清单就是出厂的 `/etc/apk/repositories.d/customfeeds.list`**，指向本仓库 Pages，发布脚本
> 逐条解析它、缺一条即硬失败，工作流里不另写一份 feed 列表。
> `pon_drivers`（那批 kmod）故意不在清单里：与本机内核 vermagic 强绑定，单包升级风险最高，驱动更新只能整镜像。
> 设备上只 `apk add` 需要的单个包，不要跑 `apk upgrade -a`（官方源是每日 snapshot，全局升级
> 会与固件编译那天的基线错配）。MT7981 平台用 opkg，上述 apk 源文件与 feed 发布工作流均不适用。
> 完整口径见 `AN7581` 分支 README 的「设备端软件源与 app 升级」。

## ZX279133 平台预装插件

ZWRT 目标的平台驱动与必装组件（`kmod-zte-npu`、`kmod-zte-npu-pon`、`zte-core`、`luci-app-zte-pon`、`npu-qos`、`sqm-npu-policy` 等）由 zte target 的 `DEVICE_PACKAGES` 自动装配；wireguard 组件按源码默认安装（本项目不裁剪、不使用，依赖留在镜像里，状态页菜单入口由 ZWRT 源码的 `files/` overlay 覆盖为空 json 隐藏）；源码设备包默认的 bootstrap/design 主题保留，Argon 由本配置选中安装，首次开机把 Argon 设为默认主题（不隐藏其它主题）。`ZX279133` 分支增量预装：

| 插件 | 说明 |
|---|---|
| `luci-theme-argon` | Argon 主题与配置界面（ZWRT 源码预装，出厂生效主题；上游 `PKG_PROVIDES=luci-app-argon-config`，无需单独的 `luci-app-argon-config` 包） |
| `luci-app-openclash` | OpenClash 代理客户端（LuCI 界面，内核需首次启动后下载） |
| `luci-app-mosdns` | MosDNS 分流 DNS（出厂关闭、监听 `5335`；由 `add-feed-sources.sh` 插入的 `mosdns` feed 提供，pin `dbdd91a…` = tag `v5.3.4-r15`） |
| `luci-app-lucky` | Lucky 多合一工具（端口转发、DDNS、反向代理；由同一脚本追加的 `lucky` feed 提供，pin `b07f65c…`） |
| `luci-app-ttyd` | 网页终端（浏览器访问路由器 Shell） |
| `luci-app-autoreboot` | 定时自动重启 |
| `luci-app-diskman` | 磁盘分区 / 格式化 / 挂载管理（含 btrfs-progs、lsblk） |
| `luci-app-hd-idle` | USB 硬盘自动休眠 |
| `luci-app-samba4` | Samba4 文件共享服务 |
| `luci-app-upnp` | UPnP IGD/PCP/NAT-PMP 自动端口映射（守护进程 `miniupnpd` 来自 packages feed 的 `net/miniupnpd`，`rpcd-mod-ucode` 由源码树 `rpcd` 构建；该 fork 的 UPnP 状态页读 iptables `MINIUPNPD` 链，fw4 下映射生效但状态列表可能为空） |

> 每个 app 都配套简体中文语言包，按 `ZX279133` 分支固定 pin 的 luci 源实际命名 `luci-i18n-<app>-zh_Hans`
> （不是 `zh-cn`；OpenClash 的翻译内嵌在主包）。`CONFIG_FEED_lucky=m` / `CONFIG_FEED_mosdns=m`
> 让自建 feed 不进 `distfeeds.list`，但包仍随固件编译预装。
>
> WireGuard 协议包随源码默认安装，但其状态页菜单由 ZWRT 源码的 `files/` overlay（覆盖成空 json）隐藏；
> 概览「端口状态」的 `pon` 卡片同样由源码实现：`board.d/02_network` 依 DT 的 `pon` 节点声明 `proto=none` 的 wan，`board.json` 带上后 LuCI 原生枚举出该口。

## 支持的设备

### MT7981 平台 - 固件 (ImmortalWrt)

| 设备 | 配置标识符 | 变体 |
|---|---|---|
| 小米 AX3000T | `xiaomi_mi-router-ax3000t` | 标准版、stock 版、AN8855 版、AN8855-stock 版；配置标识符保持上游原名，收集步骤把产物名里的 `mi-router-` 段去掉，出 `xiaomi_ax3000t`（勾了 AN8855 变体再多一个 `xiaomi_ax3000t-an8855`），两变体分目录各自打包 |

### AN7581 平台 - 固件 (ImmortalWrt)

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

> 上表是 PonWrt 平台支持的完整设备清单；`AN7581` 分支当前只提供 AN7581 XGS-PON 一个编译目标，
> 一趟只产出 Nokia XG-040G-MD 的镜像，artifact 与 Release 也按该设备各出一个。
> 存储类 app 全局 `=m` 移出基础层，由该 profile 的包列表拉回。
> 不含 AN7583 编译目标，`configs/an7583.config` 仅作参考。

### ZX279133 平台 - 固件 (ImmortalWrt)

| SoC | 设备 | Profile | 网口与光口硬件 | 产物 |
| --- | --- | --- | --- | --- |
| ZX279133 | Skyworth SK-D840N（中国移动无 Wi-Fi 10G PON ONU） | `skyworth_sk-d840n` | 自适应 10G XG-PON/GPON/10G-EPON 光口 + 1× 2.5G + 3× 1G + 双 USB；256 MiB SPI-NAND（`zxboot` `kernel1` 纯 FIT 槽 + 共享动态 UBI） | `squashfs-sysupgrade.bin`、`initramfs.itb` |

> ZWRT 源码共 14 个机型 profile，`ZX279133` 分支当前只登记 SK-D840N 一个编译目标；
> 扩机型时补 `zwrt.config` 设备行、`organize-firmware.sh` 的 `device_label` 映射与工作流 artifact 上传步骤。
> artifact 与 Release 标签为 `ImmortalWrt_<版本>_SK-D840N_<时间戳>`，释放包 `immortalwrt-SK-D840N.tar.zst`，同一设备保留最近 3 个。

## 自定义编译

如需自定义固件配置，请克隆本仓库并根据需求进行修改。

主要定制入口：

| 文件 | 用途 |
|---|---|
| `an7581.config`（在 `AN7581` 分支根目录）、`ax3000t.config`（在 `MT7981` 分支根目录） | 按设备型号命名的 OpenWrt menuconfig 配置，master 不存放配置文件 — 定义目标设备、内核选项、软件包；`ax3000t.config` 面向 hanwckf 21.02 的 `mediatek/mt7981`；AN7581 工作流先用源码树 `scripts/kconfig.pl +` 把源码根能力基线与分支根增量合并，再追加 `CONFIG_CCACHE=y` 生成 `openwrt/.config`；MT7981 工作流直接复制配置并追加同一行（`dl/` 与 `.ccache` 两层缓存默认启用；两份固件编译工作流各带 `clean_dl_cache` / `clean_ccache` 两个清理开关，默认不勾）；缓存 key 的前缀取自工作流 env 的 `CONFIG_NAME`，两个值（`an7581` / `ax3000t`）不同，key 与恢复键都带 `-dl-` / `-ccache-` 段，同一分支上的多份工作流才不会恢复到彼此的缓存；AN7581 的两个工作流另在前缀后插入源码分支段、源码 SHA 与配置哈希（`an7581-<branch>-dl-<src_sha>-<config_hash>`），选 `bugfix` 时与 `master` 各自独立、勾 `clean_*` 只清本分支；源码或配置变化会换 key，restore-keys 按源码 SHA 与前缀逐级回退，构建成功后保存新缓存，避免配置不变时 exact key 命中后不再保存新下载/新 ccache 对象；改设备名要同步 `CONFIG_FILE`、`CONFIG_NAME` 和 key 里 `hashFiles` 的字面文件名（该参数不接受变量）；勾选清理开关时对应的 `Clear ... cache` 步骤排在同层 `Cache ...` 之前，删掉本设备前缀的条目后本趟全量下载/重编、收尾重存（一趟即恢复热度），并有删净断言，没删净直接失败 |
| `zwrt.config`（在 `ZX279133` 分支根目录） | ZWRT 云编译种子配置（完整 `.config` 输入）。ZWRT 源码树没有能力基线 config，工作流直接把本文件复制为 `openwrt/.config`、追加 `CONFIG_CCACHE=y` 后 `make defconfig`（不做基线合并）；缓存 key 前缀 `zwrt` 并带源码分支段 `master`，同样带 `clean_dl_cache` / `clean_ccache` 两个清理开关；中文语言包按固定 pin 的 `zh_Hans` 命名 |
| `add-feed-sources.sh` | feeds 更新**前**执行的钩子脚本 — 往 `feeds.conf.default` 追加本项目的增量 feed。feed 名只能用字母、数字、下划线，带连字符会让 `feeds update` 报语法错误。AN7581 分支当前插入 `mosdns` feed（`sbwml/luci-app-mosdns`，pin `dbdd91a…` = tag `v5.3.4-r15`）并追加 `lucky`（`gdy666/luci-app-lucky`，pin `b07f65c…`）与 `airoha_npu`（`DenzelVincent/luci-app-airoha-npu`，pin `b24b50a…` = tag `v1.2.1`），均 `grep` 判重；MT7981 分支只追加 `lucky`（同一条 pin）。一律锁完整 commit sha、不锁 tag：`scripts/feeds` 的 `init_commit` 是 `clone --depth 1` → `fetch --depth=1 origin '<ref>'` → `checkout '<ref>'`，末步按**名字**检出，浅克隆只有在该 ref 正好指向被克隆的那个 commit 时才有 `refs/tags/<ref>`，非 tip 的 tag 一律 `pathspec ... did not match` 并让整个步骤退出非 0；sha 按对象取、按对象检出，与 tip 位置无关。脚本末尾断言每条 ref 都是 40 位十六进制；本地换 pin 要先删 `feeds/<name>/`（带 `^ref` 的 feed 在 `scripts/feeds` 里是"给了 ref 就不 update"）；连字符限制只约束 feed 名，`^<ref>` 段里的 `-` 不受影响。**`mosdns` 必须用 `sed` 插到 `src-git packages` 之前而非追加** —— `immortalwrt/packages` 里也有 `net/mosdns`，而 `scripts/feeds` 的 `install_src` 对同名包只认第一个声明的 feed，行序反了会装成官方那份，脚本插完立刻断言行序。源码仓库只保留默认 feed，增量 feed 一律在本脚本增删；也不写回源码仓库。 |
| `build-feed-packages.sh` | `make defconfig` **后**、`make package/index` **前**执行的钩子脚本（仅 `publish-feed-repos.yml`） — 从出厂 `customfeeds.list` 取 feed 名，再到 `tmp/.packagedeps` 里取这些 feed 下被 `.config` 选中的包路径，拼成 `make package/<路径>/compile` 目标；不编内核、不组装镜像，但工具链与依赖省不掉。空集合、feed 目录不存在都硬失败 |
| `set-firmware-defaults.sh` | `make defconfig` **后**、编译**前**执行的钩子脚本 — 用 `sed` 改源码树里会被装进 rootfs 的文件，即固件的出厂默认值（仅**首次开机**生成 `/etc/config/network` 时生效，保留配置升级沿用旧值）。AN758x 编译目标共用一份，改动对所有产出生效；MT7981、AN7581 与 ZX279133 三支都把默认 LAN IP 改成 `10.0.0.1` |
| `publish-feed-repos.sh` | 编译**完成后**、上传 Pages **前**执行的钩子脚本 — 逐条解析 ponwrt 源码树 `files/etc/apk/repositories.d/customfeeds.list` 里的 `<arch>/<feed>`，把已签名的仓库拷成 `feed-site/`；清单里任何一条本次没产出就失败（Pages 整站替换）。索引与签名由构建系统的 `index` 目标用固件同一把私钥完成，本脚本只搬运，由 `publish-feed-repos.yml` 调用 |
| `feeds.conf.default` | （可选）覆盖默认 feeds 软件源 |
| `files/` | **不在本仓库**：出厂 overlay 归各源码仓库自己的 `files/`（AN7581 在 PonWrt 的 master 与 bugfix 两分支），rootfs 生成时覆盖同名文件。`files/etc/apk/repositories.d/customfeeds.list` 同时是设备端出厂源清单与 CI 发布清单（单一事实来源）。原先本仓库也有一份、工作流用 `mv files openwrt/files` 搬进去，但源码树已有 `files/` 时 `mv` 会嵌套成 `openwrt/files/files/…` 而不是合并，故所有权归一后那行 `mv` 与本仓库的 `files/` 一并删除 |

## 编译指南参考

- AX3000T（hanwckf 分支）与 AN758x：[hanwckf ImmortalWrt MT798x 编译说明](https://cmi.hanwckf.top/p/immortalwrt-mt798x/)

## 许可证

本项目依据 Apache 2.0 许可证进行授权。有关详细信息，请参阅 [LICENSE](LICENSE) 文件。
