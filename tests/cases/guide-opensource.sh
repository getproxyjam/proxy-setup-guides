# Open-source scraper guide: the requests blocks (python image).
. /cases/lib.sh
trust_ca; export REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
pip list 2>/dev/null | awk '$1=="requests"{print "VERSION "$1" "$2}'
G=/code/open-source-scraper-proxy-workflow
mkdir -p /tmp/w; cd /tmp/w
{ cat $G/python-1.txt $G/python-2.txt $G/python-4.txt; cat <<'PY'
ps = load_proxies()
for p in ps:
    print(p["label"], p["host"], fetch("https://api.ipify.org", p["url"]).text, verify_endpoint(p["url"]))
PY
} > a.py
expect "load_proxies, fetch, verify_endpoint" "proxy.example.com:8080 proxy.example.com $PROXY_IP $PROXY_IP" "PROXY_USER=testuser PROXY_PASS=testpass PROXY_ENDPOINTS='proxy.example.com:8080

' python a.py"
expect "password with @ and : is escaped" "$PROXY_IP $PROXY_IP" "PROXY_USER=special PROXY_PASS='p@ss:w0rd' PROXY_ENDPOINTS=proxy.example.com:8080 python a.py"
done_case
