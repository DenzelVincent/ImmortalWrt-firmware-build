# ZWRT 固件云编译 (ZTE ZX279133)

> 固件源码：[DenzelVincent/ZWRT](https://github.com/DenzelVincent/ZWRT)（ZX279133 / ZX279132 系列 ImmortalWrt 适配分支，Linux 7.3.7 内核）
> 编译仓库：本仓库的 `ZX279133` 分支；工作流在 `master` 保留同内容副本（非默认分支工作流必须先在默认分支存在才能手动运行）

## 编译目标一览

| 项目 | 内容 |
| --- | --- |
| 源码仓库/分支 | `DenzelVincent/ZWRT` @ `master`（ZWRT 只有单条主线，不做运行输入） |
| 固件发行名 | `ImmortalWrt`（版本号取自源码 `include/version.mk`，当前为 `25.12-SNAPSHOT`） |
| 目标平台 | `zte` / 子目标 `zx279133`（ZTE SoCs，Linux 7.3 补丁系列） |
| 本分支编译设备 | Skyworth SK-D840N（`skyworth_sk-d840n`） |
| 产物命名 | `ImmortalWrt_<版本>_SK-D840N_<年-月-日-时-分>`（artifact 与 Release 标签同一口径） |

## 支持设备

| SoC | 设备 | Profile | 网口与光口硬件 | 闪存与分区方案 | 生成产物 |
| --- | --- | --- | --- | --- | --- |
| ZX279133 | Skyworth SK-D840N（中国移动无 Wi-Fi 10G PON ONU，vid=5/TDY0A） | `skyworth_sk-d840n` | 自适应 10G XG-PON/GPON/10G-EPON 光口（`UX3361` 等多 BOSA 自适应）+ 1× 2.5G（`RTL8226`/`RTL8221B` @ MDIO1 PHY5）+ 3× 1G + 双 USB | 256 MiB SPI-NAND：`32 MiB` `zxboot` `kernel1` 纯 FIT 槽（`conf@133`）+ `196 MiB` 拼接共享动态 UBI，`boot`/`others`/`parameter tags`/`usercfg`/`middleware`/`wlan` 只读保留 | `squashfs-sysupgrade.bin`<br>`initramfs.itb` |

> ZWRT 源码共 14 个机型 profile（SR1010 系列路由器、SG350H、HX5-9saLite、F7005MV3、F7615UV3b 等），本分支只登记 SK-D840N 一个；扩机型时补 `zwrt.config` 的设备行、`organize-firmware.sh` 的 `device_label` 映射与工作流的 artifact 上传步骤。

## 默认配置

- **默认 LAN IP**: `10.0.0.1`（`set-firmware-defaults.sh` 改源码 `config_generate` 的兜底值；升级不勾「保留配置」时 `/etc/config/network` 每次重新生成，直接生效）
- **默认 WAN**: `network.wan`（device `pon`，proto `pppoe`，`ipv6=auto`（netifd 动态生成 `wan_6`，不建静态段）、`keepalive=5 1`（断线重拨）、`norelease=1`（重启保持 IPv6 前缀）；不预置账号密码）；由 ZWRT 源码 `board.d/02_network` 依 DT 的 `pon` 节点声明成 `proto=none` 的 wan 桩（`board.json` 带上 wan，LuCI 端口状态因此原生显示 pon 卡片，且不会生成账号密码占位与静态 wan6），首次开机 `uci-defaults/20_zte-default-wan` 再把该桩落成 PPPoE；路由机型与用户已配置的 wan 不动
- **包管理器**: APK（`/etc/apk/repositories.d/` 只含官方源；lucky/mosdns 属纯内置，不追加自建 Pages 源）
- **编译内核**: Linux 7.3.7（源码 `target/linux/generic/kernel-7.3` 锁版本与哈希）
- **默认主题**: Argon（由 `zwrt.config` 选中安装；首次开机 `uci-defaults/99-zx279133-theme` 把 `mediaurlbase` 设为 argon；Bootstrap/Design 仍保留在主题下拉框可选，源码默认包不动）
- **默认语言**: 简体中文（`luci.main.lang=zh_Hans`，首次开机写入；升级保留配置时会把旧镜像写入的 `zh_cn` 自动迁移）
- **LuCI 中文语言包**: 本项目全部 luci 源（含 mosdns/lucky feed）在固定 pin 下用 `zh_Hans` 语言目录，预装包按 `luci-i18n-*-zh_Hans` 命名（不是 `zh-cn`）；OpenClash 的中文翻译内嵌在主包

## 预装软件包

平台驱动与必装组件（`kmod-zte-npu`、`kmod-zte-npu-pon`、`zte-core`、`luci-app-zte-pon`、`npu-qos`、`sqm-npu-policy` 等）由 zte target 的 `DEVICE_PACKAGES` 自动装配，无需手写；wireguard 组件按源码默认安装（本项目不裁剪、不使用，依赖留在镜像里，状态页菜单入口由 ZWRT 源码的 `files/` overlay 覆盖为空 json 隐藏）；源码设备包默认的 bootstrap/design 主题保留，Argon 由本配置选中安装，首次开机把 Argon 设为默认主题（不隐藏其它主题）。本分支增量如下：

| 软件包 | 说明 |
| --- | --- |
| `luci-theme-argon`（源码预装）+ `luci-i18n-argon-config-zh_Hans` | Argon 主题与配置界面（出厂生效主题；上游 `PKG_PROVIDES=luci-app-argon-config`，无需单独的 `luci-app-argon-config` 包） |
| `luci-app-openclash` | OpenClash 代理客户端（LuCI 界面，内核需首次启动后下载） |
| `luci-app-mosdns` + `luci-i18n-mosdns-zh_Hans` | MosDNS 分流 DNS（国内外域名分流、广告拦截、查询日志；出厂关闭，监听 `5335`，不占 53 端口） |
| `luci-app-lucky` + `luci-i18n-lucky-zh_Hans` | Lucky 多合一工具（端口转发、DDNS、反向代理） |
| `luci-app-ttyd` + `luci-i18n-ttyd-zh_Hans` | 网页终端（浏览器访问路由器 Shell） |
| `luci-app-autoreboot` + `luci-i18n-autoreboot-zh_Hans` | 定时自动重启 |
| `luci-app-diskman` + `luci-i18n-diskman-zh_Hans`（含 btrfs-progs、lsblk） | 磁盘分区 / 格式化 / 挂载管理（SK-D840N 有双 USB，直接进基础层） |
| `luci-app-hd-idle` + `luci-i18n-hd-idle-zh_Hans` | USB 硬盘自动休眠 |
| `luci-app-samba4` + `luci-i18n-samba4-zh_Hans` | Samba4 文件共享服务 |
| `luci-app-upnp` + `luci-i18n-upnp-zh_Hans` | UPnP IGD/PCP/NAT-PMP 自动端口映射（守护进程 `miniupnpd` 来自 packages feed 的 `net/miniupnpd`，`rpcd-mod-ucode` 由源码树 `rpcd` 构建，由 DEPENDS 自动补全） |
| `luci-i18n-base-zh_Hans` / `luci-i18n-firewall-zh_Hans` | LuCI 基础界面与防火墙界面的简体中文翻译 |

> `luci-app-mosdns` 由 `add-feed-sources.sh` 插入的 `mosdns` feed（pin `dbdd91a…` = tag `v5.3.4-r15`）提供，
> `luci-app-lucky` 由同一脚本追加的 `lucky` feed（pin `b07f65c…`）提供，其余来自源码树自带 feeds。
> 两条 feed 一律锁完整 commit sha（不锁 tag、不跟分支）；`CONFIG_FEED_lucky=m` / `CONFIG_FEED_mosdns=m`
> 让自建 feed 不进 `distfeeds.list`，但包仍随固件编译预装。

## 仓库结构

```
.github/workflows/build-zx279133-immortalwrt.yml   编译工作流（checkout 固定本分支 ref: ZX279133）
zwrt.config                        云编译种子配置（完整 .config 输入）
scripts/firmware/                  工作流四个插入点脚本
README.md                          本文件
```

## 脚本说明

### `add-feed-sources.sh`

阶段：`./scripts/feeds update -a` 之前（cwd = `openwrt/`）。往源码树自带 `feeds.conf.default` 追加 `mosdns` / `lucky` 两条增量 feed，并断言 `^ref` 是 40 位完整 commit sha。
`mosdns` 必须用 `sed` 插到 `src-git packages` **之前**而非追加——`immortalwrt/packages` 里也有同名的 mosdns 包，`scripts/feeds` 对同名包只认第一个声明的 feed。脚本插完立刻断言行序。
本分支是纯内置方案：不往源码树 `package/system/apk/files/customfeeds.list` 追加 Pages 地址，设备端 `apk update` 只连官方源。

### `patch-feed-packages.sh`

阶段：`./scripts/feeds install -a` 之后、`make defconfig` 之前（cwd = `openwrt/`）。三处改动：

1. `mosdns` 的 `basic.js`：去掉 `ad_source` 默认值 `v2ray-geosite`（选项保留），并接入 `adblock-dns-aggregator` 聚合清单；
2. `mosdns.uc`：广告源全空时自产兜底文件，避免 `adblock_set` 指到不存在的文件导致启动失败；
3. `29_ports.js`：概览端口行改 flex 均分、卡片固定 150px（带 `!important`，对抗主题的 `:has()` 规则）。

不包含 AN7581 分支的 `form.js` 段（ZWRT 的 luci fork 上游已修，锚点不存在）与 `luci.upnp` 段（该 fork 的 UPnP 走 iptables 实现，fw4/nft 正则不适用）。
WireGuard 菜单隐藏与端口状态里的 pon 卡片不在这里打，已改由 ZWRT 源码实现（`files/` overlay 覆盖菜单 json、`board.d` 声明 wan/pon）。

### `set-firmware-defaults.sh`

阶段：`make defconfig` 之后、编译之前（cwd = `openwrt/`）。把源码 `config_generate` 里的默认 IP `192.168.1.1` 改成 `10.0.0.1`（改的是进 rootfs 的源码文件）。
注意 25.x 的 `/etc/config/network` 只在**首次开机**（`/etc/board.json` 缺失）时由 preinit 的 `82_config_generate` 调 `config_generate` 生成；保留配置 sysupgrade 不会重生成，设备会沿用旧 IP。本项目升级一律不勾「保留配置」，所以不需要保留配置升级的迁移脚本。

### `organize-firmware.sh`

阶段：`make` 之后（cwd = 本仓库根目录）。按 `bin/targets/zte/<subtarget>/profiles.json` 的精确镜像名单把产物收进 `release/SK-D840N/`，并输出设备清单供 release job 做 matrix。新增设备必须补 `device_label` 映射，未登记即报错退出。

## 云编译

### 触发方式

Actions 页面选 **Build ImmortalWrt Firmware (ZX279133)** → Run workflow。输入开关（均默认关闭）：

| 输入 | 说明 |
| --- | --- |
| `clean_dl_cache` | 先清空 `zwrt-master-dl-` 前缀缓存再编译（改 package 版本/地址或怀疑 dl 是旧包时勾选），有删净断言 |
| `clean_ccache` | 先清空 `zwrt-master-ccache-` 前缀缓存再编译（怀疑 ccache 污染时勾选），有删净断言 |
| `release` | 编译成功后创建 GitHub Release；关闭时只保留 artifact（保留 7 天 / 至少 3 条 runs） |

### 缓存

- `dl/`（源码包）与 `openwrt/.ccache`（编译对象）两层缓存，key 前缀 `zwrt-master-dl-` / `zwrt-master-ccache-`，带源码分支段，与 AN7581 / MT7981 分支缓存互不串用；
- `hashFiles` 只认 `zwrt.config`（源码树在 checkout 工作区外，feed pin 变化靠 `clean_dl_cache` 手动兜底）。

### 产物与发布

- artifact：`ImmortalWrt_<版本>_SK-D840N_<时间戳>`（一台设备一个包，含 `squashfs-sysupgrade.bin` 与 `initramfs.itb`）；
- Release（`release` 开关打开时）：标签 `ImmortalWrt_<版本>_SK-D840N_<时间戳>`，资产 `immortalwrt-SK-D840N.tar.zst`，同一设备保留最近 3 个（连 tag 删旧）；
- 说明正文附源码 `DenzelVincent/ZWRT@master` 的提交 sha 供溯源。

## 本地编译

```sh
git clone --depth 1 https://github.com/DenzelVincent/ZWRT.git openwrt
cd openwrt
sh /path/to/ImmortalWrt-firmware-build/scripts/firmware/add-feed-sources.sh
./scripts/feeds update -a
./scripts/feeds install -a
sh /path/to/ImmortalWrt-firmware-build/scripts/firmware/patch-feed-packages.sh
cp /path/to/ImmortalWrt-firmware-build/zwrt.config .config
printf '\n%s\n' 'CONFIG_CCACHE=y' >> .config
make defconfig
sh /path/to/ImmortalWrt-firmware-build/scripts/firmware/set-firmware-defaults.sh
make download -j8
make -j$(nproc)
```

产物在 `bin/targets/zte/zx279133/`。命令需在 Linux 环境（发行版依赖见工作流 "Install build dependencies" 步骤）；WireGuard 菜单隐藏、端口状态的 pon 卡片与默认主题已落在 ZWRT 源码，无需额外补丁步骤；`add-feed-sources.sh` / `patch-feed-packages.sh` 必须按上面顺序执行（`feeds update` 会冲掉已打的 feed 补丁）。

## 刷机

SK-D840N 的 TTL 刷机教程与分区红线见 ZWRT 源码仓库的 [`docs/README.md`](https://github.com/DenzelVincent/ZWRT/blob/master/docs/README.md)。
`initramfs.itb` 供内存引导救砖；`squashfs-sysupgrade.bin` 走 `zxboot` `kernel1` 纯 FIT 槽 + 共享动态 UBI 布局。

## 许可证

本项目依据 Apache 2.0 许可证进行授权。有关详细信息，请参阅 [LICENSE](LICENSE) 文件。
