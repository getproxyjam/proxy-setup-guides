# APT guide, on Debian. Downloads come from deb.debian.org, reachable only through the test proxy.
. /cases/lib.sh
G=/code/apt-proxy-configuration
echo "VERSION $(apt --version) on Debian $(cat /etc/debian_version)"
U='apt-get -o Acquire::Retries=0 update'
C=/etc/apt/apt.conf.d/95proxy
A=/etc/apt/auth.conf.d/proxy.conf
reset() { rm -f $C $A; rm -rf /var/lib/apt/lists/*; }
P=http://proxy.example.com:8080
show "no proxy: direct access is impossible" "$U 2>&1 | head -6"
printf '#!/bin/sh\nexec "$@"\n' > /usr/local/bin/sudo; chmod +x /usr/local/bin/sudo
show "block 1 as written (proxy wants a login, none given)" "$(sed 's/sudo apt-get update/sudo apt-get update 2>\&1 | head -8/' $G/bash-1.txt)"
reset
expect "credentials in the URI, -o on the command line" "Reading package lists" "$U -o Acquire::http::Proxy=$HTTP_URL"
reset
# block 1 without credentials plus the auth.conf.d entry of block 3
sed 's/sudo apt-get update//' $G/bash-1.txt | sh >/dev/null
sh $G/bash-3.txt 2>&1
show "auth.conf permissions" "stat -c '%a %U %n' $A; grep -o '^machine [^ ]*' $A"
expect "auth.conf.d entry with http:// prefix authenticates" "Reading package lists" "$U"
show "apt-config dump" "apt-config dump | grep -i proxy"
show "debug output (first request)" "$U -o Debug::Acquire::http=true 2>&1 | grep -E '^(GET|CONNECT|Proxy-Authorization|HTTP/)' | sed 's/Basic .*/Basic [redacted]/' | head -4"
sed -i 's#machine http://#machine #' $A; rm -rf /var/lib/apt/lists/*
show "auth.conf entry without the http:// prefix" "$U 2>&1 | head -8"
reset
printf 'Acquire::http::Proxy "http://testuser:nope@proxy.example.com:8080";\n' > $C
show "wrong password" "$U 2>&1 | head -8"
printf 'Acquire::http::Proxy "http://proxy.example.com:8081";\n' > $C
show "wrong port" "$U 2>&1 | head -8"
printf 'Acquire::http::Proxy "http://nohost.invalid:8080";\n' > $C
show "wrong host" "$U 2>&1 | head -8"
printf 'Acquire::http::Proxy "socks5h://testuser:testpass@proxy.example.com:1080";\n' > $C
expect "socks5h URI" "Reading package lists" "$U"
reset
printf 'Acquire::http::Proxy "socks5://testuser:testpass@proxy.example.com:1080";\n' > $C
show "socks5:// URI" "$U 2>&1 | head -8"
reset
printf 'Acquire::http::Proxy "socks5h://testuser:nope@proxy.example.com:1080";\n' > $C
show "socks wrong password" "$U 2>&1 | head -8"
reset
printf 'Acquire::http::Proxy "%s";\n' "$HTTP_URL" > $C
printf 'Acquire::http::Proxy::deb.debian.org "DIRECT";\n' >> $C
show "per-host DIRECT (that mirror goes direct and fails here)" "$U 2>&1 | head -8"
cp $G/text-1.txt $C
printf 'machine http://proxy.example.com login testuser password testpass\n' > $A; chmod 600 $A
expect "config file layout block parses and works" "Reading package lists" "$U"
reset
expect "http_proxy environment variable" "Reading package lists" "http_proxy=$HTTP_URL $U"
reset
# real sudo, installed through the proxy, to check the environment reset
rm /usr/local/bin/sudo
export http_proxy=$HTTP_URL
apt-get update >/dev/null 2>&1 && apt-get install -y --no-install-recommends sudo ca-certificates >/dev/null 2>&1
unset http_proxy; rm -rf /var/lib/apt/lists/*
show "VERSION sudo" "sudo -V | head -1"
show "exported http_proxy is dropped by sudo" "export http_proxy=$HTTP_URL; sudo apt-get -o Acquire::Retries=0 update 2>&1 | head -6"
rm -rf /var/lib/apt/lists/*
expect "block 2: sudo env passes it" "Reading package lists" "export APT_PROXY_URL=$HTTP_URL; $(sed 's/apt-get update/apt-get -o Acquire::Retries=0 update/' $G/bash-2.txt)"
rm -rf /var/lib/apt/lists/*
sed -i 's#http://deb.debian.org#https://deb.debian.org#' /etc/apt/sources.list.d/debian.sources
printf 'Acquire::https::Proxy "%s";\n' "$HTTP_URL" > $C
expect "https sources with Acquire::https::Proxy" "Get:.*https://deb.debian.org" "$U"
rm -rf /var/lib/apt/lists/*
printf 'Acquire::http::Proxy "%s";\n' "$HTTP_URL" > $C
show "https sources with only Acquire::http::Proxy set" "$U 2>&1 | head -6"
show "undo block" "$(sed 's/^sudo //' $G/bash-7.txt)"
done_case
