---
title: "Proxy Setup for Open-Source Scrapers"
description: "Wire proxy endpoints into an open-source Python and Playwright scraper, validate the exit address, and run the collector reliably in Docker."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/open-source-scraper-proxy-workflow"
primary_keyword: "open scraper"
search_intent: "transactional"
last_reviewed: "2026-12-16"
sources:
  - "https://playwright.dev/python/docs/network#http-proxies"
  - "https://requests.readthedocs.io/en/latest/user/advanced/#proxies"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=open-source-scraper-proxy-workflow"
  - "https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=open-source-scraper-proxy-workflow"
related:
  - "python-proxy-configuration-socks-http"
  - "python-requests-rotating-proxy-pool"
  - "scrapy-rotating-proxy-downloader-middleware"
---

An open-source scraping stack gives you full control over requests, parsing, and storage. It also means you own the proxy layer. Whether you use plain HTTP requests, a browser automation engine, or a framework, the proxy must be wired into the client correctly, validated against an exit IP service, and protected from credential leaks.

This guide shows a vendor-neutral workflow using Python, `requests`, and Playwright with static residential endpoints from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=open-source-scraper-proxy-workflow). The same structure applies if you prefer httpx, curl, or another open-source tool.

## Choose the collection method

Pick the lightest tool that gets the data:

| Page type | Tool | Proxy setting |
|---|---|---|
| Static HTML or JSON endpoints | Python `requests` or `httpx` | Per-request proxy mapping or environment variables |
| Server-rendered pages with simple pagination | `requests` plus parser | Same |
| JavaScript-rendered content or interactions | Playwright or Puppeteer | Browser launch or context proxy |
| Large crawls with scheduling | Scrapy | Downloader middleware or `request.meta["proxy"]` |

Browser rendering costs much more traffic and CPU than HTTP requests. Start with HTTP and move to a browser only for pages that truly need it.

## Keep endpoint configuration in the environment

Never hardcode credentials in source files. Store a list of endpoint URLs or structured credential records in environment variables or a mounted secret file, and build proxy URLs at runtime with proper escaping.

```python
import os
from urllib.parse import quote, urlsplit

def load_proxies() -> list[dict]:
    user = quote(os.environ["PROXY_USER"], safe="")
    password = quote(os.environ["PROXY_PASS"], safe="")
    proxies = []
    for host_port in os.environ["PROXY_ENDPOINTS"].splitlines():
        host_port = host_port.strip()
        if not host_port:
            continue
        url = f"http://{user}:{password}@{host_port}"
        proxies.append({
            "url": url,
            "host": host_port.split(":")[0],
            "label": f"{host_port.split(':')[0]}:{urlsplit(url).port}",
        })
    return proxies
```

Separate labels from full URLs for logs so passwords never reach log aggregation. Each static residential endpoint keeps one address for its billing period, which makes it suitable for tasks that need a stable identity per region or account.

## HTTP requests with requests

For a single page fetch, attach the proxy to the call or session:

```python
import requests

def fetch(url: str, proxy_url: str) -> requests.Response:
    with requests.Session() as session:
        session.proxies.update({"http": proxy_url, "https": proxy_url})
        session.headers["User-Agent"] = "Mozilla/5.0 (X11; Linux x86_64) Chrome/124.0 Safari/537.36"
        response = session.get(url, timeout=(10, 30))
        response.raise_for_status()
        return response
```

For SOCKS5 endpoints, install `requests[socks]` and use `socks5h://` so DNS resolves through the proxy. For HTTPS targets through an HTTP proxy, the client sends a `CONNECT` tunnel and verifies the target certificate normally. Do not disable certificate checks to make a proxy work.

## Browser rendering with Playwright

Playwright accepts a proxy at browser launch or per browser context. Use context-level settings when different contexts need different regions.

```python
from playwright.sync_api import sync_playwright

def render(url: str, host: str, port: str, user: str, password: str) -> str:
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(
            proxy={
                "server": f"http://{host}:{port}",
                "username": user,
                "password": password,
            },
            locale="en-US",
        )
        page = context.new_page()
        page.goto(url, wait_until="domcontentloaded", timeout=45000)
        page.wait_for_timeout(1500)
        html = page.content()
        context.close()
        browser.close()
        return html
```

Chromium routes the page and its subresources through the proxy. CSS, images, and fonts consume bandwidth, so block unnecessary resource types with `page.route` if you only need HTML. If authentication fails, Playwright raises an error during navigation; check credentials and endpoint status before changing browser flags.

## Validate the exit address at startup

Before starting a batch, send one request through each endpoint to an IP echo service and compare the result with the provider dashboard. A startup check catches formatting errors, expired endpoints, and regional mismatches early.

```python
import requests

def verify_endpoint(proxy_url: str) -> str:
    response = requests.get(
        "https://api.ipify.org",
        proxies={"http": proxy_url, "https": proxy_url},
        timeout=15,
    )
    response.raise_for_status()
    return response.text.strip()
```

Log the returned IP beside the endpoint label. Do not print the proxy URL. Fail the startup if any endpoint cannot be verified, or skip it and record why.

## Run inside Docker

When the collector runs in a container, pass configuration through environment variables. Do not bake credentials into the image.

```yaml
services:
  collector:
    build: .
    environment:
      PROXY_USER: ${PROXY_USER}
      PROXY_PASS: ${PROXY_PASS}
      PROXY_ENDPOINTS: ${PROXY_ENDPOINTS}
    volumes:
      - ./output:/app/output
```

Validate the configuration inside the container as well. Container DNS and outbound firewall rules differ from the host, and an endpoint that works on your laptop may be blocked by the container runtime's network policy.

## Operate the workflow

- **Retries:** retry connection errors and 5xx responses with exponential backoff and a different endpoint.
- **Rate limits:** pace requests per domain and respect `Retry-After` headers. More proxies do not increase a target's allowed request rate.
- **Sessions:** pin one static endpoint to multi-step or authenticated flows.
- **Observability:** record endpoint label, status code, latency, and byte size per request. Alert on a rising block rate.
- **Cleanup:** rotate any credentials exposed in logs or repositories and update the mounted secrets.

## Staying within the rules

Open-source tools and proxies make collection technically possible, not automatically permitted. Check each target's terms of service and robots directives, avoid personal data unless you have a lawful basis, and keep request volumes reasonable. ProxyJam's [pricing page](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=open-source-scraper-proxy-workflow) lists current product options so you can plan endpoint count and bandwidth before a production run.

## FAQ

**Do I need a different proxy per concurrent request?** No, but spreading concurrency across several endpoints reduces per-IP request rates. Size the pool to your threads and target tolerance.

**Why does Playwright work but requests fail?** The two tools may read different proxy settings. Playwright uses only the proxy passed to launch or context, while requests may merge environment variables and per-call mappings.

**Can I run an open-source scraper with only SOCKS5 proxies?** Yes, if the library supports SOCKS. For browser engines, use an HTTP proxy or a local SOCKS-to-HTTP bridge, and verify remote DNS behavior.
