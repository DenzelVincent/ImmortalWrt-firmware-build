#!/bin/sh
# 阶段: ./scripts/feeds install -a 之后、make defconfig 之前 (工作流步骤 "Install feeds" 末尾, cwd = openwrt/)
# 用途: mosdns 广告源默认值/聚合清单定制、空广告源兜底、概览端口行样式，
#       隐藏 WireGuard 状态页菜单（包与协议保留），并把 WAN 的 L3 设备（如 PON）纳入端口卡片
#
# 落点: package/feeds/<feed>/<pkg> 只是 scripts/feeds 建的软链(ln -sf ../../../feeds/...), 补丁实际写进
#       feeds/<name>/ 本体 -> 再跑一次 ./scripts/feeds update -a 就冲掉且不报错; 本地顺序固定 update -> install -> 本脚本
#
# 不含 form.js 段: ZWRT 的 luci 源(fxfall/luci 固定 pin)里 AbstractValue.parse 已是
#   !isEqual(cval, fval) 的写法(上游已修), "等于默认值就无条件删"的锚点不存在, 不需要打
# 不含 luci.upnp 段: 该 fork 的 luci-app-upnp 走 iptables(MINIUPNPD) 实现, 与 AN7581 那条
#   fw4/nft 输出正则不兼容, 原补丁在这里不适用

# ---------- 1) basic.js: 去掉 ad_source 默认值 v2ray-geosite, 接入自建聚合清单 ----------
# 只删 o.default 不删选项: v2ray-geosite 留在下拉框里仍可手动选 (选中时 geo2txt 照旧产
# category-ads-all), 但新装/未改动的配置不再被隐式写成 geosite.dat
# 聚合清单: adblock-dns-aggregator 每周发布到 output 分支, mosdns/lite.txt = cn + HaGeZi Light,
# 头部 # 注释 + 纯域名, 正合 adblock_set (解析时 RemoveComment "#");
# update_adlist 按 basename(lite.txt) 落地到 /etc/mosdns/rule/adlist, 与现有源的 basename 不冲突;
# o.value 的第二参数只是下拉框/已选列表的显示别名, UCI 里存的仍是 URL
ad_js=package/feeds/mosdns/luci-app-mosdns/htdocs/luci-static/resources/view/mosdns/basic.js

[ -f "$ad_js" ] || {
  echo "::error::找不到 $ad_js（mosdns feed 的包目录结构变了？）"
  exit 1
}

agg_url='https://raw.githubusercontent.com/DenzelVincent/adblock-dns-aggregator/output/mosdns/lite.txt'
agg_alias='adblock-dns-aggregator (lite)'
agg_tmp=$(mktemp) || {
  echo "::error::mktemp 失败，无法改写 basic.js"
  exit 1
}

# 删默认值行 (grep -vF 只认整行固定串, 不碰 o.value 选项)
grep -vF -e "o.default = 'geosite.dat';" "$ad_js" > "$agg_tmp" && cat "$agg_tmp" > "$ad_js"

# 再在 anti-AD 选项后插入聚合清单; URL 里的括号在 sed BRE 里是分组语法, 用 awk 按行内容插
if ! grep -qF "$agg_url" "$ad_js"; then
  awk -v url="$agg_url" -v alias="$agg_alias" '
    !done && index($0, "anti-ad-domains.txt") {
      print
      match($0, /^[ \t]*/)
      print substr($0, 1, RLENGTH) "o.value(\047" url "\047, \047" alias "\047);"
      done = 1
      next
    }
    { print }
  ' "$ad_js" > "$agg_tmp" && cat "$agg_tmp" > "$ad_js"
fi

rm -f "$agg_tmp"

grep -qF "o.default = 'geosite.dat';" "$ad_js" && {
  echo "::error::basic.js 里 ad_source 的默认值仍未删掉（上游改了写法？）"
  exit 1
}
grep -qF "o.value('geosite.dat', 'v2ray-geosite');" "$ad_js" || {
  echo "::error::basic.js 里 v2ray-geosite 选项丢了（本应保留）"
  exit 1
}
grep -qF "$agg_url" "$ad_js" || {
  echo "::error::basic.js 插入聚合清单选项失败（没匹配到 anti-AD 选项行？）"
  exit 1
}

# ---------- 2) mosdns.uc: 广告源全空时自己产兜底文件, 不依赖开机前是否存在 ----------
# geosite 默认值移除后, "启用了 adblock 但一个源都没选"变得可达: get_adlist 此刻输出为空,
# init.d 回落到 /var/mosdns/disable-ads.txt, 而该文件在 tmpfs 开机后只有 adblock=0 的分支才写,
# 于是 adblock_set 指到不存在的文件 -> 启动失败。空列表时直接写空文件并返回它, 兜底闭环
uc_uc=package/feeds/mosdns/luci-app-mosdns/root/usr/share/mosdns/mosdns.uc

[ -f "$uc_uc" ] || {
  echo "::error::找不到 $uc_uc（mosdns feed 的包目录结构变了？）"
  exit 1
}

if ! grep -qF "push(adlist, '/var/mosdns/disable-ads.txt')" "$uc_uc"; then
  grep -qF 'print(join("\n", adlist)' "$uc_uc" || {
    echo "::error::mosdns.uc 没匹配到 get_adlist 的输出行（上游可能改了写法），兜底文件未生成"
    exit 1
  }
  uc_tmp=$(mktemp) || {
    echo "::error::mktemp 失败，无法改写 mosdns.uc"
    exit 1
  }
  awk '
    !done && index($0, "print(join(\"\\n\", adlist)") {
      match($0, /^[ \t]*/)
      ind = substr($0, 1, RLENGTH)
      print ind "if (length(adlist) === 0) {"
      print ind "\twritefile(\047/var/mosdns/disable-ads.txt\047, \047\047);"
      print ind "\tpush(adlist, \047/var/mosdns/disable-ads.txt\047);"
      print ind "}"
      done = 1
    }
    { print }
  ' "$uc_uc" > "$uc_tmp" && cat "$uc_tmp" > "$uc_uc"
  rm -f "$uc_tmp"
fi

grep -qF "push(adlist, '/var/mosdns/disable-ads.txt')" "$uc_uc" || {
  echo "::error::mosdns.uc 空列表兜底未写入"
  exit 1
}

# ---------- 3) 29_ports.js: 端口状态行改 flex 均分, 卡片固定宽度 ----------
# 原样式是 grid auto-fit + justify-items:center: 卡片固定 100px, 靠 1fr 轨道剩余空间居中,
# 改成 flex + space-evenly 后各卡间距严格相等, 窄屏自动折行; 不写主题 .ifacebox,
# 避免外溢到「网络→接口」页的接口卡和概览「网络」区块
# 必须带 !important: 主题对端口行有页面级 :has() 规则 (display:grid !important,
# 卡片 width:auto/min-width:0/margin:0 !important), 内联不加权就整段被吃掉, 卡片会被拉宽铺满
ports_js=package/feeds/luci/luci-mod-status/htdocs/luci-static/resources/view/status/include/29_ports.js

[ -f "$ports_js" ] || {
  echo "::error::找不到 $ports_js（luci feed 的包目录结构变了？）"
  exit 1
}

old='display:grid;grid-template-columns:repeat(auto-fit, minmax(100px, 1fr));margin-bottom:1em;align-items:center;justify-items:center;text-align:center'
new='display:flex!important;flex-wrap:wrap!important;justify-content:space-evenly!important;align-items:center!important;column-gap:8px;margin-bottom:1em!important;text-align:center'
box_old='margin:.25em;width:100px'
box_new='margin:.25em!important;width:150px!important;min-width:150px!important;max-width:150px!important'

# 每次构建 feeds update -a 都会重置回上游源码, 只会遇到这一种原始形态
if grep -qF "$old" "$ports_js"; then
  sed -i "s@$old@$new@" "$ports_js"
fi

if grep -qF "$box_old" "$ports_js"; then
  sed -i "s@$box_old@$box_new@" "$ports_js"
fi

grep -qF 'justify-content:space-evenly!important' "$ports_js" || {
  echo "::error::29_ports.js 容器样式锚点失配（上游换了写法？），端口行布局未生效"
  exit 1
}
grep -qF 'width:150px!important' "$ports_js" || {
  echo "::error::29_ports.js 卡片宽度锚点失配（上游换了写法？），卡片仍会被主题拉宽"
  exit 1
}

# WAN 的 L3 设备（PON 的 pon netdev）不在 luci.getBuiltinEthernetPorts 的内置口清单里，
# 在 known_ports 排序前补一张卡片；路由机型若已在内置口里会按名字去重，不重复显示。
if ! grep -qF '构建扩展: 把 WAN 的 L3 设备' "$ports_js"; then
  grep -qF 'known_ports.sort(function(a, b) {' "$ports_js" || {
    echo "::error::29_ports.js 没找到 known_ports 排序锚点（上游改了写法？），WAN 端口卡片未加入"
    exit 1
  }
  ports_tmp=$(mktemp) || {
    echo "::error::mktemp 失败，无法改写 29_ports.js"
    exit 1
  }
  awk '
    !done && index($0, "known_ports.sort(function(a, b) {") {
      print "\t/* 构建扩展: 把 WAN 的 L3 设备(如 PON 的 pon netdev)也作为端口卡片展示 */"
      print "\tlet wanDevName = uci.get(\"network\", \"wan\", \"device\");"
      print "\tif (!wanDevName) {"
      print "\t\tconst wanNet = (data[3] || []).find(function(n) { return n.getName() == \"wan\"; });"
      print "\t\tif (wanNet && wanNet.getDevice())"
      print "\t\t\twanDevName = wanNet.getDevice().getName();"
      print "\t}"
      print "\tif (wanDevName && !known_ports.some(function(p) { return p.netdev.getName() == wanDevName; }))"
      print "\t\tknown_ports.push({ role: \"wan\", device: wanDevName, netdev: network.instantiateDevice(wanDevName) });"
      print ""
      done = 1
    }
    { print }
  ' "$ports_js" > "$ports_tmp" && cat "$ports_tmp" > "$ports_js"
  rm -f "$ports_tmp"
fi

grep -qF '构建扩展: 把 WAN 的 L3 设备' "$ports_js" || {
  echo "::error::29_ports.js 的 WAN 端口卡片未写入"
  exit 1
}

# ---------- 4) luci-proto-wireguard: 隐藏状态页菜单（协议包保留，仅去掉 UI 入口） ----------
# 菜单项只由这个 menu.d json 注册；删掉后状态页入口消失，wireguard-tools/kmod 仍在。
wg_menu=package/feeds/luci/luci-proto-wireguard/root/usr/share/luci/menu.d/luci-proto-wireguard.json
if [ -f "$wg_menu" ]; then
  rm -f "$wg_menu"
else
  echo "::warning::未找到 $wg_menu（上游已移动或去掉该菜单？），跳过隐藏"
fi

[ ! -e "$wg_menu" ] || {
  echo "::error::luci-proto-wireguard 的菜单 json 仍在，WireGuard 入口未被隐藏"
  exit 1
}

echo "feed 补丁完成: v2ray-geosite 默认值已移除, 聚合清单已入下拉框, 空广告源已有兜底, 端口行已改 flex 均分并含 WAN(pon) 卡片, WireGuard 菜单已隐藏"
