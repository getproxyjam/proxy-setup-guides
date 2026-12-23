# Node.js fetch / undici guide.
. /cases/lib.sh
G=/code/nodejs-undici-fetch-proxy-configuration
export NODE_EXTRA_CA_CERTS=/certs/ca.crt
rm -rf /tmp/a; cp -r /app /tmp/a; cd /tmp/a
echo "VERSION Node $(node -v), undici $(node -p 'require("./node_modules/undici/package.json").version') (bundled $(node -p process.versions.undici))"
TOKEN='const token = `Basic ${Buffer.from("testuser:testpass").toString("base64")}`;'
T=https://api.ipify.org
cp $G/js-1.txt b1.mjs; expect "block 1: ProxyAgent" "ip: '$PROXY_IP'" "node b1.mjs"
# environment proxy block; client.mjs prints what a plain fetch sees
echo 'const r = await fetch("https://api.ipify.org"); console.log(await r.text());' > client.mjs
expect "bash block 1: NODE_USE_ENV_PROXY and --use-env-proxy" "$PROXY_IP" "$(sed 's#http://proxy.example.com:8080#http://testuser:testpass@proxy.example.com:8080#g' $G/bash-1.txt)"
show "plain fetch ignores HTTPS_PROXY without the flag" "HTTPS_PROXY=$HTTP_URL node client.mjs 2>&1 | grep -E 'ENOTFOUND|EAI_AGAIN|fetch failed|Error' | head -3"
printf 'import http from "node:http";\nhttp.setGlobalProxyFromEnv();\n' > s.mjs; cat client.mjs >> s.mjs
expect "http.setGlobalProxyFromEnv()" "$PROXY_IP" "HTTPS_PROXY=$HTTP_URL node s.mjs"
{ echo "$TOKEN"; sed 's#https://example.com.);#https://example.com\x27);console.log(await res.text());#' $G/js-2.txt; } > b2.mjs
expect "block 2: setGlobalDispatcher" "$PROXY_IP" "node b2.mjs"
{ cat $G/js-3.txt; echo 'console.log(await res.text());'; } > b3.mjs
expect "block 3: EnvHttpProxyAgent" "$PROXY_IP" "HTTPS_PROXY=$HTTP_URL node b3.mjs"
{ cat $G/js-4.txt; echo 'console.log(await res.text());'; } > b4.mjs
expect "block 4: Socks5ProxyAgent" "$PROXY_IP" "node b4.mjs"
{ cat $G/js-1.txt | sed '/^const res/,$d'; echo "const url = '$T';"; cat $G/js-5.txt; echo 'console.log(await res.text());'; } > b5.mjs
expect "block 5: AbortSignal.timeout" "$PROXY_IP" "node b5.mjs"

cat > e.mjs <<'JS'
import { fetch, ProxyAgent } from 'undici';
try {
  const dispatcher = new ProxyAgent(process.argv[2]);
  const r = await fetch(process.argv[3], { dispatcher, signal: AbortSignal.timeout(15000) });
  console.log(r.status, await r.text().then((t) => t.slice(0, 60)));
} catch (e) {
  for (let x = e; x; x = x.cause) console.log(`${x.name}: ${x.message}${x.code ? ` [${x.code}]` : ''}`);
}
JS
e() { echo "node e.mjs $1 ${2:-$T} 2>&1"; }
show "wrong password, https" "$(e http://testuser:nope@proxy.example.com:8080)"
show "wrong password, plain http" "$(e http://testuser:nope@proxy.example.com:8080 http://example.com) | head -2"
show "wrong port" "$(e http://testuser:testpass@proxy.example.com:8081)"
show "wrong scheme: https proxy url" "$(e https://testuser:testpass@proxy.example.com:8080)"
show "wrong scheme: http url, socks port" "$(e http://testuser:testpass@proxy.example.com:1080)"
show "wrong scheme: socks url, http port" "$(e socks5://testuser:testpass@proxy.example.com:8080)"
show "socks url in ProxyAgent" "$(e socks5://testuser:testpass@proxy.example.com:1080)"
show "socks wrong password" "$(e socks5://testuser:nope@proxy.example.com:1080)"
show "socks, name only the proxy knows" "$(e socks5://testuser:testpass@proxy.example.com:1080 https://echo.test)"
show "auth and token together" "node -e 'const {ProxyAgent}=require(\"undici\"); try{new ProxyAgent({uri:\"http://x:1\",auth:\"a\",token:\"b\"})}catch(e){console.log(e.name+\": \"+e.message)}'"
show "no uri" "node -e 'const {ProxyAgent}=require(\"undici\"); try{new ProxyAgent({})}catch(e){console.log(e.name+\": \"+e.message)}'"
done_case
