#!/bin/sh
# 阶段: make defconfig 之后、make download 与正式编译之前 (工作流步骤 "Load custom config" 末尾, cwd = openwrt/)
# 用途: 改固件的出厂默认值 —— 改的是会被装进 rootfs 的源码文件, 恢复出厂和 sysupgrade -n 后仍是这里的值
# 注意: 本脚本被本分支各编译目标共用, 改动对所有产出同时生效

# 出厂默认 LAN IP: config_generate 的兜底值 (首次开机 board.json 缺失时生成 /etc/config/network 用)
# 升级一律不勾「保留配置」, /etc/config/network 每次都重新生成, 不需要保留配置升级的迁移脚本
sed -i 's/192.168.1.1/10.0.0.1/g' package/base-files/files/bin/config_generate
