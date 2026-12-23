# The same guide's undici snippet: Node's global fetch with the dispatcher of the undici package.
. /cases/lib.sh
export NODE_EXTRA_CA_CERTS=/certs/ca.crt APP_PROXY_URL=$HTTP_URL
rm -rf /tmp/a; cp -r /app /tmp/a; cd /tmp/a
echo "VERSION Node $(node -v), undici $(node -p 'require("./node_modules/undici/package.json").version')"
{ cat /code/embedding-proxy-in-application-code/js-1.txt; echo 'console.log(res.status, await res.text());'; } > b.mjs
expect "undici snippet" "200 $PROXY_IP" "node b.mjs"
done_case
