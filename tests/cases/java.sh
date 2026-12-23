# Java HttpClient guide.
. /cases/lib.sh
cp /certs/ca.crt /tmp/ca.crt
keytool -importcert -noprompt -cacerts -storepass changeit -alias pst -file /tmp/ca.crt >/dev/null 2>&1
echo "VERSION $(java -version 2>&1 | head -1)"
G=/code/java-httpclient-proxy-configuration
mkdir -p /tmp/j; cd /tmp/j; cp $G/java-1.txt ProxyCheck.java
F='-Djdk.http.auth.tunneling.disabledSchemes=""'
expect "block 1 with the tunneling flag" "^$PROXY_IP" "java $F ProxyCheck.java"
show "without the tunneling flag" "java ProxyCheck.java 2>&1 | head -5"
show "wrong password" "PROXY_PASS=nope java $F ProxyCheck.java 2>&1 | head -5"
sed 's/8080/8081/' ProxyCheck.java > wp.java; mkdir wp && mv wp.java wp/ProxyCheck.java
show "wrong port" "java $F wp/ProxyCheck.java 2>&1 | grep -E 'Exception|Caused' | head -4"
mkdir sp && sed 's/8080/1080/' ProxyCheck.java > sp/ProxyCheck.java
show "wrong scheme: SOCKS port with ProxySelector" "java $F sp/ProxyCheck.java 2>&1 | grep -E 'Exception|Caused' | head -4"
mkdir np && sed 's/\.proxy(ProxySelector.*$/.proxy(HttpClient.Builder.NO_PROXY)/' ProxyCheck.java > np/ProxyCheck.java
show "NO_PROXY (direct, fails on this isolated network)" "java np/ProxyCheck.java 2>&1 | grep -E 'Exception|Caused' | head -3"
mkdir prop && sed '/\.proxy(ProxySelector/d' ProxyCheck.java > prop/ProxyCheck.java
expect "system properties, no .proxy() call" "^$PROXY_IP" "java -Dhttps.proxyHost=proxy.example.com -Dhttps.proxyPort=8080 $F prop/ProxyCheck.java"
show "guide block 2 as written (properties plus explicit .proxy())" "java -Dhttps.proxyHost=proxy.example.com -Dhttps.proxyPort=8081 $F ProxyCheck.java"
show "socksProxyHost properties, no .proxy() call" "java -DsocksProxyHost=proxy.example.com -DsocksProxyPort=1080 -Djava.net.socks.username=testuser -Djava.net.socks.password=testpass prop/ProxyCheck.java 2>&1 | grep -E 'Exception|Caused|^[0-9]' | head -4"
done_case
