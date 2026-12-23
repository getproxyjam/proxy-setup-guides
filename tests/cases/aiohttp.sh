# aiohttp guide.
. /cases/lib.sh
trust_ca; export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
G=/code/aiohttp-proxy-configuration
W=/tmp/w; mkdir -p $W; cd $W
pip list 2>/dev/null | awk '$1=="aiohttp"||$1=="aiohttp-socks"||$1=="python-socks"{print "VERSION "$1" "$2}'
wrap() { python - "$@" <<'PY'
import sys, textwrap
head, body, out, tail = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
code = open(body).read()
# module-level lines (imports, assignments) stay at the top, async code goes into a function
lines = code.splitlines(True)
i = next(i for i, l in enumerate(lines) if l.startswith("async "))
open(out, "w").write(head + "\n" + "".join(lines[:i]) + "async def _m():\n" + textwrap.indent("".join(lines[i:]) + tail + "\n", "    ") + "asyncio.run(_m())\n")
PY
}
HEAD='import asyncio, os, aiohttp
from aiohttp import encode_basic_auth
PROXY = "http://proxy.example.com:8080"
headers = {"Proxy-Authorization": encode_basic_auth("testuser", "testpass")}'

expect "block 1: per-request proxy + header" "'ip': '$PROXY_IP'" "python $G/python-1.txt"
wrap "$HEAD" $G/python-2.txt b2.py ""
# example.com answers with the caller address
sed -i 's/print(resp.status)/print(resp.status, await resp.text())/' b2.py
expect "block 2: session default proxy" "200 $PROXY_IP" "python b2.py"
{ echo "$HEAD"; echo 'async def _m():'; sed 's/^    \.\.\./    print(await (await session.get("https:\/\/api.ipify.org")).text())/' $G/python-3.txt | sed 's/^/    /'; echo 'asyncio.run(_m())'; } > b3.py
expect "block 3: trust_env" "$PROXY_IP" "HTTPS_PROXY=$HTTP_URL python b3.py"
expect "block 4: aiohttp-socks, as written (must print an address)" "$PROXY_IP" "python $G/python-4.txt"
{ echo "$HEAD"; echo 'async def _m():'; sed 's/^    \.\.\./    r = await session.get("https:\/\/api.ipify.org", proxy=PROXY, proxy_headers=headers); print(await r.text())/' $G/python-5.txt | sed 's/^/    /'; echo 'asyncio.run(_m())'; } > b5.py
expect "block 5: ClientTimeout" "$PROXY_IP" "python b5.py"
{ echo "$HEAD"; cat $G/python-6.txt; printf 'async def _m():\n    async with aiohttp.ClientSession() as s:\n        print(await exit_ip(s, proxy=PROXY, proxy_headers=headers))\nasyncio.run(_m())\n'; } > b6.py
expect "block 6: exit_ip" "$PROXY_IP" "python b6.py"

e() { # <proxy url> <user> <pass> [target]
  cat > e.py <<PY
import asyncio, aiohttp
from aiohttp import encode_basic_auth
async def main():
    async with aiohttp.ClientSession(timeout=aiohttp.ClientTimeout(total=8)) as s:
        async with s.get("${4:-https://api.ipify.org}", proxy="$1", proxy_headers={"Proxy-Authorization": encode_basic_auth("$2", "$3")}) as r:
            print(r.status, await r.text())
asyncio.run(main())
PY
}
s() { # <socks url>
  cat > e.py <<PY
import asyncio, aiohttp
from aiohttp_socks import ProxyConnector
async def main():
    async with aiohttp.ClientSession(connector=ProxyConnector.from_url("$1"), timeout=aiohttp.ClientTimeout(total=8)) as s:
        async with s.get("${2:-https://api.ipify.org}") as r:
            print(await r.text())
asyncio.run(main())
PY
}
e http://proxy.example.com:8080 testuser nope; show "wrong password, https" "python e.py 2>&1 | tail -1"
e http://proxy.example.com:8080 testuser nope http://example.com; show "wrong password, plain http (status only)" "sed 's/r.status, await r.text()/r.status/' e.py | python -"
e http://proxy.example.com:8081 testuser testpass; show "wrong port" "python e.py 2>&1 | tail -1"
e https://proxy.example.com:8080 testuser testpass; show "wrong scheme: https proxy url" "python e.py 2>&1 | tail -1"
e http://proxy.example.com:1080 testuser testpass; show "wrong scheme: http url, socks port" "python e.py 2>&1 | tail -1"
e socks5://proxy.example.com:1080 testuser testpass; show "socks url passed to proxy=" "python e.py 2>&1 | tail -1"
s socks5://testuser:nope@proxy.example.com:1080; show "socks wrong password" "python e.py 2>&1 | tail -1"
s socks5://testuser:testpass@proxy.example.com:8081; show "socks wrong port" "python e.py 2>&1 | tail -1"
s socks5://testuser:testpass@proxy.example.com:8080; show "socks url, http port" "python e.py 2>&1 | tail -1"
s socks5://testuser:testpass@proxy.example.com:1080 https://echo.test; show "socks5:// name known only to the proxy" "python e.py 2>&1 | tail -1"
show "proxy_auth deprecation" "python -W always -c '
import asyncio, aiohttp
async def m():
    async with aiohttp.ClientSession() as s:
        async with s.get(\"https://api.ipify.org\", proxy=\"http://proxy.example.com:8080\", proxy_auth=aiohttp.BasicAuth(\"testuser\",\"testpass\")) as r: print(await r.text())
asyncio.run(m())' 2>&1"
show "proxy_headers on the session constructor" "python -c '
import asyncio, aiohttp
async def m():
    async with aiohttp.ClientSession(proxy=\"http://proxy.example.com:8080\", proxy_headers={}) as s: print(\"accepted\")
asyncio.run(m())' 2>&1 | tail -3"
show "environment ignored without trust_env" "HTTPS_PROXY=$HTTP_URL python -c '
import asyncio, aiohttp
async def m():
    async with aiohttp.ClientSession() as s:
        async with s.get(\"https://api.ipify.org\") as r: print(await r.text())
asyncio.run(m())' 2>&1 | tail -1"
done_case
