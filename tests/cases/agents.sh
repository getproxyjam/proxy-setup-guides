# Proxy configuration for AI agents: the httpx snippet and the fetch MCP server entry.
. /cases/lib.sh
trust_ca; cat /certs/ca.crt >> "$(python -c 'import certifi; print(certifi.where())')"
G=/code/proxy-configuration-for-ai-agents
mkdir -p /tmp/w; cd /tmp/w
export AGENT_PROXY_URL=$HTTP_URL
{ cat $G/python-1.txt; echo 'print(client.get("https://api.ipify.org").text)'; } > a.py
expect "httpx client snippet" "$PROXY_IP" "python a.py"
# the server from the JSON block, installed through the proxy, then asked to fetch the echo target
HTTPS_PROXY=$HTTP_URL pip install -q uv 2>&1 | grep -v '^\[notice'
export HTTPS_PROXY=http://user:pass@proxy.example.com:8080 NO_PROXY=localhost,127.0.0.1 SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
# (SSL_CERT_FILE only makes the server trust the harness CA)
uvx mcp-server-fetch </dev/null >/dev/null 2>&1
echo "VERSION uv $(uv --version | awk '{print $2}'), mcp-server-fetch $(ls -d $(uv cache dir)/archive-v0/*/mcp_server_fetch-*.dist-info 2>/dev/null | head -1 | sed 's/.*mcp_server_fetch-//; s/.dist-info//')"
cat > mcp.py <<'PY'
import json, subprocess
p = subprocess.Popen(["uvx", "mcp-server-fetch", "--ignore-robots-txt"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
def send(o): p.stdin.write(json.dumps(o) + "\n"); p.stdin.flush()
send({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "t", "version": "1"}}})
p.stdout.readline()
send({"jsonrpc": "2.0", "method": "notifications/initialized"})
send({"jsonrpc": "2.0", "id": 2, "method": "tools/call", "params": {"name": "fetch", "arguments": {"url": "https://api.ipify.org", "raw": True}}})
print(p.stdout.readline())
p.kill()
PY
expect "mcp-server-fetch tool call with HTTPS_PROXY in env" "$PROXY_IP" "python mcp.py 2>&1 | tail -3"
done_case
