---
title: "HTTPX Proxy Setup in Python: HTTP and SOCKS5"
description: "Route Python HTTPX requests through an HTTP or SOCKS5 proxy with the proxy argument, mounts, env vars, async clients, timeouts, and an exit IP check."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/httpx-proxy-configuration"
primary_keyword: "httpx proxy"
search_intent: "informational"
last_reviewed: "2026-12-21"
sources:
  - "https://www.python-httpx.org/advanced/proxies/"
  - "https://www.python-httpx.org/environment_variables/"
  - "https://www.python-httpx.org/advanced/timeouts/"
  - "https://www.python-httpx.org/troubleshooting/"
  - "https://pypi.org/project/httpx/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=httpx-proxy-configuration"
related:
  - "python-proxy-configuration-socks-http"
  - "curl-proxy-configuration"
  - "python-requests-rotating-proxy-pool"
  - "embedding-proxy-in-application-code"
---

Pass the proxy URL to the `proxy` argument of `httpx.Client` (or `httpx.AsyncClient`) and every request from that client goes through it, HTTP and HTTPS alike:

```python
import os
from urllib.parse import quote

import httpx

user = quote(os.environ["PROXY_USER"], safe="")
password = quote(os.environ["PROXY_PASS"], safe="")
proxy_url = f"http://{user}:{password}@proxy.example.com:8080"

with httpx.Client(proxy=proxy_url) as client:
    print(client.get("https://api.ipify.org?format=json").json())
```

The examples below were written against HTTPX 0.29.0, the latest release on PyPI at the time of review. HTTPX is still a pre-1.0 library, so pin the version in your project and re-read the release notes before upgrading.

## The proxy argument replaces proxies

Older tutorials pass `proxies={"http://": ..., "https://": ...}`. That keyword is gone: on 0.29.0, `httpx.Client(proxies="http://x")` raises `TypeError: Client.__init__() got an unexpected keyword argument 'proxies'`. Use `proxy=` for one proxy, or `mounts=` when different destinations need different routes.

The same `proxy=` keyword works on the top-level helpers, so `httpx.get(url, proxy=proxy_url)` is valid for one-off calls.

## Keep credentials out of the source file

Proxy credentials go in the `userinfo` part of the proxy URL. Read them from environment variables, as above, and percent-encode them with `urllib.parse.quote(..., safe="")`. Without that, a password containing `@`, `:` or `/` silently breaks the URL parsing.

If you use a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=httpx-proxy-configuration) static residential (ISP) endpoint, the host, port, username and password come from your dashboard. The code does not change: only the four values do. Never print the proxy URL in logs, because it contains the password.

## Choose a route per scheme or host with mounts

`mounts` maps URL patterns to transports. A transport built with `proxy=` sends matching requests through that proxy, and `None` sends them direct:

```python
import httpx

proxy_url = "http://user:pass@proxy.example.com:8080"

mounts = {
    "all://": httpx.HTTPTransport(proxy=proxy_url),
    "all://localhost": None,
    "all://*.internal.example": None,
}

with httpx.Client(mounts=mounts) as client:
    client.get("https://example.com")           # via proxy
    client.get("http://localhost:8000/health")  # direct
```

Checked locally on 0.29.0: `localhost` and `a.internal.example` resolved to a plain connection pool, while `example.com` resolved to the proxy transport. Note that `*.internal.example` does not match the bare `internal.example`, so list both if you need both direct.

One detail from the HTTPX docs is worth repeating: the proxy URL for the `https://` key should still start with `http://`. That scheme describes how HTTPX talks to the proxy, not to the destination. HTTPS destinations are reached through a tunnel the proxy opens for you.

## Environment variables and trust_env

By default HTTPX reads `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY` and `NO_PROXY`. With none of them set and no `proxy=` argument, traffic goes direct. When you want a script to ignore the shell environment, pass `trust_env=False`:

```python
client = httpx.Client(proxy=proxy_url, trust_env=False)
```

This matters on machines with a corporate proxy exported in the shell: an explicit `proxy=` is the clearer contract, and `trust_env=False` guarantees a stray variable cannot change the route. I confirmed on 0.29.0 that `HTTPS_PROXY` produces a proxy transport by default and a direct pool when `trust_env=False`.

## SOCKS5 needs an extra install

SOCKS support is optional:

```bash
pip install "httpx[socks]"
```

Then use a `socks5://` URL in the same argument:

```python
client = httpx.Client(proxy="socks5://user:pass@proxy.example.com:1080")
```

Without the extra, HTTPX raises `ImportError: Using SOCKS proxy, but the 'socksio' package is not installed`. The HTTPX docs describe the `socks5://` form only; check the hostname-resolution behaviour of your setup yourself if you rely on the proxy side doing DNS.

## Async clients, reuse and timeouts

`httpx.AsyncClient` takes the same `proxy=` and `mounts=` arguments (use `httpx.AsyncHTTPTransport` in mounts). Build one client and reuse it: each client keeps a connection pool, so creating one per request throws away the proxy tunnel every time.

```python
import asyncio
import httpx

async def main():
    timeout = httpx.Timeout(10.0, connect=5.0)
    async with httpx.AsyncClient(proxy=proxy_url, timeout=timeout) as client:
        results = await asyncio.gather(
            *(client.get("https://api.ipify.org") for _ in range(3))
        )
        print([r.text for r in results])

asyncio.run(main())
```

HTTPX enforces timeouts by default: a `TimeoutException` after 5 seconds of network inactivity. Set your own, with `connect`, `read`, `write` and `pool` values if you need them separately. A proxy that is slow to accept connections shows up as `httpx.ConnectTimeout`.

## Verify the exit IP

Request an IP echo service twice, once direct and once through the proxy, and compare:

```python
direct = httpx.get("https://api.ipify.org").text
with httpx.Client(proxy=proxy_url) as c:
    proxied = c.get("https://api.ipify.org").text
print(direct, proxied, direct != proxied)
```

If both values match, the proxy was not applied (check `mounts` patterns and `trust_env`). A different address only proves that the route works, not anything about how a target site treats it.

## Common errors

- `httpx.ProxyError: 407 Proxy Authentication Required`: the proxy rejected the credentials. Re-check username, password and the percent-encoding.
- `httpx.ConnectError: [Errno 61] Connection refused` (the code differs by OS): nothing listens on that host and port, or a firewall blocks it.
- `httpx.ProxyError: _ssl.c:1091: The handshake operation timed out` on HTTPS requests: the proxy URL was written as `https://` but the proxy only speaks plain HTTP. Change the scheme to `http://`.
- `httpx.ProxyError: [SSL: PRE_MAC_LENGTH_TOO_LONG] invalid alert`: the HTTPX troubleshooting page states that HTTPS proxies are not properly supported at this time. Use a plain HTTP or SOCKS5 endpoint.
- `TypeError: ... unexpected keyword argument 'proxies'`: replace `proxies=` with `proxy=` or `mounts=`.
