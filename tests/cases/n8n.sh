# n8n guide: an HTTP Request node run headless with the environment block of the compose example.
. /cases/lib.sh
export N8N_USER_FOLDER=/tmp/n8n N8N_DIAGNOSTICS_ENABLED=false N8N_VERSION_NOTIFICATIONS_ENABLED=false NODE_EXTRA_CA_CERTS=/certs/ca.crt
echo "VERSION n8n $(n8n --version)"
# the environment lines of the guide's compose block
eval "$(sed -n 's/^ *- \([A-Z_]*_PROXY\)=\(.*\)$/export \1="\2"/p' /code/n8n-proxy-configuration/yaml-1.txt)"
env | grep '_PROXY=' | sort
cat > /tmp/wf.json <<'JSON'
{"id":"pstwf00000000001","name":"ip","active":false,"settings":{},"connections":{"Start":{"main":[[{"node":"Get","type":"main","index":0}]]}},
"nodes":[{"id":"a","name":"Start","type":"n8n-nodes-base.manualTrigger","typeVersion":1,"position":[0,0],"parameters":{}},
{"id":"b","name":"Get","type":"n8n-nodes-base.httpRequest","typeVersion":4.2,"position":[200,0],"parameters":{"url":"https://api.ipify.org?format=json","options":{}}}]}
JSON
n8n import:workflow --input=/tmp/wf.json >/dev/null 2>&1 || echo "import failed"
R='n8n execute --id=pstwf00000000001'
expect "HTTP Request node through HTTPS_PROXY" "$PROXY_IP" "$R 2>&1 | tail -40"
show "wrong password" "HTTPS_PROXY=http://user:nope@proxy.example.com:8080 $R 2>&1 | grep -vE 'DOCTYPE|<' | grep -E '"message"|Error:|Error$|^[0-9]{3} ' | head -6"
show "wrong port" "HTTPS_PROXY=http://user:pass@proxy.example.com:8081 $R 2>&1 | grep -vE 'DOCTYPE|<' | grep -E '"message"|Error:|Error$|^[0-9]{3} ' | head -6"
show "NO_PROXY matches the host (direct, fails on this isolated network)" "NO_PROXY=api.ipify.org $R 2>&1 | grep -vE 'DOCTYPE|<' | grep -E '"message"|Error:|Error$|^[0-9]{3} ' | head -6"
done_case
