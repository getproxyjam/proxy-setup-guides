---
title: "cURL Proxy Setup: Options and DNS Routing"
description: "Configure cURL to use HTTP, HTTPS, or SOCKS5 proxies, pass credentials safely, bypass the proxy for selected hosts, and diagnose common failures."
section: "scraping-data-extraction"
slug: "proxy-setup/scraping-data-extraction/curl-proxy-configuration"
primary_keyword: "curl proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://curl.se/docs/manpage.html"
  - "https://curl.se/docs/manpage.html#--proxy"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=curl-proxy-configuration"
related:
  - "python-proxy-configuration-socks-http"
  - "python-requests-rotating-proxy-pool"
  - "scrapy-rotating-proxy-downloader-middleware"
---

cURL accepts a proxy through the `-x` (`--proxy`) flag. A complete command looks like this:

```bash
curl -x http://user:pass@proxy.example.com:8080 https://example.com/
```

The same flag works for HTTP and HTTPS targets. What changes is the proxy URL scheme: `http://` for an HTTP proxy, `https://` for a TLS connection to the proxy itself, and `socks5://` or `socks5h://` for a SOCKS5 proxy. For a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=curl-proxy-configuration), use the host, port, username, and password from your dashboard in that position.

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

curl reads lowercase and uppercase proxy variables. `http_proxy` applies to HTTP requests, `https_proxy` to HTTPS requests, and `all_proxy` is a fallback for protocols without a specific setting. Upper and lowercase handling differs for security reasons on some systems, so set the exact variable your shell and tools expect.

```bash
export https_proxy="http://user:pass@host:8080"
export http_proxy="http://user:pass@host:8080"
export no_proxy="localhost,127.0.0.1,.internal.example"
curl https://example.com/
```

An explicit `-x` overrides the environment. Use `--noproxy` for a one-off exclusion, or `--proxy ""` to force a direct connection regardless of environment variables. That is useful in CI where a machine-wide proxy is set but one health check must reach a local service.

## Verify the route and the exit IP

Start with verbose output. A working HTTPS request through a proxy shows a line such as `Uses proxy env variable https_proxy` when an environment variable is active, or `Connected to host (host) port 8080` followed by `CONNECT example.com:443`. A successful `CONNECT` reply is `200 Connection established`.

To confirm the public address the target sees, query an IP echo endpoint through the same proxy:

```bash
curl -sS -x http://user:pass@host:8080 https://api.ipify.org
```

Compare the result with the IP shown in the ProxyJam dashboard and with your own address from a direct request. If the direct and proxied results match, the proxy is not being used, usually because an environment variable or another config file overrides the flag, or because the target host matched a bypass rule.

## Common failures and what they mean

- **Exit code 5, could not resolve proxy.** The proxy hostname is wrong, or a DNS or network policy blocks resolution. Check the hostname and port separately from the target URL.
- **Exit code 7, failed to connect.** DNS worked, but TCP to the proxy host and port failed. Check the port, firewall, and whether the provider requires IP allowlisting.
- **HTTP 407 in the output.** The proxy received the request but rejected authentication. Confirm the username, password, and authentication method. URL-encode special characters or use `--proxy-user`.
- **TLS error after `CONNECT`.** The tunnel to the target is up, but the target certificate could not be verified. Check the system clock, CA bundle, and target hostname. Do not add `-k` as a permanent fix.
- **Exit code 28, timeout.** The proxy accepted the connection but did not answer, or the target did not answer through it. Test the proxy with a short `--max-time 10` request before debugging the target.
- **Redirect to a login page or 403 from the target.** The proxy is working, but the target rejected the request for another reason. Inspect headers with `curl -i` and compare a request from a different address.

A proxy that works in a browser can still fail in curl. Browsers may use their own extension or PAC configuration, while curl uses flags and environment variables only. Reproduce the exact endpoint, port, credentials, and protocol in the command before changing the target request.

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
