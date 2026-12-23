---
title: "Node.js fetch Proxy Setup with undici ProxyAgent"
description: "Make Node.js fetch use an HTTP or SOCKS5 proxy: undici ProxyAgent, EnvHttpProxyAgent, NODE_USE_ENV_PROXY, Basic auth tokens, and an exit IP check."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/nodejs-undici-fetch-proxy-configuration"
primary_keyword: "node fetch proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://nodejs.org/api/http.html"
  - "https://github.com/nodejs/undici/blob/main/docs/docs/api/ProxyAgent.md"
  - "https://github.com/nodejs/undici/blob/main/docs/docs/api/EnvHttpProxyAgent.md"
  - "https://github.com/nodejs/undici/blob/main/docs/docs/api/Socks5ProxyAgent.md"
  - "https://www.npmjs.com/package/undici"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=nodejs-undici-fetch-proxy-configuration"
related:
  - "axios-nodejs-proxy-configuration"
  - "curl-proxy-configuration"
  - "embedding-proxy-in-application-code"
  - "python-proxy-configuration-socks-http"
---

Node.js `fetch()` is powered by undici, and the proxy is set on undici's dispatcher, not on the `fetch` call itself. The shortest working setup installs the `undici` package and passes a `ProxyAgent` as the `dispatcher` option:

```js
import { fetch, ProxyAgent } from 'undici';

const { PROXY_USER, PROXY_PASS } = process.env;
const token = `Basic ${Buffer.from(`${PROXY_USER}:${PROXY_PASS}`).toString('base64')}`;

const dispatcher = new ProxyAgent({
  uri: 'http://proxy.example.com:8080',
  token,
});

const res = await fetch('https://api.ipify.org?format=json', { dispatcher });
console.log(await res.json());
```

undici 8.14.1 declares `node >=22.19.0`. If you cannot add a dependency and only need environment-variable proxying, skip to the built-in option below.

Tested on 2026-12-23: Node.js 26.15.1 with undici 8.14.1 (node:26.15.1-trixie-slim), against a local authenticated test proxy.

## Why a plain fetch ignores your proxy

Global `fetch` does not read `HTTP_PROXY` or `HTTPS_PROXY` by default. In the test, `HTTPS_PROXY` was set with no flag on a network with no direct route, and the request failed with `getaddrinfo EAI_AGAIN api.ipify.org`: it never tried the proxy. With `NODE_USE_ENV_PROXY=1` the same request went through. On an ordinary network the unflagged request succeeds from your own address, which is why "fetch ignores my proxy" is easy to miss.

## Option A: built-in environment proxy support

Recent Node.js versions can configure the global agent from the environment. The docs list the feature as added in v24.5.0 and v22.21.0, with stability 1.1 (active development). Enable it with either the variable or the flag:

```bash
NODE_USE_ENV_PROXY=1 HTTPS_PROXY=http://proxy.example.com:8080 \
  NO_PROXY=localhost,127.0.0.1 node client.mjs

# equivalent
HTTPS_PROXY=http://proxy.example.com:8080 node --use-env-proxy client.mjs
```

It reads `HTTP_PROXY`/`http_proxy`, `HTTPS_PROXY`/`https_proxy` and `NO_PROXY`/`no_proxy` (the lowercase form wins when both are set), and applies to `fetch()` and `http.request()`/`https.request()`. Proxy URLs may be `http://` or `https://`, with `user:pass@` credentials. `NO_PROXY` accepts `*`, exact hosts, `.example.com` suffixes, `*.example.com` wildcards, IPs, IP ranges and `host:port`.

To switch it on from code, call `http.setGlobalProxyFromEnv()` before any request (added in v25.4.0 and v24.14.0). The built-in feature documents HTTP and HTTPS proxy URLs only, so it is not the route for SOCKS5.

## Option B: ProxyAgent for one explicit proxy

`ProxyAgent` takes an HTTP, HTTPS or SOCKS5 proxy URI. For `https://` destinations it opens a `CONNECT` tunnel; for plain `http://` destinations it forwards the request in absolute form unless you set `proxyTunnel: true`.

Authentication options, in the order undici applies them: `token` (a ready-made `proxy-authorization` value, as above), then the deprecated `auth` option, then credentials embedded in the URI, which undici URL-decodes. Passing both `auth` and `token` throws. Build the `token` from environment variables as shown, so no password lands in the source or in a logged URL.

For a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=nodejs-undici-fetch-proxy-configuration) static residential (ISP) HTTP endpoint, the host, port, username and password from your account replace the placeholders; nothing else changes.

To apply the proxy to every request in the process instead of passing `dispatcher` each time:

```js
import { fetch, setGlobalDispatcher, ProxyAgent } from 'undici';

setGlobalDispatcher(new ProxyAgent({ uri: 'http://proxy.example.com:8080', token }));
const res = await fetch('https://example.com');
```

Import `fetch` from `undici` as well, as the undici docs do. A dispatcher from the npm package and the `fetch` bundled into Node.js are different undici copies, and keeping both calls on the same package avoids version-mismatch surprises.

## Option C: EnvHttpProxyAgent

`EnvHttpProxyAgent` reads `http_proxy`, `https_proxy` and `no_proxy` (uppercase forms are honoured, lowercase wins) and routes per request, sending `no_proxy` hosts direct. It is useful when the proxy changes between environments but you still want explicit control in code:

```js
import { EnvHttpProxyAgent, fetch } from 'undici';

const dispatcher = new EnvHttpProxyAgent({ noProxy: 'localhost,.internal.example' });
const res = await fetch('https://example.com', { dispatcher });
```

You can also override with `httpProxy`, `httpsProxy` and `noProxy` options. Creating the agent changes nothing until you register it globally or pass it as a `dispatcher`.

## SOCKS5 status

undici documents a `Socks5ProxyAgent` marked Stability 1 (Experimental); constructing one prints a one-time `ExperimentalWarning`. It accepts `socks5:`, `socks5h:` or `socks:` URLs, and target host names are always resolved by the proxy. `ProxyAgent` also delegates `socks5:` and `socks:` URIs to it.

```js
import { fetch, Socks5ProxyAgent } from 'undici';

const dispatcher = new Socks5ProxyAgent('socks5://proxy.example.com:1080', {
  username: process.env.PROXY_USER,
  password: process.env.PROXY_PASS,
});
const res = await fetch('https://api.ipify.org', { dispatcher });
```

Because the feature is experimental, pin the undici version and retest on upgrade. If you need something stable today, an HTTP proxy endpoint is the safer choice.

## Reuse and timeouts

Create the dispatcher once at startup. It pools connections per origin, and building a new one per request discards them. Bound each call with `AbortSignal.timeout`:

```js
const res = await fetch(url, { dispatcher, signal: AbortSignal.timeout(15_000) });
```

`Socks5ProxyAgent` also has a `connectTimeout` (default 5000 ms per stage).

## Verify the exit IP

Fetch an IP echo service with and without the dispatcher and compare. Matching values mean the proxy was bypassed (for example `NODE_USE_ENV_PROXY` missing, or a `NO_PROXY` rule matching the host). A different value confirms routing only, nothing about how a website will treat the address.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `TypeError: fetch failed`, deepest cause `Proxy response (407) !== 200 when HTTP Tunneling` (above it: `Request was cancelled.`) | Rejected credentials on an HTTPS target. | Log the whole `err.cause` chain and check the token. |
| `Proxy Authentication Required (407)` | Rejected credentials on a plain `http://` target. | Check the token. |
| `connect ECONNREFUSED ...:8081` | Wrong proxy port. | Check host and port. |
| `ERR_SSL_WRONG_VERSION_NUMBER` | `https://` proxy URI on a plain HTTP port. | Use `http://`. |
| `Proxy Connection failed`, cause `other side closed` | `http://` URI pointed at a SOCKS5 port. | Use `socks5://` or the HTTP port. |
| `Connect Timeout Error (attempted address: proxy.example.com:8080, timeout: 5000ms)` | `socks5://` URI pointed at an HTTP port. | Match the scheme to the port. |
| `Socks5ProxyError: Authentication failed` | Wrong SOCKS5 login. | Check the credentials. |
| `InvalidArgumentError: opts.auth cannot be used in combination with opts.token` or `Proxy uri is mandatory` | Bad `ProxyAgent` options. | Pass one of `auth` and `token`, and a URI. |
| Request works but shows your own IP | Proxy variables without `NODE_USE_ENV_PROXY=1`, or a different `fetch` than the one given the dispatcher. | Set the flag or pass `dispatcher`. |
