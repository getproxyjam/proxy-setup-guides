# Harness smoke test, and the curl / wget error texts (those guides live in another section).
. /cases/lib.sh
trust_ca
echo "VERSION $(curl --version | head -1)"
echo "VERSION $(wget --version | head -1)"
expect "direct access is impossible" "Could not resolve|Failed to connect|timed out" "curl -sS -m 5 https://api.ipify.org"
expect "http proxy, https target" "^$PROXY_IP" "curl -sS -x $HTTP_URL https://api.ipify.org"
expect "http proxy, json" "\"ip\": \"$PROXY_IP\"" "curl -sS -x $HTTP_URL 'https://api.ipify.org?format=json'"
expect "socks5h proxy" "^$PROXY_IP" "curl -sS -x socks5h://testuser:testpass@proxy.example.com:1080 https://api.ipify.org"
expect "name known only to the proxy, socks5h" "^$PROXY_IP" "curl -sS -x socks5h://testuser:testpass@proxy.example.com:1080 https://echo.test"
show "name known only to the proxy, socks5 (local DNS)" "curl -sS -x $SOCKS_URL https://echo.test"
show "no credentials: challenge" "curl -sS -I -x http://proxy.example.com:8080 http://example.com"
show "wrong password, https" "curl -sS -x http://testuser:nope@proxy.example.com:8080 https://api.ipify.org"
show "wrong password, http" "curl -sS -i -x http://testuser:nope@proxy.example.com:8080 http://example.com | head -5"
show "wrong password, socks5" "curl -sS -x socks5h://testuser:nope@proxy.example.com:1080 https://api.ipify.org"
show "wrong port" "curl -sS -x http://testuser:testpass@proxy.example.com:8081 https://api.ipify.org"
show "wrong scheme: https to plain port" "curl -sS -m 20 -x https://testuser:testpass@proxy.example.com:8080 https://api.ipify.org"
show "wrong scheme: http to socks port" "curl -sS -m 20 -x http://testuser:testpass@proxy.example.com:1080 https://api.ipify.org"
show "wrong scheme: socks5 to http port" "curl -sS -m 20 -x socks5h://testuser:testpass@proxy.example.com:8080 https://api.ipify.org"
show "wget: proxy" "https_proxy=$HTTP_URL wget -qO- https://api.ipify.org"
show "wget: wrong password" "https_proxy=http://testuser:nope@proxy.example.com:8080 wget -O- https://api.ipify.org"
show "wget: wrong port" "https_proxy=http://testuser:testpass@proxy.example.com:8081 wget -t 1 -O- https://api.ipify.org"
done_case
