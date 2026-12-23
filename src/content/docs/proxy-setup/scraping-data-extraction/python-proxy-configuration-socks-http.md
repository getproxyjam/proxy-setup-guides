---
title: "Python Proxy Setup: Requests, HTTPX, and SOCKS"
description: "Route Python HTTP clients through HTTP(S) and SOCKS5 proxies using environment variables, requests, httpx, aiohttp, and urllib, then verify the exit address."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/python-proxy-configuration-socks-http"
primary_keyword: "python proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://github.com/psf/requests/blob/main/src/requests/adapters.py"
  - "https://github.com/encode/httpx/blob/master/httpx/_transports/default.py"
  - "https://github.com/encode/httpx/blob/master/httpx/_config.py"
  - "https://requests.readthedocs.io/en/latest/user/advanced/#proxies"
  - "https://www.python-httpx.org/advanced/proxies/"
  - "https://docs.aiohttp.org/en/stable/client_advanced.html#proxy-support"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=python-proxy-configuration-socks-http"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=python-proxy-configuration-socks-http"
related:
  - "python-requests-rotating-proxy-pool"
  - "curl-proxy-configuration"
  - "scrapy-rotating-proxy-downloader-middleware"
---

In Python, pass the proxy to the HTTP library you use: a `proxies` mapping in `requests`, the `proxy` argument in `httpx` and `aiohttp`, or a `ProxyHandler` in `urllib`. SOCKS5 needs an extra package, and `socks5h://` resolves hostnames through the proxy.

Python has no global proxy setting of its own. Each HTTP library decides whether to read environment variables and how to accept an explicit proxy. That is why a script can work on one machine and fail in a container where `HTTP_PROXY` is set differently, or why `requests` succeeds while a SOCKS endpoint rejects the same credentials.

This guide covers the common ways to configure a proxy in Python, how DNS behaves for each protocol, and how to verify which address a target site actually sees. Examples assume endpoints from a provider such as [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=python-proxy-configuration-socks-http) in the form `host:port` with username and password.

## 1. Environment variables

The simplest method is to export standard variables before running Python:

```bash
export http_proxy="http://user:pass@proxy-host:8080"
export https_proxy="http://user:pass@proxy-host:8080"
export no_proxy="localhost,127.0.0.1,.internal.example"
python3 script.py
```

Libraries built on `urllib.request` behavior, including `requests` when `trust_env` is true, read these variables. `requests` uses the lowercase and uppercase forms and honors `no_proxy` for host exclusions. `httpx` also reads environment proxies by default. `aiohttp` does not read them automatically; you must pass a `proxy` argument or use `trust_env=True` on the client session.

Environment variables are convenient for containers and CI jobs, but they apply to the whole process. If one request needs a direct connection, override it explicitly or set `trust_env=False` and pass proxies per call.

## 2. requests

`requests` accepts a mapping with separate entries for HTTP and HTTPS targets. Both usually point to the same HTTP proxy URL:

```python
import os
import requests

proxy = os.environ["PROXY_URL"]
proxies = {"http": proxy, "https": proxy}

r = requests.get("https://httpbin.org/ip", proxies=proxies, timeout=20)
print(r.json())
```

Credentials embedded in the URL are sent as `Proxy-Authorization: Basic ...`. If the password contains `@`, `:`, or `#`, percent-encode it with `urllib.parse.quote(password, safe="")` before building the URL, or pass credentials separately using a small helper that builds an auth header.

For SOCKS, install the optional dependency:

```bash
pip install "requests[socks]"
```

Then use a SOCKS URL:

```python
proxies = {
    "http": "socks5h://user:pass@proxy-host:1080",
    "https": "socks5h://user:pass@proxy-host:1080",
}
```

The `h` in `socks5h` matters. `socks5://` resolves the target hostname locally and sends the IP to the proxy. `socks5h://` sends the hostname to the proxy for remote resolution. Prefer `socks5h` when the target returns different content by region or when your local DNS could reveal your location. `requests` also supports `socks4://` and `socks4a://` through the same extra.

A `Session` object keeps proxies across requests and reuses connections:

```python
session = requests.Session()
session.proxies.update(proxies)
session.headers["User-Agent"] = "Mozilla/5.0 (X11; Linux x86_64) Chrome/124.0 Safari/537.36"
```

## 3. httpx

`httpx` supports both sync and async clients and has first-class proxy objects. For HTTP proxies, pass a `proxy` string:

```python
import httpx

with httpx.Client(proxy="http://user:pass@proxy-host:8080", timeout=20) as client:
    print(client.get("https://httpbin.org/ip").json())
```

For SOCKS, install `httpx[socks]` and use `socks5://` or `socks5h://`. With `httpx`, the `socks5://` scheme already performs remote DNS resolution through the proxy in current versions, so you do not need the `h` suffix, though `socks5h://` is accepted for compatibility. Mount transports with `httpx.Mounts` if different URL prefixes need different proxies.

`httpx` ignores environment variables when you pass an explicit `proxy` or custom transport, which makes tests deterministic.

## 4. aiohttp

`aiohttp.ClientSession` takes a `proxy` argument per request or a default on the session:

```python
import aiohttp
import asyncio

async def main():
    proxy = "http://user:pass@proxy-host:8080"
    async with aiohttp.ClientSession() as session:
        async with session.get("https://httpbin.org/ip", proxy=proxy, timeout=aiohttp.ClientTimeout(total=20)) as resp:
            print(await resp.json())

asyncio.run(main())
```

For proxy authentication, include credentials in the URL or pass `proxy_auth=aiohttp.BasicAuth(user, password)`. `aiohttp` supports HTTP proxies and, through `aiohttp-socks`, SOCKS proxies as well.

## 5. urllib

The standard library reads environment proxies through `ProxyHandler`, or you can pass explicit handlers:

```python
import urllib.request

proxy = urllib.request.ProxyHandler({
    "http": "http://user:pass@proxy-host:8080",
    "https": "http://user:pass@proxy-host:8080",
})
opener = urllib.request.build_opener(proxy)
print(opener.open("https://httpbin.org/ip", timeout=20).read().decode())
```

## Verify the route

Always check the exit address through the same code path you use in production. Query an IP echo endpoint through the proxy and compare it with your direct address and with the address shown in your provider dashboard.

```python
import requests

direct = requests.get("https://api.ipify.org", timeout=10).text
proxied = requests.get(
    "https://api.ipify.org",
    proxies={"http": "http://user:pass@proxy-host:8080", "https": "http://user:pass@proxy-host:8080"},
    timeout=15,
).text

print("direct:", direct, "proxied:", proxied)
```

If both addresses are identical, the request did not use the proxy. Common causes are an explicit `proxies=None` in a higher-level wrapper, `trust_env=False` combined with no per-call proxy, or a `no_proxy` rule that matches the target host.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `Missing dependencies for SOCKS support.` from requests | The SOCKS extra is not installed | `pip install "requests[socks]"` |
| `Using SOCKS proxy, but the 'socksio' package is not installed.` from httpx | The httpx SOCKS extra is missing | `pip install "httpx[socks]"` |
| `Unknown scheme for proxy URL` from httpx | The URL scheme is missing or unsupported | Use `http://`, `https://` or `socks5://` |
| The exit address equals your own | A bypass rule or `trust_env=False` with no explicit proxy | Pass the proxy on the call and check `NO_PROXY` |

## Practical tips

- Keep credentials in environment variables or a secrets manager, not in source control.
- Set timeouts on every request. Residential proxies add latency, but an unbounded request can hang a worker forever.
- Do not disable TLS verification to make a proxy work. A certificate error after a successful tunnel points to the target or system trust store, not the proxy.
- Log the proxy host (never the password) and the HTTP status for failed requests so you can separate proxy errors from target errors.
- For a single stable address per task, use a static residential endpoint. For high-volume crawling, rotate endpoints with the patterns covered in the [Python requests rotation guide](../python-requests-rotating-proxy-pool/).

## FAQ

**Why does `requests` ignore my proxy?** Check whether `trust_env` was disabled, whether a session-level `proxies` value was overwritten, or whether `NO_PROXY` matches the target. Pass the mapping directly to the call to confirm.

**Do I need to install anything for SOCKS?** Yes. `requests` needs `requests[socks]`, `httpx` needs `httpx[socks]`, and `aiohttp` needs `aiohttp-socks`.

**What is the difference between socks5 and socks5h?** `socks5` resolves DNS locally, while `socks5h` lets the proxy resolve the hostname. Use remote DNS when location or content depends on the resolver's region.
