# wget guide: WGETRC file, precedence, redirect leak, error texts, https:// proxy URL, SOCKS5.
. /cases/lib.sh
trust_ca
export HOME=/tmp/h; mkdir -p $HOME; cd $HOME
echo "VERSION $(wget --version | head -1)"
G=/code/wget-proxy-configuration
T=https://api.ipify.org
P=http://proxy.example.com:8080
D=http://proxy.example.com:8081
AUTH="--proxy-user=testuser --proxy-password=testpass"
echo "$ECHO_DIRECT_IP api.ipify.org" >> /etc/hosts
notproxy() { echo "r=\$($1); echo \"body=\$r\"; [ -n \"\$r\" ] && [ \"\$r\" != \"$PROXY_IP\" ] && echo WENT-DIRECT"; }
rcfile() { printf 'use_proxy = on\nhttps_proxy = %s\nhttp_proxy = %s\nproxy_user = testuser\nproxy_password = testpass\n' "$1" "$1"; }

# an existing ~/.wgetrc with an invalid line: wget complains whenever it reads it
printf 'this_is_not_a_command = 1\n' > .wgetrc; before=$(sha256sum .wgetrc)
block=$(sed -e 's/your_username/testuser/' -e 's/your_password/testpass/' $G/bash-5.txt)
expect "block 5: WGETRC file works" "^$PROXY_IP$" "$block"
expect "proxy.wgetrc is mode 600" "^600$" "stat -c %a proxy.wgetrc"
expect "~/.wgetrc not modified" "^same$" "[ \"$before\" = \"\$(sha256sum .wgetrc)\" ] && echo same"
expect "~/.wgetrc is read without WGETRC (control)" "this.is.not.a.command|Unknown command" "wget -qO- $T 2>&1; true"
expect "~/.wgetrc not read while WGETRC is set" "^clean$" "out=\$(WGETRC=~/proxy.wgetrc wget -qO- $T 2>&1); echo \"\$out\" | grep -Eqi 'this.is.not|unknown command' && echo \"\$out\" || echo clean"
rm .wgetrc

rcfile $P > .wgetrc
expect "startup file (good) beats env (dead)" "^$PROXY_IP$" "https_proxy=$D wget -t 1 -qO- $T"
expect "--no-proxy overrides .wgetrc" "WENT-DIRECT" "$(notproxy "wget --no-proxy -qO- $T")"
rcfile $D > .wgetrc
expect "startup file (dead) beats env (good)" "rc=4" "https_proxy=$P wget -t 1 -qO- $T; echo rc=\$?"
expect "-e beats the startup file" "^$PROXY_IP$" "wget -t 1 -qO- -e https_proxy=$P $T"
rm .wgetrc

expect "uppercase HTTPS_PROXY ignored" "WENT-DIRECT" "$(notproxy "HTTPS_PROXY=$P wget $AUTH -qO- $T")"
expect "uppercase HTTP_PROXY ignored" "WENT-DIRECT" "$(notproxy "HTTP_PROXY=$P wget $AUTH -qO- http://api.ipify.org")"
expect "no_proxy goes direct" "WENT-DIRECT" "$(notproxy "https_proxy=$P no_proxy=api.ipify.org wget $AUTH -qO- $T")"

# redirect from http to https with only http_proxy set
printf '#!/bin/sh\nread l\nprintf "HTTP/1.1 302 Found\\r\\nLocation: https://api.ipify.org/\\r\\nContent-Length: 0\\r\\nConnection: close\\r\\n\\r\\n"\n' > redir.sh; chmod +x redir.sh
ncat -l -k 8000 -e ./redir.sh & sleep 1
ME=$(hostname -i | awk '{print $1}')
expect "redirect to https with only http_proxy goes direct" "WENT-DIRECT" "$(notproxy "wget $AUTH -qO- -e http_proxy=$P http://$ME:8000/")"
expect "redirect with both proxies stays proxied" "^$PROXY_IP$" "wget $AUTH -qO- -e http_proxy=$P -e https_proxy=$P http://$ME:8000/"

# error texts
expect "407 text" "Proxy tunneling failed: Proxy Authentication Required" "wget --proxy-user=testuser --proxy-password=nope -e https_proxy=$P -O- $T 2>&1"
# observed behaviour: GNU Wget 1.25 speaks plain CONNECT here, no TLS to the proxy
expect "https:// proxy URL on the plain port, https target succeeds" "$PROXY_IP" "wget $AUTH -t 1 -T 15 -e https_proxy=https://proxy.example.com:8080 -qO- $T"
expect "https:// proxy URL for an http target" "Must be HTTP" "wget $AUTH -t 1 -e http_proxy=https://proxy.example.com:8080 -O- http://api.ipify.org 2>&1"
show "https:// proxy URL on the plain port, https target" "wget $AUTH -t 1 -T 15 -e https_proxy=https://proxy.example.com:8080 -O- $T; echo rc=\$?"
show "https:// proxy URL on the plain port, http target" "wget $AUTH -t 1 -T 15 -e http_proxy=https://proxy.example.com:8080 -O- http://api.ipify.org; echo rc=\$?"
show "socks5:// proxy URL" "wget -t 1 -T 15 -e https_proxy=socks5://proxy.example.com:1080 -O- $T; echo rc=\$?"
show "socks5:// in a startup file" "printf 'https_proxy = socks5://proxy.example.com:1080\n' > s.rc; WGETRC=~/s.rc wget -t 1 -T 15 -O- $T; echo rc=\$?"
expect "curl socks5h alternative (line 99)" "rc=0" "cd /tmp && curl -fsSLO -x socks5h://testuser:testpass@proxy.example.com:1080 https://example.com/file.zip; echo rc=\$?"

# line 100: proxychains
printf 'Acquire::http::Proxy "http://testuser:testpass@proxy.example.com:8080";\n' > /etc/apt/apt.conf.d/99proxy
apt-get update >/dev/null 2>&1; apt-get install -y -q proxychains4 >/dev/null 2>&1
grep -v api.ipify.org /etc/hosts > /tmp/hosts; cat /tmp/hosts > /etc/hosts
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
printf 'strict_chain\nproxy_dns\n[ProxyList]\nsocks5 %s 1080 testuser testpass\n' "$PIP" > /etc/proxychains4.conf
echo "VERSION $(dpkg-query -W -f='proxychains4 ${Version}' proxychains4)"
# the SOCKS server may reach the echo target from either of its two networks
expect "proxychains4 -q wget (line 100)" "^($PROXY_IP|$PIP)$" "proxychains4 -q wget -qO- $T"
done_case
