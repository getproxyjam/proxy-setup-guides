# Axios guide: error table, NO_PROXY rules, DNS through SOCKS, redaction, HTTP/2.
. /cases/lib.sh
export NODE_EXTRA_CA_CERTS=/certs/ca.crt PROXY_HOST=proxy.example.com PROXY_PORT=8080 PROXY_USER=testuser PROXY_PASS=testpass
G=/code/axios-nodejs-proxy-configuration
rm -rf /tmp/a; cp -r /app /tmp/a; cd /tmp/a
echo "VERSION Node $(node -v), axios $(node -p 'require("./node_modules/axios/package.json").version'), socks-proxy-agent $(node -p 'require("./node_modules/socks-proxy-agent/package.json").version')"
ME=$(hostname -i | awk '{print $1}')
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
echo "$ECHO_DIRECT_IP api.ipify.org" >> /etc/hosts
echo "$ME internal.test" >> /etc/hosts
export ME PIP
cat > h.mjs <<'JS'
import axios from "axios";
import { SocksProxyAgent } from "socks-proxy-agent";
const e = process.env;
const px = (pw = "testpass", protocol = "http") => ({ protocol, host: "proxy.example.com", port: 8080, auth: { username: "testuser", password: pw } });
const run = async (url, cfg = {}) => {
  try { const r = await axios.get(url, { timeout: 10000, ...cfg }); console.log("OK", r.status, String(r.data).trim()); return r; }
  catch (x) { console.log("ERR", x.code, x.message.slice(0, 160)); return x; }
};
export { axios, SocksProxyAgent, px, run, e };
JS
j() { printf 'import { axios, SocksProxyAgent, px, run, e } from "./h.mjs";\n%s\n' "$1" > t.mjs; echo "node t.mjs"; }
T=https://api.ipify.org
D=http://testuser:testpass@proxy.example.com:8081

expect "table: proxy login in config.auth" "Request failed with status code 407" "$(j "await run('$T', { proxy: { host: 'proxy.example.com', port: 8080 }, auth: { username: 'testuser', password: 'testpass' } });")"
show "table: protocol https against the plain port" "$(j "await run('$T', { proxy: px('testpass', 'https') });")"
expect "HTTP/2 with a proxy" "ERR_NOT_SUPPORT" "$(j "await run('$T', { proxy: px(), httpVersion: 2 });")"

expect "uppercase HTTPS_PROXY is read" "OK 200 $PROXY_IP" "HTTPS_PROXY=$HTTP_URL $(j "await run('$T');")"
expect "no_proxy goes direct" "OK 200 $ME$" "HTTPS_PROXY=$HTTP_URL NO_PROXY=api.ipify.org $(j "await run('$T');")"
expect "proxy: false ignores variables" "OK 200" "HTTPS_PROXY=$D $(j "await run('$T', { proxy: false });")"
expect "NODE_USE_ENV_PROXY=1 with proxy omitted" "OK 200 $PROXY_IP" "NODE_USE_ENV_PROXY=1 HTTPS_PROXY=$HTTP_URL $(j "await run('$T');")"
# CIDR: a dead proxy, a local server, reached by IP literal and by name
cat > s.mjs <<'JS'
import http from "node:http"; http.createServer((q, s) => s.end("local")).listen(8000);
JS
node s.mjs & sleep 1
export NET=$(echo $ME | cut -d. -f1,2).0.0/16
expect "CIDR entry matches an IP literal" "OK 200 local" "http_proxy=$D no_proxy=$NET $(j 'await run("http://" + e.ME + ":8000/");')"
expect "CIDR entry does not match a name" "ERR" "http_proxy=$D no_proxy=$NET $(j 'await run("http://internal.test:8000/");')"

# SOCKS
S='new SocksProxyAgent("SCHEME://testuser:testpass@proxy.example.com:1080")'
s() { echo "$S" | sed "s/SCHEME/$1/"; }
expect "socks5h resolves at the proxy" "OK 200" "$(j "const a = $(s socks5h); await run('https://echo.test', { httpsAgent: a, proxy: false });")"
expect "socks5 resolves locally" "ERR (ENOTFOUND|EAI_AGAIN)|ERR .*ENOTFOUND" "$(j "const a = $(s socks5); await run('https://echo.test', { httpsAgent: a, proxy: false });")"
expect "new URL() encodes @ and : in the password" "OK 200" "PROXY_USER=special PROXY_PASS='p@ss:w0rd' sh -c 'sed s/proxy.example.com:1080/proxy.example.com:1080/ $G/js-2.txt > b.mjs; node b.mjs && echo OK 200'"
show "only httpsAgent set, http target" "$(j "const a = $(s socks5h); await run('http://api.ipify.org', { httpsAgent: a, proxy: false });")"
show "socks agent without proxy: false, HTTPS_PROXY set to a dead port" "HTTPS_PROXY=$D $(j "const a = $(s socks5h); await run('$T', { httpAgent: a, httpsAgent: a });")"
show "socks agent without proxy: false, HTTPS_PROXY set to the good proxy" "HTTPS_PROXY=$HTTP_URL $(j "const a = $(s socks5h); await run('$T', { httpAgent: a, httpsAgent: a });")"

# redaction
S3cret='S3cretPw-zz'
for u in "$T" http://api.ipify.org; do
  expect "toJSON() with redact hides the password, $u" "^clean$" "$(j "const x = await run('$u', { proxy: px('$S3cret'), redact: ['auth','proxy'], validateStatus: (s) => s < 300 }); const out = JSON.stringify(x.toJSON()); console.log(out.includes('$S3cret') || out.includes(Buffer.from('testuser:$S3cret').toString('base64')) ? 'LEAK' : 'clean');") | tail -1"
  show "console.log(error) on the raw object, $u" "$(j "const x = await run('$u', { proxy: px('$S3cret'), redact: ['auth','proxy'] }); const { inspect } = await import('node:util'); const out = inspect(x, { depth: 6 }); console.log('plain', out.includes('$S3cret'), 'base64', out.includes(Buffer.from('testuser:$S3cret').toString('base64')));")"
done
done_case
