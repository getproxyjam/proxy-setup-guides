# Embedding a proxy in application code (Python requests and undici snippets).
. /cases/lib.sh
trust_ca
G=/code/embedding-proxy-in-application-code
pip list 2>/dev/null | awk '$1=="requests"{print "VERSION requests "$2}'
export APP_PROXY_URL=$HTTP_URL REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
mkdir -p /tmp/w; cd /tmp/w
{ cat $G/python-1.txt; echo 'print(proxy_url("special", "p@ss:w0rd", "proxy.example.com", 8080))'; } > b1.py
expect "block 1: proxy_url helper" "p%40ss%3Aw0rd" "python b1.py"
{ cat $G/python-1.txt; echo 'import requests
p = proxy_url("special", "p@ss:w0rd", "proxy.example.com", 8080)
print(requests.get("https://api.ipify.org", proxies={"https": p}, timeout=15).text)'; } > b1b.py
expect "block 1: helper output authenticates" "$PROXY_IP" "python b1b.py"
{ cat $G/python-2.txt; echo 'print(proxy == os.environ["APP_PROXY_URL"], verify_ssl)'; } > b2.py
expect "block 2" "True True" "python b2.py"
{ cat $G/python-3.txt; echo 'print(r.status_code, r.text)'; } > b3.py
expect "block 3: requests with proxies dict" "200 $PROXY_IP" "python b3.py"
show "requests: wrong password" "APP_PROXY_URL=http://testuser:nope@proxy.example.com:8080 python b3.py 2>&1 | tail -1"
show "requests: wrong port" "APP_PROXY_URL=http://testuser:testpass@proxy.example.com:8081 python b3.py 2>&1 | tail -1"
show "requests: socks url without PySocks" "APP_PROXY_URL=$SOCKS_URL /opt/nosocks/bin/python b3.py 2>&1 | tail -1"
show "requests: socks wrong password" "APP_PROXY_URL=socks5h://testuser:nope@proxy.example.com:1080 python b3.py 2>&1 | tail -1"
expect "requests: socks5h" "200 $PROXY_IP" "APP_PROXY_URL=socks5h://testuser:testpass@proxy.example.com:1080 python b3.py"
done_case
