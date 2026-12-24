# ChatGPT and Claude guides: fetch blocks through the proxy; API blocks against a local stub (no key, shape only).
. /cases/lib.sh
trust_ca; export REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt PROXY_URL=$HTTP_URL
PKGS="openai==3.76.1 anthropic==2.25.0 beautifulsoup4==4.15.0"; [ "$LATEST" != 1 ] || PKGS="openai anthropic beautifulsoup4"
# $PKGS is deliberately unquoted: three packages
pip install -q --proxy "$HTTP_URL" $PKGS 2>&1 | tail -1
pip list 2>/dev/null | awk '$1=="requests"||$1=="openai"||$1=="anthropic"||$1=="beautifulsoup4"{print "VERSION "$1" "$2}'
G=/code/chatgpt-assisted-web-scraping-proxy-setup
C=/code/claude-assisted-web-scraping-proxy-setup
mkdir -p /tmp/w; cd /tmp/w
cat > stub.py <<'PY'
import json
from http.server import BaseHTTPRequestHandler, HTTPServer
class H(BaseHTTPRequestHandler):
    def do_POST(self):
        self.rfile.read(int(self.headers["Content-Length"]))
        if "messages" in self.path:
            b = {"id":"msg_1","type":"message","role":"assistant","model":"m","content":[{"type":"text","text":"STUB-CLAUDE"}],"stop_reason":"end_turn","usage":{"input_tokens":1,"output_tokens":1}}
        else:
            b = {"id":"resp_1","object":"response","created_at":0,"model":"m","status":"completed","parallel_tool_calls":False,"tool_choice":"auto","tools":[],
                 "output":[{"type":"message","id":"m1","role":"assistant","status":"completed","content":[{"type":"output_text","text":"STUB-OPENAI","annotations":[]}]}]}
        d = json.dumps(b).encode()
        self.send_response(200); self.send_header("Content-Type","application/json"); self.send_header("Content-Length",str(len(d))); self.end_headers(); self.wfile.write(d)
HTTPServer(("127.0.0.1",8001),H).serve_forever()
PY
python stub.py >/dev/null 2>&1 & sleep 1
export OPENAI_API_KEY=fake OPENAI_BASE_URL=http://127.0.0.1:8001/v1 ANTHROPIC_API_KEY=fake ANTHROPIC_BASE_URL=http://127.0.0.1:8001
{ cat $G/python-1.txt; echo "print(get_page('https://api.ipify.org', '$HTTP_URL'))"; } > a.py
expect "chatgpt block 1: get_page" "\(200, '$PROXY_IP'\)" "python a.py"
{ cat $G/python-2.txt; echo 'print(repair_fragment("<b>x</b>"))'; } > b.py
expect "chatgpt block 3: repair_fragment (stub)" "STUB-OPENAI" "python b.py"
{ cat $C/python-1.txt; echo 'print(fetch_and_store("https://api.ipify.org"))'; } > c.py
expect "claude block 1: fetch_and_store" "^$PROXY_IP" "python c.py && ls pages"
echo "<body><script>x</script><h1>T</h1></body>" > sample.html
expect "claude block 2 (stub)" "STUB-CLAUDE" "python $C/python-2.txt"
done_case
