# The three Python guides that involve no proxy or only build payloads.
. /cases/lib.sh
trust_ca
echo "VERSION $(python -V)"
echo "VERSION ruff $(ruff --version | awk '{print $2}')"
mkdir -p /tmp/w/src; cd /tmp/w
S=/code/check-python-syntax-before-running
printf 'def f():\n    return 1\n' > script.py; cp script.py src/ok.py; printf 'def f(:\n' > bad.py
expect "syntax: py_compile ok" "OK" "$(cat $S/bash-1.txt) && echo OK"
show "syntax: py_compile error" "python3 -m py_compile bad.py"
expect "syntax: compileall" "OK" "$(cat $S/bash-2.txt) && echo OK"
cp $S/python-1.txt check.py
expect "syntax: ast checker ok" "OK" "python check.py script.py && echo OK"
show "syntax: ast checker error" "python check.py bad.py"
show "syntax: ruff" "$(cat $S/bash-3.txt)"
show "syntax: ruff error" "ruff check bad.py 2>&1 | head -8"
J=/code/python-json-dumps-proxy-payloads
cp $J/python-1.txt j1.py; expect "json: dumps" "OK" "python j1.py && echo OK"
expect "json: default=" "2026-12-16" "python $J/python-2.txt"
sed -e 's#https://api.example.com/items#https://example.com/items#' -e 's#user:pass@#testuser:testpass@#' $J/python-3.txt > j3.py
show "json: requests json= through the proxy (status)" "{ cat j3.py; echo 'print(r.status_code, r.request.headers[\"Content-Type\"], r.request.body)'; } | REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt python -"
expect "json: redact" "user:\*\*\*@proxy.example.com:8080" "python $J/python-4.txt"
R=/code/run-python-script-from-terminal
echo 'print("hello")' > hello.py
expect "run: python3 --version" "Python 3" "$(cat $R/bash-1.txt)"
expect "run: python3 hello.py" "hello" "$(cat $R/bash-2.txt)"
expect "run: venv and install through the proxy" "hello" "export PIP_PROXY=$HTTP_URL; $(sed 's/^source /. /' $R/bash-4.txt)"
expect "run: sys.executable" "python" "$(cat $R/bash-5.txt)"
printf 'import argparse\np=argparse.ArgumentParser();p.add_argument("--date");p.add_argument("--output");a=p.parse_args();print(a.date,a.output)\n' > report.py
expect "run: arguments" "2026-12-16 /tmp/report.csv" "$(cat $R/bash-6.txt)"
printf 'import os;print(os.environ["APP_PROXY_URL"])\n' > report.py
expect "run: env variable" "@host:8080" "$(cat $R/bash-7.txt)"
printf 'import sys;print(sys.stdin.read().strip())\n' > check.py
expect "run: stdin pipe" "example.com" "$(cat $R/bash-8.txt)"
show "run: missing file" "python3 nothere.py"
show "syntax: ruff --select E999" "ruff check --select E999 bad.py 2>&1 | tail -4"
show "json: unserializable type" "python -c 'import json; json.dumps({1, 2})' 2>&1 | tail -1"
done_case
