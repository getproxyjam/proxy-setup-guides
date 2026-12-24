# Proxy behaviour claimed by the Chrome, multi-profile and Firefox guides. Runs in the browser image,
# headless and offline. HTTP/3, extensions and UI labels are not covered: they need the internet or a display.
. /cases/lib.sh
mkdir -p /tmp/g && cd /tmp/g
echo "VERSION $(chromium --version 2>/dev/null | head -1)"
echo "VERSION $(firefox-esr --version)"
export SE_AVOID_STATS=true MOZ_HEADLESS=1

cat > common.py <<'PY'
import socket, socketserver, threading, select

class Socks(socketserver.BaseRequestHandler):
    """SOCKS5 without a login. Prints the address type it was given, then forwards through the HTTP proxy."""
    def handle(s):
        c = s.request
        def read(n):
            b = b""
            while len(b) < n:
                x = c.recv(n - len(b))
                if not x: raise ConnectionError
                b += x
            return b
        read(read(2)[1]); c.sendall(b"\x05\x00")
        atyp = read(4)[3]
        host = read(read(1)[0]).decode() if atyp == 3 else socket.inet_ntoa(read(4)) if atyp == 1 else "ipv6"
        port = int.from_bytes(read(2), "big")
        if host.endswith("echo.test"): print("SOCKS atyp=%d host=%s" % (atyp, host), flush=True)
        u = socket.create_connection(("proxy.example.com", 3129))
        u.sendall(("CONNECT %s:%d HTTP/1.1\r\nHost: %s:%d\r\n\r\n" % (host, port, host, port)).encode())
        head = b""
        while b"\r\n\r\n" not in head: head += u.recv(1)
        c.sendall(b"\x05\x00\x00\x01\0\0\0\0\0\0")
        while True:
            for r in select.select([c, u], [], [], 30)[0] or [None]:
                if r is None: return
                d = r.recv(65536)
                if not d: return
                (u if r is c else c).sendall(d)

def serve(handler, port=0):
    socketserver.ThreadingTCPServer.allow_reuse_address = True
    socketserver.ThreadingTCPServer.daemon_threads = True
    s = socketserver.ThreadingTCPServer(("127.0.0.1", port), handler)
    threading.Thread(target=s.serve_forever, daemon=True).start()
    return s.server_address[1]
PY

# ch.py <url> [chromium flags]: prints "status=.. err=.. body=.."
cat > ch.py <<'PY'
import http.server, os, sys, threading
from playwright.sync_api import sync_playwright
from common import serve, Socks

class Local(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        s.send_response(200); s.send_header("Content-Length", "5"); s.end_headers(); s.wfile.write(b"LOCAL")
    def log_message(s, *a): pass

class Bearer(http.server.BaseHTTPRequestHandler):
    def do_CONNECT(s):
        s.send_response(407); s.send_header("Proxy-Authenticate", 'Bearer realm="x"'); s.send_header("Content-Length", "0"); s.end_headers()
    def log_message(s, *a): pass

for h, p in ((Local, 8000), (Bearer, 9901)):
    threading.Thread(target=http.server.ThreadingHTTPServer(("127.0.0.1", p), h).serve_forever, daemon=True).start()
serve(Socks, 9902)
url, flags = sys.argv[1], sys.argv[2:]
with sync_playwright() as p:
    args = ["--disable-features=HttpsUpgrades,HttpsFirstBalancedModeAutoEnable", "--disable-dev-shm-usage", *flags]
    # Playwright adds its own proxy flags only when asked to, so these are the only ones.
    b = p.chromium.launch(executable_path="/usr/lib/chromium/chromium", args=args, chromium_sandbox=False)
    page = b.new_page()
    try:
        r = page.goto(url, timeout=20000)
        print("status=%d body=%s" % (r.status, page.inner_text("body")[:80].replace("\n", " ")))
    except Exception as e:
        print("err=" + str(e).split("\n")[0])
    b.close()
PY
c() { /opt/py/bin/python ch.py "$@"; }
ME=$(hostname -i | awk '{print $1}')
P=--proxy-server=http://proxy.example.com:3129
IP=http://$ECHO_DIRECT_IP/

expect "chrome: 407 on an authenticated HTTP proxy" "status=407|ERR_INVALID_AUTH_CREDENTIALS" "/opt/py/bin/python ch.py http://echo.test/ --proxy-server=http://proxy.example.com:8080"
expect "chrome: inline credentials make the proxy string unusable" "ERR_NO_SUPPORTED_PROXIES" "/opt/py/bin/python ch.py http://echo.test/ --proxy-server=http://testuser:testpass@proxy.example.com:8080"
expect "chrome: SOCKS5 with a login fails" "ERR_SOCKS_CONNECTION_FAILED" "/opt/py/bin/python ch.py http://echo.test/ --proxy-server=socks5://proxy.example.com:1080"
expect "chrome: SOCKS5 without a login gets the hostname" "SOCKS atyp=3 host=echo.test" "/opt/py/bin/python ch.py http://echo.test/ --proxy-server=socks5://127.0.0.1:9902"
expect "chrome: localhost is direct with an empty bypass list" "status=200 body=LOCAL" "/opt/py/bin/python ch.py http://localhost:8000/ $P"
expect "chrome: <-loopback> sends localhost to the proxy" "status=503" "/opt/py/bin/python ch.py 'http://127.0.0.1:8000/' $P '--proxy-bypass-list=<-loopback>'"
expect "chrome: a private address goes to the proxy" "status=200 body=[0-9.]+$" "/opt/py/bin/python ch.py $IP $P | grep -v 'body=$ME\$'"
expect "chrome: a bypass entry goes direct" "body=$ME$" "/opt/py/bin/python ch.py $IP $P --proxy-bypass-list=$ECHO_DIRECT_IP"
expect "chrome: system (environment) proxy is used" "body=$PROXY_IP" "http_proxy=http://proxy.example.com:3129 XDG_CURRENT_DESKTOP= /opt/py/bin/python ch.py http://echo.test/"
expect "chrome: --no-proxy-server beats the environment proxy" "body=$ME$" "http_proxy=http://proxy.example.com:3129 /opt/py/bin/python ch.py $IP --no-proxy-server"
expect "chrome: scheme map, http" "body=$PROXY_IP" "/opt/py/bin/python ch.py http://echo.test/ '--proxy-server=http=proxy.example.com:3129;https=proxy.example.com:8999'"
expect "chrome: scheme map, https" "ERR_PROXY_CONNECTION_FAILED" "/opt/py/bin/python ch.py https://echo.test/ '--proxy-server=http=proxy.example.com:3129;https=proxy.example.com:8999'"
expect "chrome: closed destination behind CONNECT" "ERR_TUNNEL_CONNECTION_FAILED" "/opt/py/bin/python ch.py https://echo.test:8999/ $P"
expect "chrome: unsupported auth scheme" "ERR_PROXY_AUTH_UNSUPPORTED" "/opt/py/bin/python ch.py https://echo.test/ --proxy-server=http://127.0.0.1:9901"
mkdir -p /etc/chromium/policies/managed
echo '{"ProxySettings":{"ProxyMode":"pac_script","ProxyPacUrl":"http://127.0.0.1:8999/x.pac","ProxyPacMandatory":true}}' > /etc/chromium/policies/managed/t.json
expect "chrome: mandatory PAC that cannot be fetched" "ERR_MANDATORY_PROXY_CONFIGURATION_FAILED" "/opt/py/bin/python ch.py $IP"
rm /etc/chromium/policies/managed/t.json

# ff.py <socks5_remote_dns 0|1> <socks_remote_dns 0|1>
cat > ff.py <<'PY'
import sys
from selenium import webdriver
from common import serve, Socks
port = serve(Socks)
o = webdriver.FirefoxOptions()
o.binary_location = "/usr/bin/firefox-esr"
for k, v in {"network.proxy.type": 1, "network.proxy.socks": "127.0.0.1", "network.proxy.socks_port": port,
             "network.proxy.socks5_remote_dns": sys.argv[1] == "1", "network.proxy.socks_remote_dns": sys.argv[2] == "1",
             "dom.security.https_first": False}.items():
    o.set_preference(k, v)
d = webdriver.Firefox(options=o, service=webdriver.FirefoxService("/usr/local/bin/geckodriver"))
try:
    d.set_page_load_timeout(20); d.get("http://echo.test/")
    print("body=" + d.find_element("tag name", "body").text[:80])
except Exception as e:
    print("err=" + str(e).split("\n")[0][:200])
d.quit()
PY
expect "firefox: SOCKS5 remote DNS follows socks5_remote_dns" "body=[0-9.]+" "/opt/py/bin/python ff.py 1 0"
expect "firefox: socks_remote_dns does not apply to SOCKS5" "err=.*dnsNotFound" "/opt/py/bin/python ff.py 0 1"
done_case
