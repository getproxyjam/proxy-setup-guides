# npm, Yarn and pnpm guide. Packages come from the public registries, only through the test proxy.
. /cases/lib.sh
G=/code/npm-yarn-proxy-configuration
export NPM_PROXY_URL=$HTTP_URL npm_config_update_notifier=false npm_config_fetch_retries=0 npm_config_audit=false npm_config_fund=false
echo "VERSION npm $(npm -v), Node $(node -v)"
echo "VERSION yarn classic $(cd /tmp && yarn -v)"
echo "VERSION yarn berry $(cd /tmp && node /opt/berry/node_modules/@yarnpkg/cli-dist/bin/yarn.js -v)"
echo "VERSION pnpm $(cd /tmp && pnpm -v)"
new() { rm -rf /tmp/n ~/.npmrc ~/.yarnrc ~/.npm ~/.cache ~/.local/share/pnpm; mkdir -p /tmp/n; cd /tmp/n; printf '{"name":"t","version":"1.0.0"}' > package.json; }
OK='added 1 package|up to date'
new; show "no proxy: direct access is impossible" "npm install left-pad 2>&1 | head -4"
new; expect "block 1: --https-proxy flag" "$OK" "$(cat $G/bash-1.txt)"
new; expect "block 2: config set" "registry.npmjs.org|$OK" "$(cat $G/bash-2.txt); npm config get noproxy; npm install left-pad"
show "config get https-proxy" "npm config get https-proxy 2>&1 | head -3"
show "config ls -l" "npm config ls -l 2>&1 | grep -E '^(; )?(https-proxy|proxy|noproxy)'"
new; expect "HTTPS_PROXY variable" "$OK" "HTTPS_PROXY=$HTTP_URL npm install left-pad"
new; expect "npm_config_https_proxy variable" "$OK" "npm_config_https_proxy=$HTTP_URL npm install left-pad"
new; cp $G/ini-1.txt .npmrc; expect "block 3: \${NPM_PROXY_URL} in .npmrc" "$OK" "npm install left-pad"
show "block 3 with the variable unset" "env -u NPM_PROXY_URL npm install is-odd 2>&1 | head -8"
new; expect "percent-encoded password" "$OK" "npm install left-pad --https-proxy=http://special:p%40ss%3Aw0rd@proxy.example.com:8080"
new; expect "block 5: npm ping" "PONG" "$(cat $G/bash-5.txt)"
new; show "wrong password" "npm install left-pad --https-proxy=http://testuser:nope@proxy.example.com:8080 2>&1 | head -6"
new; show "wrong port" "npm install left-pad --https-proxy=http://testuser:testpass@proxy.example.com:8081 2>&1 | head -6"
new; show "wrong scheme: https proxy url" "npm install left-pad --https-proxy=https://testuser:testpass@proxy.example.com:8080 2>&1 | head -6"
new; show "socks5 url" "npm install left-pad --https-proxy=socks5://testuser:testpass@proxy.example.com:1080 2>&1 | head -6"
new; expect "socks5h url" "added 1 package" "npm install left-pad --https-proxy=socks5h://testuser:testpass@proxy.example.com:1080 2>&1 | head -6"
new; show "socks5h wrong password" "npm install left-pad --https-proxy=socks5h://testuser:nope@proxy.example.com:1080 2>&1 | head -6"
new; show "cafile with the system bundle" "cp /etc/ssl/certs/ca-certificates.crt /tmp/n/ca.pem; npm ping --cafile=/tmp/n/ca.pem --https-proxy=$HTTP_URL 2>&1 | tail -2"
new; show "undo block" "npm config set https-proxy $HTTP_URL; $(cat $G/bash-*.txt | grep -E '^(npm config delete|unset)'); npm config ls"

B='node /opt/berry/node_modules/@yarnpkg/cli-dist/bin/yarn.js'
new; export NPM_PROXY_URL=$HTTP_URL; cp /etc/ssl/certs/ca-certificates.crt corp-root.pem; cp $G/yaml-1.txt .yarnrc.yml; : > yarn.lock
expect "Yarn Berry: .yarnrc.yml block" "Done" "YARN_ENABLE_IMMUTABLE_INSTALLS=false YARN_ENABLE_GLOBAL_CACHE=false $B add left-pad 2>&1 | tail -4"
new; : > yarn.lock; cp /etc/ssl/certs/ca-certificates.crt corp-root.pem; cp $G/yaml-1.txt .yarnrc.yml
show "Yarn Berry: a YARN_PROXY_URL variable is read as a setting" "YARN_PROXY_URL=$HTTP_URL $B config get httpsProxy 2>&1 | head -3"
unset YARN_PROXY_URL
new; : > yarn.lock
show "Yarn Berry ignores npm's variable names" "HTTPS_PROXY= npm_config_https_proxy=$HTTP_URL YARN_HTTP_RETRY=0 YARN_ENABLE_IMMUTABLE_INSTALLS=false YARN_ENABLE_GLOBAL_CACHE=false $B add left-pad 2>&1 | tail -4"
Y='yarn --no-progress --cache-folder /tmp/n/cache --network-timeout 8000'
new; expect "Yarn Classic: config set https-proxy" "success" "yarn config set https-proxy $HTTP_URL; yarn config list | grep -i proxy; $Y add left-pad"
new; expect "Yarn Classic: HTTPS_PROXY variable" "left-pad@1.3.0" "HTTPS_PROXY=$HTTP_URL $Y add left-pad 2>&1 | tail -4"
new; expect "Yarn Classic: npm's .npmrc" "left-pad@1.3.0" "echo https-proxy=$HTTP_URL > .npmrc; $Y add left-pad 2>&1 | tail -4"

PN='pnpm --store-dir /tmp/n/store'
new; printf 'https-proxy=%s\n' "$HTTP_URL" > .npmrc; expect "pnpm: https-proxy in .npmrc" "left-pad 1.3.0" "$PN add left-pad 2>&1 | tail -5"
new; printf 'httpsProxy: %s\n' "$HTTP_URL" > pnpm-workspace.yaml; expect "pnpm: httpsProxy in pnpm-workspace.yaml" "left-pad 1.3.0" "$PN add left-pad 2>&1 | tail -5"
new; expect "pnpm: HTTPS_PROXY variable" "left-pad 1.3.0" "HTTPS_PROXY=$HTTP_URL $PN add left-pad 2>&1 | tail -5"
done_case
