---
title: "SOCKS5 Configurator: Setup and DNS"
description: "Learn the SOCKS5 fields used by proxy clients, choose local or remote DNS, and configure authentication. Test an endpoint from desktop apps or the command line."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/socks5-proxy-configuration-fields"
primary_keyword: "socks5 configurator"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://www.rfc-editor.org/rfc/rfc1929"
  - "https://curl.se/docs/manpage.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socks5-proxy-configuration-fields"
related:
  - "shadowrocket-proxy-server-setup"
  - "proxychains-linux-chain-configuration"
  - "openvpn-client-http-socks-proxy"
---

A SOCKS5 form needs the protocol set to SOCKS5, a host, a port and, if the server asks for them, a username and password. Turn on remote DNS (`socks5h://` in curl) so the proxy resolves destination names.

A "SOCKS5 configurator" usually means a proxy settings form in an application or operating system, or a small utility that generates a SOCKS5 profile from host, port, and credentials. Both ask for the same handful of values. Confusion starts when an app labels the protocol differently, offers SOCKS4 and SOCKS5 side by side, or adds a remote DNS checkbox that changes how hostnames are resolved.

This guide explains each field and how to test a configuration. Examples use a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socks5-proxy-configuration-fields), with host, port, username, and password from the dashboard.

## The SOCKS5 protocol in brief

SOCKS5 is defined in RFC 1928, with username and password authentication in RFC 1929. A client asks the SOCKS server to open a TCP connection to a target host and port, optionally sends UDP datagrams through an association, and exchanges raw bytes. The proxy does not interpret HTTP headers or TLS, so one configuration carries web, mail, SSH, game, and custom TCP traffic.

The handshake accepts IPv4, IPv6, or domain name targets. That last type controls DNS: when the client sends a domain name, the SOCKS server resolves it; when the client sends an IP address, the local resolver handled the lookup. Many tools expose this as `socks5h://` versus `socks5://` or as a "remote DNS" checkbox.

## Fields in a SOCKS5 configuration form

| Field | What to enter | Notes |
|---|---|---|
| Proxy type / protocol | SOCKS5 (not SOCKS4, unless the server only supports v4) | SOCKS4a supports hostnames but has no username/password auth and no UDP |
| Host / server | Proxy hostname or IP address | Copy it exactly; a trailing path or `https://` prefix usually causes an error |
| Port | The SOCKS5 port from your provider | Common defaults are 1080 and provider-specific ports; use the assigned one |
| Username | Endpoint username | Required if the server uses RFC 1929 authentication |
| Password | Endpoint password | Quote or URL-encode special characters when a tool expects a URL |
| DNS / resolve remotely | Prefer remote if offered | Controls whether the target hostname is sent to the proxy |
| Bypass list | Localhost and private ranges | Prevents local devices and internal services from breaking |

If an application only offers a single "Proxy" field, it may accept a URL such as `socks5h://user:pass@proxy.example.com:1080`. Percent-encode characters such as `@`, `:`, `/`, and `#` in the password portion, or fill the separate credential fields when the app provides them.

## Local versus remote DNS

This is the most consequential choice for region-sensitive work.

- **Remote DNS (socks5h in curl, "proxy DNS" in browsers):** the client sends the hostname to the SOCKS5 server, which resolves it from the proxy side. The target site sees a DNS query and connection originating near the proxy. Local resolver logs do not show the destination name.
- **Local DNS (socks5 in curl):** the client resolves the hostname on your machine and asks the SOCKS server to connect to the resulting IP address. This can be useful when the proxy cannot resolve certain names, but it exposes the queried domain to your local DNS path and can return a CDN address that is suboptimal for the proxy's location.

For a plain SOCKS5 endpoint without special name resolution needs, remote DNS is usually the better default. Some applications ignore the setting and always resolve locally; check with a DNS leak test or by comparing the observed region.

## Configuring common application types

Desktop operating systems offer a SOCKS proxy field in network settings: macOS under Network, Details, Proxies; Windows under Settings, Network and internet, Proxy, or Internet Options; Linux in the desktop proxy panel or environment variables. These settings only affect applications that read them, and they may not apply remote DNS or authentication consistently.

Command-line tools and developer runtimes usually prefer explicit options:

```bash
curl -x socks5h://user:pass@proxy.example.com:1080 https://api.ipify.org
ssh -o ProxyCommand='nc -X 5 -x proxy.example.com:1080 %h %p' user@server.example
```

Some tools read `ALL_PROXY=socks5h://user:pass@proxy.example.com:1080`. Support for `socks5h` varies, so test the tool rather than assuming every program accepts the `h` suffix. Applications built on Go's networking stack sometimes accept only an IP address or resolve names locally.

A configurator utility that writes a profile for another app is just formatting those fields. Verify its output format before importing, and avoid pasting real credentials into an online configurator that sends data to a server. Local generators or manual entry are safer.

## Verifying the setup

Start with a simple IP check through the proxy:

```bash
curl -sS -x socks5h://user:pass@proxy.example.com:1080 https://api.ipify.org
```

Compare the result with your direct address from the same command without `-x`, and with the proxy IP listed in the ProxyJam dashboard. If the addresses match, the SOCKS5 settings are not in effect or the target host matched a bypass rule.

If authentication fails, curl typically reports a proxy handshake error or connection reset rather than an HTTP 407, because SOCKS authentication happens before any HTTP request. Confirm that the server expects username/password authentication, that the credentials have no stray spaces, and that the account is active.

If names fail to resolve only when using `socks5h://`, the proxy may block or fail DNS lookups for that name. Test the same request with `socks5://` to see if local resolution succeeds, but understand that this changes your DNS path.

To check UDP, remember that SOCKS5 UDP requires server support and client support. Many HTTP-oriented apps only use TCP. Do not assume UDP will pass just because TCP works.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Authentication fields are greyed out or ignored | SOCKS4 or SOCKS4a is selected | Select SOCKS5 |
| curl reports a proxy error instead of an HTTP 407 | SOCKS authentication happens before any HTTP request | Check username, password and that the port speaks SOCKS5 |
| URL form fails to parse | `@`, `:`, `/` or `#` in the password | Percent-encode it or use separate fields |
| Names fail with `socks5h://` but work with `socks5://` | The proxy cannot resolve that name | Try another name; switching to local DNS changes what your network sees |
| Connections loop after setting a system proxy | A local forwarder points back at the system proxy | Point the forwarder directly at the upstream endpoint |
| Some programs ignore the setting | They do not read the operating system proxy | Configure them individually or use a transparent routing client |

A static SOCKS5 endpoint suits stable sessions and apps that need a consistent exit address. For varying exit addresses, plan endpoints separately instead of rotating credentials on one endpoint. Review [ProxyJam](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socks5-proxy-configuration-fields) plans for current options, and use the proxy only as permitted by the target service and applicable law.
