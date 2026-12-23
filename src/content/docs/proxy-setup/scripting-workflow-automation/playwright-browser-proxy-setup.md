---
title: "Playwright Proxy Setup: Browser and Context"
description: "Configure HTTP, HTTPS, and SOCKS5 proxies in Playwright for Node.js and Python, isolate sessions per proxy, bypass hosts, and verify the exit address."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/playwright-browser-proxy-setup"
primary_keyword: "playwright proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://playwright.dev/docs/network#http-proxy"
  - "https://playwright.dev/docs/api/class-browsertype"
  - "https://playwright.dev/docs/api/class-browser#browser-new-context"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=playwright-browser-proxy-setup"
related:
  - "playwright-mcp-claude-code-proxy"
  - "puppeteer-proxy-configuration"
  - "selenium-proxy-authentication"
---

Pass a `proxy` object with `server`, `username` and `password` to `chromium.launch()` or to `browser.newContext()`. Use an `http://` endpoint when the proxy needs a login.

Tested on 2026-12-23: Playwright 1.66.1 for Node.js and Python with its bundled Chromium (node:26.15.1-trixie-slim), against a local authenticated test proxy.

Playwright supports HTTP, HTTPS, and SOCKSv5 proxies at two levels: on the browser when it launches, or on each browser context created inside it. The context-level option is the more flexible one. Each context has its own cookies, storage, and cache, so pairing one context with one proxy endpoint gives each session an independent network path without launching a separate browser process.

## Proxy option shape

Across languages, the proxy object accepts the same fields:

- `server`: the proxy URL, for example `http://proxy.example.com:3128` or `socks5://proxy.example.com:1080`.
- `username` and `password`: credentials for HTTP and HTTPS proxies.
- `bypass`: a comma-separated list of hosts that connect directly.

Playwright handles proxy authentication itself when username and password are provided, so there is no separate auth dialog step as there often is in Selenium or Puppeteer. For a static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=playwright-browser-proxy-setup), use the host, port, and username and password from the dashboard in these fields.

## Global proxy at browser launch

A browser-wide proxy applies to every context and page launched from that browser.

```js
import { chromium } from "playwright";

const browser = await chromium.launch({
  proxy: {
    server: "http://proxy.example.com:3128",
    username: "user",
    password: "pass",
  },
});
const context = await browser.newContext();
const page = await context.newPage();
await page.goto("https://api.ipify.org");
console.log(await page.textContent("body"));
await browser.close();
```

The Python library uses the same keys in snake_case:

```python
from playwright.sync_api import sync_playwright

with sync_playwright() as p:
    browser = p.chromium.launch(
        proxy={
            "server": "http://proxy.example.com:3128",
            "username": "user",
            "password": "pass",
        }
    )
    page = browser.new_page()
    page.goto("https://api.ipify.org")
    print(page.text_content("body"))
    browser.close()
```

In Playwright Test, set `proxy` under `use` in `playwright.config.ts` to apply it to every test, or set it in a project so only one browser project uses the proxy.

## Per-context proxy for isolated sessions

Creating contexts with different proxies is the pattern to use when a workflow handles several accounts or tenants. Each context can represent a separate user session with its own endpoint.

```js
const browser = await chromium.launch();

const context = await browser.newContext({
  proxy: {
    server: "http://proxy.example.com:3128",
    username: "user",
    password: "pass",
    bypass: "localhost,127.0.0.1,.internal.example",
  },
});

const page = await context.newPage();
await page.goto("https://api.ipify.org");
console.log(await page.textContent("body"));
await context.close();
```

A context-level proxy overrides the browser-wide one for that context. Contexts that do not specify a proxy inherit the browser setting. Close contexts when done rather than only closing pages, so their proxy connections and storage are released.

Remember that browser-level network features such as DNS caching inside the browser process may still be shared. If strict per-context isolation matters for your use case, launching separate browser instances per proxy is the stronger boundary, though it consumes more memory.

## Proxy protocols and DNS behavior

Playwright accepts `http://`, `https://`, and `socks5://` proxy URLs. For an HTTPS target through an HTTP proxy, Chromium sends `CONNECT target:443` and performs TLS with the target through the tunnel. The proxy sees the destination hostname and port, not the request body.

For SOCKSv5, hostname resolution policy depends on the browser and proxy configuration. If regional DNS behavior matters, test with an endpoint that reports both the exit address and DNS resolver hints, and compare results with a request made through the same SOCKS proxy from a command line client using remote DNS. Playwright's Chromium does not support SOCKS5 logins: launching with a `socks5://` server and a username fails. Use an authenticated HTTP endpoint instead.

## When the proxy does not seem to apply

Test with a direct IP echo page inside the browser. If the printed address is your own, check the order of calls: the proxy must be set in `launch` or `newContext` before the page makes the first request. Changing a context's proxy after creation is not supported, so create a new context instead.

If the echo request fails, read the error message and compare it with the table below.

A target that returns `403` or `429` is not a proxy configuration failure. It means the request reached the destination and was rejected by the site's own rules. Consider pacing, session reuse, or endpoint selection rather than changing proxy fields.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `page.goto: Timeout 30000ms exceeded.` | On an HTTPS target, a wrong password showed up only as this timeout. | Check the credentials first, for example with curl. |
| Response status 407 on a plain `http://` target | The proxy rejected the login. | Check username and password. |
| `page.goto: net::ERR_PROXY_CONNECTION_FAILED at https://api.ipify.org/` | Wrong proxy host or port. | Check `server`. |
| `browserType.launch: Browser does not support socks5 proxy authentication` | A username with a `socks5://` server. | Use an HTTP endpoint. |
| 403 or 429 from the target | The site rejected the request; the proxy worked. | Slow down and follow the site's rules. |

## Good practices for long-running automation

Read proxy settings from environment variables or a secrets manager instead of committing them. A common layout is one environment variable per endpoint, or a JSON file where each entry has a label, server, username, and password, loaded at startup. Log only the endpoint label and server host in error messages.

Set `bypass` for loopback and internal hosts. Include any local test server, and be mindful that overly broad patterns such as `*` disable the proxy entirely. Note that bypass matching is host-based; requests to an allowed host that redirect to another host will be evaluated against the redirect destination.

Use `proxy` together with sensible timeouts, and close browser objects in a `finally` block. For scraping and repetitive workflows, keep concurrency modest and respect robots directives, terms of service, and rate limits. Proxies provide a controlled egress path; they do not grant permission to access restricted services or to ignore a site's traffic policies.
