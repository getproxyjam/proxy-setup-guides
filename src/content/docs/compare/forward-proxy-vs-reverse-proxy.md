---
title: "Forward Proxy vs Reverse Proxy: The Difference"
description: "A forward proxy acts for clients that choose it. A reverse proxy sits in front of servers. Compare who configures each and what each sees."
sources:
  - "https://www.rfc-editor.org/rfc/rfc9110"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=forward-proxy-vs-reverse-proxy"
related:
  - "socks5-proxy-configuration-fields"
  - "wingate-windows-proxy-server-setup"
  - "mitmproxy-upstream-proxy-setup"
---

A forward proxy works on behalf of the client: you configure your browser or tool to send requests through it, and the target sees the proxy's address. A reverse proxy works on behalf of the server: visitors connect to it as if it were the website, and it passes requests to servers behind it. RFC 9110 calls the first a "proxy" and the second a "gateway", also known as a reverse proxy.

| | Forward proxy | Reverse proxy |
|---|---|---|
| Chosen by | The client | The server operator |
| Client configuration | Required, or applied by network policy | None |
| Stands in for | Clients | Servers |
| Address the other side sees | The target sees the proxy | The visitor sees the proxy |
| Typical jobs | Regional testing, outbound access control, traffic inspection | Load balancing, TLS termination, caching |

## When to pick which

- **Forward proxy:** you control the client and want its outgoing requests to leave from another address or pass through a checkpoint.
- **Reverse proxy:** you run the service and want one entry point in front of it.

## What each looks like in practice

With a forward proxy, the setting is on the client. The website needs no change:

```bash
curl --proxy http://203.0.113.10:8080 https://example.com/
```

With a reverse proxy, the setting is on the server. In nginx, one location can hand requests to an application on a private port, and visitors use the normal site address:

```nginx
location / {
    proxy_pass http://127.0.0.1:3000;
}
```

A quick way to tell them apart: if you had to enter a proxy host and port in your own software, it is a forward proxy. If you only typed the website's address, any proxy in front of that site is a reverse proxy, and you cannot switch it off from your side.

## Where these guides fit

The proxies in these setup guides are forward proxies, including ProxyJam [static residential (ISP) proxies](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=forward-proxy-vs-reverse-proxy), which support HTTP and SOCKS5.

A transparent or intercepting proxy is a third case: the network redirects traffic to it without client settings. See [transparent proxying with iptables](../../proxy-setup/desktop-mobile-setup/linux-iptables-transparent-proxy/). For a forward proxy server on Windows, see [WinGate setup](../../proxy-setup/proxy-routing-tunneling/wingate-windows-proxy-server-setup/).
