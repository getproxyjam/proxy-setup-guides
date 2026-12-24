# Linux desktop proxy guide: gsettings commands and shell variables on Debian, no graphical session.
. /cases/lib.sh
G=/code/linux-desktop-proxy-setup
export http_proxy=$HTTP_URL
{ apt-get update && apt-get install -y --no-install-recommends libglib2.0-bin gsettings-desktop-schemas dconf-gsettings-backend dconf-cli dbus-daemon dbus-x11 glib-networking python3-gi gir1.2-glib-2.0 sudo; } >/tmp/apt.log 2>&1 || { tail -20 /tmp/apt.log; exit 1; }
unset http_proxy; rm -rf /var/lib/apt/lists/*
trust_ca
echo "VERSION gsettings-desktop-schemas $(dpkg-query -W -f='${Version}' gsettings-desktop-schemas), glib $(gsettings --version), $(curl --version | head -1 | cut -c1-11), $(git --version), Debian $(cat /etc/debian_version)"
PIP=$(getent hosts proxy.example.com | awk '{print $1}')
echo "$PIP proxy.example.net" >> /etc/hosts

# ---- gsettings blocks inside one D-Bus session, so values persist
export XDG_CURRENT_DESKTOP=GNOME
eval "$(dbus-launch --sh-syntax)"
expect "block 1: gsettings commands run" "^rc=0" "sh -e $G/bash-1.txt; echo rc=\$?"
R="gsettings list-recursively org.gnome.system.proxy"
show "stored values" "$R"
expect "block 1: values stored" "org\.gnome\.system\.proxy\.https port 8080" "$R"
cat > /tmp/r.py <<'PY'
from gi.repository import Gio
r = Gio.ProxyResolver.get_default()
for u in ("http://api.ipify.org/", "https://api.ipify.org/", "http://localhost/", "http://127.0.0.5/", "http://host.local/"):
    print(u, r.lookup(u, None))
PY
show "line 56: what the GLib proxy resolver answers" "python3 /tmp/r.py"
expect "line 56: GLib resolver follows the settings" "https://api\.ipify\.org/ \['http://proxy\.example\.net:8080'\]" "python3 /tmp/r.py"
expect "ignore-hosts: loopback range and *.local are direct" "^3$" "python3 /tmp/r.py | grep -c 'direct://'"
expect "line 56: curl does not read gsettings" "Could not resolve|timed out|Failed to connect" "curl -sS -m 5 https://api.ipify.org"
expect "block 2: clear" "'none'" "sh $G/bash-2.txt; gsettings get org.gnome.system.proxy mode"
expect "block 2: resolver is direct again" "https://api\.ipify\.org/ \['direct://'\]" "python3 /tmp/r.py"

# ---- shell variables
sed 's/user:password/user:pass/g' $G/bash-3.txt > /tmp/env.sh
E=". /tmp/env.sh;"
expect "block 3 + plain curl (bash-5) exits through the proxy" "^$PROXY_IP" "$E $(sed -n '/^env/!p' $G/bash-5.txt)"
expect "block 5: env | grep" "ALL_PROXY=socks5h" "$E $(sed -n 1p $G/bash-5.txt)"
expect "block 4: curl -x (guide address, test login)" "^$PROXY_IP" "$(sed 's#http://proxy#http://user:pass@proxy#' $G/bash-4.txt)"
U=http://user:pass@proxy.example.net:8080
expect "line 74: curl ignores uppercase HTTP_PROXY for http://" "Could not resolve" "HTTP_PROXY=$U curl -sS -m 10 http://api.ipify.org"
expect "line 74: lowercase http_proxy works" "^$PROXY_IP" "http_proxy=$U curl -sS -m 10 http://api.ipify.org"
expect "line 74: uppercase HTTPS_PROXY works" "^$PROXY_IP" "HTTPS_PROXY=$U curl -sS -m 10 https://api.ipify.org"
expect "line 74: uppercase ALL_PROXY works" "^$PROXY_IP" "ALL_PROXY=$U curl -sS -m 10 https://api.ipify.org"
expect "line 74: socks5h resolves on the proxy" "^$PROXY_IP" "ALL_PROXY=socks5h://user:pass@proxy.example.net:1080 curl -sS -m 10 https://echo.test"
expect "line 74: socks5 resolves locally" "Could not resolve" "ALL_PROXY=socks5://user:pass@proxy.example.net:1080 curl -sS -m 10 https://echo.test"
echo "$ECHO_DIRECT_IP local.test" >> /etc/hosts
expect "control: socks5 works for a name the client can resolve" "^[0-9.]+$" "ALL_PROXY=socks5://user:pass@proxy.example.net:1080 curl -sS -m 10 http://local.test/"
NET=$(echo $ECHO_DIRECT_IP | awk -F. '{print $1"."$2".0.0/16"}')
expect "NO_PROXY CIDR form goes direct" "^$(getent hosts "$(hostname)" | awk '{print $1}')" "http_proxy=$U NO_PROXY=$NET curl -sS -m 10 http://$ECHO_DIRECT_IP/"

# ---- line 76: /etc/environment and /etc/profile.d
useradd -m u1
cp /etc/environment /tmp/environment.orig
grep '^export http_proxy' /tmp/env.sh > /etc/environment
expect "line 76: export line in /etc/environment is read by a new PAM session" "http_proxy=" "su - u1 -c 'env | grep -i ^http_proxy'"
cp /tmp/environment.orig /etc/environment
grep '^export http_proxy' /tmp/env.sh > /etc/profile.d/proxy
expect "line 76: a file in profile.d without .sh is ignored" "^0$" "su - u1 -c 'env | grep -ci ^http_proxy'"
mv /etc/profile.d/proxy /etc/profile.d/proxy.sh
expect "line 76: profile.d/*.sh applies to a login shell" "http_proxy=" "su - u1 -c 'env | grep -i ^http_proxy'"
rm /etc/profile.d/proxy.sh

# ---- package managers and tools
printf 'Acquire::http::Proxy "%s";\nAcquire::https::Proxy "%s";\n' $U $U > /etc/apt/apt.conf.d/80proxy
expect "line 89: APT file" "Reading package lists" "apt-get -o Acquire::Retries=0 update"
rm /etc/apt/apt.conf.d/80proxy
apt-get -o Acquire::http::Proxy=$U install -y --no-install-recommends git >/dev/null 2>&1
L="git ls-remote https://github.com/rofl0r/proxychains-ng HEAD"
git config --global http.proxy $U
expect "line 91: git http.proxy (also used for https:// remotes)" "HEAD" "$L"
git config --global --unset http.proxy
git config --global https.proxy $U
expect "line 91: git https.proxy alone does nothing" "Could not resolve host" "$L"
expect "line 91: --unset" "^rc=0" "git config --global --unset https.proxy; echo rc=\$?"

# ---- sudo
expect "line 123: sudo drops the variables" "^0$" "$E sudo env | grep -ci _proxy"
expect "line 123: sudo -E keeps them" "http_proxy=" "$E sudo -E env | grep -i ^http_proxy"
done_case
