---
title: "cURL Proxy Setup: Options and DNS Routing"
description: "Configure cURL to use HTTP, HTTPS, or SOCKS5 proxies, pass credentials safely, bypass the proxy for selected hosts, and diagnose common failures."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/curl-proxy-configuration"
primary_keyword: "curl proxy"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://github.com/curl/curl/blob/master/lib/cf-h1-proxy.c"
  - "https://curl.se/docs/manpage.html#--proxy"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "python-proxy-configuration-socks-http"
  - "python-requests-rotating-proxy-pool"
  - "scrapy-rotating-proxy-downloader-middleware"
  - "php-curl-proxy-configuration"
  - "http-vs-socks5-proxy"
---

cURL accepts a proxy through the `-x` (`--proxy`) flag. A complete command looks like this:

```bash
curl -x http://user:pass@proxy.example.com:8080 https://example.com/
```

The same flag works for HTTP and HTTPS targets. What changes is the proxy URL scheme: `http://` for an HTTP proxy, `https://` for a TLS connection to the proxy itself, and `socks5://` or `socks5h://` for a SOCKS5 proxy. For a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/), use the host, port, username, and password from your dashboard in that position.

## Flags that matter

| Flag | What it does | Example |
|---|---|---|
| `-x`, `--proxy` | Sets the proxy URL | `curl -x http://host:8080 https://example.com` |
| `-U`, `--proxy-user` | Supplies proxy credentials separately from the URL | `curl -x http://host:8080 -U user:pass https://example.com` |
| `--noproxy` | Sends selected hosts directly, bypassing the proxy | `curl --noproxy localhost,127.0.0.1 https://example.com` |
| `-v` | Shows the proxy connection, CONNECT tunnel, and TLS handshake | `curl -v -x http://host:8080 https://example.com` |
| `--proxy-header` | Adds a header sent to the proxy only | `curl --proxy-header "X-Request-ID: 42" ...` |
| `--proxy-insecure` | Skips certificate verification for an HTTPS proxy, not the target | `curl --proxy-insecure -x https://host:8443 ...` |
| `--preproxy` | Connects to the client proxy through an upstream proxy | Advanced chaining |

Separating credentials from the proxy URL is cleaner in scripts because `--proxy-user` keeps the password out of the address string. If the password contains `@`, `:`, `/`, or `#`, percent-encode it when you embed credentials in the URL, or pass it with `-U` and quote the value in the shell.

## HTTP, HTTPS, and SOCKS5 routing

For an HTTPS target through an HTTP proxy, curl sends a `CONNECT host:443` request, waits for the tunnel, then performs TLS with the target. The target certificate is still verified normally. The proxy sees the destination hostname and port, not the encrypted request body.

For SOCKS5, choose the DNS behavior deliberately:

- `socks5://host:1080` resolves the target hostname on the local machine and sends the IP address to the proxy.
- `socks5h://host:1080` sends the hostname to the proxy, which resolves it remotely.

Remote DNS with `socks5h://` is usually the right choice when the target site returns different content by region or when local DNS leaks your location. It also avoids failures when the local resolver cannot resolve an internal or restricted name. Local DNS with `socks5://` can be useful when the proxy cannot resolve names, for example on a small private network.

```bash
# HTTP proxy
curl -x http://user:pass@host:8080 https://example.com/

# SOCKS5 with remote DNS
curl -x socks5h://user:pass@host:1080 https://example.com/

# SOCKS5 with local DNS
curl -x socks5://user:pass@host:1080 https://example.com/
```

SOCKS5 carries TCP and, depending on the client and server, UDP. Basic curl HTTP requests are TCP, so the protocol difference is mostly about DNS and authentication. Some providers require username/password authentication on SOCKS5; others allow IP allowlisting. Use the mode your provider documents.

## Environment variables and exclusions

`http_proxy` applies to HTTP requests, `https_proxy` to HTTPS requests, and `all_proxy` is a fallback for protocols without a specific setting. curl accepts these names in lowercase or uppercase, except `http_proxy`, which works in lowercase only. The lowercase forms are the safe choice.

```bash
export https_proxy="http://user:pass@host:8080"
export http_proxy="http://user:pass@host:8080"
export no_proxy="localhost,127.0.0.1,.internal.example"
curl https://example.com/
```

An explicit `-x` overrides the environment. Use `--noproxy` for a one-off exclusion, or `--proxy ""` to force a direct connection regardless of environment variables. That is useful in CI where a machine-wide proxy is set but one health check must reach a local service.

## Save the proxy in .curlrc

To use one proxy for every curl command, put it in curl's config file. That is `~/.curlrc` on Linux and macOS, and `.curlrc` or `_curlrc` in your user profile folder on Windows. Option names are the long flags without the dashes:

```text
proxy = "http://proxy.example.com:8080"
proxy-user = "user:pass"
noproxy = "localhost,127.0.0.1"
```

The file holds a password, so restrict it with `chmod 600 ~/.curlrc`. A `-x` flag on the command line overrides the saved proxy, but the saved `proxy-user` is still sent to a `-x` proxy whose URL has no login. Give that proxy its own login, or use `-q`. The saved proxy overrides environment variables. To skip the file for one command, make `-q` the very first option:

```bash
curl -q https://api.ipify.org
```

If only one job needs the proxy, save the same lines as `proxy.curlrc` and load them with `-K`. This also keeps the password out of your shell history:

```bash
curl -K proxy.curlrc https://api.ipify.org
```

To stop using the proxy, delete the lines from `~/.curlrc` and run `unset http_proxy https_proxy all_proxy HTTPS_PROXY ALL_PROXY`.

## Verify the route and the exit IP

Start with verbose output. A working HTTPS request through a proxy shows a line such as `Uses proxy env variable https_proxy` when an environment variable is active, then a `CONNECT example.com:443` request and the reply `HTTP/1.1 200 Connection established`.

To confirm the public address the target sees, query an IP echo endpoint through the same proxy:

```bash
curl -sS -x http://user:pass@host:8080 https://api.ipify.org
```

Compare the result with the IP shown in the ProxyJam dashboard and with your own address from a direct request. If the direct and proxied results match, the proxy is not being used, usually because an environment variable or another config file overrides the flag, or because the target host matched a bypass rule.

Tested on 2026-12-24: curl 8.14.1 on Linux, against a local authenticated test proxy. The test covered `.curlrc`, environment variables, SOCKS5 name resolution and the error table, not Windows or NTLM login.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Exit code 5 | The proxy hostname cannot be resolved | Check the hostname in `-x` |
| Exit code 7 | TCP connection to the proxy failed | Check port, firewall and allowlist |
| `CONNECT tunnel failed, response 407` | The proxy rejected the login | Use `--proxy-user`, or percent-encode special characters in the URL |
| Certificate error after `CONNECT` | Target certificate check failed | Check the clock and CA bundle; do not rely on `-k` |
| Exit code 28 | Timeout at the proxy or behind it | Retry with `-v` and `--max-time` |
| 403 or a login redirect | The target refused the request; the proxy works | Inspect with `-i` |

A proxy that works in a browser can still fail in curl. Browsers may use their own extension or PAC configuration, while curl uses flags, `.curlrc` and environment variables. Reproduce the exact endpoint, port, credentials, and protocol in the command before changing the target request.

## When a single proxy is the wrong tool

A single static endpoint is appropriate for tasks that need a stable address, such as a scheduled report, a partner portal login, or a long-running session. It is not a substitute for rotating addresses across thousands of requests. For high-volume scraping, combine curl with a scheduler and a pool of endpoints, or use a framework that manages rotation. ProxyJam static residential proxies keep one address per endpoint for the billing period; if your workload needs a different IP for every request, plan that architecture separately rather than cycling one endpoint until it is blocked.

Also check the target site's terms and your local law before automating requests. Proxies change the network path; they do not grant permission to access a service or bypass its rate limits.

## Quick reference

```bash
# HTTP proxy with separate credentials
curl -x http://host:8080 -U 'user:pass' https://example.com/

# SOCKS5 with remote DNS
curl -x socks5h://host:1080 -U 'user:pass' https://example.com/

# Bypass proxy for local hosts
curl --noproxy localhost,127.0.0.1 https://example.com/

# Force direct connection
curl --proxy "" https://example.com/

# Show the proxy tunnel and TLS handshake
curl -v -x http://host:8080 https://example.com/
```

## FAQ

**Does curl use a proxy by default?** Only if a proxy environment variable is set or a config file sets one. Otherwise curl connects directly. Use `--proxy ""` to override the environment for a single command.

**Which is better for scraping, HTTP or SOCKS5?** Both can carry HTTPS requests. SOCKS5 with `socks5h://` moves DNS to the proxy and handles any TCP destination, while HTTP proxies are simpler to log and debug. Pick the protocol your provider supports well and test the exit IP and DNS behavior.

**How do I see the response status through a proxy?** Add `-i` or `-w "%{http_code}\n"`. A 407 means proxy authentication failed; a 403, 429, or 503 usually comes from the target site.

**Can I use a different proxy per request?** curl takes one proxy per invocation. Run separate commands with different `-x` values, or use a script or a library such as Python requests or Scrapy that can select an endpoint per request.
