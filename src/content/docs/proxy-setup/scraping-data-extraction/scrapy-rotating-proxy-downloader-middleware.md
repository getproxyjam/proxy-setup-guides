---
title: "Scrapy Rotating Proxy Middleware"
description: "Write a downloader middleware that assigns rotating proxies to Scrapy requests, handles authentication, retries failed tunnels, and avoids retry storms."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/scrapy-rotating-proxy-downloader-middleware"
primary_keyword: "scrapy rotating proxies"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://github.com/scrapy/scrapy/blob/master/scrapy/settings/default_settings.py"
  - "https://github.com/scrapy/scrapy/blob/master/scrapy/core/downloader/handlers/http11.py"
  - "https://docs.scrapy.org/en/latest/topics/downloader-middleware.html"
  - "https://docs.scrapy.org/en/latest/topics/settings.html"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "python-proxy-configuration-socks-http"
  - "python-requests-rotating-proxy-pool"
  - "curl-proxy-configuration"
  - "open-source-scraper-proxy-workflow"
---

Scrapy sets a proxy per request through `request.meta["proxy"]` and has no built-in rotation. To rotate, add a small downloader middleware that picks an HTTP endpoint for each request and cools down the ones that fail.

Scrapy does not rotate proxies out of the box. It supports a single proxy per request through `request.meta["proxy"]` and leaves pool management to you or to a third-party package. A small custom downloader middleware gives you full control over how endpoints are selected, how credentials are attached, and what happens when one fails.

This guide builds a production-friendly middleware for HTTP proxies sourced from a provider such as [ProxyJam](https://proxyjam.com/isp-proxies/), wires it into `settings.py`, and covers verification and tuning.

## How Scrapy applies proxies

When `request.meta["proxy"]` is set, Scrapy's built-in `HttpProxyMiddleware` routes the request through that proxy. For HTTPS targets, it issues a `CONNECT` tunnel and then performs TLS with the target site. You can set the proxy per request in a spider or in a middleware:

```python
yield scrapy.Request(url, meta={"proxy": "http://user:pass@proxy-host:8080"})
```

Embedding credentials in the URL works for basic proxy auth, but it makes rotation and credential rotation harder to manage. A middleware can select a proxy, attach credentials, and record which endpoint was used for each request.

## Build the rotation middleware

Create `myproject/middlewares.py` and add a middleware that loads a proxy list at startup, cycles through it, and marks failed proxies with a short cooldown.

```python
import itertools
import logging
import os
import time
from urllib.parse import urlsplit

from scrapy import signals
from scrapy.exceptions import NotConfigured

logger = logging.getLogger(__name__)


def proxy_label(proxy):
    """Host and port only, so credentials never reach the log."""
    parts = urlsplit(proxy)
    return f"{parts.hostname}:{parts.port}"


class RotatingProxyMiddleware:
    def __init__(self, proxy_list, cooldown_seconds=120):
        if not proxy_list:
            raise NotConfigured("Proxy list is empty")
        self.proxies = proxy_list
        self.pool = itertools.cycle(proxy_list)
        self.cooldown = cooldown_seconds
        self.blocked_until = {}

    @classmethod
    def from_crawler(cls, crawler):
        raw = os.environ.get("PROXY_LIST", "")
        proxy_list = [p.strip() for p in raw.splitlines() if p.strip()]
        middleware = cls(proxy_list)
        crawler.signals.connect(middleware.spider_opened, signal=signals.spider_opened)
        return middleware

    def spider_opened(self, spider):
        logger.info("Loaded %d proxies", len(self.proxies))

    def _next_proxy(self, request):
        now = time.monotonic()
        for _ in range(len(self.proxies)):
            candidate = next(self.pool)
            if self.blocked_until.get(candidate, 0) <= now:
                return candidate
        # All proxies cooling down: fall back to the next one anyway.
        return next(self.pool)

    def process_request(self, request):
        if request.meta.get("dont_proxy"):
            return None
        proxy = self._next_proxy(request)
        request.meta["proxy"] = proxy
        request.meta["proxy_used"] = proxy
        request.meta["proxy_label"] = proxy_label(proxy)
        return None

    def process_response(self, request, response):
        proxy = request.meta.get("proxy_used")
        if proxy and response.status in (403, 429, 503):
            self.blocked_until[proxy] = time.monotonic() + self.cooldown
            logger.warning("Cooling down %s after HTTP %s", proxy_label(proxy), response.status)
        return response

    def process_exception(self, request, exception):
        proxy = request.meta.get("proxy_used")
        if proxy:
            self.blocked_until[proxy] = time.monotonic() + self.cooldown
            logger.warning("Proxy %s failed: %s", proxy_label(proxy), exception)
        return None
```

The three methods use the current Scrapy signature. Older versions also pass a `spider` argument; if you see `TypeError: ... unexpected keyword argument 'spider'`, add `spider` as the last parameter.

The proxy lines in `PROXY_LIST` should look like `http://user:pass@host:port`, one per line. Escaping special characters in credentials is still required; generate the URLs in Python if passwords contain reserved characters.

## Wire it into settings

Add the middleware and set its priority relative to other downloader middlewares. Scrapy applies downloader middleware in ascending priority order on requests and descending order on responses. The priority has to sit between two built-in ones. It must be below 750, so the proxy is set before `HttpProxyMiddleware` reads it. It must be above 550, so a failed response or exception reaches the rotation middleware before `RetryMiddleware` turns it into a new request. With a value such as 400, retries work but only the proxy of the last failed attempt is cooled down.

```python
# settings.py
DOWNLOADER_MIDDLEWARES = {
    "myproject.middlewares.RotatingProxyMiddleware": 610,
}

RETRY_ENABLED = True
RETRY_TIMES = 2
RETRY_HTTP_CODES = [429, 500, 502, 503, 504, 408]
```

The built-in `RetryMiddleware` retries server and rate-limit responses, while `process_exception` in the rotation middleware catches connection and tunnel failures. Keep `RETRY_TIMES` low; a retry re-enters the middleware and picks a fresh proxy, so two retries is often enough to distinguish a target outage from a dead endpoint.

If you set `COOKIES_ENABLED = True`, Scrapy keeps cookies within one spider session. Rotating the exit IP while keeping a logged-in cookie can trigger account security checks. For authenticated crawling, pin one static proxy per session or use a sticky session URL from your provider.

## Concurrency and weighted selection

The simple cycle needs no locking. Scrapy's downloader is asynchronous, and `process_request` runs on the Twisted reactor thread, so the dictionary updates shown above do not race. If you move proxy selection to a separate worker thread, guard the shared state with a `threading.Lock`.

For larger jobs, swap the round-robin cycle for a weighted selector that favors endpoints with recent success. Track success counts per proxy and weight selection accordingly:

```python
import random

def pick_weighted(proxies, weights):
    return random.choices(proxies, weights=weights, k=1)[0]
```

Update weights after each response or exception inside the spider or middleware to gradually favor stable residential and ISP endpoints.

## Verify rotation is happening

Before running a full crawl, confirm that different requests leave from different addresses. Point a test spider at an IP echo endpoint and log the response body:

```python
import scrapy

class IpCheckSpider(scrapy.Spider):
    name = "ipcheck"
    start_urls = ["https://api.ipify.org"] * 4

    def parse(self, response):
        self.logger.info("Exit IP: %s (proxy %s)", response.text.strip(), response.meta.get("proxy_label"))
```

If all four requests show the same IP, either the list contains one endpoint, the provider gateway rotates server-side, or `process_request` is not being called. Check that the middleware path in `settings.py` matches the module and class name and that `PROXY_LIST` is visible to the crawl process.

## Handling SOCKS5 proxies

Scrapy's default download handler does not support SOCKS. If your provider gives you an HTTP port for the same endpoint, use that. Otherwise Scrapy 2.20 includes an httpx-based handler that does support SOCKS5 with a login. Scrapy marks it as experimental, so test it on your targets first. Install the extra:

```bash
pip install "scrapy[httpx]"
```

Then switch the handlers in `settings.py`:

```python
# settings.py
import logging

DOWNLOAD_HANDLERS = {
    "http": "scrapy.core.downloader.handlers._httpx.HttpxDownloadHandler",
    "https": "scrapy.core.downloader.handlers._httpx.HttpxDownloadHandler",
}

# At DEBUG, Scrapy's default level, this logger prints the proxy password.
logging.getLogger("httpcore2.socks").setLevel(logging.INFO)
```

The rotation middleware stays the same. Put `socks5://user:pass@host:1080` lines in `PROXY_LIST`. With this handler both `socks5://` and `socks5h://` resolve hostnames at the proxy.

Tested on 2026-12-24: Scrapy 2.20.0 on Python 3.14.11, against a local authenticated test proxy. The test covered rotation, cooldown, retries and SOCKS5 through the httpx handler, not older Scrapy versions or a long crawl.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `Could not open CONNECT tunnel with proxy` (TunnelError) | The proxy refused or failed the HTTPS tunnel, often a 407 or a blocked port | Test the same endpoint with curl `-v` |
| All requests leave from one address | The middleware is not enabled, the list has one entry, or the gateway rotates on its side | Check `DOWNLOADER_MIDDLEWARES` and `PROXY_LIST` |
| Retries keep failing on the same endpoint | No cooldown in the selector | Skip failed endpoints for a period |
| `Unsupported scheme: b'socks5'` or `Connection was closed cleanly` with a SOCKS5 URL | The default download handler supports HTTP proxies only | Use the HTTP port or the httpx handler above |

## Tuning tips

- Size the pool to concurrency. Ten concurrent requests on one static endpoint behave like a single burst from one IP; spread them across endpoints.
- Keep a per-domain concurrency limit with `CONCURRENT_REQUESTS_PER_DOMAIN` and the `DOWNLOAD_DELAY` or AutoThrottle extension rather than blasting the target.
- Log proxy failures without writing credentials to disk.
- Use `proxyjam.com` dashboard labels to map each endpoint to a region if your spider needs geo-specific data.
- For a single long-running monitoring job that must keep one address, skip rotation and set one static endpoint in `request.meta["proxy"]` or the spider's `start_requests`.

## FAQ

**Is there a built-in rotating proxy setting in Scrapy?** No. Scrapy supports setting a proxy per request and provides `HttpProxyMiddleware`. Rotation is implemented in a custom middleware or a third-party package.

**Why do retries keep hitting the same failing proxy?** Check the middleware order and whether your selector excludes cooling-down proxies. With a simple cycle, retries land on the next entry in the list, so a pool with one entry returns to the same endpoint.

**Should I rotate proxies for a login-required site?** Usually no. Pin one static residential endpoint per account so the session stays consistent, and rotate only for anonymous public pages.
