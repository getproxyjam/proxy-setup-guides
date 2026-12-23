---
title: "v2rayN Proxy Setup on Windows"
description: "Add a proxy server to v2rayN on Windows, select an active outbound, enable the system proxy or TUN listener, and test which route an application actually takes."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/v2rayn-windows-proxy-routing"
primary_keyword: "v2rayn proxy"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://github.com/2dust/v2rayN"
  - "https://github.com/2dust/v2rayN/wiki"
  - "https://github.com/XTLS/Xray-core"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=v2rayn-windows-proxy-routing"
related:
  - "throne-proxy-client-tun-dns"
  - "nekoray-proxy-setup-maintenance-status"
  - "win2socks-transparent-proxy-windows"
---

In v2rayN, add a SOCKS or HTTP server with your host, port and credentials, set it as the active server, then enable the system proxy (or TUN mode for programs that ignore it). Confirm the exit address with an IP echo request.

v2rayN is a desktop GUI client that manages Xray or sing-box cores and exposes them through a local proxy listener. It runs on Windows, Linux, and macOS, most commonly on Windows. People use it to organize server profiles, switch outbounds quickly, and apply routing rules for which domains use the proxy and which connect directly.

With a generic SOCKS5 or HTTP endpoint such as a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=v2rayn-windows-proxy-routing), v2rayN can hold the credentials and turn on the system proxy. The same steps apply to imported protocol profiles. Menu labels change between major versions, so check the project wiki if yours differs.

## Download and verify

Get v2rayN from `github.com/2dust/v2rayN/releases`. Releases are GPG-signed, and the project publishes a fingerprint in its README. Prefer the archive with the desktop runtime matching your Windows version, and avoid repackaged installers from third-party download sites.

Extract the archive to a folder you control and launch the executable. On first run the interface may ask which core to use; Xray is the usual choice, with sing-box available for protocols or TUN scenarios that need it. The project wiki documents release packages and core options.

## Adding the proxy profile

v2rayN organizes servers under the "Servers" or "Subscribe" area. You can add a profile in several ways:

- **Clipboard import:** copy a share URI such as a `socks://`, `vless://`, or `vmess://` link and use the import-from-clipboard command. v2rayN parses the URI and creates the profile.
- **Manual entry:** add a server and select the protocol type. For a SOCKS5 endpoint choose SOCKS, then fill in address, port, username, and password. For an HTTP endpoint choose HTTP and fill the same fields.
- **Subscription:** add a subscription URL and update it to pull a group of profiles. This is convenient for provider-managed lists, but confirm the subscription source is one you trust because it controls connection parameters.

For a ProxyJam ISP endpoint, use the host, port, username, and password from the dashboard. If you paste a URI and import fails, check for line breaks or missing encoding in the password. Username or password characters such as `@`, `:`, or `/` may need percent-encoding inside URIs.

After saving, select the profile in the server list and use the latency test to confirm connectivity. Then set it as the active server, usually through the right-click menu. If the active server field still shows another profile, the proxy listener will use that other profile no matter which row is highlighted.

## Turning on the proxy listener

v2rayN can run in two main modes for routing traffic:

**System proxy.** The client starts a local listener and updates the Windows system proxy settings to point at it. Browsers based on Chromium and many other apps follow those settings automatically. This is the simplest option for web browsing. If the client exits unexpectedly while system proxy is on, Windows may keep pointing at the dead local port; start v2rayN again and toggle the system proxy off and back on, or reset the proxy in Windows Settings.

**TUN mode.** TUN creates a virtual adapter and routes IP traffic through the core, so applications that ignore system proxy settings can also go through the proxy. TUN requires elevated privileges and a TUN driver depending on the core and Windows version, and it affects the whole system unless routing rules exclude destinations. Use it when you specifically need per-process or non-proxy-aware applications captured. The project wiki includes current TUN setup notes and prerequisites.

Check the local listener port in the client settings if an application asks for a manual proxy. Point that app at `127.0.0.1` and the listening port, and do not point the Windows system proxy at the upstream provider endpoint directly, because that bypasses v2rayN's routing and credential handling.

## Routing rules

v2rayN includes routing profiles that decide how destinations are handled. Typical categories include direct rules for private networks and local domains, proxy rules for general internet traffic, and blocking rules for unwanted addresses. Depending on the version, you can choose a preset routing scheme or edit domain, IP, and port rules in the routing settings.

For a single static proxy endpoint, a simple split is enough: send private ranges direct and everything else through the active profile. If you need specific sites to stay direct, add domain rules for them before the catch-all proxy rule. Rules evaluate in order in the core, so a broad proxy rule placed too early can shadow a later direct rule.

If a site behaves differently from the IP echo test, confirm whether its domain matched a direct rule. The live log window in v2rayN shows outbound decisions and connection errors, which is often faster than guessing. Open the log, reproduce the request, and look for which outbound handled the connection.

## Verification checklist

1. Confirm the active server is the profile you intended to use.
2. Enable the system proxy or TUN mode.
3. In a browser or with `curl.exe` in PowerShell, request an IP echo service such as `https://api.ipify.org` and compare the result with the ProxyJam dashboard IP.
4. Visit a DNS leak test and check that resolvers align with the proxy path, not your local router or ISP.
5. Disable the proxy and repeat the IP check to verify traffic returns to the direct route.

Run the curl test from a fresh terminal so existing environment variables do not override the system proxy. Also note that some browsers use their own proxy extensions or secure DNS settings; check those if one browser disagrees with the others.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Latency test passes but pages fail | System proxy is off, or a browser extension overrides it | Enable system proxy and check the browser's proxy extension |
| Traffic uses a different server from the highlighted row | Highlighting a row does not make it active | Set it as the active server |
| Pasted share link does not import | Line breaks or unencoded `@`, `:` or `/` in the credentials | Percent-encode them or enter the fields manually |
| Authentication fails immediately | SOCKS profile pointed at an HTTP port, or the reverse | Match the profile type to the port |
| TUN mode does not start | Missing administrator rights | Restart v2rayN elevated and check the wiki's TUN requirements |
| One site goes direct | A routing rule matched it before the proxy rule | Read the outbound in the log and adjust rule order |

A static ProxyJam endpoint keeps the same exit address across restarts. If you need several exit locations, manage distinct profiles and switch deliberately. See [ProxyJam plans](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=v2rayn-windows-proxy-routing) for current options, and use proxy routing within the terms of the services you access.
