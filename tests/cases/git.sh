# Git guide: HTTPS remotes against github.com through the test proxy, SSH remotes against a local sshd.
. /cases/lib.sh
G=/code/git-http-ssh-proxy-configuration
export HOME=/tmp/h GIT_TERMINAL_PROMPT=0; mkdir -p $HOME
echo "VERSION $(git --version)"
echo "VERSION $(ssh -V 2>&1)"
echo "VERSION $(ncat --version 2>&1 | head -1)"
R=https://github.com/git/git.git
LS="git ls-remote $R HEAD"
reset() { rm -f $HOME/.gitconfig $HOME/.git-credentials; }
show "no proxy: direct access is impossible" "$LS"
# the credential helper answers the password prompt; GIT_ASKPASS stands in for the keyboard
printf '#!/bin/sh\necho "asked: $1" >> /tmp/asked\necho proxypass\n' > /tmp/askpass; chmod +x /tmp/askpass
git config --global credential.helper store
sed -n '2p' $G/bash-1.txt | sh
expect "block 1: URL with username only, password from the helper" "HEAD" "GIT_ASKPASS=/tmp/askpass $LS"
show "what was asked, and whether it was stored" "cat /tmp/asked; sed 's/proxypass/[password]/' $HOME/.git-credentials"
rm -f /tmp/asked; expect "second run uses the stored password" "HEAD" "GIT_ASKPASS=/tmp/askpass $LS; test ! -e /tmp/asked && echo no-prompt"
reset
sed -n '5p' $G/bash-1.txt | sed 's/proxyuser@/proxyuser:proxypass@/' | sh
expect "block 1: socks5h" "HEAD" "$LS"
reset; git config --global http.proxy http://proxyuser:proxypass@proxy.example.com:8080
git config --global http.https://git.internal.example.proxy ""
expect "block 2: global proxy with an empty override for one host" "HEAD" "$LS"
show "block 2: the override goes direct" "git ls-remote https://git.internal.example/x.git 2>&1 | tail -1"
reset
expect "block 3: -c http.proxy clone" "Cloning into" "cd /tmp && git -c http.proxy=http://proxyuser:proxypass@proxy.example.com:8080 clone --depth 1 https://github.com/octocat/Hello-World.git hw 2>&1"
show "remote.origin.proxy" "cd /tmp/hw && git config remote.origin.proxy http://proxyuser:proxypass@proxy.example.com:8080 && git ls-remote origin HEAD"
show "block 4: proxyAuthMethod basic" "$(cat $G/bash-4.txt) && git -c http.proxy=http://proxyuser:proxypass@proxy.example.com:8080 $( echo ls-remote) $R HEAD"
reset; git config --global http.proxy http://proxyuser:proxypass@proxy.example.com:8080
show "verbose output" "GIT_CURL_VERBOSE=1 $LS 2>&1 | grep -E 'Connected to|Establish|CONNECT|HTTP/1.[01] 200|Proxy-Authorization' | sed 's/Basic .*/Basic [redacted]/'"
show "config --show-origin" "git config --list --show-origin | grep -i proxy | sed 's/proxypass/[password]/'"
reset
show "wrong password" "git -c http.proxy=http://proxyuser:nope@proxy.example.com:8080 $( echo ls-remote) $R"
show "no password and no prompt" "git -c http.proxy=http://proxyuser@proxy.example.com:8080 ls-remote $R"
show "wrong port" "git -c http.proxy=http://proxyuser:proxypass@proxy.example.com:8081 ls-remote $R"
show "wrong scheme: https proxy url" "git -c http.proxy=https://proxyuser:proxypass@proxy.example.com:8080 ls-remote $R"
show "socks wrong password" "git -c http.proxy=socks5h://proxyuser:nope@proxy.example.com:1080 ls-remote $R"
show "HTTPS_PROXY applies when http.proxy is unset" "https_proxy=http://proxyuser:proxypass@proxy.example.com:8080 $LS"
show "unset of a key that is not there" "git config --global --unset-all http.proxy; echo code=\$?"
show "is https.proxy a git key" "git help -c | grep -ix 'https.proxy' || echo not-listed"

# SSH remotes: the guide's config blocks with a local sshd (git.test) in place of github.com
mkdir -p $HOME/.ssh; cp /key/id $HOME/.ssh/id_test; chmod 600 $HOME/.ssh/id_test
export GIT_SSH_COMMAND="ssh -F $HOME/.ssh/config -i $HOME/.ssh/id_test -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o BatchMode=yes -o LogLevel=ERROR"
cfg() { sed 's/HostName github.com/HostName git.test/' > $HOME/.ssh/config; chmod 600 $HOME/.ssh/config; }
S="git ls-remote git@github.com:org/repo.git"
# The test proxy wants a login, which OpenBSD nc cannot send to SOCKS5.
cfg < $G/sshconfig-1.txt; show "block ssh-1: nc -X 5 (proxy requires a login)" "$S"
printf 'Host github.com\n HostName git.test\n User git\n ProxyCommand nc -X connect -x proxy.example.com:8080 -P proxyuser %%h %%p\n' > $HOME/.ssh/config
show "nc -X connect -P without a terminal" "$S"
sed 's/proxyuser:proxypass/testuser:testpass/' $G/sshconfig-2.txt | cfg; expect "block ssh-2: ncat socks5 with proxy-auth" "refs/heads/main" "$S"
sed -e 's/:1080 --proxy-type socks5/:8080 --proxy-type http/' $G/sshconfig-2.txt | cfg; expect "ncat http with proxy-auth" "refs/heads/main" "$S"
sed -e 's/proxyuser:proxypass/proxyuser:nope/' $G/sshconfig-2.txt | cfg; show "ncat socks5 wrong password" "$S"
sed -e 's/:1080 --proxy-type socks5/:8080 --proxy-type http/' -e 's/proxyuser:proxypass/proxyuser:nope/' $G/sshconfig-2.txt | cfg; show "ncat http wrong password" "$S"
printf 'Host github.com\n HostName git.test\n User git\n ProxyCommand nc -X connect -x proxy.example.com:3129 %%h %%p\n' > $HOME/.ssh/config
expect "block ssh-1 alternative: nc -X connect, no-login proxy" "refs/heads/main" "$S"
done_case
