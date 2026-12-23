---
title: "Go Proxy Setup: net/http Transport, Auth, SOCKS5"
description: "Send Go net/http requests through an HTTP or SOCKS5 proxy with Transport.Proxy, keep credentials in env vars, verify the exit IP, and fix common errors."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/go-net-http-proxy-configuration"
primary_keyword: "golang proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://pkg.go.dev/net/http"
  - "https://pkg.go.dev/golang.org/x/net/proxy"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=go-net-http-proxy-configuration"
related:
  - "curl-proxy-configuration"
  - "python-proxy-configuration-socks-http"
  - "axios-nodejs-proxy-configuration"
  - "socks5-proxy-configuration-fields"
---

In Go, a proxy belongs to the `http.Transport`, not to the `http.Client`. Set `Transport.Proxy` to a function that returns the proxy URL, and every request made through that client follows it. This program reads the credentials from environment variables, so nothing secret lands in source control or shell history:

```go
package main

import (
	"fmt"
	"io"
	"log"
	"net/http"
	"net/url"
	"os"
	"time"
)

func main() {
	proxyURL := &url.URL{
		Scheme: "http",
		Host:   "proxy.example.com:8080",
		User:   url.UserPassword(os.Getenv("PROXY_USER"), os.Getenv("PROXY_PASS")),
	}

	transport := http.DefaultTransport.(*http.Transport).Clone()
	transport.Proxy = http.ProxyURL(proxyURL)

	client := &http.Client{Transport: transport, Timeout: 30 * time.Second}

	resp, err := client.Get("https://api.ipify.org")
	if err != nil {
		log.Fatal(err)
	}
	defer resp.Body.Close()
	body, _ := io.ReadAll(resp.Body)
	fmt.Println(string(body))
}
```

Run it with `PROXY_USER=... PROXY_PASS=... go run .`. The printed address should be the proxy's exit IP, for example the one shown for a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=go-net-http-proxy-configuration) static residential proxy. ProxyJam static residential proxies support HTTP and SOCKS5, so either URL scheme below applies.

Tested on 2026-12-23: Go 1.27.5 (golang:1.27.5), against a local authenticated test proxy.

## How Transport.Proxy works

`Transport.Proxy` is a `func(*Request) (*url.URL, error)`. Go calls it for each request. A returned error aborts the request, and a nil URL means a direct connection. The standard library gives you two ready-made functions:

- `http.ProxyURL(u)` always returns the same URL. Use it when one program must always use one proxy.
- `http.ProxyFromEnvironment` reads the proxy from the environment on a per-request basis.

Per the `net/http` documentation, the proxy type comes from the URL scheme: `http`, `https`, `socks5`, and `socks5h` are supported, and an empty scheme means `http`. If the URL has a userinfo part, Go sends the username and password in a `Proxy-Authorization` header.

Why `DefaultTransport.Clone()` instead of `&http.Transport{}`? The default transport carries sensible dial, TLS handshake, and idle-connection settings. A bare struct has none of them, so a stalled proxy can hang a goroutine for a long time.

## Using environment variables

`http.DefaultTransport` already uses `ProxyFromEnvironment`, so a plain `http.Get` obeys the environment with no code at all. The function reads `HTTP_PROXY`, `HTTPS_PROXY`, and `NO_PROXY`, or their lowercase forms. A request uses the variable that matches its scheme unless `NO_PROXY` excludes the host:

```bash
export HTTPS_PROXY="http://proxy.example.com:8080"
export NO_PROXY="internal.example"
go run .
```

The value can be a full URL or `host[:port]`, in which case `http` is assumed. Any other form returns an error. One special case catches people out: when the request host is `localhost` (with or without a port), `ProxyFromEnvironment` returns no proxy, so local test servers bypass it even when the variables are set. A custom transport that you configure with `ProxyURL` does not read the environment at all, which is the usual reason `HTTPS_PROXY` seems ignored.

## SOCKS5 proxies

`Transport.Proxy` accepts a `socks5://` URL directly, so the only change is the scheme and port:

```go
proxyURL := &url.URL{
	Scheme: "socks5",
	Host:   "proxy.example.com:1080",
	User:   url.UserPassword(os.Getenv("PROXY_USER"), os.Getenv("PROXY_PASS")),
}
transport.Proxy = http.ProxyURL(proxyURL)
```

The documentation states that `socks5` is treated the same as `socks5h`, so the proxy resolves destination hostnames, not your machine. If you need a custom dialer instead, the `golang.org/x/net/proxy` package offers `proxy.SOCKS5(network, address, auth, forward)`, which returns a `Dialer` for a SOCKSv5 connection with an optional username and password (RFC 1928 and RFC 1929). Assign its `DialContext` to `transport.DialContext` and leave `Transport.Proxy` unset, otherwise two proxy layers stack.

## Extra CONNECT headers and timeouts

For HTTPS targets the transport opens a `CONNECT` tunnel first. Two fields shape that step: `ProxyConnectHeader` sets static headers on the `CONNECT` request, and `GetProxyConnectHeader` computes them per target (when it is set, `ProxyConnectHeader` is ignored). `OnProxyConnectResponse` lets you inspect the proxy's reply before the status check.

Set time limits at both levels. `Client.Timeout` caps the whole exchange including reading the body. On the transport, `ResponseHeaderTimeout` limits how long to wait for response headers after the request is written, and `IdleConnTimeout` closes idle keep-alive connections.

## Reuse the Transport

Build one `Transport` and share it. Each transport owns its connection pool, so creating a new one per request defeats keep-alive and adds a fresh proxy handshake each time. `http.DefaultMaxIdleConnsPerHost` is 2, so raise `MaxIdleConnsPerHost` if many goroutines hit the same host. Transports are safe for concurrent use.

## Verify the exit IP

Compare two requests: one with the proxy transport and one with `&http.Client{}` that uses `ProxyFromEnvironment`. They should print different addresses. Checking an IP echo service confirms the route; it does not prove how any website will treat the address.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `proxyconnect tcp: dial tcp ...: connect: connection refused` | Nothing is listening on that proxy host and port. With a `socks5://` URL, a closed port gives the same text. | Check the port; HTTP and SOCKS5 usually use different ones. |
| `Get "https://api.ipify.org": Proxy Authentication Required` | The proxy rejected the `CONNECT` login. A plain `http://` target returns status `407 Proxy Authentication Required` with no error instead. | Check the credentials and build the URL with `url.UserPassword`. |
| `socks connect tcp ...->api.ipify.org:443: username/password authentication failed` | Wrong SOCKS5 login. | Check the SOCKS5 username and password. |
| `proxyconnect tcp: tls: first record does not look like a TLS handshake` | `https://` scheme on a port that speaks plain HTTP. | Use `http://`. |
| `Get "https://api.ipify.org": unexpected EOF` | `http://` scheme pointed at a SOCKS5 port. | Use `socks5://` or the HTTP port. |
| `context deadline exceeded (Client.Timeout exceeded while awaiting headers)` | Seen with `socks5://` pointed at an HTTP port. | Match the scheme to the port. |
| The request ignores the proxy | The host is `localhost`, it matches `NO_PROXY`, or the transport has its own `Proxy` setting. | Check those three in order. |

Keep request rates reasonable and follow each target site's terms. A proxy is a routing tool; it does not guarantee access, anonymity, or any particular outcome.
