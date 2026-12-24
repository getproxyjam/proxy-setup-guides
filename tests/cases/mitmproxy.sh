# mitmproxy upstream-mode guide. Installs with `uv tool install mitmproxy`, the guide's Python route.
. /cases/lib.sh
G=/code/mitmproxy-upstream-proxy-setup
{ http_proxy=$HTTP_URL apt-get update && http_proxy=$HTTP_URL apt-get install -y --no-install-recommends curl procps bsdutils; } >/tmp/apt.log 2>&1 || { tail -20 /tmp/apt.log; exit 1; }
export PIP_PROXY=$HTTP_URL
[ "$LATEST" = 1 ] || MITM_VERSION=12.3.2
pip install -q uv >/tmp/pip.log 2>&1 || { tail -20 /tmp/pip.log; exit 1; }
https_proxy=$HTTP_URL UV_TOOL_BIN_DIR=/usr/local/bin uv tool install mitmproxy${MITM_VERSION:+==$MITM_VERSION} >/tmp/uv.log 2>&1 || { tail -20 /tmp/uv.log; exit 1; }
pip install -q requests >>/tmp/pip.log 2>&1
trust_ca
export PYTHONUNBUFFERED=1
echo "VERSION $(mitmproxy --version | head -1) via uv $(uv --version | awk '{print $2}'), $(curl --version 2>/dev/null | head -1 | cut -c1-12)"
expect "line 48: mitmproxy --version" "Mitmproxy: [0-9]+" "mitmproxy --version"

mkdir -p ~/.mitmproxy
# bench only: mitmproxy verifies the throwaway CA of the echo server
base_conf() { echo "ssl_verify_upstream_trusted_ca: /certs/ca.crt" > ~/.mitmproxy/config.yaml; }
base_conf
CA=~/.mitmproxy/mitmproxy-ca-cert.pem
UP=upstream:http://proxy.example.com:8080
AUTH=upstream_auth=testuser:testpass
P="curl -sS -m 20 -x http://127.0.0.1:8080"
L=/tmp/m.log
up() { "$@" >$L 2>&1 & sleep 4; }
down() { pkill -f 'bin/mitm' ; sleep 1; }
# the terminal UI on a pseudo terminal; $1 = command line, $2 = keys to send after 6 s
tui() { ( { sleep 7; printf '%s' "${2:-}"; sleep 30; } | TERM=xterm script -qfc "stty cols 200 rows 50; $1" /dev/null >/tmp/tui.log 2>&1 & ); sleep 6; }
listeners() { python3 -I -c '
for f in ("/proc/net/tcp","/proc/net/tcp6"):
    for l in open(f).read().split("\n")[1:]:
        c=l.split()
        if c and c[3]=="0A":
            a,p=c[1].split(":"); print(f[-4:], a, int(p,16))'; }
sub() { sed -e 's/username:password/testuser:testpass/' -e 's/user:pass"/testuser:testpass"/' "$1"; }

# ---- block 1: terminal UI
tui "$(sub $G/bash-1.txt | tr -d '\\\n')"
expect "block 1: terminal UI chains to the upstream" "^$PROXY_IP$" "$P --cacert $CA https://api.ipify.org"
expect "line 61: default listens on all interfaces, port 8080" "tcp 00000000 8080" "$(true)cat /proc/net/tcp | awk '\$4==\"0A\"' | grep -q ':1F90' && echo tcp \$(awk '\$4==\"0A\" && \$2 ~ /:1F90/ {split(\$2,a,\":\"); print a[1]}' /proc/net/tcp) 8080"
expect "plain http through the upstream" "^$PROXY_IP$" "$P http://api.ipify.org"
expect "line 104: https without the CA fails on the client" "curl: \(60\)" "curl -sS -m 20 -x http://127.0.0.1:8080 --capath /nonexistent --cacert /certs/ca.crt https://api.ipify.org"
down

# line 163: E opens the event log
tui "mitmproxy --mode $UP --set $AUTH" E
curl -sS -m 10 -x http://127.0.0.1:8080 --cacert /certs/ca.crt https://api.ipify.org >/dev/null 2>&1; sleep 4
expect "line 163: E opens the event log, untrusted CA message shown" "does not trust the proxy's certificate" "cat /tmp/tui.log"
down

# ---- mode specs
up mitmdump --mode upstream:proxy.example.com:8080 --set $AUTH
expect "line 65: scheme omitted means http" "^$PROXY_IP$" "$P --cacert $CA https://api.ipify.org"
expect "line 126: flow log shows GET https://api.ipify.org/ 200" "GET https://api\.ipify\.org/.*" "cat $L"
show "flow log" "cat $L"
down
show "lines 65/160: SOCKS5 upstream spec" "timeout 20 mitmdump --mode upstream:socks5://proxy.example.com:1080"
expect "line 160: SOCKS5 upstream fails at startup" "rc=[1-9]" "timeout 20 mitmdump --mode upstream:socks5://proxy.example.com:1080 >/dev/null 2>&1; echo rc=\$?"
up mitmdump --mode socks5 -p 1085
expect "line 66: --mode socks5 is a local SOCKS5 server" "^$ECHO_DIRECT_IP|^[0-9.]+$" "curl -sS -m 10 -x socks5h://127.0.0.1:1085 http://$ECHO_DIRECT_IP/"
show "socks5 mode log" "cat $L"
down
# https:// upstream: a second mitmproxy as a TLS proxy port with a login
up mitmdump -p 8443 --proxyauth a:b --set confdir=/tmp/second --set ssl_verify_upstream_trusted_ca=/certs/ca.crt --mode upstream:http://proxy.example.com:8080 --set upstream_auth=testuser:testpass
mitmdump -p 8082 --set confdir=/tmp/third --mode upstream:https://127.0.0.1:8443 --set upstream_auth=a:b --set ssl_verify_upstream_trusted_ca=/certs/ca.crt --set ssl_insecure=true >/tmp/third.log 2>&1 & sleep 4
expect "line 65: https:// upstream spec reaches a TLS proxy port" "^$PROXY_IP$" "curl -sS -m 20 -x http://127.0.0.1:8082 http://api.ipify.org"
down

# ---- config file (yaml block)
base_conf; sub $G/yaml-1.txt >> ~/.mitmproxy/config.yaml; chmod 600 ~/.mitmproxy/config.yaml
up mitmdump
expect "yaml block: zero flags loads it (mitmdump)" "^$PROXY_IP$" "$P --cacert $CA https://api.ipify.org"
expect "yaml block: listen_host" "^0100007F$" "awk '\$4==\"0A\" && \$2 ~ /:1F90/ {split(\$2,a,\":\"); print a[1]}' /proc/net/tcp"
expect "line 67: no password on the command line" "^0$" "cat /proc/[0-9]*/cmdline | tr '\\\\0' ' ' | grep -c '[t]estpass'"
down
up mitmweb
expect "yaml block: zero flags (mitmweb)" "^$PROXY_IP$" "$P --cacert $CA https://api.ipify.org"
down
tui mitmproxy
expect "yaml block: zero flags (mitmproxy)" "^$PROXY_IP$" "$P --cacert $CA https://api.ipify.org"
down
base_conf

# ---- block 2: mitmweb and curl
B=$(sed -n '/^mitmweb/,/upstream_auth/p' $G/bash-2.txt | sub /dev/stdin)
echo "$B"
sh -c "$(echo "$B" | sed '$s/$/ >\/tmp\/m.log 2>\&1 \&/')"; sleep 5
expect "block 2: curl command as written" "^$PROXY_IP$" "$(sed -n '/^curl/,$p' $G/bash-2.txt)"
show "line 92: what mitmweb prints" "cat $L"
expect "line 161: web UI refuses a request without token" "^403$" "curl -sS -o /dev/null -w '%{http_code}' http://127.0.0.1:8081/flows"
expect "line 92: the printed URL carries a token" "8081/\?token=[0-9a-f]+" "cat $L"
T=$(grep -oE 'token=[0-9a-f]+' $L | head -1)
expect "line 92: token URL works" "^200$" "curl -sS -o /dev/null -w '%{http_code}' 'http://127.0.0.1:8081/flows?$T'"
down
up mitmweb --no-web-open-browser --set web_password=keepme
expect "line 93: web_password" "^200$" "curl -sS -o /dev/null -w '%{http_code}' 'http://127.0.0.1:8081/flows?token=keepme'"
down

# ---- mitm.it and certificates
up mitmdump --mode $UP --set $AUTH
expect "line 108: mitm.it through mitmproxy" "mitmproxy-ca-cert|Install mitmproxy" "$P http://mitm.it/ | grep -oiE 'mitmproxy-ca-cert[^\"]*|Install mitmproxy[^<]*' | head -5"
show "line 109: download links and platform headings" "$P http://mitm.it/ | grep -oE '<h5[^>]*>[^<]*|href=\"/cert/[a-z0-9]+\"|>[^<]*(Windows|Linux|macOS|iOS|Android|Firefox)[^<]*<' | head -30"
for e in pem p12 cer; do expect "line 109: /cert/$e downloads" "^200 " "$P -o /dev/null -w '%{http_code} %{content_type}' http://mitm.it/cert/$e"; done
expect "line 111: REQUESTS_CA_BUNDLE" "^$PROXY_IP" "REQUESTS_CA_BUNDLE=$CA https_proxy=http://127.0.0.1:8080 python3 -I -c 'import requests;print(requests.get(\"https://api.ipify.org\",timeout=20).text)'"
down
expect "lines 108/158: real mitm.it without mitmproxy" "If you can see this, traffic is not going through mitmproxy" "curl -sS -m 30 -x $HTTP_URL http://mitm.it/"

# ---- block 3: ignore-hosts (pattern retargeted to the echo host)
CMD=$(sub $G/bash-3.txt | sed 's/ *\\$//' | tr '\n' ' ' | sed 's/pinned-api\\\.example\\\.com/api\\.ipify\\.org/; s/^mitmproxy/mitmdump/')
echo "$CMD"; up sh -c "exec $CMD"
expect "line 112: ignored host keeps the origin certificate and still exits via upstream" "^$PROXY_IP$" "curl -sS -m 20 -x http://127.0.0.1:8080 --cacert /certs/ca.crt https://api.ipify.org"
expect "not ignored host is still intercepted" "curl: \(60\)" "curl -sS -m 20 -x http://127.0.0.1:8080 --cacert /certs/ca.crt https://echo.test"
down

# ---- common errors
for a in "" "testuser:nope"; do
  up mitmdump --mode $UP ${a:+--set upstream_auth=$a}
  show "407, https (auth '${a}'), client side" "$P -i --cacert $CA https://api.ipify.org | head -20"
  show "407, plain http (auth '${a}'), client side" "$P -i http://api.ipify.org | head -12"
  expect "line 156: event log text (auth '${a}')" "Upstream proxy .* refused HTTP CONNECT request: 407" "cat $L"
  down
done
up mitmdump --mode $UP --set $AUTH
curl -sS -m 10 -x http://127.0.0.1:8080 --cacert /certs/ca.crt https://api.ipify.org >/dev/null 2>&1; sleep 1
expect "line 157: untrusted CA text" "The client does not trust the proxy's certificate for api\.ipify\.org" "cat $L"
down

# ---- block 4: save, print, replay
rm -f session.mitm; cd /tmp
line() { grep "^$1" $G/bash-4.txt; }
base_conf; echo "upstream_auth: testuser:testpass" >> ~/.mitmproxy/config.yaml
up sh -c "exec $(line 'mitmdump --mode upstream:http://proxy.example.com:8080 -w')"
$P http://api.ipify.org >/dev/null; $P --cacert $CA https://api.ipify.org >/dev/null
down
expect "block 4: record" "^-?[rw-]+ .* session\.mitm" "ls -l session.mitm"
expect "block 4: print (-nr)" "GET http://api\.ipify\.org/" "$(line 'mitmdump -nr')"
show "block 4: replay (-C), 25 s limit (124 = still running)" "timeout 25 $(line 'mitmdump --mode upstream:http://proxy.example.com:8080 -C') >/tmp/rep.log 2>&1; echo rc=\$?; cat /tmp/rep.log"
expect "block 4: replay got responses" "200 OK" "cat /tmp/rep.log"
expect "line 150: saved flow holds the upstream login header" "Proxy-Authorization" "grep -ao 'Proxy-Authorization' session.mitm | head -1"
rm s2.mitm 2>/dev/null; up mitmdump --mode $UP -w s2.mitm
$P --cacert $CA https://api.ipify.org >/dev/null; down
show "line 150: Proxy-Authorization in an HTTPS-only recording" "grep -ac 'Proxy-Authorization' s2.mitm"
# line 148: the header really reaches the next hop
cat > /tmp/cap.py <<'PY'
import socket
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("127.0.0.1", 9999)); s.listen()
c, _ = s.accept(); d = c.recv(4096); open("/tmp/cap", "wb").write(d); c.sendall(b"HTTP/1.1 200 OK\r\nContent-Length: 0\r\n\r\n")
PY
python3 -I /tmp/cap.py & up mitmdump --mode upstream:http://127.0.0.1:9999 --modify-headers '/~q/X-Debug/1'
$P http://api.ipify.org >/dev/null; down
expect "line 148: --modify-headers adds the header" "X-Debug: 1" "cat /tmp/cap"
done_case
