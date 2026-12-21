---
title: "Puppeteer Proxy Setup: Launch and Authentication"
description: "Set an HTTP or SOCKS5 proxy in Puppeteer with Chrome launch flags, authenticate proxy challenges, bypass local hosts, and confirm the exit IP."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/puppeteer-proxy-configuration"
primary_keyword: "puppeteer proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://pptr.dev/api/puppeteer.launchoptions"
  - "https://pptr.dev/api/puppeteer.page.authenticate"
  - "https://chromium.googlesource.com/chromium/src/+/main/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=puppeteer-proxy-configuration"
related:
  - "playwright-browser-proxy-setup"
  - "selenium-proxy-authentication"
  - "embedding-proxy-in-application-code"
---

Puppeteer controls Chromium or Chrome over the DevTools Protocol, so proxy configuration happens at browser launch. The Python and Node.js APIs both accept Chromium command line switches, and page-level authentication handles proxy username and password challenges. A common mistake is passing credentials inside the proxy URL at launch, which Chrome ignores. Separating the server from the credentials fixes it.

## Launch Chrome with a proxy server

In Node.js with Puppeteer, pass arguments to `puppeteer.launch`:

```js
import puppeteer from "puppeteer";

const browser = await puppeteer.launch({
  headless: true,
  args: ["--proxy-server=http://proxy.example.com:8080"],
});

const page = await browser.newPage();
await page.goto("https://api.ipify.org", { waitUntil: "networkidle2" });
console.log(await page.$eval("body", (el) => el.textContent));
await browser.close();
```

If your project is written in Python, a Puppeteer-compatible port such as Pyppeteer passes the same Chromium switches through its launch options. The difference is only the wrapper API, not the browser flags. For Node.js, add `--proxy-bypass-list` to skip local and internal hosts:

```js
args: [
  "--proxy-server=http://proxy.example.com:8080",
  "--proxy-bypass-list=localhost;127.0.0.1;*.internal.example",
]
```

Chrome separates bypass entries with semicolons, not commas. The bypass list accepts hostnames and wildcard patterns. Always include loopback unless you have a reason to proxy it, otherwise local test servers and health endpoints can fail.

For SOCKS5, change the scheme to `socks5://proxy.example.com:1080`. Chromium sends the hostname to the proxy for remote resolution when using a proxy of this type. Keep in mind that Chrome's SOCKS5 implementation does not prompt for or accept username and password from a SOCKS endpoint. Authenticated SOCKS5 needs a different client strategy, so check whether your provider offers authenticated HTTP endpoints or IP allowlisting instead.

A static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=puppeteer-proxy-configuration) works here the same way as any HTTP proxy: use the host, port, and credentials from the dashboard in the argument and the authentication call below.

## Handle proxy authentication

When an HTTP proxy requires credentials, Chrome answers the `407` challenge with an auth dialog that would block headless automation. Puppeteer's `page.authenticate` supplies credentials programmatically:

```js
const page = await browser.newPage();
await page.authenticate({
  username: process.env.PROXY_USER,
  password: process.env.PROXY_PASS,
});
await page.goto("https://example.com/");
```

`page.authenticate` responds to HTTP authentication challenges for that page, including proxy authentication. It applies to requests made by the page and its frames. If your browser launch creates pages automatically, call it immediately on each new page before navigating. A browser context-level option or a `targetcreated` handler can make this more reliable across tabs.

Because `page.authenticate` also answers challenges from protected web pages, be careful if the same session visits a target that implements HTTP Basic auth: the proxy credentials might be sent to the target. Prefer hosts you trust and avoid mixing unrelated credentials.

Never hardcode the proxy password in source control. Read it from environment variables or a secret manager. Also avoid passing credentials in the `--proxy-server` URL; beyond not working reliably in Chrome, the value is visible in the process command line to other local users.

## Per-context and multi-proxy patterns

Chromium proxy flags are browser-wide. Launching one browser per proxy endpoint is the simplest way to isolate egress addresses. If you need many concurrent sessions, each with its own address, create one browser per proxy rather than trying to switch proxies on a single browser. It costs more memory but avoids state leaking between addresses.

If you must keep one browser, create separate incognito browser contexts for cookie isolation, but remember they still share the browser's network configuration. There is no Puppeteer API to assign a different launched proxy per context. Some teams use a local forwarding proxy that selects upstream endpoints based on a session header or port, then point Puppeteer at that local proxy. That adds a component to operate, but it allows per-session routing.

## Other Chromium flags worth knowing

`--proxy-server` also interacts with DNS and remote debugging in containerized environments:

- Add `--no-sandbox` only when the container's sandbox setup requires it, and understand the security tradeoff.
- If the proxy resolves DNS remotely, avoid flags that force local DNS behavior.
- Set `--ignore-certificate-errors` only for a controlled debugging session. For corporate TLS interception, install the CA certificate into the browser trust store instead.
- Use a dedicated `--user-data-dir` so the browser does not pick up a system proxy extension or a previous profile's settings.

## Verify the route and debug failures

Load an IP echo endpoint through the same page and compare the result. On an HTTPS site, the request goes through a `CONNECT` tunnel; if the proxy logs show `CONNECT example.com:443`, the proxy is being used. If Puppeteer throws `net::ERR_PROXY_CONNECTION_FAILED`, the host or port is unreachable. `net::ERR_TUNNEL_CONNECTION_FAILED` can mean the bypass or protocol is wrong or that the proxy refused the tunnel. An auth dialog that never resolves usually means `page.authenticate` was not called before navigation or the credentials are wrong.

Set default navigation and timeout values so a slow proxy fails predictably, and close the browser in a `finally` block to avoid orphan Chrome processes. Log the proxy host and port, not the password, alongside each failed run. Proxies change the outbound path; they do not change a target site's terms, rate limits, or your responsibility to automate respectfully.
