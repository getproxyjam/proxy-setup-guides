# Scrapy guide: the middleware in a real project, priority 610 against 400, credentials, SOCKS5.
. /cases/lib.sh
trust_ca; export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
pip install -q --proxy "$HTTP_URL" "$([ "$LATEST" = 1 ] && echo scrapy || echo scrapy==2.20.0)" 2>&1 | tail -2
echo "VERSION $(scrapy version) ($(python -V), Twisted $(python -c 'import twisted; print(twisted.__version__)'))"
G=/code/scrapy-rotating-proxy-downloader-middleware
W=/tmp/w; mkdir -p $W; cd $W
scrapy startproject myproject >/dev/null; cd myproject
cp $G/python-2.txt myproject/middlewares.py
cp myproject/settings.py /tmp/settings.base
{ cat /tmp/settings.base; cat $G/python-3.txt; } > myproject/settings.py
cp myproject/settings.py /tmp/settings.610
cp $G/python-5.txt myproject/spiders/ipcheck.py
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
ME=$(hostname -i | awk '{print $1}')
export PIP ME
A=http://testuser:testpass@proxy.example.com:8080
B=http://testuser:testpass@$PIP:8080
C=http://testuser:testpass@proxy.example.com:3129
D=http://testuser:testpass@proxy.example.com:8081
B64=$(printf testuser:testpass | base64)

cat > /tmp/srv.py <<'PY'
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(int(self.path.split("/")[1]) if self.path[1:4].isdigit() else 404)
        self.send_header("Content-Length", "0"); self.end_headers()
ThreadingHTTPServer(("0.0.0.0", 8000), H).serve_forever()
PY
python /tmp/srv.py >/dev/null 2>&1 & sleep 1
cat > myproject/spiders/one.py <<'PY'
import scrapy

class OneSpider(scrapy.Spider):
    name = "one"

    async def start(self):
        yield scrapy.Request(self.url, callback=self.parse, errback=self.err, dont_filter=True,
                             meta={"handle_httpstatus_all": False})

    def parse(self, response):
        self.logger.info("RESULT %s %s via %s", response.status, response.text[:40], response.meta.get("proxy_label"))

    def err(self, failure):
        self.logger.info("RESULT error %s", failure.value)
PY
crawl() { # <log> <proxy list> <url> [extra args]
  _l=$1; _p=$2; _u=$3; shift 3
  PROXY_LIST="$_p" timeout 80 scrapy crawl one -a "url=$_u" -s ROBOTSTXT_OBEY=False "$@" > $_l 2>&1
}

PROXY_LIST="$A
$B" timeout 80 scrapy crawl ipcheck -s ROBOTSTXT_OBEY=False > ip.log 2>&1
expect "ipcheck: four requests run, not deduplicated" "^4$" "grep -c 'Exit IP: $PROXY_IP' ip.log"
expect "ipcheck: both entries used" "^2$" "grep -o '(proxy [^)]*)' ip.log | sort -u | wc -l"
expect "ipcheck: proxies loaded" "Loaded 2 proxies" "cat ip.log"
expect "no deprecation warning about the middleware" "^0$" "grep -c 'spider argument' ip.log; true"

for code in 503 429; do
  crawl s610.log "$A
$B
$C" http://$ME:8000/$code
  expect "610, HTTP $code: every attempt cools a proxy" "^3$" "grep -c 'Cooling down .* after HTTP $code' s610.log"
  expect "610, HTTP $code: three different proxies" "^3$" "grep -o 'Cooling down [^ ]*' s610.log | sort -u | wc -l"
  { cat /tmp/settings.base; sed 's/: 610,/: 400,/' $G/python-3.txt; } > myproject/settings.py
  crawl s400.log "$A
$B
$C" http://$ME:8000/$code
  show "400, HTTP $code: cooldown lines and retries" "grep -E 'Cooling down|Retrying|Gave up|retry/count' s400.log | cut -c1-200"
  expect "400, HTTP $code: only the final response cools a proxy" "^1$" "grep -c 'Cooling down' s400.log"
  cp /tmp/settings.610 myproject/settings.py
done

crawl e610.log "$D
$A" https://api.ipify.org
expect "610, dead proxy: cooled once" "^1$" "grep -c 'Proxy proxy.example.com:8081 failed' e610.log"
expect "610, dead proxy: retry takes the other one" "RESULT 200 $PROXY_IP via proxy.example.com:8080" "cat e610.log"
{ cat /tmp/settings.base; sed 's/: 610,/: 400,/' $G/python-3.txt; } > myproject/settings.py
crawl e400.log "$D
$A" https://api.ipify.org
expect "400, dead proxy followed by a good one: never cooled" "^0$" "grep -c 'Proxy .* failed' e400.log; true"
expect "400, dead proxy followed by a good one: the crawl succeeded" "RESULT 200 $PROXY_IP" "cat e400.log"
crawl f400.log "$D" https://api.ipify.org
show "400, only dead proxies: cooldown lines" "grep -E ' failed: |Retrying|Gave up|RESULT' f400.log | cut -c1-200"
cp /tmp/settings.610 myproject/settings.py

crawl auth.log "http://testuser:nope@proxy.example.com:8080
http://special:p%40ss%3Aw0rd@$PIP:8080" https://api.ipify.org
expect "credentials follow the new proxy after a retry" "RESULT 200 $PROXY_IP via $PIP:8080" "cat auth.log"
show "407 on the first proxy" "grep -E ' failed: |RESULT' auth.log | cut -c1-200"
crawl auth2.log "http://testuser:nope@proxy.example.com:8080
$B" http://example.com
show "wrong password on an http:// target (407 response)" "grep -E 'Crawled|Ignoring|RESULT|Cooling|failed' auth2.log | cut -c1-200"

cat > t.py <<PY
import scrapy
from scrapy.crawler import CrawlerProcess
class S(scrapy.Spider):
    name = "s"
    async def start(self):
        url = "https://api.ipify.org"
$(sed 's/^/        /; s/user:pass@proxy-host/testuser:testpass@proxy.example.com/' $G/python-1.txt)
    def parse(self, response):
        print("RESULT", response.text)
p = CrawlerProcess({"LOG_LEVEL": "ERROR"}); p.crawl(S); p.start()
PY
expect "block 1: meta proxy" "RESULT $PROXY_IP" "python t.py"
expect "block 4: pick_weighted" "^b$" "{ cat $G/python-4.txt; echo 'print(pick_weighted([\"a\",\"b\"],[0,1]))'; } | python -"

expect "no password in any HTTP-proxy log" "^clean$" "grep -lE 'testpass|nope@|p%40ss|p@ss|$B64|$(printf 'special:p@ss:w0rd' | base64)' *.log || echo clean"

# SOCKS5 with the default handler
S5=socks5://testuser:testpass@proxy.example.com:1080
for u in http://example.com https://api.ipify.org; do
  crawl d.log "$S5" $u -s RETRY_ENABLED=False
  show "default handler, socks5:// proxy, $u" "grep -E 'RESULT|Error|failed:' d.log | cut -c1-250 | head -5"
done
# the guide's extra and settings block, as written
eval "$(sed "s#pip install#pip install -q --proxy $HTTP_URL#" $G/bash-1.txt)" 2>&1 | tail -1
cat $G/python-6.txt >> myproject/settings.py
pip list 2>/dev/null | awk '$1=="httpx2"||$1=="socksio"{print "VERSION "$1" "$2}'
for s in socks5 socks5h; do
  for u in https://api.ipify.org https://echo.test http://echo.test; do
    crawl h.log "$s://testuser:testpass@proxy.example.com:1080" $u -s RETRY_ENABLED=False
    expect "httpx handler, $s:// with login, $u" "RESULT 200 ($PROXY_IP|$PIP) " "grep -E 'RESULT|Error' h.log | cut -c1-250 | head -5"
  done
done
crawl h.log "socks5://special:p%40ss%3Aw0rd@proxy.example.com:1080" https://api.ipify.org -s RETRY_ENABLED=False
expect "httpx handler, percent-encoded password" "RESULT 200" "grep -E 'RESULT|Error' h.log | cut -c1-250 | head -5"
crawl h.log "socks5://testuser:nope@proxy.example.com:1080" https://api.ipify.org
expect "httpx handler, wrong password fails" "RESULT error" "grep -E 'RESULT| failed: ' h.log | cut -c1-250 | head -5"
crawl h.log "$A" https://api.ipify.org
expect "httpx handler still works with an HTTP proxy" "RESULT 200 $PROXY_IP" "grep -E 'RESULT|Error' h.log | cut -c1-250 | head -5"
crawl h503.log "socks5://testuser:testpass@proxy.example.com:1080" http://$ME:8000/503
show "httpx handler, warnings and cooldown" "grep -Ei 'cooling|experimental|deprecat|warn' h503.log | cut -c1-200 | head"
# at DEBUG the SOCKS library logs the login; the guide's last line stops it
{ cat /tmp/settings.610; grep -v 'getLogger' $G/python-6.txt; } > myproject/settings.py
crawl leak.log "$S5" https://api.ipify.org
expect "httpx handler, SOCKS, DEBUG log contains the password without the logger line" "testpass" "grep 'auth=' leak.log | cut -c1-300"
{ cat /tmp/settings.610 $G/python-6.txt; } > myproject/settings.py
crawl quiet.log "$S5" https://api.ipify.org
expect "with the httpcore2.socks logger at INFO: request works" "RESULT 200" "cat quiet.log"
expect "with the httpcore2.socks logger at INFO: no password" "^clean$" "grep -qE 'testpass|$B64' quiet.log && echo LEAK || echo clean"
done_case
