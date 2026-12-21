---
title: "Potatso Proxy Setup on iPhone and iPad"
description: "Add an HTTP or SOCKS5 proxy in Potatso on iOS, choose Rule or Global routing, configure encrypted DNS and Kill Switch, and verify your outbound IP."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/potatso-ios-proxy-client-setup"
primary_keyword: "potatso"
search_intent: "informational"
last_reviewed: "2026-12-18"
sources:
  - "https://apps.apple.com/us/app/potatso/id1239860606"
  - "https://developer.apple.com/documentation/networkextension"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=potatso-ios-proxy-client-setup"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=potatso-ios-proxy-client-setup"
related:
  - "shadowrocket-proxy-server-setup"
  - "iphone-ipad-wifi-proxy-setup"
  - "super-proxy-android-app-setup"
  - "socks5-proxy-configuration-fields"
---

Apple's built-in iOS proxy menu applies only to a single Wi-Fi network and supports HTTP/PAC without SOCKS5. **Potatso** (published on the App Store by Potatso Lab LTD for iOS and iPadOS 17.0 or newer) is a free-to-download Network Extension client built around a Mihomo (Clash)-compatible routing engine. Once connected, it tunnels iPhone or iPad app traffic across both Wi-Fi and cellular data through your own HTTP(S) or [SOCKS5 proxy](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=potatso-ios-proxy-client-setup).

Note for older tutorials: many third-party guides still show screenshots of the retired "Potatso Lite" interface. Current Potatso 3.x consolidates manual servers, Clash/Mihomo imports, live connection logs, and per-profile DNS controls into one app. Potatso supplies zero proxy servers itself; prepare the host, port, username, and password from your [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=potatso-ios-proxy-client-setup) dashboard first.

## Free tier vs Potatso Pro

Knowing which controls live in the free tier prevents wasted clicks during setup:

- **Included free:** manual HTTP(S) and SOCKS5 server setup, URI/QR/file import, **Global**, **Rule**, and **Direct** routing modes, custom rules, DoH/DoT DNS settings, live active-connection viewer, Kill Switch, and iOS Shortcuts / iOS 18+ Control Center toggles.
- **Potatso Pro (optional upgrade):** **Smart Routing** preset, multiple saved configuration profiles, one-tap node latency tests, automatic Wi-Fi/cellular connect triggers, Tailscale exit-node pairing, and ad removal.

For testing or running a dedicated static residential endpoint on an iPhone, the free tier covers everything required.

## Step 1: Add an HTTP or SOCKS5 server manually

1. Install **Potatso** from the official App Store (`id1239860606`) and disable any other active VPN app in iOS Settings.
2. Open Potatso and tap the **Add** (`+`) action on the **Home** tab to add a server manually (instead of importing a subscription URL or QR code).
3. Select the protocol matching your endpoint:
   - **HTTP** (or **HTTPS** only when your proxy server itself uses TLS on its proxy port; plain HTTP `CONNECT` proxies still carry `https://` websites securely).
   - **SOCKS5** (leave SOCKS5 TLS off unless your provider specifically documents TLS-wrapped SOCKS5).
4. Enter the fields carefully:
   - **Name / Remarks:** a clear tag such as `ProxyJam-US-ISP`.
   - **Server / Host:** the IPv4 address or hostname without scheme prefixes.
   - **Port:** the numeric port assigned to your chosen protocol.
   - **Authentication:** enable authentication and enter your **Username** and **Password** (or leave empty if you allowlisted your phone's public IP).
5. Save the server so it appears as the selected outbound node on **Home**.

## Step 2: Choose the routing mode and network options

Before tapping connect, check how Potatso will steer requests:

- **Global mode:** sends all captured device traffic (outside local LAN bypasses) through your selected proxy node. Start with **Global** when verifying a new endpoint so a domain rule cannot hide a connection problem.
- **Rule mode:** matches each destination domain or IP against your configured rule set (sending selected domains through the proxy and local or domestic destinations direct). You can inspect which rule matched every socket in real time under Potatso's active connections view.
- **Direct mode:** keeps the Network Extension up while bypassing the proxy, useful mainly for comparing baseline behavior or testing custom DNS alone.

Two settings added in Potatso 3.6 worth checking for QA accuracy:

1. **QUIC and Tunnel Routes (`Home > More Configurations`):** if mobile browsers bypass your HTTP proxy or behave inconsistently on HTTP/3 sites over UDP, disable or restrict QUIC in the profile's network configuration so browsers negotiate HTTP/2 over TCP through your proxy.
2. **Kill Switch (`Settings > General > Kill Switch`):** turning this on prevents traffic from escaping directly during a Wi-Fi-to-cellular handoff or if the tunnel process restarts unexpectedly. Leave it off on an everyday personal phone if you do not want internet access blocked whenever a test proxy expires.

## Step 3: Connect and verify DNS and exit IP

1. Tap the main connect button on **Home**. On first run, iOS asks permission to add a VPN configuration; tap **Allow** and authenticate with Face ID, Touch ID, or your device passcode.
2. Wait for the `VPN` badge in the iOS status bar (or check live upload/download counters inside Potatso).
3. Open Safari and load `https://api.ipify.org`. Confirm the address matches your ProxyJam dashboard IP.
4. Open Potatso's **DNS** settings or run a browser DNS leak check to confirm lookups follow your configured DoH/DoT or proxy path rather than your mobile carrier's resolver. If you previously installed a system-wide encrypted DNS `.mobileconfig` profile under iOS **Settings > General > VPN & Device Management**, pause or remove it while testing regional DNS.

## Troubleshooting

- **VPN connects, zero bytes come back.** iOS marks the packet tunnel connected as soon as Potatso binds its virtual interface. Open Potatso's **Active Connections** and built-in diagnostics log: `407` points to bad HTTP credentials, `connection refused` or immediate timeout points to a wrong port, protocol mismatch (`HTTP` vs `SOCKS5`), or an outdated IP allowlist after switching from Wi-Fi to 5G.
- **Sites stall briefly when walking out of Wi-Fi range.** Cellular transitions change your phone's source IP. Username/password authentication survives network handoffs cleanly, whereas IP-allowlisted endpoints reject the new cellular IP until allowlisted.
- **Local AirDrop, CarPlay, or LAN devices stop responding.** Keep private LAN subnets bypassed in Tunnel Routes, or switch from **Global** to **Rule** mode once you have confirmed the endpoint works. Follow all applicable service terms when testing mobile apps through a proxy.
