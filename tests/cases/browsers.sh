# Playwright, Puppeteer, Selenium and Playwright MCP guides.
. /cases/lib.sh
trust_ca
mkdir -p $HOME/.pki/nssdb /usr/lib/firefox-esr/distribution /usr/share/firefox-esr/distribution
certutil -d sql:$HOME/.pki/nssdb -N --empty-password 2>/dev/null; certutil -d sql:$HOME/.pki/nssdb -A -t C,, -n pst -i /certs/ca.crt
printf '{"policies":{"Certificates":{"Install":["/certs/ca.crt"]}}}' | tee /usr/lib/firefox-esr/distribution/policies.json > /usr/share/firefox-esr/distribution/policies.json
rm -rf /tmp/a; cp -r /app /tmp/a; cd /tmp/a
echo "VERSION playwright (node) $(node -p 'require("./node_modules/playwright/package.json").version'), puppeteer $(node -p 'require("./node_modules/puppeteer/package.json").version')"
/opt/py/bin/pip list 2>/dev/null | awk '$1=="selenium"||$1=="playwright"{print "VERSION "$1" (python) "$2}'
echo "VERSION $(chromium --version 2>/dev/null | head -1)"
echo "VERSION $(firefox-esr --version), $(geckodriver --version | head -1)"
echo "VERSION $(/opt/py/bin/python -V) (selenium cases)"
# container-only settings: root needs --no-sandbox, there is no display
export MOZ_HEADLESS=1 SE_AVOID_STATS=true
echo 'export CHROMIUM_FLAGS="$CHROMIUM_FLAGS --no-sandbox --headless=new"' > /etc/chromium.d/zz-test
printf '#!/bin/sh\nexec /usr/bin/chromium "$@"\n' > /tmp/chrome; chmod +x /tmp/chrome
export PUPPETEER_EXECUTABLE_PATH=/tmp/chrome PROXY_USER=testuser PROXY_PASS=testpass
# the guides use port 3128 or 8080 with user/pass; the harness proxy listens on 8080
p8080() { sed -e 's/:3128/:8080/g'; }

G=/code/playwright-browser-proxy-setup
p8080 < $G/js-1.txt > b1.mjs; expect "playwright js: launch proxy" "$PROXY_IP" "node b1.mjs"
p8080 < $G/python-1.txt > b1.py; expect "playwright python: launch proxy" "$PROXY_IP" "/opt/py/bin/python b1.py"
{ echo 'import { chromium } from "playwright";'; p8080 < $G/js-2.txt; echo 'await browser.close();'; } > b2.mjs; expect "playwright js: context proxy with bypass" "$PROXY_IP" "node b2.mjs"
e() { sed -e "s/:3128/:$1/" -e "s/password: \"pass\"/password: \"$2\"/" $G/js-1.txt > e.mjs; }
e 8080 nope; show "playwright wrong password, https" "node e.mjs 2>&1 | grep -E 'Error|Timeout|net::' | grep -v reject | head -6"
e 8081 pass; show "playwright wrong port" "node e.mjs 2>&1 | grep -E 'Error|net::' | grep -v reject | head -6"
sed -e 's#http://proxy.example.com:3128#socks5://proxy.example.com:1080#' $G/js-1.txt > e.mjs; show "playwright socks5 with a login" "node e.mjs 2>&1 | grep -E 'Error|launch|net::|$PROXY_IP' | grep -v reject | head -6"

sed -e 's/:3128/:8080/' -e 's#https://api.ipify.org#http://example.com#' -e 's/password: "pass"/password: "nope"/' -e 's#^console.log(await page.textContent("body"));#const r = await page.reload(); console.log("status", r.status());#' $G/js-1.txt > h.mjs; show "playwright wrong password, plain http" "node h.mjs 2>&1 | grep -E 'status|Error|net::' | grep -v reject | head -4"
G=/code/puppeteer-proxy-configuration
show "puppeteer block 1 as written (proxy wants a login)" "cp $G/js-1.txt p1.mjs; node p1.mjs 2>&1 | grep -E 'Error|net::|[0-9]+\.[0-9]+' | grep -v reject | head -6"
{ sed '/^const page/,$d' $G/js-1.txt; sed 's#https://example.com/#https://api.ipify.org#' $G/js-3.txt; echo 'console.log(await page.$eval("body", (el) => el.textContent)); await browser.close();'; } > p3.mjs
expect "puppeteer block 3: page.authenticate" "$PROXY_IP" "node p3.mjs"
{ echo 'import puppeteer from "puppeteer";'; echo 'const browser = await puppeteer.launch({'; cat $G/js-2.txt; echo '}); const page = await browser.newPage(); await page.authenticate({username:"testuser",password:"testpass"}); await page.goto("https://api.ipify.org"); console.log(await page.$eval("body", (el) => el.textContent)); await browser.close();'; } > p2.mjs
expect "puppeteer block 2: bypass list" "$PROXY_IP" "node p2.mjs"
show "puppeteer wrong password" "PROXY_PASS=nope node p3.mjs 2>&1 | grep -E 'Error|net::' | grep -v reject | head -6"
sed 's/:8080/:8081/' p3.mjs > e.mjs; show "puppeteer wrong port" "node e.mjs 2>&1 | grep -E 'Error|net::' | grep -v reject | head -6"
sed 's#http://proxy.example.com:8080#socks5://proxy.example.com:1080#' p3.mjs > e.mjs; show "puppeteer socks5 with a login" "node e.mjs 2>&1 | grep -E 'Error|net::|$PROXY_IP' | grep -v reject | head -6"

cat > pc.mjs <<'JS'
import puppeteer from "puppeteer";
const browser = await puppeteer.launch();
const context = await browser.createBrowserContext({ proxyServer: "http://proxy.example.com:8080" });
const page = await context.newPage();
await page.authenticate({ username: "testuser", password: "testpass" });
await page.goto("https://api.ipify.org");
console.log(await page.$eval("body", (el) => el.textContent));
await browser.close();
JS
expect "puppeteer per-context proxyServer" "$PROXY_IP" "node pc.mjs"

show "puppeteer as root without the no-sandbox wrapper" "PUPPETEER_EXECUTABLE_PATH= CHROMIUM_FLAGS= node -e 'require(\"puppeteer\").launch({executablePath:\"/usr/lib/chromium/chromium\"}).catch(e=>console.log(e.message))' 2>&1 | grep -o 'Running as root[^.]*\\.' | head -1"
G=/code/selenium-proxy-authentication
cp $G/python-1.txt s1.py; show "selenium chrome block 1 as written (proxy wants a login)" '/opt/py/bin/python s1.py >/tmp/out 2>&1; echo "exit=$? output=[$(head -c 300 /tmp/out)]"'
sed 's/:8080/:8081/' s1.py > s2.py; show "selenium chrome wrong port" "/opt/py/bin/python s2.py 2>&1 | grep -E 'Error|net::' | grep -v reject | head -6"
sed 's#^driver = webdriver.Chrome#options.add_argument("--proxy-bypass-list=localhost;127.0.0.1;*.internal.example")\ndriver = webdriver.Chrome#' s1.py > s3.py; show "selenium chrome bypass-list line" "/opt/py/bin/python s3.py 2>&1 | grep -E 'Error|Message|net::|[0-9]+[.][0-9]+[.]' | head -4"
{ cat $G/python-3.txt; printf 'try:\n    driver.set_page_load_timeout(20)\n    driver.get("https://api.ipify.org")\n    print(driver.find_element("tag name", "body").text)\nfinally:\n    driver.quit()\n'; } > f1.py
show "selenium firefox block 3 (proxy wants a login)" "/opt/py/bin/python f1.py 2>&1 | grep -E 'Error|Exception|Message|[0-9]+\.[0-9]+\.' | head -4"

sed 's#http://proxy.example.com:8080#http://testuser:testpass@proxy.example.com:8080#' s1.py > su.py; show "selenium chrome: credentials inside --proxy-server" '/opt/py/bin/python su.py >/tmp/out 2>/tmp/err; echo "exit=$? body=[$(head -c 100 /tmp/out)]"; grep -m3 -E "net::|Message" /tmp/err'
# the same selenium blocks against the port that needs no login (stands in for IP allowlisting)
sed 's/:8080/:3129/' s1.py > n1.py; expect "selenium chrome block 1, no-login proxy" "$PROXY_IP" "/opt/py/bin/python n1.py"
sed 's/:8080/:3129/' s3.py > n3.py; expect "selenium chrome bypass list, no-login proxy" "$PROXY_IP" "/opt/py/bin/python n3.py"
sed 's/8080/3129/' f1.py > nf.py; expect "selenium firefox block 3, no-login proxy" "$PROXY_IP" "/opt/py/bin/python nf.py"

# Playwright MCP: the guide's JSON entry, driven over stdio
rm -rf /tmp/m; cp -r /mcp /tmp/m; cd /tmp/m
echo "VERSION @playwright/mcp $(node -p 'require("./node_modules/@playwright/mcp/package.json").version')"
cat > mcp.py <<'PY'
import json, re, subprocess, sys
cfg = json.load(open("/code/playwright-mcp-claude-code-proxy/json-1.txt"))["mcpServers"]["playwright"]["args"][1:]
if len(sys.argv) > 1: cfg = [a.replace("user:pass@", sys.argv[1]) for a in cfg]
p = subprocess.Popen(["node", "node_modules/@playwright/mcp/cli.js", "--headless", "--no-sandbox", "--isolated", "--browser", "chromium", *cfg], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
def send(o): p.stdin.write(json.dumps(o) + "\n"); p.stdin.flush()
send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "t", "version": "1"}}}); p.stdout.readline()
send({"jsonrpc": "2.0", "method": "notifications/initialized"})
send({"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": "browser_navigate", "arguments": {"url": "https://api.ipify.org"}}})
print(p.stdout.readline()[:600])
send({"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {"name": "browser_snapshot", "arguments": {}}})
print(p.stdout.readline()[:600])
p.kill()
PY
expect "playwright mcp: JSON block with user:pass in --proxy-server" "Ran Playwright code" "python3 mcp.py 2>&1"
show "playwright mcp: wrong password" "timeout 80 python3 mcp.py 'user:nope@' 2>&1 | cut -c1-300"
expect "playwright mcp: PLAYWRIGHT_MCP_PROXY_SERVER variable" "Ran Playwright code" "sed 's/\*cfg\]/]/' mcp.py > mcpenv.py; PLAYWRIGHT_MCP_PROXY_SERVER=http://user:pass@proxy.example.com:8080 python3 mcpenv.py 2>&1 | cut -c1-300"
show "playwright mcp: URL without credentials" "python3 mcp.py '' 2>&1"
# selenium-wire, which the guide mentions, installed through the proxy
/opt/py/bin/pip install -q --proxy $HTTP_URL selenium-wire 2>&1 | grep -v notice | tail -2
show "selenium-wire import" "/opt/py/bin/python -c 'from seleniumwire import webdriver; print(\"ok\")' 2>&1 | tail -3"
done_case
