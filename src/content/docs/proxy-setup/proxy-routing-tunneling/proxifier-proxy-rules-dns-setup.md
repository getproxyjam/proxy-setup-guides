---
title: "Proxifier Proxy Setup: Rules and DNS"
description: "Set up a SOCKS5 or HTTPS proxy in Proxifier, add application rules, configure proxy DNS, and verify routing in the log."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/proxifier-proxy-rules-dns-setup"
primary_keyword: "proxifier proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.proxifier.com/docs/win-v4/"
  - "https://www.proxifier.com/docs/win-v4/proxy.html"
  - "https://www.proxifier.com/docs/win-v4/rules.html"
  - "https://www.proxifier.com/docs/win-v4/dns.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxifier-proxy-rules-dns-setup"
related:
  - "proxycap-proxy-rules-setup"
  - "win2socks-transparent-proxy-windows"
  - "sockscap64-legacy-app-proxy-setup"
---

Add your endpoint under **Profile > Proxy Servers**, choosing SOCKS Version 5, or HTTPS for an HTTP proxy that supports `CONNECT`. Then add a rule under **Profile > Proxification Rules** that names the application and selects that server, and confirm the match in the connection list.

Proxifier is a desktop client for Windows and macOS that sends connections from applications through SOCKS or HTTPS proxies, even when the applications have no proxy settings. You define proxy servers in a profile, then create rules that match applications and target hosts. It also supports proxy chains, redundancy, logging, and name resolution options.

The examples here use a Windows installation and a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxifier-proxy-rules-dns-setup). The same workflow applies on macOS. Proxifier's site changed ownership recently, but its version 4 documentation remains published at `proxifier.com/docs/win-v4/`; check that documentation for your exact build if a dialog differs.

## Adding a proxy server

Open Profile, then Proxy Servers, and click Add. The dialog asks for:

| Field | Value |
|---|---|
| Address | Proxy hostname or IP address |
| Port | Assigned proxy port |
| Protocol | HTTPS, SOCKS4, or SOCKS5 |
| Username / Password | Endpoint credentials if required |
| Encryption | Only if the proxy type and provider specify it |

Proxifier's **HTTPS** type is what its documentation calls an HTTP proxy with SSL tunneling support, also known as a `CONNECT` proxy. It does not mean TLS to the proxy itself. The separate **HTTP** type handles only plain HTTP connections and has to be enabled under **Profile > Advanced > HTTP Proxy Servers**. For a ProxyJam endpoint, pick SOCKS Version 5 with the SOCKS5 port, or HTTPS with the HTTP port.

Use the Checker tool from the Profile or main menu to test the server. The proxy checker opens a test destination through the proxy and reports whether the connection succeeds. A failure here means the endpoint is unreachable or the credentials are wrong, before any rule is involved.

## Writing proxification rules

Open Profile, then Proxification Rules. Each rule has a name, applications, target hosts, target ports, and an action. The built-in Default rule is at the bottom and normally points to Direct; place your proxy rules above it.

A practical starter set:

1. **Local networks, direct.** Target hosts for private IP ranges such as `127.0.0.1`, `192.168.0.0/16`, `10.0.0.0/8`, and `172.16.0.0/12`, action Direct.
2. **One application, proxy.** Applications set to the executable path, target hosts set to Any, action set to your proxy server.
3. **Optional catch-all.** Applications Any, target hosts Any, action set to the proxy server, if you want everything else proxied.

Rules are evaluated top to bottom and the first match wins. That means a broad catch-all above a specific direct rule will override the direct rule, and a specific app rule above a private-network rule will try to send local traffic to the proxy. Order them from most specific and local to broadest.

Proxifier matches applications by executable name or path. Launchers often spawn a different process for the actual network connection, so watch the connection list to see the executable name that opens the socket and add that name to the rule. For services running under another user account, such as a Windows service, you may need to enable Proxifier's service mode or run the rule with the system account, as described in the documentation.

## DNS and name resolution

Name resolution is configured under **Profile > Name Resolution**. By default Proxifier detects DNS settings automatically and enables **Resolve hostnames through proxy** only when system DNS is unavailable. To make destination names resolve on the proxy side, turn automatic detection off and enable that option yourself.

In this mode Proxifier hands applications a placeholder address such as `127.8.*.*`, and proxification rules based on IP addresses stop working, so match by hostname or application instead. After changing the setting, test with a DNS leak page. Applications with their own DNS-over-HTTPS resolver need that setting changed in the application.

Do not enable routing DNS through the proxy for local hostnames or intranet names that only your local resolver knows, because those lookups will fail at the proxy. Keep a direct rule for localhost and local domains, and verify that rule runs before any hostname-based proxy rule.

## Verification and the log

Proxifier's connection list and Log window are the main diagnostic tools. With a rule active:

1. Launch the target application and perform a network request.
2. In Proxifier, open the connection view and confirm the connection is listed with the expected rule name and proxy server.
3. Query an IP echo endpoint from a browser or command line, for example `curl.exe https://api.ipify.org`, and compare the result with the proxy IP in the ProxyJam dashboard.
4. Disable Proxifier or the rule and repeat the check to confirm that the route changed.
5. Open the Log if a connection fails, and read the error. Authentication failures, connection refused, and TLS handshake errors point to different layers.

If a connection does not appear in the connection list at all, Proxifier is not capturing it. Common causes are the app using a different executable than the rule names, an application running in a protected process, or traffic being sent through a network driver or virtual adapter that bypasses Proxifier's interception.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Proxy works in a browser but fails in Proxifier as HTTPS | The HTTP proxy does not allow SSL tunneling to that destination | Run the Proxy Checker; use the SOCKS5 port instead |
| Connections appear twice or loop | The application still has its own proxy setting | Remove it so the application connects directly and Proxifier does the proxying |
| IP-based rules stop matching | Resolving through the proxy gives placeholder addresses | Match on hostnames or applications, or resolve those names locally with the DNS name list |
| Short intranet names fail | Single-label names are being sent to the proxy | Add `%SimpleHostnames%` to the list of names not resolved through the proxy |
| Application never shows in the connection list | A child process, another user account or a service opens the socket | Add the real executable to the rule; check service mode in the documentation |

## Chains, profiles, and operational tips

Proxy chains route a connection through several proxies in sequence. Each extra hop adds latency and another failure point, so test each proxy with the checker first. Redundancy sends traffic to the next available proxy when one fails, but it can change the exit address without warning; avoid it when a session must stick to one IP.

Save separate profiles for different tasks, keep the default direct rule intact as a fallback, and export the profile before upgrades.

For a single long-lived session, a static ISP endpoint keeps the exit address stable. If you need distinct addresses for different applications or regions, configure separate proxy entries and explicit rules, and choose endpoints from a plan that matches the number of locations you need. Check [ProxyJam pricing](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxifier-proxy-rules-dns-setup) for current options, and use Proxifier and proxies only where authorized and in line with the accessed service's terms.
