# pip guide. Packages come from pypi.org, reachable only through the test proxy.
. /cases/lib.sh
G=/code/pip-proxy-configuration
export PIP_DISABLE_PIP_VERSION_CHECK=1
export PIP_PROXY_URL=$HTTP_URL
PIP=pip==26.3.1; [ "${LATEST:-0}" != 1 ] || PIP=pip
python -m pip install -q -U --proxy "$HTTP_URL" "$PIP" 2>&1 | grep -v '^\[notice'
echo "VERSION pip $(python -m pip --version | awk '{print $2}') on $(python -V)"
D='python -m pip download six --no-deps -d /tmp/dl --no-cache-dir --retries 0 --timeout 10'
expect "no proxy: direct access is impossible" "from versions: none" "$D"
expect "block 1: --proxy" "Successfully installed .*requests" "$(cat $G/bash-1.txt) --no-cache-dir 2>&1"
expect "PIP_PROXY" "Saved|Successfully" "rm -rf /tmp/dl; PIP_PROXY=$HTTP_URL $D"
expect "http_proxy / https_proxy" "Saved|Successfully" "rm -rf /tmp/dl; https_proxy=$HTTP_URL $D"
expect "--no-proxy-env ignores them" "from versions: none" "rm -rf /tmp/dl; https_proxy=$HTTP_URL $D --no-proxy-env"
expect "--no-proxy-env keeps --proxy" "Saved|Successfully" "rm -rf /tmp/dl; $D --no-proxy-env --proxy $HTTP_URL"
mkdir -p ~/.config/pip; sed 's#http://proxy.example.com:8080#http://testuser:testpass@proxy.example.com:8080#' $G/ini-1.txt > ~/.config/pip/pip.conf; chmod 600 ~/.config/pip/pip.conf
expect "block 2: pip.conf" "Saved|Successfully" "rm -rf /tmp/dl; $D"
show "block 3: config debug" "python -m pip config debug 2>&1 | grep -E 'exists: True|global.proxy|PIP_'"
show "block 3: config list shows the password" "PIP_PROXY=$HTTP_URL python -m pip config list"
show "--isolated skips the user file and PIP_PROXY" "rm -rf /tmp/dl; PIP_PROXY=$HTTP_URL $D --isolated 2>&1 | tail -2"
show "--isolated and https_proxy" "rm -rf /tmp/dl; https_proxy=$HTTP_URL $D --isolated 2>&1 | tail -2"
show "block 6: undo" "python -m pip config unset global.proxy"
expect "percent-encoded password" "Saved|Successfully" "rm -rf /tmp/dl; $D --proxy http://special:p%40ss%3Aw0rd@proxy.example.com:8080"
expect "quote() one-liner" "p%40ss" "python -c \"import urllib.parse as u; print(u.quote('p@ss', safe=''))\""
expect "block 5: verify with -v" "Saved|Successfully" "rm -rf /tmp/dl; $(cat $G/bash-3.txt) --no-cache-dir"
show "wrong password" "rm -rf /tmp/dl; $D -vv --proxy http://testuser:nope@proxy.example.com:8080 2>&1 | grep -E 'Could not fetch|407|proxy' | head -4"
show "wrong password, not verbose" "rm -rf /tmp/dl; $D --proxy http://testuser:nope@proxy.example.com:8080 2>&1 | tail -4"
show "wrong port" "rm -rf /tmp/dl; $D -vv --proxy http://testuser:testpass@proxy.example.com:8081 2>&1 | grep -E 'Could not fetch|refused|ProxyError' | head -4"
show "wrong scheme: https proxy url" "rm -rf /tmp/dl; $D -vv --proxy https://testuser:testpass@proxy.example.com:8080 2>&1 | grep -E 'Could not fetch|SSL|ProxyError' | head -4"
show "socks without PySocks" "rm -rf /tmp/dl; $D --proxy socks5h://testuser:testpass@proxy.example.com:1080 2>&1 | tail -3"
python -m pip install -q --proxy "$HTTP_URL" pysocks 2>&1 | grep -v '^\[notice'
show "socks with PySocks" "rm -rf /tmp/dl; $D --proxy socks5h://testuser:testpass@proxy.example.com:1080 2>&1 | tail -4"
done_case
