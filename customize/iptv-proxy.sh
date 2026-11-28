#!/bin/sh
# 让 IPTV 的 Docker 容器能用宿主的 sing-box 代理
# sing-box 只监听 127.0.0.1:7891，容器访问不到；这里 DNAT 暴露成 172.17.0.1:7891
# 用法：sh scripts/iptv-proxy.sh
IPT=/usr/sbin/iptables
R='-s 172.17.0.0/16 -d 172.17.0.1 -p tcp --dport 7891'

sysctl -q -w net.ipv4.conf.all.route_localnet=1 2>/dev/null
sysctl -q -w net.ipv4.conf.docker0.route_localnet=1 2>/dev/null

$IPT -t nat -C PREROUTING $R -j DNAT --to-destination 127.0.0.1:7891 2>/dev/null || \
  $IPT -t nat -A PREROUTING $R -j DNAT --to-destination 127.0.0.1:7891 2>/dev/null

if nft list chain inet fw4 input >/dev/null 2>&1; then
  nft list chain inet fw4 input 2>/dev/null | grep -q 'dport 7891' || \
    nft insert rule inet fw4 input tcp dport 7891 accept 2>/dev/null
fi

cat > /etc/init.d/dsh-iptv-proxy <<'EOS'
#!/bin/sh /etc/rc.common
START=99
STOP=10
USE_PROCD=0

start() {
  IPT=/usr/sbin/iptables
  R='-s 172.17.0.0/16 -d 172.17.0.1 -p tcp --dport 7891'
  sysctl -q -w net.ipv4.conf.all.route_localnet=1 2>/dev/null
  sysctl -q -w net.ipv4.conf.docker0.route_localnet=1 2>/dev/null
  [ -x "$IPT" ] || return 0
  $IPT -t nat -C PREROUTING $R -j DNAT --to-destination 127.0.0.1:7891 2>/dev/null || \
    $IPT -t nat -A PREROUTING $R -j DNAT --to-destination 127.0.0.1:7891 2>/dev/null
  if nft list chain inet fw4 input >/dev/null 2>&1; then
    nft list chain inet fw4 input 2>/dev/null | grep -q 'dport 7891' || \
      nft insert rule inet fw4 input tcp dport 7891 accept 2>/dev/null
  fi
}

stop() {
  /usr/sbin/iptables -t nat -D PREROUTING -s 172.17.0.0/16 -d 172.17.0.1 -p tcp \
    --dport 7891 -j DNAT --to-destination 127.0.0.1:7891 2>/dev/null
}
EOS

chmod +x /etc/init.d/dsh-iptv-proxy
/etc/init.d/dsh-iptv-proxy enable 2>/dev/null
/etc/init.d/dsh-iptv-proxy start 2>/dev/null

echo "=== DNAT 规则 ==="
$IPT -t nat -S PREROUTING 2>/dev/null | grep 7891 || echo "(无)"
echo "=== fw4 放行数 ==="
nft list chain inet fw4 input 2>/dev/null | grep -c 7891
echo ""
echo "下一步：面板系统配置里把 proxy 设为 http://172.17.0.1:7891"
