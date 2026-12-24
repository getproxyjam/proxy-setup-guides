---
title: "Python Requests Proxy Rotation"
description: "Build a reusable rotating proxy pool for Python requests with sessions, retries, cooldowns, and clear logging, and avoid common auth and timeout errors."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/python-requests-rotating-proxy-pool"
primary_keyword: "python requests proxy rotation"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://requests.readthedocs.io/en/latest/user/advanced/#proxies"
  - "https://requests.readthedocs.io/en/latest/user/advanced/#session-objects"
  - "https://urllib3.readthedocs.io/en/stable/reference/urllib3.util.html"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "python-proxy-configuration-socks-http"
  - "scrapy-rotating-proxy-downloader-middleware"
  - "curl-proxy-configuration"
---

The `requests` library sends a request through one proxy per call. It has no concept of a pool, cooldowns, or health checks. For scraping tasks that need many addresses, you build those pieces yourself around `requests.Session` or pick a library such as `httpx` or Scrapy that exposes more hooks.

This guide shows a compact rotation layer for `requests` using endpoints from a provider such as [ProxyJam](https://proxyjam.com/isp-proxies/), with retry logic that distinguishes proxy faults from target responses.

## Start with a clean proxy list

Generate the proxy URLs in one place so credentials stay out of your spider code. For static residential endpoints, each line is a fixed host and port:

```python
import os
from urllib.parse import quote

USER = os.environ["PROXY_USER"]
PASS = os.environ["PROXY_PASS"]
HOSTS = [line.strip() for line in os.environ["PROXY_HOSTS"].splitlines() if line.strip()]

PROXIES = [
    f"http://{quote(USER, safe='')}:{quote(PASS, safe='')}@{host}"
    for host in HOSTS
]
```

The `quote` call encodes `@`, `:`, `/`, and `#` in credentials so the URL parser does not split the string at the wrong place. If your provider uses a single gateway that rotates exits server-side, the list has one entry and rotation happens upstream.

## A minimal pool class

The pool should do four things: hand out a healthy proxy, mark failures, apply a cooldown, and keep enough state to debug later.

```python
import random
import threading
import time


class ProxyPool:
    def __init__(self, proxies, cooldown_seconds=120):
        self._proxies = list(proxies)
        self._cooldown = cooldown_seconds
        self._blocked_until = {}
        self._lock = threading.Lock()

    def acquire(self):
        with self._lock:
            now = time.monotonic()
            healthy = [p for p in self._proxies if self._blocked_until.get(p, 0) <= now]
            if not healthy:
                # All cooling down: wait for the earliest release.
                earliest = min(self._blocked_until.values())
                wait = max(0.0, earliest - now)
            else:
                return random.choice(healthy)
        time.sleep(wait)
        return self.acquire()

    def release(self, proxy, failed=False):
        with self._lock:
            if failed:
                self._blocked_until[proxy] = time.monotonic() + self._cooldown
            else:
                self._blocked_until.pop(proxy, None)

    def stats(self):
        now = time.monotonic()
        return {
            "total": len(self._proxies),
            "cooling": sum(1 for t in self._blocked_until.values() if t > now),
        }
```

When every proxy is cooling down, `acquire()` waits for the earliest release, so a list of dead proxies can stall a run for several cooldown periods. Set a shorter `cooldown_seconds`, or raise an error there instead of sleeping if your job must fail fast.

The recursive acquire pattern is fine for small pools, but add a maximum wait or raise an exception in production so a worker does not sleep indefinitely during an outage.

## Fetch with rotation and retries

Combine the pool with a `Session` that sets timeouts and a stable `User-Agent`. Treat connection errors as proxy faults and rotate. Treat 403, 429 and 5xx responses as target answers: rotate the endpoint and back off. Stop on 407, because a wrong login fails on every endpoint that shares it.

```python
import time
import requests
from requests.exceptions import ConnectionError, ReadTimeout

TARGET_STATUSES = {403, 429, 500, 502, 503, 504}


class ProxyAuthError(RuntimeError):
    """The proxy rejected the login; rotating will not help."""


def fetch(url, pool, max_attempts=4):
    last_error = None
    for attempt in range(max_attempts):
        proxy = pool.acquire()
        session = requests.Session()
        session.headers["User-Agent"] = (
            "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
            "(KHTML, like Gecko) Chrome/124.0 Safari/537.36"
        )
        try:
            response = session.get(
                url, proxies={"http": proxy, "https": proxy}, timeout=(10, 25)
            )
            if response.status_code == 407:
                raise ProxyAuthError("HTTP 407 from the proxy")
            if response.status_code in TARGET_STATUSES:
                pool.release(proxy, failed=True)
                last_error = f"HTTP {response.status_code}"
                time.sleep(min(2 ** attempt, 8))
                continue
            pool.release(proxy)
            return response
        # ConnectionError covers ProxyError, SSLError and ConnectTimeout.
        except (ConnectionError, ReadTimeout) as exc:
            if "Tunnel connection failed: 407" in str(exc):  # refused CONNECT for an https:// target
                raise ProxyAuthError("HTTP 407 from the proxy") from None
            pool.release(proxy, failed=True)
            last_error = repr(exc)
            time.sleep(min(2 ** attempt, 8))
        finally:
            session.close()
    raise RuntimeError(f"Failed after {max_attempts} attempts: {last_error}")
```

The proxy is passed with each request on purpose. Environment variables win over `session.proxies`: if `HTTP_PROXY` or `HTTPS_PROXY` is set, Requests uses it and ignores the session value. The `proxies=` argument is not overridden.

Creating a new `Session` per attempt costs a TLS handshake but avoids inheriting stale connections from a dead proxy. If throughput matters, cache one session per proxy and close it when the proxy is marked failed.

## Distinguish proxy failures from target failures

A 407 response means the proxy rejected authentication. A 403 or 429 usually comes from the target, but a bad proxy IP reputation can also produce 403. Keep these signals separate in logs.

Tested on 2026-12-24: Requests 2.34.2 on Python 3.14.11, against a local authenticated test proxy. The test covered rotation, cooldown, 407 handling and environment variables, not a real target or its rate limits.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `ProxyError` | Cannot reach proxy or tunnel | Cool down proxy, check endpoint status |
| HTTP 407 | Wrong proxy credentials or expired plan | Stop rotating; fix credentials first |
| HTTP 429 | Target rate limit | Rotate, slow down, respect `Retry-After` |
| HTTP 403 | Target block or forbidden path | Rotate and review request headers and pacing |
| `SSLError` after tunnel | Target certificate or clock issue | Do not disable verification; check the target |
| `ReadTimeout` | Slow target or slow exit | Raise timeout, retry on another endpoint |

If every request returns 407, rotation will not help. Add a preflight check that sends one request through each proxy and validates HTTP 200 from an IP echo endpoint before starting the crawl.

## When to pin instead of rotate

Rotation is for independent, anonymous requests. Account-based workflows, multi-step checkout flows, and form submissions need session continuity. For those, pick one static residential endpoint per session and reuse it for the whole flow. Rotating mid-session can log the user out or trigger verification prompts.

For mixed workloads, give each task type its own pool:

- `browse_pool`: static endpoints with sticky sessions for logged-in areas.
- `public_pool`: larger rotation for listing and detail pages that need no login.
- `fallback_pool`: small set of endpoints held back for retries when the main pool is cooling down.

## Verify and monitor

Periodically query an IP echo endpoint through the pool and compare the returned addresses with the provider dashboard. Log the proxy host (redact credentials), status code, latency, and attempt number. Alert when the share of cooling proxies crosses a threshold.

Set target-appropriate delays between requests. Proxies distribute traffic across addresses, but they do not raise a site's rate limits or change its terms of service. Review the target site's rules and your local law before crawling.

## FAQ

**Does `requests` rotate proxies automatically?** No. You must select a proxy for each call or session and implement failure handling yourself.

**Should I reuse one `Session` across different proxies?** Avoid it. Connection pooling binds sockets to the proxy that opened them. Use one session per proxy or a fresh session per attempt.

**How many proxies do I need?** Size the pool to your concurrency and target tolerance. A small integration job may need two or three static endpoints; broad crawling needs many more and conservative pacing.
