# Shared helpers, sourced inside every client container.
export PROXY_USER=testuser PROXY_PASS=testpass
HTTP_URL=http://testuser:testpass@proxy.example.com:8080
SOCKS_URL=socks5://testuser:testpass@proxy.example.com:1080
FAILS=0

# show <label> <shell command>: run it and record output and exit code.
show() {
  echo; echo "### $1"; echo "\$ $2"
  timeout 90 sh -c "$2" 2>&1; echo "[exit $?]"
}

# expect <label> <regex> <shell command>: as show, and fail the case if the output does not match.
expect() {
  echo; echo "### $1"; echo "\$ $3"
  _out=$(timeout 90 sh -c "$3" 2>&1); _rc=$?
  printf '%s\n[exit %s]\n' "$_out" "$_rc"
  if printf '%s' "$_out" | grep -Eq -- "$2"; then echo "PASS: $1"; else echo "FAIL: $1 (wanted: $2)"; FAILS=$((FAILS+1)); fi
}

trust_ca() {
  cp /certs/ca.crt /usr/local/share/ca-certificates/pst-test-ca.crt && update-ca-certificates >/dev/null 2>&1
}

done_case() { echo; echo "failures: $FAILS"; exit "$FAILS"; }
