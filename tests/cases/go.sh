# Go net/http guide.
. /cases/lib.sh
trust_ca
G=/code/go-net-http-proxy-configuration
echo "VERSION $(go version)"
export GOTOOLCHAIN=local GOFLAGS=-mod=mod GOPROXY=off
mkdir -p /tmp/m/main /tmp/m/socks /tmp/m/env /tmp/m/err; cd /tmp/m; go mod init t >/dev/null 2>&1
cp $G/go-1.txt main/main.go
# block 2 replaces the proxyURL definition of block 1
awk -v f=$G/go-2.txt '/proxyURL := &url.URL\{/{while((getline l < f)>0) if(l !~ /^transport/) print l; skip=1; next} skip{if($0 ~ /^\t\}$/) skip=0; next} {print}' $G/go-1.txt > socks/main.go
cat > env/main.go <<'GO'
package main

import ("fmt"; "io"; "log"; "net/http"; "os")

func main() {
	r, err := http.Get(os.Args[1])
	if err != nil { log.Fatal(err) }
	b, _ := io.ReadAll(r.Body)
	fmt.Println(r.StatusCode, string(b))
}
GO
cat > err/main.go <<'GO'
package main

import ("fmt"; "io"; "log"; "net/http"; "net/url"; "os"; "time")

func main() {
	u, err := url.Parse(os.Args[1])
	if err != nil { log.Fatal(err) }
	t := http.DefaultTransport.(*http.Transport).Clone()
	t.Proxy = http.ProxyURL(u)
	c := &http.Client{Transport: t, Timeout: 20 * time.Second}
	r, err := c.Get(os.Args[2])
	if err != nil { log.Fatal(err) }
	b, _ := io.ReadAll(r.Body)
	if len(b) > 100 { b = nil }
	fmt.Println(r.StatusCode, r.Status, string(b))
}
GO
for d in main socks env err; do go build -o /tmp/bin/$d ./$d || { echo "FAIL: build $d"; FAILS=$((FAILS+1)); }; done
T=https://api.ipify.org
expect "block 1: HTTP proxy" "^$PROXY_IP" "/tmp/bin/main"
expect "block 2: SOCKS5 proxy" "^$PROXY_IP" "/tmp/bin/socks"
expect "HTTPS_PROXY with the default client" "200 $PROXY_IP" "HTTPS_PROXY=$HTTP_URL /tmp/bin/env $T"
expect "NO_PROXY excludes the host" "lookup api.ipify.org" "HTTPS_PROXY=$HTTP_URL NO_PROXY=api.ipify.org /tmp/bin/env $T"
python_like='127.0.0.1:9'
show "localhost bypasses the environment proxy" "HTTP_PROXY=http://$python_like /tmp/bin/env http://localhost:9999"
expect "socks5h scheme" "200 OK $PROXY_IP" "/tmp/bin/err socks5h://testuser:testpass@proxy.example.com:1080 $T"
show "socks5 with a name only the proxy knows" "/tmp/bin/err socks5://testuser:testpass@proxy.example.com:1080 https://echo.test"
show "wrong password, https" "/tmp/bin/err http://testuser:nope@proxy.example.com:8080 $T"
show "wrong password, plain http" "/tmp/bin/err http://testuser:nope@proxy.example.com:8080 http://example.com"
show "wrong port" "/tmp/bin/err http://testuser:testpass@proxy.example.com:8081 $T"
show "wrong scheme: https proxy url" "/tmp/bin/err https://testuser:testpass@proxy.example.com:8080 $T"
show "wrong scheme: http url, socks port" "/tmp/bin/err http://testuser:testpass@proxy.example.com:1080 $T"
show "wrong scheme: socks url, http port" "/tmp/bin/err socks5://testuser:testpass@proxy.example.com:8080 $T"
show "socks wrong password" "/tmp/bin/err socks5://testuser:nope@proxy.example.com:1080 $T"
show "socks wrong port" "/tmp/bin/err socks5://testuser:testpass@proxy.example.com:8081 $T"
done_case
