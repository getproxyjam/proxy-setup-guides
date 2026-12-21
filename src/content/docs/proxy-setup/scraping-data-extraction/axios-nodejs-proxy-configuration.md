---
title: "Axios Proxy Setup in Node.js: HTTP and SOCKS5"
description: "Configure Axios in Node.js with HTTP, HTTPS, or SOCKS5 proxies using built-in CONNECT options, proxy agents, NO_PROXY rules, and error redaction."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/axios-nodejs-proxy-configuration"
primary_keyword: "axios proxy"
search_intent: "informational"
last_reviewed: "2026-12-18"
sources:
  - "https://axios-http.com/docs/req_config"
  - "https://github.com/TooTallNate/proxy-agents"
  - "https://nodejs.org/api/http.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=axios-nodejs-proxy-configuration"
related:
  - "curl-proxy-configuration"
  - "python-proxy-configuration-socks-http"
  - "playwright-browser-proxy-setup"
  - "puppeteer-proxy-configuration"
---

In Node.js, Axios gives you two distinct ways to route requests through a proxy:

1. **Built-in `proxy` config** (Axios 1.x `http` adapter): handles HTTP and HTTPS `CONNECT` proxies out of the box with zero extra npm packages, plus `http_proxy` / `https_proxy` / `no_proxy` environment variables.
2. **Custom Node.js `Agent` instances** (`socks-proxy-agent` or `https-proxy-agent` with `proxy: false`): required whenever you connect over **SOCKS5**, want fine-grained `keepAlive` socket pooling across hundreds of requests, or switch protocols dynamically via a single proxy URI.

Browser note: Axios's `proxy`, `httpAgent`, and `httpsAgent` options are **Node.js-only**. When Axios runs inside a browser bundle (`xhr` or browser `fetch` adapter), the browser itself controls proxy routing.

## Method 1: Built-in HTTP `CONNECT` proxy (zero extra dependencies)

Older Axios 0.19 blog posts often claim Axios's built-in `proxy` object breaks on `https://` URLs. Current Axios 1.x establishes a proper HTTP `CONNECT` tunnel for `https://` targets, performs end-to-end TLS verification against the origin server, and sends `Proxy-Authorization` exclusively on the `CONNECT` handshake.

Use your [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=axios-nodejs-proxy-configuration) static residential (ISP) HTTP host, port, username, and password, and add `redact: ['auth', 'proxy']` so serialized `AxiosError.toJSON()` objects never leak your proxy password into application logs:

```js
import axios from 'axios';

const client = axios.create({
  timeout: 15_000,
  maxContentLength: 10 * 1024 * 1024, // 10 MB cap against unbounded payloads
  proxy: {
    protocol: 'http', // transport to the proxy itself (still tunnels https:// targets)
    host: process.env.PROXY_HOST,
    port: Number(process.env.PROXY_PORT),
    auth: {
      username: process.env.PROXY_USER,
      password: process.env.PROXY_PASS,
    },
  },
  redact: ['auth', 'proxy'],
});

const { data } = await client.get('https://api.ipify.org?format=json');
console.log('Exit IP:', data.ip);
```

Set `protocol: 'https'` inside `proxy` **only** when the proxy server itself terminates TLS on its listening port. Most provider HTTP endpoints listen on plain TCP and expect `protocol: 'http'`. Also note that Axios cannot proxy HTTP/2 (`httpVersion: 2`) requests; enabling HTTP/2 with an explicit `proxy` throws `ERR_NOT_SUPPORT`.

## Method 2: SOCKS5 proxies with `socks-proxy-agent`

Axios's built-in `proxy` object does not speak SOCKS. To use a [SOCKS5 endpoint](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=axios-nodejs-proxy-configuration), install `socks-proxy-agent` from the maintained `TooTallNate/proxy-agents` packages:

```bash
npm install axios socks-proxy-agent
```

Pass the same agent to **both** `httpAgent` and `httpsAgent` (so `http://` -> `https://` redirects stay inside the tunnel), and set **`proxy: false`** so Axios does not simultaneously apply any `HTTP_PROXY` / `HTTPS_PROXY` variables present in the host environment:

```js
import axios from 'axios';
import { SocksProxyAgent } from 'socks-proxy-agent';

// Use socks5h:// so the SOCKS5 server resolves DNS remotely
const proxyUrl = new URL('socks5h://proxy.example.com:1080');
proxyUrl.username = process.env.PROXY_USER ?? '';
proxyUrl.password = process.env.PROXY_PASS ?? '';

const socksAgent = new SocksProxyAgent(proxyUrl, { keepAlive: true });

const client = axios.create({
  timeout: 15_000,
  httpAgent: socksAgent,
  httpsAgent: socksAgent,
  proxy: false,
});

const { data } = await client.get('https://api.ipify.org?format=json');
console.log('SOCKS5 exit IP:', data.ip);
```

Building the URL with `new URL()` and assigning `.username` and `.password` automatically percent-encodes special characters (`@`, `:`, `#`, `/`) in passwords without manual string concatenation bugs. Always prefer `socks5h://` over `socks5://` when regional geo-DNS matters: `socks5h://` sends the target hostname through the tunnel, whereas `socks5://` resolves DNS locally on your Node.js server first.

Reuse a single `SocksProxyAgent` (or `HttpsProxyAgent` from `https-proxy-agent`) across requests destined for the same static endpoint instead of instantiating `new SocksProxyAgent(...)` inside a tight `Promise.all` loop, which exhausts ephemeral TCP sockets and skips `keepAlive` pooling.

## Method 3: Environment variables and `NO_PROXY` rules

When `proxy` is omitted from the Axios config, Axios reads `http_proxy` / `HTTP_PROXY`, `https_proxy` / `HTTPS_PROXY`, and `no_proxy` / `NO_PROXY` (and on modern Node.js runtimes started with `NODE_USE_ENV_PROXY=1` or `--use-env-proxy`, defers cleanly to Node's built-in `proxyEnv` agent support, where lowercase `http_proxy`, `https_proxy`, and `no_proxy` take precedence if both cases exist):

```bash
export http_proxy="http://user:pass@proxy.example.com:8080"
export https_proxy="http://user:pass@proxy.example.com:8080"
export no_proxy="localhost,127.0.0.1,.internal.example,10.0.0.0/8"
node fetch-report.mjs
```

Two `NO_PROXY` subtleties documented by Axios:

- **CIDR blocks match IP-literal URLs only.** An entry like `10.0.0.0/8` or `2001:db8::/32` bypasses the proxy for `http://10.1.2.3/health`, yet `http://db.internal/` will still hit the proxy unless `.internal` is also listed by domain suffix, because Axios does not resolve DNS before checking CIDR rules.
- **Force one direct call.** Pass `{ proxy: false }` on a single internal health check (`axios.get('http://internal-service/ready', { proxy: false })`) to ignore environment variables for that request alone.

Warning on error logging: `redact: ['auth', 'proxy']` masks object keys, not credentials embedded inside a raw string value such as an environment variable or agent URL. Never log `error.config` raw in production error handlers; log `error.message`, `error.code`, and `error.response?.status`.

## Common errors and fixes

- **HTTP `407` (`Request failed with status code 407`).** The proxy rejected your Basic credentials, or you accidentally put proxy credentials into Axios's top-level `auth` field (`config.auth` sends `Authorization` to the *target website*, whereas `config.proxy.auth` sends `Proxy-Authorization` to the *proxy*).
- **`EPROTO` / `ERR_SSL_WRONG_VERSION_NUMBER` during handshake.** You set `proxy.protocol: 'https'` (or `https://` in `HTTPS_PROXY`) against a plain HTTP proxy port. Switch the proxy transport scheme to `http`.
- **Requests bypass `SocksProxyAgent` on `http://` -> `https://` redirects.** You passed `httpsAgent: socksAgent` while forgetting `httpAgent: socksAgent`, or forgot `proxy: false` while `HTTPS_PROXY` was set in the shell.
- **Target returns `429` or `403` even though `api.ipify.org` shows the proxy IP.** The tunnel works; throttle concurrency, respect `Retry-After` headers and target site terms, and keep in mind that a static ISP endpoint holds one stable IP rather than rotating per request.
