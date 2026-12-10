#!/bin/sh
# 阶段: make defconfig 之后、make download 与正式编译之前 (工作流步骤 "Load custom config" 末尾, cwd = openwrt/)
# 用途: 改固件的出厂默认值 —— 改的是会被装进 rootfs 的源码文件, 恢复出厂和 sysupgrade -n 后仍是这里的值
# 注意: 本脚本被本分支各编译目标共用, 改动对所有产出同时生效

# 1) 出厂默认 LAN IP: config_generate 的兜底值 (首次开机 board.json 缺失时生成 /etc/config/network 用)
sed -i 's/192.168.1.1/10.0.0.1/g' package/base-files/files/bin/config_generate

# 2) 保留配置升级的迁移: sysupgrade 会沿用旧 /etc/config/network, 首次开机不会重生成。
#    通过源码根的 files/ overlay 注入一次性 uci-defaults, 只把仍是出厂值的 192.168.1.1/24
#    改成 10.0.0.1/24; 用户已自定义的 LAN IP 不碰 (含 hostname/DNS 等其它字段)。
mkdir -p files/etc/uci-defaults
cat > files/etc/uci-defaults/99-zte-default-lan-ip <<'EOT'
#!/bin/sh
# 仅迁移未改过的出厂 LAN IP; 其它自定义配置保持原样
[ -f /etc/board.json ] || exit 0
[ "$(uci -q get network.lan.ipaddr)" = "192.168.1.1/24" ] || exit 0
uci -q set network.lan.ipaddr='10.0.0.1/24'
uci -q commit network
exit 0
EOT
chmod +x files/etc/uci-defaults/99-zte-default-lan-ip
