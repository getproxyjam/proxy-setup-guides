# Python ETL guide: the session block and the SQLite upsert block.
. /cases/lib.sh
trust_ca
# the session sets trust_env=False, so REQUESTS_CA_BUNDLE is not read: the test CA goes into certifi
cat /certs/ca.crt >> "$(python -c 'import certifi; print(certifi.where())')"
echo "VERSION $(python -V), SQLite $(python -c 'import sqlite3; print(sqlite3.sqlite_version)')"
G=/code/python-etl-pipeline-proxy
export REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt ETL_PROXY_URL=$HTTP_URL
mkdir -p /tmp/w; cd /tmp/w
{ cat $G/python-1.txt; echo 'r = session.get("https://api.ipify.org", timeout=20); print(r.text)'; } > e.py
expect "extract session through the proxy" "$PROXY_IP" "python e.py"
show "wrong password" "ETL_PROXY_URL=http://testuser:nope@proxy.example.com:8080 python e.py 2>&1 | tail -1"
show "wrong port" "ETL_PROXY_URL=http://testuser:testpass@proxy.example.com:8081 python e.py 2>&1 | tail -1"
show "variable missing" "env -u ETL_PROXY_URL python e.py 2>&1 | tail -1"
{ echo 'import sqlite3'; cat $G/python-2.txt; cat <<'PY'
conn = sqlite3.connect("t.db")
conn.execute("CREATE TABLE IF NOT EXISTS items (id TEXT PRIMARY KEY, source TEXT, payload TEXT, updated_at TEXT)")
row = {"id": "1", "source": "s", "payload": "a", "updated_at": "t"}
load(conn, [row]); load(conn, [{**row, "payload": "b"}])
print(conn.execute("SELECT count(*), max(payload) FROM items").fetchone())
PY
} > l.py
expect "load is idempotent" "\(1, 'b'\)" "python l.py"
done_case
