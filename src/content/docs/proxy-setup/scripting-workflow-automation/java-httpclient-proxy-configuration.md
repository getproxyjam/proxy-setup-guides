---
title: "Java HttpClient Proxy: ProxySelector and Basic Auth"
description: "Configure java.net.http.HttpClient with ProxySelector and Authenticator, enable Basic auth for HTTPS CONNECT tunnels, set timeouts, and verify your exit IP."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/java-httpclient-proxy-configuration"
primary_keyword: "java httpclient proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://docs.oracle.com/en/java/javase/21/docs/api/java.net.http/java/net/http/HttpClient.Builder.html"
  - "https://docs.oracle.com/en/java/javase/22/core/java-networking.html"
  - "https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/net/doc-files/net-properties.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=java-httpclient-proxy-configuration"
related:
  - "curl-proxy-configuration"
  - "python-proxy-configuration-socks-http"
  - "axios-nodejs-proxy-configuration"
  - "embedding-proxy-in-application-code"
---

Give `java.net.http.HttpClient` a proxy with `HttpClient.Builder.proxy(ProxySelector.of(...))` and answer the proxy's login challenge with `authenticator(...)`. For HTTPS targets there is one extra step that trips almost everyone: the JDK disables Basic authentication for `CONNECT` tunnels by default, so you must clear that setting at launch. Save this as `ProxyCheck.java`:

```java
import java.net.Authenticator;
import java.net.InetSocketAddress;
import java.net.PasswordAuthentication;
import java.net.ProxySelector;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

public class ProxyCheck {
    public static void main(String[] args) throws Exception {
        String user = System.getenv("PROXY_USER");
        String pass = System.getenv("PROXY_PASS");

        HttpClient client = HttpClient.newBuilder()
            .proxy(ProxySelector.of(new InetSocketAddress("proxy.example.com", 8080)))
            .authenticator(new Authenticator() {
                @Override
                protected PasswordAuthentication getPasswordAuthentication() {
                    if (getRequestorType() == RequestorType.PROXY) {
                        return new PasswordAuthentication(user, pass.toCharArray());
                    }
                    return null;
                }
            })
            .connectTimeout(Duration.ofSeconds(10))
            .build();

        HttpRequest request = HttpRequest.newBuilder(URI.create("https://api.ipify.org"))
            .timeout(Duration.ofSeconds(30))
            .build();

        HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
        if (response.statusCode() != 200) {
            System.err.println("HTTP " + response.statusCode());
            System.exit(1);
        }
        System.out.println(response.body());
    }
}
```

Run it with the credentials in the environment and the tunneling property cleared:

```bash
export PROXY_USER="your_username"
read -rs PROXY_PASS && export PROXY_PASS
java -Djdk.http.auth.tunneling.disabledSchemes="" ProxyCheck.java
```

The printed address should be the proxy's exit IP, such as the one assigned to a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=java-httpclient-proxy-configuration) static residential proxy. ProxyJam static residential proxies support HTTP and SOCKS5; the HTTP port is the one this guide uses.

Tested on 2026-12-23: OpenJDK 25.0.5.1 (eclipse-temurin:25-jdk) and 21.0.13.1 (eclipse-temurin:21-jdk), against a local authenticated test proxy.

## Why the tunneling property matters

An `https://` request goes through an HTTP proxy as a `CONNECT` tunnel. The JDK's own `conf/net.properties` ships with `jdk.http.auth.tunneling.disabledSchemes=Basic`, and the Java networking guide describes that property as the list of authentication schemes disabled when tunneling HTTPS over a proxy with `CONNECT`. The same guide notes that `HttpClient` honors both this property and `jdk.http.auth.proxying.disabledSchemes`. The result: your `Authenticator` is never asked for credentials on an HTTPS request, and `send` returns normally with status 407 and no useful body. Check `statusCode()`, as the program above does.

Setting it to an empty value re-enables Basic for tunnels. The JDK disables Basic because it sends the password without encryption on the leg between you and the proxy, so only do this for proxies you trust and reach over a network you control. Prefer the `-D` flag; do not rely on setting it late in `main`. Plain `http://` requests use the separate `jdk.http.auth.proxying.disabledSchemes` property, which the file leaves unset.

## Selecting the proxy

- `ProxySelector.of(address)` sends all HTTP and HTTPS requests to that address; passing `null` disables proxying.
- `HttpClient.Builder.NO_PROXY` is a selector that always returns a direct connection.
- If you call neither, the client uses the default selector, which reads standard system properties.

Those properties are `https.proxyHost` and `https.proxyPort` for HTTPS, `http.proxyHost` and `http.proxyPort` for HTTP, and `http.nonProxyHosts` for exceptions (the default list is `localhost|127.*|[::1]`, and HTTPS shares it). Mind the defaults: `https.proxyPort` falls back to `443` and `http.proxyPort` to `80`, so always set the port. Java does not read `HTTP_PROXY` or `HTTPS_PROXY` environment variables on its own; pass them through to the `-D` flags yourself.

To route through the properties, delete the `.proxy(...)` line from the program, then run:

```bash
java -Dhttps.proxyHost=proxy.example.com -Dhttps.proxyPort=8080 \
     -Djdk.http.auth.tunneling.disabledSchemes="" ProxyCheck.java
```

When you call `.proxy(...)` explicitly, the properties no longer apply to that client. The `Authenticator` still supplies the login.

## Credentials and secrets

Read the username and password from environment variables, as above, or from a secrets manager. Avoid putting the password in `-D` flags or literals in source: process arguments are visible to other users through `ps`, and source gets committed. `read -rs` keeps the password out of shell history.

## Timeouts

`connectTimeout` on the builder limits connection setup. `HttpRequest.Builder.timeout` limits the wait for a response; if none arrives in time, `send` throws an `HttpTimeoutException`. Without it the timeout is effectively infinite, so set both. Build one `HttpClient` and share it: it holds the connection pool, and clients are immutable once built.

## SOCKS5

`ProxySelector.of` builds an HTTP proxy selector. `java.net` also documents `socksProxyHost`, `socksProxyPort`, `socksProxyVersion` (default 5), `java.net.socks.username` and `java.net.socks.password`, but in the test `HttpClient` did not use a SOCKS proxy set that way: it tried to connect directly. Use the HTTP port of your proxy.

## Verify the exit IP

Run the same request once with `HttpClient.Builder.NO_PROXY` and once with your proxy. The two printed addresses should differ. An IP echo shows the route works; it does not predict how a target site treats the address.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `HTTP 407` (printed by the program above), no exception | The tunneling property still disables Basic, so no login was sent. | Launch with `-Djdk.http.auth.tunneling.disabledSchemes=""`. |
| JDK 21: `java.io.IOException: too many authentication attempts. Limit: 3` | Wrong username or password with Basic enabled. | Check `PROXY_USER` and `PROXY_PASS`. |
| JDK 25: `java.io.IOException: Cannot invoke "jdk.internal.net.http.ExchangeImpl.cancel(java.io.IOException)" because "exch.exchImpl" is null` | Also a wrong username or password on the tested build. | Check the credentials; the message does not mention them. |
| `java.net.ConnectException` caused by `java.nio.channels.ClosedChannelException` | Nothing is listening on the proxy port. | Check host and port. |
| `java.io.IOException: HTTP/1.1 header parser received no bytes` | `ProxySelector` pointed at a SOCKS5 port. | Use the HTTP port. |
| A direct connection instead of the proxy | The host matches `http.nonProxyHosts`, the client was built with `NO_PROXY`, or you relied on SOCKS properties. | Set the proxy with `.proxy(...)`. |

Keep request volume reasonable and respect each target site's terms. A proxy does not guarantee access or anonymity.
