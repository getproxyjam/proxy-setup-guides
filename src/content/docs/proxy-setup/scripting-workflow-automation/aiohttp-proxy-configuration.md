---
title: "aiohttp Proxy Setup in Python: HTTP and SOCKS5"
description: "Send aiohttp requests through an HTTP or SOCKS5 proxy: per-request proxy, Proxy-Authorization headers, trust_env, aiohttp-socks, timeouts, exit IP check."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/aiohttp-proxy-configuration"
primary_keyword: "aiohttp proxy"
search_intent: "informational"
last_reviewed: "2026-12-21"
sources:
  - "https://docs.aiohttp.org/en/stable/client_advanced.html"
  - "https://docs.aiohttp.org/en/stable/client_reference.html"
  - "https://pypi.org/project/aiohttp/"
  - "https://pypi.org/project/aiohttp-socks/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=aiohttp-proxy-configuration"
related:
  - "python-proxy-configuration-socks-http"
  - "curl-proxy-configuration"
  - "python-requests-rotating-proxy-pool"
  - "embedding-proxy-in-application-code"
---

In aiohttp, the proxy is an argument of the request (or of the session), and credentials travel in a `Proxy-Authorization` header you build yourself:

```python
import asyncio
import os

import aiohttp
from aiohttp import encode_basic_auth

PROXY = "http://proxy.example.com:8080"

async def main():
    headers = {
        "Proxy-Authorization": encode_basic_auth(
            os.environ["PROXY_USER"], os.environ["PROXY_PASS"]
        )
    }
    async with aiohttp.ClientSession() as session:
        async with session.get(
            "https://api.ipify.org?format=json",
            proxy=PROXY,
            proxy_headers=headers,
        ) as resp:
            print(await resp.json())

asyncio.run(main())
```

This guide targets aiohttp 3.14.5 and aiohttp-socks 0.12.0, the latest releases on PyPI when it was reviewed. Everything runs on asyncio, so use it inside `async def` functions.

## Which authentication style to use

The docs list three ways to authenticate to a proxy:

1. Put `user:pass@` in the proxy URL: `proxy="http://user:pass@proxy.example.com:8080"`. Short, but percent-encode special characters in the password and never log the URL.
2. Send a `Proxy-Authorization` header through `proxy_headers`, as in the opening example, using `aiohttp.encode_basic_auth`.
3. Pass `proxy_auth=aiohttp.BasicAuth(user, password)`. Many older articles show this form. From aiohttp 3.14 it is documented as deprecated and scheduled for removal in 4.0, so prefer option 2 in new code.

Whichever you choose, keep the values in environment variables or a secrets manager. A [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=aiohttp-proxy-configuration) static residential (ISP) HTTP endpoint is configured exactly like the placeholder host above: replace the host, port, username and password with the values from your account.

## Set a default proxy for the whole session

If every request should use the proxy, set it once on the session instead of repeating it. The session constructor takes `proxy`, and credentials can ride in the URL (percent-encoded):

```python
from urllib.parse import quote

user = quote(os.environ["PROXY_USER"], safe="")
password = quote(os.environ["PROXY_PASS"], safe="")

async with aiohttp.ClientSession(
    proxy=f"http://{user}:{password}@proxy.example.com:8080"
) as session:
    async with session.get("https://example.com") as resp:
        print(resp.status)
```

A `proxy=` passed to an individual `session.get()` overrides the default for that call. Caution: the stable docs page also shows `proxy_headers` on the session constructor, but the installed 3.14.5 release does not accept it there (`TypeError: ClientSession.__init__() got an unexpected keyword argument 'proxy_headers'`). Pass `proxy_headers` per request, as in the opening example, or use the URL form for a session-wide default. Both produced the same `Proxy-Authorization: Basic ...` header on the `CONNECT` request when I checked against a local stub proxy.

## HTTPS goes through CONNECT

The docs say aiohttp supports plain HTTP proxies and HTTP proxies that can be upgraded to HTTPS with the `CONNECT` method. In practice: `proxy="http://..."` works for both `http://` and `https://` targets. The destination TLS session is negotiated end to end inside the tunnel. Support for proxies that you must reach over `https://` is described as limited, because it depends on TLS-in-TLS support in the Python runtime, so stay with an `http://` proxy URL unless you have a reason not to.

## Reading HTTP_PROXY and NO_PROXY

Unlike `requests`, aiohttp ignores proxy environment variables unless asked. Opt in with `trust_env=True`:

```python
async with aiohttp.ClientSession(trust_env=True) as session:
    ...
```

aiohttp then reads the configuration through `urllib.request.getproxies()` (`HTTP_PROXY`, `HTTPS_PROXY`, `WS_PROXY`, `WSS_PROXY`), and hosts listed in `no_proxy` bypass the proxy. The docs add that credentials can be taken from `~/.netrc`, which is convenient on a workstation and a surprise on a shared server, so know what is in that file.

## SOCKS5 with aiohttp-socks

aiohttp has no native SOCKS support. The third-party `aiohttp-socks` package adds a connector built on `python-socks`:

```bash
pip install aiohttp-socks
```

```python
import os
import aiohttp
from aiohttp_socks import ProxyConnector

user = os.environ["PROXY_USER"]
password = os.environ["PROXY_PASS"]

connector = ProxyConnector.from_url(
    f"socks5://{user}:{password}@proxy.example.com:1080"
)

async def main():
    async with aiohttp.ClientSession(connector=connector) as session:
        async with session.get("https://api.ipify.org") as resp:
            print(await resp.text())
```

Its README says the connector supports SOCKS4(a), SOCKS5(h) and HTTP (CONNECT), and that `rdns` (remote DNS) defaults to true for SOCKS5. Do not also pass `proxy=` to the same session: the connector already decides the route.

## Reuse the session and set timeouts

Create one `ClientSession` and share it. Each session owns a connection pool, and opening a new one per request repeats the proxy handshake and triggers an "Unclosed client session" warning if you forget to close it.

On aiohttp 3.14.5 the default session timeout is `ClientTimeout(total=300, sock_connect=30)`, so one stalled proxy can hold a task for five minutes. Set explicit limits:

```python
timeout = aiohttp.ClientTimeout(total=20, connect=8, sock_read=10)
async with aiohttp.ClientSession(timeout=timeout) as session:
    ...
```

Add a semaphore (`asyncio.Semaphore(10)`) around your calls so a large `gather` does not open hundreds of simultaneous tunnels through one endpoint.

## Verify the exit IP

Print the address seen by an IP echo service with and without the proxy:

```python
async def exit_ip(session, **kw):
    async with session.get("https://api.ipify.org", **kw) as r:
        return await r.text()
```

Call it once with `proxy=PROXY, proxy_headers=headers` and once without. Identical values mean the proxy was not used. A different value confirms the route only; it says nothing about how a destination site will respond.

## Common errors

- `aiohttp.ClientHttpProxyError: 407, message='Proxy Authentication Required'`: wrong credentials, or the header was not sent. Confirm `proxy_headers` is on the same call or session as `proxy`.
- `aiohttp.ClientProxyConnectionError: Cannot connect to host proxy.example.com:8080 ssl:default [...]`: the proxy host or port is unreachable from your machine. Test the port with another tool first.
- `python_socks._errors.ProxyConnectionError: Couldn't connect to proxy ...`: the same problem on the SOCKS5 route (`aiohttp-socks`).
- `DeprecationWarning: The 'proxy_auth' parameter is deprecated and will be removed in v4`: switch to `proxy_headers` with `encode_basic_auth`.
- `TimeoutError` after a long wait: lower the `ClientTimeout` values and check the proxy endpoint before blaming the target.
