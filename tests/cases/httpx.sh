# httpx guide: code blocks run as written (fragments get a small preamble).
. /cases/lib.sh
trust_ca; cat /certs/ca.crt >> "$(python -c "import certifi; print(certifi.where())")"
G=/code/httpx-proxy-configuration
W=/tmp/w; mkdir -p $W; cd $W
pip list 2>/dev/null | awk '$1=="httpx"||$1=="socksio"{print "VERSION "$1" "$2}'
echo "VERSION $(python -V)"
pre='import os, httpx
proxy_url = "http://testuser:testpass@proxy.example.com:8080"'

expect "block 1: sync client" "'ip': '$PROXY_IP'" "python $G/python-1.txt"
# localhost must go direct, so give it something to reach.
python -m http.server 8000 >/dev/null 2>&1 & sleep 1
expect "block 2: mounts" "via ok" "python $G/python-2.txt && echo via ok"
{ echo "$pre"; cat $G/python-3.txt; echo 'print(client.get("https://api.ipify.org").text)'; } > b3.py
expect "block 3: trust_env=False" "$PROXY_IP" "python b3.py"
{ echo 'import httpx'; sed 's/user:pass@/testuser:testpass@/' $G/python-4.txt; echo 'print(client.get("https://api.ipify.org").text)'; } > b4.py
expect "block 4: socks5 client" "$PROXY_IP" "python b4.py"
{ echo "$pre"; cat $G/python-5.txt; } > b5.py
expect "block 5: async client" "\['$PROXY_IP', '$PROXY_IP', '$PROXY_IP'\]" "python b5.py"
# Block 6 compares a direct request with a proxied one, so api.ipify.org needs a direct route here.
cp /etc/hosts /tmp/hosts; echo "$ECHO_DIRECT_IP api.ipify.org" >> /etc/hosts
{ echo "$pre"; cat $G/python-6.txt; } > b6.py
expect "block 6: verify exit ip" "$PROXY_IP True" "python b6.py"
cat /tmp/hosts > /etc/hosts

p() { printf 'import httpx\nwith httpx.Client(proxy="%s", timeout=8) as c:\n    print(c.get("%s").text)\n' "$1" "$2" > e.py; }
T=https://api.ipify.org
p http://testuser:nope@proxy.example.com:8080 $T; show "wrong password, https" "python e.py 2>&1 | tail -1"
p http://testuser:nope@proxy.example.com:8080 http://example.com; show "wrong password, plain http (status only)" "sed 's/.text)/.status_code)/' e.py | python -"
p http://testuser:testpass@proxy.example.com:8081 $T; show "wrong port" "python e.py 2>&1 | tail -1"
p https://testuser:testpass@proxy.example.com:8080 $T; show "wrong scheme: https proxy url" "python e.py 2>&1 | tail -1"
p http://testuser:testpass@proxy.example.com:1080 $T; show "wrong scheme: http url, socks port" "python e.py 2>&1 | tail -1"
p socks5://testuser:testpass@proxy.example.com:8080 $T; show "wrong scheme: socks url, http port" "python e.py 2>&1 | tail -1"
p socks5://testuser:nope@proxy.example.com:1080 $T; show "socks wrong password" "python e.py 2>&1 | tail -1"
p socks5://testuser:testpass@proxy.example.com:8081 $T; show "socks wrong port" "python e.py 2>&1 | tail -1"
p socks5://testuser:testpass@proxy.example.com:1080 https://echo.test; show "socks5:// with a name only the proxy knows" "python e.py 2>&1 | tail -1"
p socks5h://testuser:testpass@proxy.example.com:1080 https://echo.test; show "socks5h:// with a name only the proxy knows" "python e.py 2>&1 | tail -1"
p socks5://testuser:testpass@proxy.example.com:1080 $T; show "socks without socksio" "/opt/nosocks/bin/python e.py 2>&1 | tail -1"
show "proxies= keyword" "python -c 'import httpx; httpx.Client(proxies=\"http://x\")' 2>&1 | tail -1"
show "password with @ and :, not encoded" "python -c 'import httpx; print(httpx.get(\"$T\", proxy=\"http://special:p@ss:w0rd@proxy.example.com:8080\").text)' 2>&1 | tail -1"
expect "password with @ and :, percent-encoded" "$PROXY_IP" "python -c 'import httpx; print(httpx.get(\"$T\", proxy=\"http://special:p%40ss%3Aw0rd@proxy.example.com:8080\").text)'"
expect "HTTPS_PROXY is read" "$PROXY_IP" "HTTPS_PROXY=$HTTP_URL python -c 'import httpx; print(httpx.get(\"$T\").text)'"
show "HTTPS_PROXY with trust_env=False" "HTTPS_PROXY=$HTTP_URL python -c 'import httpx; print(httpx.get(\"$T\", trust_env=False).text)' 2>&1 | tail -1"
show "password with / and #, not encoded" "python -c 'import httpx; httpx.Client(proxy=\"http://u:pa/ss#1@proxy.example.com:8080\")' 2>&1 | tail -1"
done_case
