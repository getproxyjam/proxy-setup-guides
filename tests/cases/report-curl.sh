# curl guide (another section): its blocks run with the harness login; reported, not edited from here.
. /cases/lib.sh
trust_ca
export HOME=/tmp/h; mkdir -p $HOME; cd $HOME
echo "VERSION $(curl --version | head -1)"
i=0
for f in /code/curl-proxy-configuration/bash-*.txt /code/curl-proxy-configuration/sh-*.txt; do
  [ -f "$f" ] || continue
  sed -e "s/proxy-host/proxy.example.com/g" -e "s/@host:/@proxy.example.com:/g" -e "s#//host:#//proxy.example.com:#g" -e 's/user:pass\b/testuser:testpass/g' -e 's/username:password/testuser:testpass/g' -e 's#httpbin.org/ip#api.ipify.org#g' "$f" > b.sh
  show "$(basename $f)" "timeout 40 sh b.sh 2>&1 | tail -6"
  i=$((i+1))
done
# no blocks means the guide moved, not that it passed
[ "$i" -gt 0 ] || { echo "FAIL: no curl blocks found"; FAILS=1; }
done_case
