# curl guide: .curlrc, precedence, environment variables, DNS modes and the error table.
. /cases/lib.sh
trust_ca
export HOME=/tmp/h; mkdir -p $HOME; cd $HOME
echo "VERSION $(curl --version | head -1)"
G=/code/curl-proxy-configuration
T=https://api.ipify.org
P=http://testuser:testpass@proxy.example.com:8080   # good proxy
D=http://testuser:testpass@proxy.example.com:8081   # nothing listens here
# a direct route to the echo target, so "went direct" can be told apart from "used the proxy"
echo "$ECHO_DIRECT_IP api.ipify.org" >> /etc/hosts
direct="^$ECHO_DIRECT_IP|^[0-9.]+$"
notproxy() { echo "r=\$($1); echo \"body=\$r\"; [ -n \"\$r\" ] && [ \"\$r\" != \"$PROXY_IP\" ] && echo WENT-DIRECT"; }

# the guide's .curlrc block with the harness login
rc() { sed -e 's/user:pass/testuser:testpass/' $G/text-1.txt; }
dead() { rc | sed 's/:8080/:8081/'; }
rc > .curlrc; chmod 600 .curlrc
expect "curlrc works" "^$PROXY_IP$" "curl -sS $T"
expect "-x (dead) beats curlrc (good)" "rc=7" "curl -sS -x $D $T; echo rc=\$?"
dead > .curlrc
expect "-x (good) beats curlrc (dead)" "^$PROXY_IP$" "curl -sS -x $P $T"
rc > .curlrc
expect "curlrc (good) beats env (dead)" "^$PROXY_IP$" "https_proxy=$D HTTPS_PROXY=$D ALL_PROXY=$D curl -sS $T"
dead > .curlrc
expect "curlrc (dead) beats env (good)" "rc=7" "https_proxy=$P curl -sS $T; echo rc=\$?"
expect "-q first skips curlrc" "WENT-DIRECT" "$(notproxy "curl -q -sS $T")"
expect "-q not first does not skip it" "rc=7" "curl -sS -q $T; echo rc=\$?"
rc > .curlrc
show "saved proxy-user against the login inside a -x URL (wrong login in the URL)" "curl -sS -x http://testuser:nope@proxy.example.com:8080 $T; echo rc=\$?"
expect "saved proxy-user is sent to another -x proxy that has no login in its URL" "Proxy-Authorization|proxy auth" "curl -sS -v -x http://proxy.example.com:8080 $T 2>&1 | grep -Ei 'proxy auth|Proxy-Authorization|^$PROXY_IP'"
rm .curlrc
rc > proxy.curlrc
expect "-K proxy.curlrc" "^$PROXY_IP$" "$(sed 's/api.ipify.org/api.ipify.org -sS/' $G/bash-5.txt)"
expect "-K beats env" "^$PROXY_IP$" "https_proxy=$D curl -sS -K proxy.curlrc $T"
expect "noproxy line in a config file goes direct" "WENT-DIRECT" "$(notproxy "curl -sS -K proxy.curlrc --noproxy api.ipify.org $T")"
echo 'noproxy = "api.ipify.org"' >> proxy.curlrc
show "config file with two noproxy lines" "curl -sS -K proxy.curlrc $T"

# environment variables
expect "lowercase https_proxy" "^$PROXY_IP$" "https_proxy=$P curl -sS $T"
expect "uppercase HTTPS_PROXY" "^$PROXY_IP$" "HTTPS_PROXY=$P curl -sS $T"
expect "lowercase http_proxy" "^$PROXY_IP$" "http_proxy=$P curl -sS http://api.ipify.org"
expect "uppercase HTTP_PROXY ignored" "WENT-DIRECT" "$(notproxy "HTTP_PROXY=$P curl -sS http://api.ipify.org")"
expect "all_proxy fallback" "^$PROXY_IP$" "all_proxy=$P curl -sS $T"
expect "ALL_PROXY fallback" "^$PROXY_IP$" "ALL_PROXY=$P curl -sS $T"
expect "-x beats env" "^$PROXY_IP$" "https_proxy=$D curl -sS -x $P $T"
expect "no_proxy goes direct" "WENT-DIRECT" "$(notproxy "https_proxy=$P no_proxy=api.ipify.org curl -sS $T")"
expect "--noproxy goes direct" "WENT-DIRECT" "$(notproxy "https_proxy=$P curl -sS --noproxy api.ipify.org $T")"
expect "--proxy \"\" goes direct" "WENT-DIRECT" "$(notproxy "https_proxy=$P curl -sS --proxy \"\" $T")"
expect "the documented unset clears every variable" "WENT-DIRECT" "export https_proxy=$P HTTPS_PROXY=$P ALL_PROXY=$P; unset http_proxy https_proxy all_proxy HTTPS_PROXY ALL_PROXY; $(notproxy "curl -sS $T")"

# DNS: echo.test is only known to the proxy
expect "socks5h resolves remotely" "^$PROXY_IP$" "curl -sS -x socks5h://testuser:testpass@proxy.example.com:1080 https://echo.test"
expect "socks5 resolves locally" "rc=97" "curl -sS -x $SOCKS_URL https://echo.test; echo rc=\$?"
# the same command works once the name resolves on the client, so the failure above is local DNS
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
cp /etc/hosts /tmp/hosts; echo "$ECHO_DIRECT_IP echo.test" >> /etc/hosts
expect "socks5 works when the client resolves the name" "^($PROXY_IP|$PIP)$" "curl -sS -x $SOCKS_URL https://echo.test"
cat /tmp/hosts > /etc/hosts

# error table
expect "exit 5: proxy name does not resolve (http)" "rc=5$" "curl -sS -x http://nohost.invalid:8080 $T; echo rc=\$?"
show "proxy name does not resolve (socks5h)" "curl -sS -x socks5h://nohost.invalid:1080 $T; echo rc=\$?"
expect "exit 7: refused port" "rc=7$" "curl -sS -x $D $T; echo rc=\$?"
expect "407 text" "CONNECT tunnel failed, response 407" "curl -sS -x http://testuser:nope@proxy.example.com:8080 $T; echo rc=\$?"
show "407 on an http:// target" "curl -sS -o /dev/null -w '%{http_code}\n' -x http://testuser:nope@proxy.example.com:8080 http://example.com; echo rc=\$?"
# a listener that accepts and never answers, standing in for a stalled proxy
ncat -l -k 9999 -c 'sleep 60' & sleep 1
expect "exit 28: proxy never answers" "rc=28$" "curl -sS --max-time 5 -x http://127.0.0.1:9999 $T; echo rc=\$?"

# verbose lines quoted by the guide
show "verbose with env variable" "https_proxy=$P curl -sv $T -o /dev/null 2>&1 | grep -Ei 'proxy|connected|CONNECT|established'"

# special characters
expect "percent-encoded login in the URL" "^$PROXY_IP$" "curl -sS -x 'http://special:p%40ss%3Aw0rd@proxy.example.com:8080' $T"
expect "-U with special characters" "^$PROXY_IP$" "curl -sS -x http://proxy.example.com:8080 -U 'special:p@ss:w0rd' $T"
done_case
