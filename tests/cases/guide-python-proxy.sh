# Python proxy guide: requests, httpx, aiohttp, urllib, environment handling and error texts.
. /cases/lib.sh
trust_ca; cat /certs/ca.crt >> "$(python -c 'import certifi; print(certifi.where())')"
export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
pip list 2>/dev/null | awk '$1=="requests"||$1=="PySocks"||$1=="httpx"||$1=="socksio"||$1=="aiohttp"||$1=="aiohttp-socks"{print "VERSION "$1" "$2}'
echo "VERSION $(python -V)"
G=/code/python-proxy-configuration-socks-http
mkdir -p /tmp/w; cd /tmp/w
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
ME=$(hostname -i | awk '{print $1}')
PX="^($PROXY_IP|$PIP)$"
P=$HTTP_URL
D=http://testuser:testpass@proxy.example.com:8081
S5=socks5://testuser:testpass@proxy.example.com:1080
T=https://api.ipify.org
echo "$ECHO_DIRECT_IP api.ipify.org" >> /etc/hosts
# harness host and login, IP echo target, print text instead of parsing JSON
s() { sed -e 's/user:pass@/testuser:testpass@/g' -e 's/proxy-host/proxy.example.com/g' -e 's#httpbin.org/ip#api.ipify.org#g' -e 's/r\.json()/r.text/; s/resp\.json()/resp.text()/; s/\.json())/.text)/' "$@"; }
for n in 1 4 5 6 7; do s $G/python-$n.txt > p$n.py; done

expect "bash block 1: environment" "^$PROXY_IP$" "$(sed -e 's/user:pass@/testuser:testpass@/g' -e 's/proxy-host/proxy.example.com/g' -e 's/python3 script.py/python3 -c "import requests; print(requests.get(\\\"https:\/\/api.ipify.org\\\").text)"/' $G/bash-1.txt)"
expect "python block 1: requests proxies=" "^$PROXY_IP$" "PROXY_URL=$P python p1.py"
show "bash block 2: pip install requests[socks]" "pip install --proxy $P 'requests[socks]' 2>&1 | tail -1"
{ echo 'import requests'; s $G/python-2.txt; s $G/python-3.txt; echo 'print(session.get("https://api.ipify.org").text)'; } > p3.py
expect "blocks 2+3: socks5h session" "$PX" "python p3.py"
expect "block 3: trust_env=False ignores a dead env proxy" "$PX" "HTTPS_PROXY=$D https_proxy=$D python p3.py"
sed 's/^session.trust_env = False.*/pass/' p3.py > p3b.py
expect "without trust_env=False env beats session.proxies" "ProxyError" "HTTPS_PROXY=$D python p3b.py 2>&1 | tail -1"
printf 'machine api.ipify.org login a password b\n' > netrc
show "line 88: netrc and REQUESTS_CA_BUNDLE with trust_env False/True" "NETRC=netrc REQUESTS_CA_BUNDLE=/nonexistent python -c '
import requests
for t in (True, False):
    s = requests.Session(); s.trust_env = t
    p = s.prepare_request(requests.Request(\"GET\", \"$T\"))
    env = s.merge_environment_settings(p.url, {}, None, None, None)
    print(\"trust_env\", t, \"netrc auth\", \"Authorization\" in p.headers, \"verify\", env[\"verify\"])'"
expect "python block 4: httpx" "^$PROXY_IP$" "python p4.py"
expect "python block 5: aiohttp" "^$PROXY_IP$" "python p5.py"
expect "python block 6: urllib" "^$PROXY_IP$" "python p6.py"
expect "python block 7: direct vs proxied" "direct: $ME proxied: $PROXY_IP" "python p7.py"

# environment handling per library
get_r="import requests; print(requests.get(\"$T\", timeout=10).text)"
get_h="import httpx; print(httpx.get(\"$T\").text)"
cat > a.py <<PY
import asyncio, aiohttp, sys
async def m():
    kw = {}
    if "proxy" in sys.argv: kw["proxy"] = "$P"
    async with aiohttp.ClientSession(trust_env="trust" in sys.argv) as s:
        async with s.get("$T", **kw) as r: print(await r.text())
asyncio.run(m())
PY
for v in https_proxy HTTPS_PROXY; do
  expect "requests reads $v" "^$PROXY_IP$" "$v=$P python -c '$get_r'"
  expect "httpx reads $v" "^$PROXY_IP$" "$v=$P python -c '$get_h'"
done
expect "aiohttp ignores env by default" "^$ECHO_DIRECT_IP$|^$ME$" "HTTPS_PROXY=$P python a.py"
expect "aiohttp trust_env=True reads env" "^$PROXY_IP$" "HTTPS_PROXY=$P python a.py trust"

# NO_PROXY against an explicit proxy, library by library
expect "requests proxies= ignores NO_PROXY" "^$PROXY_IP$" "NO_PROXY=api.ipify.org PROXY_URL=$P python p1.py"
expect "httpx proxy= ignores NO_PROXY" "^$PROXY_IP$" "NO_PROXY=api.ipify.org python p4.py"
expect "aiohttp proxy= ignores NO_PROXY" "^$PROXY_IP$" "NO_PROXY=api.ipify.org python a.py proxy trust"
expect "urllib ProxyHandler honours no_proxy" "^($ECHO_DIRECT_IP|$ME)$" "no_proxy=api.ipify.org python p6.py"
expect "requests env proxy honours NO_PROXY" "^($ECHO_DIRECT_IP|$ME)$" "HTTPS_PROXY=$P NO_PROXY=api.ipify.org python -c '$get_r'"

# line 101 and 103
h() { printf 'import httpx\nwith httpx.Client(proxy="%s", timeout=10) as c:\n    print(c.get("%s").text)\n' "$1" "$2" > h.py; echo "python h.py 2>&1 | tail -1"; }
expect "httpx socks5:// resolves a name only the proxy knows" "$PX" "$(h $S5 https://echo.test)"
expect "httpx socks5h:// accepted" "$PX" "$(h socks5h://testuser:testpass@proxy.example.com:1080 https://echo.test)"
cat > m.py <<PY
import httpx
with httpx.Client(mounts={"https://": httpx.HTTPTransport(proxy="$P")}, timeout=10) as c:
    print(c.get("$T").text)
    print(c.get("http://api.ipify.org").text)
PY
expect "line 101: mounts= inline snippet proxies https only" "^$PROXY_IP" "python m.py"
expect "mounts= for https only: http still follows HTTP_PROXY" "Error" "HTTP_PROXY=$D python m.py 2>&1 | grep -E '^[0-9.]+$|Error'"
expect "explicit proxy= ignores env" "^$PROXY_IP$" "HTTPS_PROXY=$D ALL_PROXY=$D python p4.py"
expect "custom transport= ignores env" "^$PROXY_IP$" "HTTPS_PROXY=$D python -c 'import httpx; print(httpx.Client(transport=httpx.HTTPTransport(proxy=\"$P\")).get(\"$T\").text)'"

# aiohttp proxy_auth and aiohttp-socks
expect "proxy_auth= still works with a deprecation warning" "DeprecationWarning" "python -W always -c '
import asyncio, aiohttp
async def m():
    async with aiohttp.ClientSession() as s:
        async with s.get(\"$T\", proxy=\"http://proxy.example.com:8080\", proxy_auth=aiohttp.BasicAuth(\"testuser\",\"testpass\")) as r: print(await r.text())
asyncio.run(m())' 2>&1"
expect "aiohttp-socks" "$PX" "python -c '
import asyncio, aiohttp
from aiohttp_socks import ProxyConnector
async def m():
    async with aiohttp.ClientSession(connector=ProxyConnector.from_url(\"$S5\")) as s:
        async with s.get(\"$T\") as r: print(await r.text())
asyncio.run(m())'"

# percent-encoded password in each library
S=http://special:p%40ss%3Aw0rd@proxy.example.com:8080
expect "encoded password: requests" "^$PROXY_IP$" "PROXY_URL=$S python p1.py"
expect "encoded password: urllib" "^$PROXY_IP$" "sed 's#http://testuser:testpass@#http://special:p%40ss%3Aw0rd@#' p6.py | python -"

# error table
expect "requests without SOCKS extra" "Missing dependencies for SOCKS support\." "PROXY_URL=$S5 /opt/nosocks/bin/python p1.py 2>&1 | tail -1"
expect "httpx without socksio" "Using SOCKS proxy, but the 'socksio' package is not installed" "printf '%s' 'import httpx; httpx.Client(proxy=\"$S5\")' | /opt/nosocks/bin/python 2>&1 | tail -3"
expect "httpx: missing scheme" "Unknown scheme for proxy URL" "python -c 'import httpx; httpx.Client(proxy=\"proxy.example.com:8080\")' 2>&1 | tail -1"
expect "httpx: unsupported scheme" "Unknown scheme for proxy URL" "python -c 'import httpx; httpx.Client(proxy=\"socks4://proxy.example.com:1080\")' 2>&1 | tail -1"
show "httpx: host:port with login and no scheme" "python -c 'import httpx; httpx.Client(proxy=\"testuser:testpass@proxy.example.com:8080\")' 2>&1 | tail -1"
expect "aiohttp proxy_headers, no deprecation warning" "^$PROXY_IP$" "python -W error::DeprecationWarning -c '
import asyncio, aiohttp
async def m():
    h = {\"Proxy-Authorization\": aiohttp.encode_basic_auth(\"testuser\",\"testpass\")}
    async with aiohttp.ClientSession() as s:
        async with s.get(\"$T\", proxy=\"http://proxy.example.com:8080\", proxy_headers=h) as r: print(await r.text())
asyncio.run(m())' 2>&1"
done_case
