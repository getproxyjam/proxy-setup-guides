# PHP cURL guide.
. /cases/lib.sh
trust_ca
G=/code/php-curl-proxy-configuration
echo "VERSION $(php -r 'echo "PHP ", PHP_VERSION, ", libcurl ", curl_version()["version"];')"
mkdir -p /tmp/p; cd /tmp/p; cp $G/php-1.txt a.php
# the guide's export block, with the harness credentials
sed -e 's/your-username/testuser/' -e 's/your-password/testpass/' $G/bash-1.txt > env.sh; . ./env.sh
expect "block 1: HTTP proxy" "\"ip\": \"$PROXY_IP\"" "php a.php"
# block 2 replaces CURLOPT_PROXY and CURLOPT_PROXYTYPE
awk -v f=$G/php-2.txt '/CURLOPT_PROXY +=>/{while((getline l < f)>0) print "    " l; next} /CURLOPT_PROXYTYPE +=>/{next} {print}' a.php > s.php
expect "block 2: SOCKS5" "\"ip\": \"$PROXY_IP\"" "PROXY_SOCKS_PORT=1080 php s.php"
expect "scheme in CURLOPT_PROXY" "\"ip\": \"$PROXY_IP\"" "sed -e 's|\$host . .:. . \$port|\"socks5h://proxy.example.com:1080\"|' -e '/CURLOPT_PROXYTYPE/d' a.php | php"
sed 's/api.ipify.org?format=json/echo.test/' s.php > n.php
show "SOCKS5_HOSTNAME, name only the proxy knows" "PROXY_SOCKS_PORT=1080 php n.php"
show "SOCKS5 (local DNS), name only the proxy knows" "sed 's/CURLPROXY_SOCKS5_HOSTNAME/CURLPROXY_SOCKS5/' n.php > n5.php; PROXY_SOCKS_PORT=1080 php n5.php"
show "wrong password, https" "PROXY_PASS=nope php a.php"
show "wrong password, plain http (status only)" "sed -e 's|https://api.ipify.org?format=json|http://example.com|' -e 's|^echo \$body, PHP_EOL;|echo curl_getinfo(\$ch, CURLINFO_RESPONSE_CODE), PHP_EOL;|' a.php | PROXY_PASS=nope php"
show "wrong port" "PROXY_PORT=8081 php a.php"
show "wrong host" "PROXY_HOST=nohost.invalid php a.php"
show "wrong type: SOCKS type on HTTP port" "PROXY_SOCKS_PORT=8080 php s.php"
show "wrong type: HTTP type on SOCKS port" "PROXY_PORT=1080 php a.php"
show "socks wrong password" "PROXY_PASS=nope PROXY_SOCKS_PORT=1080 php s.php"
show "https:// proxy to a plain port" "sed -e 's|\$host . .:. . \$port|\"https://proxy.example.com:8080\"|' -e '/CURLOPT_PROXYTYPE/d' a.php | php"
done_case
