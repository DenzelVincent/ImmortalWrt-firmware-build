# ImmortalWrt MT7981 路由器固件编译

> 源码：[Hanwckf's ImmortalWrt](https://github.com/hanwckf/immortalwrt-mt798x)（AX3000T）

本项目利用 GitHub Actions 编译 ImmortalWrt 固件。
一台设备一条工作流、一份配置文件：

- **小米 AX3000T**（标准版 / stock 版 / AN8855 交换芯片版）

## 编译工作流

| 工作流 | 设备配置 | 说明 | 触发方式 |
|---|---|---|---|
| `build-ax3000t-immortalwrt.yml` | `ax3000t.config` | 编译小米 AX3000T 固件（配置里勾选哪些变体就出哪些） | 手动触发 (`workflow_dispatch`) |

源码用 `hanwckf/immortalwrt-mt798x` 的 `openwrt-21.02`。源码仓库的 `feeds.conf.default` 只保留默认 feed（按提交锁定），
`lucky` 这类编译期增量统一由本仓库的 `add-feed-sources.sh` 追加，不写进源码仓库。
换仓库最容易踩的坑是 `make defconfig` 静默跑错 target，工作流的
`EXPECT_TARGET`/`EXPECT_DEVICE` 断言会在这种情况下直接失败，而不是编出一个没有本项目软件包的固件。

## 默认配置

- **默认 LAN IP**: `10.0.0.1`
- **DHCP 地址池**: `10.0.0.100` – `10.0.0.249`（dnsmasq 出厂模板默认 `start=100` / `limit=150`，租期 12h）

## 预装插件

| 插件 | 说明 |
|---|---|
| `luci-app-openclash` | OpenClash 代理客户端（LuCI 界面，内核需首次启动后下载） |
| `luci-app-ttyd` | 网页终端（浏览器访问路由器 Shell） |
| `luci-app-autoreboot` | 定时自动重启 |
| `luci-app-turboacc-mtk` | MTK Turbo ACC 网络加速（hanwckf 专有） |
| `luci-app-eqos-mtk` | MTK QoS 带宽控制（hanwckf 专有） |
| `luci-app-mtwifi-cfg` | MTK WiFi 配置（hanwckf 专有） |
| `luci-app-upnp` | UPnP 自动端口映射 |
| `luci-app-lucky` | Lucky 多合一工具（端口转发、DDNS、反向代理） |
| `luci-theme-argon` | Argon 主题与 `luci-app-argon-config` 配置界面（另保留 `luci-theme-bootstrap-mod`） |

> `luci-app-lucky` 走 feed 安装：`gdy666/luci-app-lucky` 的仓库根下是 `lucky/` 与
> `luci-app-lucky/` 两个包目录，可直接作为 feed 扫描。工作流由 `add-feed-sources.sh`
> 在 feeds update 前追加同一条 `lucky` feed（pin `b07f65c…`，lucky 3.5.0-r1 / luci-app-lucky 3.0.0-r31；`grep` 判重），
> 源码仓库的 `feeds.conf.default` 保持默认。

## 支持的设备

### 固件 (ImmortalWrt)

| 设备 | 配置标识符 | 变体 | 固件工作流 |
|---|---|---|---|
| 小米 AX3000T | `xiaomi_mi-router-ax3000t` | 标准版、`-stock`、`-an8855`、`-an8855-stock`；配置标识符保持上游原名，收集步骤把产物名里的 `mi-router-` 段去掉，出 `xiaomi_ax3000t`（勾了 AN8855 变体再多一个 `xiaomi_ax3000t-an8855`），两变体分目录各自打包 | `build-ax3000t-immortalwrt.yml` |

## 自定义编译

如需自定义固件配置，请克隆本仓库并根据需求进行修改。

主要定制入口：

| 文件 | 用途 |
|---|---|
| `ax3000t.config` | OpenWrt menuconfig 配置 — 只启用本机型设备（同一机型的其它变体行注释保留，勾选哪些就出哪些镜像）。工作流把配置复制成 `openwrt/.config`，并无条件追加 `CONFIG_CCACHE=y`（`dl/` 与 `openwrt/.ccache` 两层缓存默认启用，触发方式只有清理开关）。`Cache ...` 的 key 前缀取自工作流 env 的 `CONFIG_NAME`（与 `CONFIG_FILE` 成对定义），改设备要同步 `CONFIG_FILE`、`CONFIG_NAME`、key 里的哈希文件名、`EXPECT_TARGET`/`EXPECT_DEVICE` 四处。`Load custom config` 步骤末尾有两道断言：defconfig 结果里必须仍有 `EXPECT_TARGET`/`EXPECT_DEVICE`（拦配置文件与源码树不匹配导致的静默跑错 target），以及 `CONFIG_CCACHE=y` 仍在。勾选 `clean_dl_cache` / `clean_ccache` 时，对应的 `Clear ... cache` 步骤排在同层 `Cache ...` 步骤之前，先从 Actions 缓存存储删掉本设备前缀的条目，本趟恢复落空、全量下载/重编并收尾重存，一趟冷编译即恢复热度；删除后还有残留断言，没删净直接失败 |
| `scripts/firmware/add-feed-sources.sh` | feeds 更新**前**执行的钩子脚本 — 增删第三方软件源（改 `feeds.conf.default`）。feed 名只能用字母、数字、下划线，带连字符会让 `feeds update` 报语法错误（该限制只约束 feed 名，`^<ref>` 段里的连字符不受影响）。当前追加 `lucky` feed（`gdy666/luci-app-lucky`，pin `b07f65c28bb5…`）；`grep` 判重，重复执行不会写第二条。源码仓库只保留默认 feed，第三方 feed 一律在本脚本追加。源码引用统一锁完整 commit sha，不锁 tag、不跟分支、也不在 CI 里动态取最新：`scripts/feeds` 的 `init_commit` 末步按**名字** `checkout`，浅克隆下非 tip 的 tag 解析不到，会 `pathspec ... did not match` 让整个步骤退出非 0，sha 则按对象取、按对象检出，与 tip 位置无关。脚本末尾断言每条 ref 都是 40 位十六进制；换 pin 后本地要先删对应的 `feeds/<feed>/`（带 `^ref` 的 feed 在 `scripts/feeds` 里不会再 update） |
| `scripts/firmware/set-firmware-defaults.sh` | `make defconfig` **后**、编译**前**执行的钩子脚本 — 用 `sed` 改源码树里会被装进 rootfs 的文件，即固件的出厂默认值（恢复出厂和 `sysupgrade -n` 后仍是这里的值）。当前把默认 LAN IP 改为 `10.0.0.1`；DHCP 地址池出厂值为 `start=100` / `limit=150`（即 `.100`–`.249`），一般不必显式配置 |
| `feeds.conf.default` | （可选）覆盖默认 feeds 软件源 |
| `files/` | （可选）预置文件目录，将文件覆盖到固件根文件系统 |

## 编译指南参考

- AX3000T（hanwckf 分支）：[hanwckf ImmortalWrt MT798x 编译说明](https://cmi.hanwckf.top/p/immortalwrt-mt798x/)

## 许可证

本项目依据 Apache 2.0 许可证进行授权。有关详细信息，请参阅 [LICENSE](LICENSE) 文件。