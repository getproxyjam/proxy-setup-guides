# Linux iptables transparent proxy guide: client - gateway - internet built from network namespaces.
# Needs `docker run --privileged`. Every rule lives in the "gw" namespace, never on the host.
. /cases/lib.sh
G=/code/linux-iptables-transparent-proxy
export http_proxy=$HTTP_URL
{ apt-get update && apt-get install -y --no-install-recommends iptables iproute2 iputils-ping procps squid openssh-server conntrack bsdutils openssl python3-venv; } >/tmp/apt.log 2>&1 || { tail -20 /tmp/apt.log; exit 1; }
python3 -m venv /opt/mitm && /opt/mitm/bin/pip --proxy $HTTP_URL install -q mitmproxy==12.3.2 >/tmp/pip.log 2>&1 || { tail -20 /tmp/pip.log; exit 1; }
ln -s /opt/mitm/bin/mitmdump /opt/mitm/bin/mitmproxy /usr/local/bin/
unset http_proxy
echo "VERSION $(iptables --version), kernel $(uname -r)"
echo "VERSION $(squid -v | head -1)"
echo "VERSION $(mitmdump --version | head -1) (PyPI)"
printf '#!/bin/sh\nexec "$@"\n' > /usr/local/bin/sudo; chmod +x /usr/local/bin/sudo
useradd -m proxyuser

# ---- topology: client 192.168.50.10 | 192.168.50.1 gw 203.0.113.1 | 203.0.113.2 inet (198.51.100.10 = web)
for n in client gw inet; do ip netns add $n; ip -n $n link set lo up; done
ip link add eth0 netns client type veth peer name eth1 netns gw
ip link add eth0 netns gw type veth peer name eth0 netns inet
ip -n client addr add 192.168.50.10/24 dev eth0; ip -n client link set eth0 up; ip -n client route add default via 192.168.50.1
ip -n gw addr add 192.168.50.1/24 dev eth1; ip -n gw link set eth1 up
ip -n gw addr add 203.0.113.1/24 dev eth0; ip -n gw link set eth0 up; ip -n gw route add default via 203.0.113.2
ip -n inet addr add 203.0.113.2/24 dev eth0; ip -n inet link set eth0 up; ip -n inet addr add 198.51.100.10/32 dev lo
# return route instead of MASQUERADE: the echoed address then tells direct (client) from proxied (gateway)
ip -n inet route add 192.168.50.0/24 via 203.0.113.1
echo "198.51.100.10 api.ipify.org echo.test" >> /etc/hosts
C="ip netns exec client"; GW="ip netns exec gw"; I="ip netns exec inet"

cat > /tmp/echo.py <<'PY'
import ssl, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        d = self.client_address[0].encode()
        self.send_response(200); self.send_header("Content-Length", str(len(d))); self.end_headers(); self.wfile.write(d)
    def log_message(self, *a): pass
t = ThreadingHTTPServer(("0.0.0.0", 443), H)
c = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain("/certs/server.crt", "/certs/server.key")
t.socket = c.wrap_socket(t.socket, server_side=True)
threading.Thread(target=t.serve_forever, daemon=True).start()
ThreadingHTTPServer(("0.0.0.0", 80), H).serve_forever()
PY
$I python3 /tmp/echo.py >/tmp/echo.log 2>&1 &
ssh-keygen -A >/dev/null; mkdir -p /run/sshd; $GW /usr/sbin/sshd
cp /certs/ca.crt /usr/local/share/ca-certificates/pst.crt; update-ca-certificates >/dev/null 2>&1
CURL="curl -sS -m 6"
HTTP="$C $CURL http://api.ipify.org; echo"
HTTPS="$C $CURL https://api.ipify.org; echo"
CLIENT_IP='^192\.168\.50\.10'; GW_IP='^203\.0\.113\.1'
# chains and rules only: the nft backend lists an empty table once any rule has touched it
save() { $GW iptables-save | sed 's/ \[[0-9]*:[0-9]*\]//' | grep -E '^-A|^:[^ ]+ -|^:FORWARD DROP'; echo "--rules"; $GW ip rule; echo "--table100"; $GW ip route show table 100 2>/dev/null; }

# ---- baseline
$GW iptables -P FORWARD DROP
expect "control: FORWARD DROP, no rules, client cannot get out" "timed out|Connection timeout" "$HTTPS"
expect "line 43: ip_forward command" "ip_forward = 1" "$GW sh $G/bash-1.txt"
save > /tmp/before

# ---- squid on the gateway as proxyuser, intercept port 3129
mkdir -p /tmp/sq; chown proxyuser /tmp/sq
cat > /tmp/sq/squid.conf <<'X'
http_port 3129 intercept
http_port 127.0.0.1:3128
acl lan src 192.168.50.0/24 127.0.0.0/8 203.0.113.0/24
http_access allow lan
http_access deny all
cache deny all
access_log stdio:/tmp/sq/access.log
cache_log /tmp/sq/cache.log
pid_filename none
shutdown_lifetime 1 seconds
X
start_squid() { : > /tmp/sq/access.log; chown proxyuser /tmp/sq/*; $GW runuser -u proxyuser -- squid -N -f /tmp/sq/squid.conf >/tmp/sq/out 2>&1 & sleep 4; }
stop_squid() { pkill -x squid; sleep 3; }
start_squid

expect "block 2 (REDIRECT rules) applies" "^rc=0" "$GW sh -e $G/bash-2.txt; echo rc=\$?"
show "rules after block 2" "$GW iptables-save | grep -v '^#'"
expect "block 4: client http:// goes through the proxy" "$GW_IP" "$C sh $G/bash-4.txt; echo"
expect "squid log has the client request" "192\.168\.50\.10 TCP_MISS/200 .* GET http://api\.ipify\.org/" "cat /tmp/sq/access.log"
expect "client https:// goes out directly" "$CLIENT_IP" "$HTTPS"
expect "https is not in the squid log" "^0$" "grep -c ':443' /tmp/sq/access.log"
expect "ping is forwarded, not redirected" " 0% packet loss" "$C ping -c 2 -W 2 198.51.100.10"
expect "gateway's own http as root is redirected too" "$GW_IP" "$GW $CURL http://api.ipify.org; echo"
expect "and it shows in the squid log" "TCP_MISS/200 .* GET http://api\.ipify\.org/" "grep -v ' 192\.168\.50\.10 ' /tmp/sq/access.log"
expect "redirect counter moved" "REDIRECT .*dpt:80" "$GW iptables -t nat -L PREROUTING -v -n | awk '\$1>0'"
show "block 5 (inspection commands) as written, as root" "$GW sh $G/bash-5.txt"
show "conntrack -L without sudo, as a normal user" "$GW runuser -u proxyuser -- conntrack -L 2>&1 | head -3"
$GW iptables -t nat -A PREROUTING -i eth1 -p tcp --dport 443 -j REDIRECT --to-ports 3129
expect "line 123: 443 redirected to a plain intercept port breaks TLS" "curl: \((35|56|60)\)" "$HTTPS"
$GW iptables -t nat -D PREROUTING -i eth1 -p tcp --dport 443 -j REDIRECT --to-ports 3129

expect "explicit proxy request to the intercept port is refused" "ERR_ACCESS_DENIED" "$C $CURL -x http://192.168.50.1:3129 http://api.ipify.org | grep -o ERR_ACCESS_DENIED | head -1"
show "squid cache.log" "grep -iE 'warning|error|loop' /tmp/sq/cache.log | tail -8"

# line 124: forwarding off
$GW sysctl -qw net.ipv4.ip_forward=0
expect "line 124: ip_forward=0, redirected http still works" "$GW_IP" "$HTTP"
expect "line 124: ip_forward=0, https fails" "timed out|Connection timeout" "$HTTPS"
$GW sysctl -qw net.ipv4.ip_forward=1

expect "block 6 (rollback) runs without errors" "^rc=0" "$GW sh -e $G/bash-6.txt; echo rc=\$?"
save > /tmp/after
expect "rollback restores filter, nat and routing exactly" "^rc=0" "diff /tmp/before /tmp/after; echo rc=\$?"
expect "after rollback http is blocked again by FORWARD DROP" "timed out|Connection timeout" "$HTTP"
stop_squid

# ---- squid forwarding to an authenticated upstream (FAQ, line 105/153)
mkdir -p /tmp/up
printf 'user:%s\n' "$(openssl passwd -apr1 pass)" > /tmp/up/passwd; chmod 755 /tmp/up; chmod 644 /tmp/up/passwd
cat > /tmp/up/squid.conf <<'X'
http_port 8080
auth_param basic program /usr/lib/squid/basic_ncsa_auth /tmp/up/passwd
acl authed proxy_auth REQUIRED
http_access allow authed
http_access deny all
cache deny all
access_log stdio:/tmp/up/access.log
cache_log /tmp/up/cache.log
pid_filename none
visible_hostname upstream
X
chown -R proxyuser /tmp/up; chmod 755 /tmp/up
echo "203.0.113.2 upstream.test" >> /etc/hosts
$I runuser -u proxyuser -- squid -N -f /tmp/up/squid.conf >/tmp/up/out 2>&1 &
cp /tmp/sq/squid.conf /tmp/sq/direct.conf
printf 'cache_peer 203.0.113.2 parent 8080 0 no-query default login=user:pass\nnever_direct allow all\n' >> /tmp/sq/squid.conf
sleep 3; start_squid
$GW sh $G/bash-2.txt
expect "intercept squid with an authenticated upstream: exit is the upstream address" "^(198\.51\.100\.10|203\.0\.113\.2)" "$HTTP"
$GW iptables -t nat -F; stop_squid; cp /tmp/sq/direct.conf /tmp/sq/squid.conf
# the loop the uid exclusion prevents (no upstream, so the proxy's own connections are to port 80)
rm -f /tmp/sq/cache.log; start_squid
$GW sh $G/bash-2.txt
$GW iptables -t nat -F OUTPUT
$GW iptables -t nat -A OUTPUT ! -d 127.0.0.0/8 -p tcp --dport 80 -j REDIRECT --to-ports 3129
show "without the uid exclusion, client request" "$C $CURL -i http://api.ipify.org | grep -E '^HTTP|X-Squid-Error'"
expect "line 122: without the uid exclusion squid logs a forwarding loop" "[Ff]orwarding loop" "grep -i 'forwarding loop' /tmp/sq/cache.log | head -3"
$GW iptables -t nat -F; $GW iptables -F FORWARD; stop_squid

# ---- mitmproxy transparent mode, port 80 only
mitm_start() { $GW runuser -u proxyuser -- env HOME=/home/proxyuser "$@" >/tmp/mitm.log 2>&1 & sleep 5; }
mitm_stop() { pkill -f 'bin/mitm'; sleep 2; }
$GW sh $G/bash-2.txt
mitm_start mitmdump --mode transparent --listen-port 3129 --set ssl_verify_upstream_trusted_ca=/certs/ca.crt
expect "mitmproxy transparent: client http:// through the proxy" "$GW_IP" "$HTTP"
expect "mitmproxy log shows the client flow" "192\.168\.50\.10:[0-9]+: GET http" "cat /tmp/mitm.log"
expect "mitmproxy transparent: gateway's own http" "$GW_IP" "$GW $CURL http://api.ipify.org; echo"
expect "mitmproxy transparent: https still direct" "$CLIENT_IP" "$HTTPS"
mitm_stop
$I runuser -u proxyuser -- squid -N -f /tmp/up/squid.conf >/tmp/up/out 2>&1 &
sleep 3
mitm_start mitmdump --mode transparent@3129 --mode upstream:http://203.0.113.2:8080@8090 --set upstream_auth=user:pass
expect "line 153: transparent mitmproxy flows stay direct even with an upstream mode beside it" "$GW_IP" "$HTTP"
expect "line 153: the upstream listener of the same process does chain" "^198\.51\.100\.10" "$C $CURL -x http://192.168.50.1:8090 http://api.ipify.org; echo"
mitm_stop
mitm_start mitmdump --mode transparent --listen-port 3129 --set ssl_verify_upstream_trusted_ca=/certs/ca.crt
# line 23 / 36: HTTPS through plain REDIRECT, no TPROXY
$GW iptables -t nat -A PREROUTING -i eth1 -s 192.168.50.0/24 -p tcp --dport 443 -j REDIRECT --to-ports 3129
expect "REDIRECT of 443 + trusted mitmproxy CA intercepts HTTPS without TPROXY" "$GW_IP" "$C $CURL --cacert /home/proxyuser/.mitmproxy/mitmproxy-ca-cert.pem https://api.ipify.org; echo"
show "same without the CA" "$HTTPS"
show "explicit proxy request to the mitmproxy transparent port" "$C $CURL -i -x http://192.168.50.1:3129 http://api.ipify.org | head -12"
$GW iptables -t nat -F; mitm_stop
$GW sh $G/bash-2.txt
# line 76: the interactive mitmproxy command, run on a pseudo terminal
$GW runuser -u proxyuser -- env HOME=/home/proxyuser TERM=xterm sh -c 'sleep 25 | script -qfc "stty cols 120 rows 40; mitmproxy --mode transparent --listen-port 3129" /dev/null' >/tmp/tui.log 2>&1 & sleep 10
expect "line 76: mitmproxy --mode transparent --listen-port 3129" "$GW_IP" "$HTTP"
show "mitmproxy terminal output" "tail -c 600 /tmp/tui.log | tr -cd '[:print:]\\n'"
mitm_stop
$GW iptables -t nat -F; $GW iptables -F FORWARD

# ---- TPROXY outline
save > /tmp/before-t
cat > /tmp/tp.py <<'PY'
import socket, threading
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
s.setsockopt(socket.SOL_IP, 19, 1)  # IP_TRANSPARENT
s.bind(("0.0.0.0", 3129)); s.listen()
while True:
    c, peer = s.accept(); c.recv(4096)
    d = "TPROXY peer=%s orig=%s:%d" % ((peer[0],) + c.getsockname())
    c.sendall(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % (len(d), d)).encode()); c.close()
PY
$GW python3 /tmp/tp.py & sleep 1
expect "block 3 (TPROXY outline) applies" "^rc=0" "$GW sh -e $G/bash-3.txt; echo rc=\$?"
show "rp_filter in the gateway namespace" "$GW sysctl net.ipv4.conf.all.rp_filter net.ipv4.conf.eth1.rp_filter"
WANT='TPROXY peer=192\.168\.50\.10 orig=198\.51\.100\.10'
expect "port 80 reaches the TPROXY listener with the original destination" "$WANT:80" "$HTTP"
expect "port 443 reaches the listener too (no --dport in the rule)" "$WANT:443" "$C $CURL http://198.51.100.10:443/; echo"
SSH="$C bash -c 'exec 3<>/dev/tcp/192.168.50.1/22 && head -1 <&3'"
expect "SSH on the gateway stays reachable" "^SSH-2\.0" "$SSH"
L="PREROUTING -i eth1 -m addrtype --dst-type LOCAL -j RETURN"
expect "gateway's other address stays reachable" "^SSH-2\.0" "$C timeout 5 bash -c 'exec 3<>/dev/tcp/203.0.113.1/22 && head -1 <&3'"
$GW iptables -t mangle -D $L
expect "negative control: without the RETURN rule SSH is captured" "^0$" "$C timeout 5 bash -c 'exec 3<>/dev/tcp/192.168.50.1/22 && head -1 <&3' | grep -c SSH-2.0"
$GW iptables -t mangle -I ${L/PREROUTING/PREROUTING 1}

# both rollback blocks of the guide
$GW sh $G/bash-6.txt >/dev/null 2>&1   # the REDIRECT rules were already flushed above
expect "block 7 (TPROXY rollback) runs without errors" "^rc=0" "$GW sh -e $G/bash-7.txt; echo rc=\$?"
save > /tmp/after-t
expect "TPROXY rollback restores the starting rules" "^rc=0" "diff /tmp/before-t /tmp/after-t; echo rc=\$?"
$GW iptables -P FORWARD ACCEPT
expect "client http is direct again" "$CLIENT_IP" "$HTTP"
done_case
