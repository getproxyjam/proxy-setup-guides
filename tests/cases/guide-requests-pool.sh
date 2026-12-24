# requests pool guide: rotation, cooldown, per-request proxies against the environment, 407 handling.
. /cases/lib.sh
trust_ca
export REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt PROXY_USER=testuser PROXY_PASS=testpass
pip list 2>/dev/null | awk '$1=="requests"||$1=="urllib3"{print "VERSION "$1" "$2}'
echo "VERSION $(python -V)"
G=/code/python-requests-rotating-proxy-pool
mkdir -p /tmp/w; cd /tmp/w
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
ME=$(hostname -i | awk '{print $1}')
export PIP ME GOOD="proxy.example.com:8080
$PIP:8080" PROXY_HOSTS="proxy.example.com:8080
$PIP:8080"
D=http://testuser:testpass@proxy.example.com:8081
cat $G/python-1.txt $G/python-2.txt $G/python-3.txt > guide.py
# target that answers 503, and a fake proxy that reads the request and hangs up
cat > srv.py <<'PY'
import socketserver, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/redir":
            self.send_response(302); self.send_header("Location", "https://api.ipify.org/")
        else:
            self.send_response(503)
        self.send_header("Content-Length", "0"); self.end_headers()
class Drop(socketserver.BaseRequestHandler):
    def handle(self): self.request.recv(65536)
threading.Thread(target=ThreadingHTTPServer(("0.0.0.0", 8000), H).serve_forever, daemon=True).start()
socketserver.ThreadingTCPServer(("0.0.0.0", 9999), Drop).serve_forever()
PY
python srv.py >/dev/null 2>&1 & sleep 1
cat > h.py <<'PY'
import collections, os, sys, time
from guide import *
import guide, requests
time.sleep = lambda s, _t=time.sleep: _t(min(s, 0.01))   # skip the back-off
class Spy(ProxyPool):
    def acquire(self):
        p = super().acquire(); self.got.append(p.split("@")[1]); return p
    def __init__(self, proxies, **kw):
        super().__init__(proxies, **kw); self.got = []
def u(hp, pw="testpass"): return f"http://testuser:{pw}@{hp}"
GOOD = [u(h) for h in os.environ["GOOD"].split()]
DEAD = u("proxy.example.com:8081")
def run(url, proxies, **kw):
    pool = Spy(proxies, **kw)
    try:
        r = fetch(url, pool); out = f"{r.status_code} {r.text}"
    except Exception as e:
        out = f"{type(e).__name__}: {e}"
    return out, pool
PY
py() { printf 'from h import *\n%s\n' "$1" > t.py; echo "python t.py"; }

expect "blocks run as written, one dead entry" "$PROXY_IP" "PROXY_HOSTS='proxy.example.com:8081
proxy.example.com:8080' sh -c '{ cat guide.py; echo \"print(fetch(\\\"https://api.ipify.org\\\", ProxyPool(PROXIES)).text)\"; } > r.py; python r.py'"
expect "pool rotates over both entries" "used 2 entries, all ok True" "$(py '
pool = Spy(GOOD)
ok = all(fetch("https://api.ipify.org", pool).status_code == 200 for _ in range(20))
print("used", len(set(pool.got)), "entries, all ok", ok)')"
expect "dead proxy is cooled down and not picked again" "dead picked 1 time.*cooling.: 1" "$(py '
pool = Spy([DEAD, GOOD[0]])
import random; random.seed(1)
for _ in range(20): fetch("https://api.ipify.org", pool)
print("dead picked", pool.got.count("proxy.example.com:8081"), "time(s)", pool.stats())')"
expect "503 from the target cools the proxy and rotates" "tried 2 distinct" "$(py '
out, pool = run("http://" + os.environ["ME"] + ":8000/", GOOD, cooldown_seconds=0.001)
print(out); pool = Spy(GOOD)
try: fetch("http://" + os.environ["ME"] + ":8000/", pool, max_attempts=2)
except RuntimeError as e: print(e)
print("tried", len(set(pool.got)), "distinct", pool.stats())')"
for scheme in http https; do
  target=https://api.ipify.org; [ $scheme = http ] && target=http://example.com
  expect "407 stops at once, $scheme target" "ProxyAuthError: HTTP 407 from the proxy \| attempts 1 " "$(py "
out, pool = run(\"$target\", [u(\"proxy.example.com:8080\", \"nope\"), u(os.environ['PIP'] + \":8080\", \"nope\")])
print(out, \"| attempts\", len(pool.got), pool.stats())")"
done
E="HTTP_PROXY=$D HTTPS_PROXY=$D http_proxy=$D https_proxy=$D ALL_PROXY=$D"
for target in http://example.com https://api.ipify.org; do
  expect "env (dead) does not override per-request proxies=, $target" "^200 $PROXY_IP" "$E $(py "out, _ = run(\"$target\", GOOD[:1]); print(out)")"
done
expect "env (dead) does not override proxies= across a redirect" "^200 $PROXY_IP" "$E $(py 'out, _ = run("http://" + os.environ["ME"] + ":8000/redir", GOOD[:1]); print(out)')"
expect "NO_PROXY does not override per-request proxies=" "^200 $PROXY_IP" "NO_PROXY=api.ipify.org $(py 'out, _ = run("https://api.ipify.org", GOOD[:1]); print(out)')"
for v in HTTPS_PROXY https_proxy; do
  expect "line 142: $v overrides session.proxies" "ProxyError" "$v=$D python -c 'import requests; s=requests.Session(); s.proxies={\"https\":\"$HTTP_URL\"}; print(s.get(\"https://api.ipify.org\").text)' 2>&1 | tail -1"
done
expect "line 142: HTTP_PROXY overrides session.proxies" "ProxyError" "HTTP_PROXY=$D python -c 'import requests; s=requests.Session(); s.proxies={\"http\":\"$HTTP_URL\"}; print(s.get(\"http://example.com\").text)' 2>&1 | tail -1"

show "every entry dead, cooldown 1s" "$(py 'out, pool = run("https://api.ipify.org", [DEAD], cooldown_seconds=1); print(out[:80], len(pool.got))')"
show "proxy hangs up without answering, http target" "$(py 'out, pool = run("http://example.com", [u(os.environ["ME"] + ":9999"), GOOD[0]]) if False else run("http://example.com", [u(os.environ["ME"] + ":9999")], cooldown_seconds=0.1); print(out[:200], "| attempts", len(pool.got))')"
expect "proxy hangs up without answering, https target: retried" "^RuntimeError: Failed after 4 attempts" "$(py 'out, pool = run("https://api.ipify.org", [u(os.environ["ME"] + ":9999")], cooldown_seconds=0.1); print(out[:200], "| attempts", len(pool.got))')"
expect "407 in the URL path is not taken for a proxy 407" "^RuntimeError: Failed after 4 attempts" "$(py 'out, pool = run("https://api.ipify.org/item/407", [DEAD], cooldown_seconds=0.1); print(out, "| attempts", len(pool.got))')"
show "one Session, two proxy logins (which user squid saw is in the server log)" "python -c 'import requests
s=requests.Session()
for c in (\"testuser:testpass\",\"proxyuser:proxypass\"):
    r=s.get(\"https://api.ipify.org/fq-session-test\", proxies={\"https\":f\"http://{c}@proxy.example.com:8080\"}); print(r.status_code)
print(len(s.get_adapter(\"https://\").proxy_manager), \"separate proxy managers\")'"
done_case
