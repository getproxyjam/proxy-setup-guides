# wget guide (another section): results are reported, the guide is not edited from here.
. /cases/lib.sh
trust_ca
G=/code/wget-proxy-configuration
export HOME=/tmp/h PROXY_PASS=testpass; mkdir -p $HOME; cd $HOME
s() { sed -e 's/"username"/"testuser"/' -e 's/"password"/"testpass"/' -e 's/your_username/testuser/' -e 's/your_password/testpass/' "$@"; }
expect "block 1: -e options" "$PROXY_IP" "$(s $G/bash-1.txt)"
show "block 2: environment" "$(s $G/bash-2.txt) 2>&1 | tail -3"
show "block 4: http and https" "$(s $G/bash-4.txt) 2>&1 | tail -3"
expect "block 6: -S" "$PROXY_IP" "$(s $G/bash-6.txt)"
s $G/bash-5.txt | sh
expect "block 5: ~/.wgetrc" "$PROXY_IP" "wget -qO- https://api.ipify.org"
done_case
