---
title: "Shadowrocket Proxy Setup on iOS"
description: "Add an HTTP or SOCKS5 proxy in Shadowrocket on iPhone or iPad. Choose a routing mode and verify DNS and traffic routing."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/shadowrocket-proxy-server-setup"
primary_keyword: "shadowrocket proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://apps.apple.com/us/app/shadowrocket/id932747118"
  - "https://developer.apple.com/documentation/networkextension"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=shadowrocket-proxy-server-setup"
related:
  - "throne-proxy-client-tun-dns"
  - "socks5-proxy-configuration-fields"
  - "win2socks-transparent-proxy-windows"
---

Tap the plus sign in Shadowrocket, choose HTTP or SOCKS5, enter the server, port and credentials, then select that server and turn the tunnel on. Set routing to **Proxy** for the first test and allow the VPN configuration when iOS asks.

Shadowrocket is a paid iOS network proxy client that installs a local Packet Tunnel through Apple's Network Extension framework. Once the tunnel is enabled, apps on the device can reach the network through the proxy or outbound profile you selected, including apps that have no proxy setting of their own. The interface is compact, so the main difficulty is knowing which screen controls routing and which one just stores the server details.

This guide uses the App Store version of Shadowrocket and a standard HTTP or SOCKS5 endpoint such as a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=shadowrocket-proxy-server-setup). Menu labels can shift slightly between releases; if a label differs, look for the equivalent option in the same group.

## Before you start

Have four values ready: the proxy hostname or IP address, the port, and the username and password if the endpoint requires authentication. ProxyJam dashboard credentials for an ISP endpoint map directly to those fields. Confirm the endpoint works from a desktop client first, so you can tell an iOS configuration mistake from a proxy-side rejection.

You also need to allow Shadowrocket to add a VPN configuration when iOS asks. That permission is what lets the app capture device traffic. It does not grant the app access to your Apple ID or other accounts.

## Adding a proxy server

Open Shadowrocket and tap the plus sign in the upper right corner. The "Add Server" screen offers a type selector. For a generic HTTP or SOCKS5 endpoint, choose the matching entry:

- **HTTP**: an HTTP proxy, which can also tunnel HTTPS targets using `CONNECT`.
- **SOCKS5**: a SOCKS5 proxy. It can carry TCP traffic and, depending on the server, UDP.
- **Shadowsocks, VMess, VLESS, Trojan, WireGuard**: protocol-specific outbounds for compatible servers. Choose the type that matches the server you actually bought; do not guess.

Fill in the address, port, and credentials. Leave optional fields such as obfuscation or transport settings at their defaults unless your provider specifies them. Tap "Done" to save. The server now appears in the list with a colored latency indicator after a connectivity test.

To test a single server before routing anything through it, tap the server row and use the latency test. A successful test confirms that the handshake to the proxy completed. It does not prove that the target sites you care about will accept the endpoint's IP address.

If your provider gives you a `socks5://` or `http://` share link, you can import it instead of typing fields by hand. Treat share links as secrets because they usually contain the username and password in plain text.

## Choosing how traffic is routed

Shadowrocket separates the server list from the routing mode. On the main screen, open "Global Routing" and pick one of the modes:

- **Config**: uses the rule set you configured, sending matched domains or addresses through the proxy and the rest direct or through another policy.
- **Proxy**: sends traffic through the selected proxy unless a bypass rule excludes it.
- **Direct**: bypasses the proxy, useful when you want the tunnel active for local rules only.

For a plain HTTP or SOCKS5 endpoint, start with **Proxy** while you are testing, then move to **Config** when you have a rule set you trust. Sending every connection through one endpoint is simple but can slow down local or region-locked services that expect a direct connection.

Under the routing settings, review "Bypass LAN" and the "Bypass" list. Keep private address ranges such as `192.168.0.0/16` and `10.0.0.0/8` on the bypass side so local printers, routers, and file shares stay reachable. Add domains that should never use the proxy, such as internal company hosts.

The "On Demand" or "Connect on Demand" option can turn the tunnel on automatically when the device joins cellular or Wi-Fi. Use it deliberately: an always-on rule can reconnect through a proxy you did not intend to use on a metered network.

## DNS behavior and leak checks

When Shadowrocket is the active packet tunnel, DNS handling is controlled by the app's settings rather than by the cellular carrier's default resolver. In the app's DNS settings you can choose a resolver, enable DNS over HTTPS or TLS, and decide whether names are resolved locally or sent to the proxy for SOCKS5 and similar outbounds. Remote resolution is generally preferable when local DNS would reveal your location or return region-specific answers.

To check the result, keep the tunnel on and open a browser to an IP echo service. Compare the displayed address with the endpoint IP in your ProxyJam dashboard. Then visit a DNS leak test page in Safari and confirm the resolvers shown belong to your chosen DNS provider or proxy path, not your local network. Finally, turn the tunnel off and repeat the IP check; if the address is identical in both states, traffic is not actually being routed through Shadowrocket.

Some apps use their own encrypted DNS or hardcoded DoH resolvers and can bypass the app-level DNS setting. If a particular app shows the wrong region, test it separately rather than assuming the global setting covers everything.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Main switch turns itself off | Another VPN or per-app VPN configuration is active | Disable it in iOS Settings and reconnect |
| Server latency test fails | Type, port or credentials are wrong, or the endpoint does not accept your current IP | Match HTTP or SOCKS5 to the port and retype the password |
| Tunnel is on but the IP check shows your own address | Routing is **Direct**, or **Config** rules send that site direct | Switch to **Proxy** and retest |
| Router, printer or captive portal is unreachable | Local traffic goes into the tunnel | Keep LAN bypass on and add the portal hostname to the bypass list |
| Tunnel reconnects on cellular when you did not expect it | **On Demand** is enabled | Turn it off or narrow its conditions |
| Right IP, wrong country on one site | The site uses signals other than the IP address, or its own DNS | Compare with another site before changing the server |


## Where Shadowrocket fits

Shadowrocket is a per-device routing client, not a replacement for a network-level policy. It is convenient for testing a static ISP endpoint on a phone and for rules that differ between mobile and home networks. For long-running desktop work or multi-app rules on Windows, a desktop client such as Throne, Proxifier, or Win2Socks gives more inspection. When you need multiple endpoints for different apps or sessions, plan the pool and credentials separately, and check the [ProxyJam pricing page](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=shadowrocket-proxy-server-setup) for the current plans before scaling.

Use proxy access only on networks and services where you are authorized to do so, and follow the target service's terms.
