# Docker proxy guide, the line about which variable case a runtime reads first. Runs on the golang image.
. /cases/lib.sh
echo "VERSION $(go version | awk '{print $3}')"
cat > /tmp/p.go <<'GO'
package main

import ("fmt"; "net/http")

func main() {
	r, _ := http.NewRequest("GET", "https://x.test/", nil)
	u, _ := http.ProxyFromEnvironment(r)
	fmt.Println("uses", u)
}
GO
expect "Go reads HTTPS_PROXY before https_proxy" "uses http://upper:1" "https_proxy=http://lower:1 HTTPS_PROXY=http://upper:1 go run /tmp/p.go"
done_case
