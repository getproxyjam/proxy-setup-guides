# ProxyChains-NG guide, on Debian. Also reaches github.com through the test proxy.
. /cases/lib.sh
G=/code/proxychains-linux-chain-configuration
export http_proxy=$HTTP_URL
apt-get update >/tmp/apt.log 2>&1
printf '#!/bin/sh\nexec "$@"\n' > /usr/local/bin/sudo; chmod +x /usr/local/bin/sudo
expect "block 1: sudo apt install proxychains4" "Setting up proxychains4" "yes | sh $G/bash-1.txt 2>&1 | tail -30"
apt-get install -y --no-install-recommends busybox-static libcap2-bin >>/tmp/apt.log 2>&1 || { tail -20 /tmp/apt.log; exit 1; }
unset http_proxy; trust_ca
echo "VERSION proxychains4 $(dpkg-query -W -f='${Version}' proxychains4) on Debian $(cat /etc/debian_version)"
show "files of the package" "dpkg -L proxychains4 libproxychains4 | grep -E 'bin/|etc/|\.so'; ls -l /usr/bin/proxychains*"
expect "line 43: packaged file" "^/etc/proxychains4\.conf$" "dpkg -L proxychains4 libproxychains4 | grep '^/etc/.*conf'"

PIP=$(getent hosts proxy.example.com | awk '{print $1}')
MY=$(getent hosts "$(hostname)" | awk '{print $1}')
C=/tmp/pc.conf
conf() { _m=$1; shift; { echo "$_m"; echo proxy_dns; echo "tcp_read_time_out 15000"; echo "tcp_connect_time_out 8000"; [ -z "${EXTRA:-}" ] || echo "$EXTRA"; echo '[ProxyList]'; for l in "$@"; do echo "$l"; done; } > $C; }
S="socks5 $PIP 1080 testuser testpass"; H="http $PIP 8080 testuser testpass"
DEAD="socks5 $PIP 1 testuser testpass"; GONE="socks5 10.255.255.1 1080"
PC="proxychains4 -f $C"
U="curl -sS -m 20 https://api.ipify.org"
OK="$PROXY_IP"

# ---- config block and lookup order
mkdir -p ~/.proxychains
sed "s/203\.0\.113\.10/$PIP/" $G/text-1.txt > ~/.proxychains/proxychains.conf
expect "config block of the guide (IP substituted) + block 2" "$OK" "sh $G/bash-2.txt"
expect "block 3" "$OK" "sh $G/bash-3.txt"
expect "block 4: -q hides diagnostics" "^$OK$" "sh $G/bash-4.txt"
expect "line 115: without -q: config file and hop lines" "config file found: .*proxychains.conf" "sh $G/bash-3.txt"
expect "line 115: hop line" "Dynamic chain .* $PIP:1080 .* api\.ipify\.org:443 .* OK" "sh $G/bash-3.txt"
found() { $1 proxychains4 true 2>&1 | grep 'config file found' || $1 proxychains4 true 2>&1 | head -3; }
mkdir -p /tmp/cwd /tmp/env; cd /tmp/cwd
mk() { printf 'strict_chain\n[ProxyList]\n%s\n' "$S" > "$1"; }
mk /tmp/env/e.conf; mk ./proxychains.conf; mk /etc/proxychains.conf
export PROXYCHAINS_CONF_FILE=/tmp/env/e.conf
expect "line 45: 1st PROXYCHAINS_CONF_FILE" "/tmp/env/e\.conf" "proxychains4 true"
unset PROXYCHAINS_CONF_FILE
expect "line 45: 2nd ./proxychains.conf" "found: (\./|/tmp/cwd/)proxychains\.conf" "proxychains4 true"
rm ./proxychains.conf
expect "line 45: 3rd ~/.proxychains/proxychains.conf" "found: /root/\.proxychains/proxychains\.conf" "proxychains4 true"
rm ~/.proxychains/proxychains.conf
expect "line 45: /etc/proxychains.conf wins over the packaged /etc/proxychains4.conf" "found: /etc/proxychains\.conf" "proxychains4 true"
rm /etc/proxychains.conf
expect "line 45: /etc/proxychains4.conf is used when it is the only file" "found: /etc/proxychains4\.conf" "proxychains4 true"
cp /etc/proxychains4.conf /tmp/p4.orig
mk ./proxychains4.conf; show "is ./proxychains4.conf read?" "proxychains4 true"; rm ./proxychains4.conf
cd /
show "packaged default: active lines" "grep -vE '^\s*(#|$)' /etc/proxychains4.conf"

# line 51: a plain copy of the packaged file with a proxy line added still has the Tor line and strict_chain
{ cat /etc/proxychains4.conf; echo "socks5 $PIP 1080 testuser testpass"; } > /tmp/copy.conf
expect "line 51: copied default config + your line fails (socks4 127.0.0.1 9050 is still first)" "127\.0\.0\.1:9050 .* timeout" "proxychains4 -f /tmp/copy.conf curl -sS -m 20 https://api.ipify.org"

# ---- chain modes
conf dynamic_chain "$DEAD" "$H"
expect "line 73: dynamic skips a dead first proxy" "^$OK$" "$PC -q $U"
show "dynamic, dead first, verbose" "$PC $U"
conf dynamic_chain "$H" "$DEAD"
expect "line 73: dynamic skips a dead last proxy" "$OK" "$PC $U"
conf strict_chain "$DEAD" "$H"
expect "line 73: strict fails with a dead first proxy" "curl: \([0-9]+\)" "$PC $U"
conf strict_chain "$H" "$DEAD"
expect "line 73: strict fails with a dead last proxy" "curl: \([0-9]+\)" "$PC $U"
conf strict_chain "$S" "$H"
expect "line 67: two live lines are two hops of one chain" "$PIP:1080 .* $PIP:8080 .* api\.ipify\.org:443 .* OK" "$PC $U"
conf dynamic_chain "$S" "$H"
expect "line 67: dynamic with both up also uses both" "$PIP:1080 .* $PIP:8080 .* api\.ipify\.org:443 .* OK" "$PC $U"
EXTRA="chain_len = 1"; conf random_chain "$S" "$H"; EXTRA=
expect "random_chain, chain_len 1" "Random chain .*OK" "$PC $U"

# ---- proxy_dns
for t in "$S" "$H"; do
  conf strict_chain "$t"
  expect "proxy_dns on, name only the proxy knows (${t%% *})" "^$OK$" "$PC -q curl -sS -m 20 https://echo.test"
  sed -i '/^proxy_dns/d' $C
  expect "proxy_dns off, same name fails locally (${t%% *})" "Could not resolve" "$PC curl -sS -m 20 https://echo.test"
done

# line 83: proxy_dns off, the proxy is asked for an IP address
echo "198.51.100.7 local.test" >> /etc/hosts
conf strict_chain "http 127.0.0.1 9999"; sed -i '/^proxy_dns/d' $C
: >/tmp/cap; printf 'HTTP/1.1 200 OK\r\n\r\n' | timeout 15 ncat -l 127.0.0.1 9999 >/tmp/cap & sleep 1
$PC -q curl -sS -m 3 http://local.test/ >/dev/null 2>&1; wait
expect "line 83: proxy_dns off sends the address, not the name" "^CONNECT 198\.51\.100\.7:80" "head -1 /tmp/cap"

# ---- credentials with special characters / spaces (captured by a fake local HTTP proxy)
sent() { conf strict_chain "http 127.0.0.1 9999 $1"; : >/tmp/cap; printf 'HTTP/1.1 200 OK\r\n\r\n' | timeout 15 ncat -l 127.0.0.1 9999 >/tmp/cap & sleep 1
  $PC -q curl -sS -m 3 http://198.51.100.1/ >/dev/null 2>&1; wait
  sed -n 's/\r//; s/^Proxy-Authorization: Basic //p' /tmp/cap | base64 -d; echo; }
echo "sent: [$(sent 'u p$a!s&;*')]"
_q=$(sent 'u "two words"'); echo "sent for quoted password with a space: [$_q]"
if [ "$_q" = 'u:"two' ]; then echo "PASS: line 69: quotes do not protect a space"; else echo "FAIL: line 69: quoting"; FAILS=$((FAILS+1)); fi
conf strict_chain "http $PIP 8080 special p@ss:w0rd"
expect "password with @ and : works as written" "^$OK$" "$PC -q $U"

# ---- programs (line 90)
conf strict_chain "$S"
expect "curl" "^$OK$" "$PC -q $U"
expect "wget" "^$OK$" "$PC -q wget -qO- https://api.ipify.org"
expect "git over HTTPS (github.com)" "HEAD" "$PC -q git ls-remote https://github.com/rofl0r/proxychains-ng HEAD"
expect "ssh (github.com, no key)" "Permission denied \(publickey\)" "$PC ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -T git@github.com"

# ---- static, setuid, capabilities (lines 92, 93, 133): an address reachable both ways tells the path
ST="busybox wget -qO- http://$ECHO_DIRECT_IP/"
expect "control: dynamic curl to the echo address is proxied" "Strict chain .*OK" "$PC curl -sS -m 20 http://$ECHO_DIRECT_IP/"
show "static?" "ldd /usr/bin/busybox"
expect "static binary goes direct" "^$MY$" "$PC -q $ST"
expect "line 133: static binary prints no hop lines" "^0$" "$PC $ST 2>&1 | grep -c 'chain \.\.\.'"
useradd -m u1; cp /usr/bin/curl /usr/local/bin/curl-suid; chmod u+s /usr/local/bin/curl-suid
cp /usr/bin/curl /usr/local/bin/curl-cap; setcap cap_net_raw+ep /usr/local/bin/curl-cap; chmod 644 $C
AS="runuser -u u1 -- proxychains4 -q -f $C"
expect "control: plain curl as a normal user is proxied" "^$OK" "runuser -u u1 -- proxychains4 -q -f $C curl -sS -m 20 https://api.ipify.org"
expect "setuid program goes direct" "^$MY$" "$AS /usr/local/bin/curl-suid -sS -m 20 http://$ECHO_DIRECT_IP/"
expect "file capability program goes direct" "^$MY$" "$AS /usr/local/bin/curl-cap -sS -m 20 http://$ECHO_DIRECT_IP/"

# ---- common errors table
conf strict_chain "socks5 proxy.example.com 1080 testuser testpass"
expect "line 127: hostname as first proxy" "proxy proxy\.example\.com has invalid value or is not numeric" "$PC $U"
conf strict_chain
expect "line 128: empty list" "error: no valid proxy found in config" "$PC $U"
conf strict_chain "socks5 $PIP 1080 testuser nope"
expect "line 129: SOCKS5 wrong password -> <--denied" "<--denied" "$PC $U"
show "SOCKS5 wrong password, full" "$PC $U"
conf strict_chain "http $PIP 8080 testuser nope"
expect "line 129: HTTP wrong password -> <--denied" "<--denied" "$PC $U"
show "HTTP wrong password, full" "$PC $U"
conf strict_chain "$S"
expect "line 130: SOCKS5 destination refused -> <--socket error or timeout!" "<--socket error or timeout!" "$PC curl -sS -m 20 http://echo.test:1/"
conf strict_chain "$H"
show "HTTP proxy, destination refused" "$PC curl -sS -m 20 http://echo.test:1/"
conf strict_chain "$GONE"
show "line 131: unreachable first proxy (strict)" "$PC $U"
conf dynamic_chain "$GONE" "$H"
show "unreachable first proxy (dynamic)" "$PC $U"
conf strict_chain "$DEAD"
show "first proxy refuses the port (strict)" "$PC $U"
EXTRA="chain_len = 3"; conf random_chain "$S" "$H"; EXTRA=
expect "line 132: chain_len above the list" "!!!need more proxies!!!" "$PC $U"
conf dynamic_chain "$DEAD"
show "line 132: dynamic, all dead" "$PC $U"
conf strict_chain "$DEAD" "$H"
show "line 132: strict, one dead" "$PC $U"
done_case
