# Open-source scraper guide: the Playwright block (browser image).
. /cases/lib.sh
trust_ca
mkdir -p $HOME/.pki/nssdb
certutil -d sql:$HOME/.pki/nssdb -N --empty-password 2>/dev/null; certutil -d sql:$HOME/.pki/nssdb -A -t C,, -n pst -i /certs/ca.crt
/opt/py/bin/pip list 2>/dev/null | awk '$1=="playwright"{print "VERSION "$1" (python) "$2}'
echo "VERSION $(/opt/py/bin/python -V) (browser image)"
echo "VERSION chromium $(/opt/py/bin/python -c 'from playwright.sync_api import sync_playwright
with sync_playwright() as p: b = p.chromium.launch(); print(b.version); b.close()')"
G=/code/open-source-scraper-proxy-workflow
mkdir -p /tmp/w; cd /tmp/w
ME=$(hostname -i | awk '{print $1}')
r() { { cat $G/python-3.txt; printf 'print(render("%s", "proxy.example.com", "8080", "testuser", "%s"))\n' "$1" "$2"; } > b.py; echo "/opt/py/bin/python b.py 2>&1 | tail -8"; }
expect "render through the proxy" "$PROXY_IP" "$(r https://api.ipify.org testpass)"
show "wrong password, https" "$(r https://api.ipify.org nope)"
show "wrong password, http" "$(r http://example.com nope)"
# does the browser read proxy variables when no proxy is passed?
echo "$ECHO_DIRECT_IP api.ipify.org" >> /etc/hosts
cat > c.py <<'PY'
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    b = p.chromium.launch(); pg = b.new_page(); pg.goto("https://api.ipify.org"); print(pg.inner_text("body")); b.close()
PY
show "no proxy option, no variables" "/opt/py/bin/python c.py 2>&1 | tail -3"
show "no proxy option, proxy variables set to a dead port" "D=http://proxy.example.com:8081; HTTPS_PROXY=\$D https_proxy=\$D HTTP_PROXY=\$D http_proxy=\$D /opt/py/bin/python c.py 2>&1 | grep -E 'net::|^[0-9.]+' | head -3"
sed 's/^        page.goto(url, wait_until="domcontentloaded", timeout=45000)/        print("status", page.goto(url, wait_until="domcontentloaded", timeout=45000).status)/' $G/python-3.txt > st.py
echo 'render("http://example.com", "proxy.example.com", "8080", "testuser", "nope")' >> st.py
expect "wrong password on http:// shows as status 407" "status 407" "/opt/py/bin/python st.py"
done_case
