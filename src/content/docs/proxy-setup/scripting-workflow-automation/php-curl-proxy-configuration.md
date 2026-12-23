---
title: "PHP cURL Proxy: HTTP and SOCKS5 Configuration"
description: "Route PHP cURL requests through an HTTP or SOCKS5 proxy with CURLOPT_PROXY, proxy auth, timeouts and TLS checks, then verify the exit IP."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/php-curl-proxy-configuration"
primary_keyword: "php curl proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://www.php.net/manual/en/function.curl-setopt.php"
  - "https://www.php.net/manual/en/curl.constants.php"
  - "https://curl.se/libcurl/c/CURLOPT_PROXY.html"
  - "https://curl.se/libcurl/c/libcurl-errors.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=php-curl-proxy-configuration"
related:
  - "curl-proxy-configuration"
  - "python-proxy-configuration-socks-http"
  - "socks5-proxy-configuration-fields"
  - "windows-system-proxy-setup"
---

To send a PHP request through a proxy, set `CURLOPT_PROXY` to `host:port`, choose the protocol with `CURLOPT_PROXYTYPE`, pass credentials in `CURLOPT_PROXYUSERPWD`, add timeouts, leave TLS verification on, and read `curl_error()` when `curl_exec()` returns `false`. That is the whole job. The rest of this guide explains each option so you can pick the right values for an HTTP or SOCKS5 endpoint, such as a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=php-curl-proxy-configuration), which offers both HTTP and SOCKS5.

PHP's cURL extension wraps libcurl, so the behavior below follows libcurl's own documentation. For the command-line tool see [cURL proxy configuration](../../scraping-data-extraction/curl-proxy-configuration/).

Tested on 2026-12-23: PHP 8.5.14 with libcurl 8.14.1 (php:8.5.14-cli), against a local authenticated test proxy.

## A working example

Keep secrets out of source. Export them first:

```bash
export PROXY_HOST=proxy.example.com
export PROXY_PORT=8080
export PROXY_USER=your-username
export PROXY_PASS=your-password
```

Then:

```php
<?php
$host = getenv('PROXY_HOST');
$port = getenv('PROXY_PORT');

$ch = curl_init('https://api.ipify.org?format=json');
curl_setopt_array($ch, [
    CURLOPT_RETURNTRANSFER => true,
    CURLOPT_PROXY          => $host . ':' . $port,
    CURLOPT_PROXYTYPE      => CURLPROXY_HTTP,
    CURLOPT_PROXYUSERPWD   => getenv('PROXY_USER') . ':' . getenv('PROXY_PASS'),
    CURLOPT_CONNECTTIMEOUT => 10,
    CURLOPT_TIMEOUT        => 30,
    CURLOPT_SSL_VERIFYPEER => true,
    CURLOPT_SSL_VERIFYHOST => 2,
]);

$body = curl_exec($ch);
if ($body === false) {
    fwrite(STDERR, 'cURL error ' . curl_errno($ch) . ': ' . curl_error($ch) . PHP_EOL);
    exit(1);
}
echo $body, PHP_EOL;
```

## What each option does

| Option | Purpose |
|---|---|
| `CURLOPT_PROXY` | Proxy host or IP. libcurl accepts `host:port`, and the libcurl manual prefers putting the port here rather than in `CURLOPT_PROXYPORT`. Without any port, libcurl assumes 1080 for non-HTTPS proxies, so always state the port. |
| `CURLOPT_PROXYPORT` | Separate port setting. Works, but is the discouraged route. |
| `CURLOPT_PROXYTYPE` | One of the `CURLPROXY_*` constants. The PHP manual lists `CURLPROXY_HTTP` as the default. |
| `CURLOPT_PROXYUSERPWD` | A `username:password` string for the proxy. |
| `CURLOPT_PROXYAUTH` | Bitmask of auth methods. The PHP manual says only Basic and NTLM are supported for proxies, with Basic the default, so you rarely need to set it. |
| `CURLOPT_HTTPPROXYTUNNEL` | `true` to tunnel through an HTTP proxy. Leave it on when the target is HTTPS or another non-HTTP protocol, as the libcurl manual ties tunneling to this option. |
| `CURLOPT_CONNECTTIMEOUT` and `CURLOPT_TIMEOUT` | Seconds to connect and to finish. The connect default is 300, which hides a dead proxy for five minutes, so set both. |

## HTTP versus SOCKS5

Switch protocol by changing the type and, usually, the port:

```php
CURLOPT_PROXY     => getenv('PROXY_HOST') . ':' . getenv('PROXY_SOCKS_PORT'),
CURLOPT_PROXYTYPE => CURLPROXY_SOCKS5_HOSTNAME,
```

`CURLPROXY_SOCKS5` resolves the target hostname on your machine and sends the proxy an address. `CURLPROXY_SOCKS5_HOSTNAME` (cURL 7.18.0 and newer) hands the name to the proxy, so DNS lookups happen on the proxy side. Choose the hostname variant when you want lookups to follow the proxy, and the plain one only if your local resolver is the intended one. See [SOCKS5 configuration fields](../../proxy-routing-tunneling/socks5-proxy-configuration-fields/) for what the endpoint fields mean.

libcurl also accepts a scheme inside the string, for example `socks5h://host:port`, where `socks5h` means the proxy resolves names. Use either the scheme or `CURLOPT_PROXYTYPE`, not both with conflicting values.

## Environment variables

libcurl reads `http_proxy`, per-scheme variants, `all_proxy` and `no_proxy` (or `NO_PROXY`) when you set nothing. Setting `CURLOPT_PROXY` or `CURLOPT_NOPROXY` overrides them, and setting `CURLOPT_PROXY` to an empty string disables the proxy even if a variable exists. If a script goes through a proxy you never configured, check the process environment first.

## Keep TLS verification on

Do not set `CURLOPT_SSL_VERIFYPEER` to `false` to silence a certificate error. The PHP manual states that this allows man-in-the-middle attacks. If the CA bundle is missing, install a current one and point PHP at it rather than disabling the check.

## Verify the exit IP

Run the script and compare the address it prints with the one you get without the proxy. They should differ, and the proxied one should match the endpoint's IP. Test once without `CURLOPT_PROXY` to establish the baseline.

## Common errors

| Error | Cause | Fix |
|---|---|---|
| `cURL error 56: CONNECT tunnel failed, response 407` | Wrong login on the HTTP proxy. A plain `http://` target returns status 407 and `curl_exec()` does not fail. | Recheck `CURLOPT_PROXYUSERPWD`. |
| `cURL error 97: User was rejected by the SOCKS5 server (1 1).` | Wrong login on the SOCKS5 proxy. | Recheck the username and password. |
| `cURL error 97: Could not resolve proxy: proxy.example.com` | With `CURLPROXY_SOCKS5`, the target name did not resolve locally, despite what the text says. | Use `CURLPROXY_SOCKS5_HOSTNAME`. |
| `cURL error 5: Could not resolve proxy: nohost.invalid` | Typo in the proxy host. | Fix `PROXY_HOST`. |
| `cURL error 7: Failed to connect to proxy.example.com port 8081 after 0 ms: Could not connect to server` | Nothing is listening on that port. | Check the port and firewall. |
| `cURL error 56: Proxy CONNECT aborted` | HTTP proxy type pointed at a SOCKS5 port. | Use the SOCKS5 type or the HTTP port. |
| `cURL error 28: Connection timed out after ... milliseconds` | SOCKS5 type pointed at an HTTP port. | Match the type to the port. |
| `cURL error 35: TLS connect error: error:0A00010B:SSL routines::wrong version number` | `https://` proxy URL on a plain HTTP port. | Use `http://` or `CURLPROXY_HTTP`. |

## Undo

Remove the proxy options, or pass an empty string to `CURLOPT_PROXY`, and unset the variables from your shell with `unset PROXY_USER PROXY_PASS`. For plans and endpoints, see [ProxyJam pricing](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=php-curl-proxy-configuration).
