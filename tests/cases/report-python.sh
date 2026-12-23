# requests guides (another section): results are reported, the guides are not edited from here.
. /cases/lib.sh
trust_ca; cat /certs/ca.crt >> "$(python -c 'import certifi; print(certifi.where())')"
export REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt PROXY_URL=$HTTP_URL
G=/code/python-proxy-configuration-socks-http
mkdir -p /tmp/w; cd /tmp/w
pip list 2>/dev/null | awk '$1=="requests"||$1=="PySocks"{print "VERSION "$1" "$2}'
s() { sed -e 's/proxy-host/proxy.example.com/g' -e 's#httpbin.org/ip#api.ipify.org#g' -e 's/r\.json()/r.text/; s/resp\.json()/resp.text()/; s/\.json())/.text)/' "$@"; }
for n in 1 4 5 6 7; do s $G/python-$n.txt > p$n.py; done
expect "block 1: requests proxies" "$PROXY_IP" "python p1.py"
{ echo 'import requests'; s $G/python-2.txt; s $G/python-3.txt; echo 'print(session.get("https://api.ipify.org").text)'; } > p3.py
expect "blocks 2 and 3: socks5h session" "$PROXY_IP" "python p3.py"
expect "block 4: httpx" "$PROXY_IP" "python p4.py"
expect "block 5: aiohttp" "$PROXY_IP" "python p5.py"
expect "block 6: urllib" "$PROXY_IP" "python p6.py"
show "block 7: direct vs proxied (no direct route here)" "python p7.py 2>&1 | tail -1"
R=/code/python-requests-rotating-proxy-pool
export PROXY_HOSTS="proxy.example.com:8081
proxy.example.com:8080"
{ cat $R/python-1.txt $R/python-2.txt $R/python-3.txt; echo 'pool = ProxyPool(PROXIES)
print(fetch("https://api.ipify.org", pool).text, pool.stats())'; } > r.py
expect "rotating pool with one dead entry" "$PROXY_IP" "python r.py"
show "rotating pool, every entry dead" "PROXY_HOSTS=proxy.example.com:8081 python r.py 2>&1 | tail -1"
done_case
