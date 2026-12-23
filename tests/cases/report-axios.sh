# axios guide (another section): results are reported, the guide is not edited from here.
. /cases/lib.sh
export NODE_EXTRA_CA_CERTS=/certs/ca.crt PROXY_HOST=proxy.example.com PROXY_PORT=8080
G=/code/axios-nodejs-proxy-configuration
rm -rf /tmp/a; cp -r /app /tmp/a; cd /tmp/a
echo "VERSION axios $(node -p 'require("./node_modules/axios/package.json").version')"
cp $G/js-1.txt a.mjs; expect "block 1: proxy object" "$PROXY_IP" "node a.mjs"
cp $G/js-2.txt b.mjs; expect "block 2: socks-proxy-agent" "$PROXY_IP" "node b.mjs"
show "wrong password" "PROXY_PASS=nope node a.mjs 2>&1 | grep -E 'Error|message|code' | head -4"
show "wrong port" "PROXY_PORT=8081 node a.mjs 2>&1 | grep -E 'Error|message|code' | head -4"
cp $G/js-1.txt fetch-report.mjs
show "block 2 of bash: env variables with an explicit proxy object" "$(cat $G/bash-2.txt)"
printf 'import axios from "axios";\nconsole.log((await axios.get("https://api.ipify.org")).data);\n' > env.mjs
expect "environment variables, no proxy option" "$PROXY_IP" "https_proxy=$HTTP_URL node env.mjs"
done_case
