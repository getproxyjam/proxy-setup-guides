---
title: "Super Proxy Setup on Android and iOS"
description: "Configure Super Proxy on Android or iOS to tunnel app traffic over HTTP CONNECT or SOCKS5 with username and password authentication, without root access."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/super-proxy-android-app-setup"
primary_keyword: "super proxy"
search_intent: "informational"
last_reviewed: "2026-12-18"
sources:
  - "https://superproxy.cc/"
  - "https://apps.apple.com/us/app/super-proxy-tunnel-your-apps/id6478274781"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=super-proxy-android-app-setup"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=super-proxy-android-app-setup"
related:
  - "socksdroid-android-socks5-setup"
  - "android-wifi-proxy-setup"
  - "iphone-ipad-wifi-proxy-setup"
  - "potatso-ios-proxy-client-setup"
---

Super Proxy (developed by Stefan Scheler, `superproxy.cc`) turns a standard HTTP `CONNECT` or SOCKS5 proxy into a device-wide tunnel on Android and iOS (iOS 17.0 and later) without root or jailbreak. Unlike SocksDroid, which accepts SOCKS5 only, and unlike native Android or iOS Wi-Fi menus, which only apply to a single Wi-Fi SSID and struggle with proxy credentials in non-browser apps, Super Proxy runs a local packet tunnel over both Wi-Fi and cellular networks.

The app ships with an empty server list because it provides the local routing client only. Bring an existing HTTP or [SOCKS5 endpoint](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=super-proxy-android-app-setup), such as a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=super-proxy-android-app-setup), along with its port and credentials.

## When to pick Super Proxy vs other mobile options

| Requirement | Native OS Wi-Fi Proxy | SocksDroid (Android) | Super Proxy (Android & iOS) |
|---|---|---|---|
| Works on cellular data (4G/5G) | No | Yes | Yes |
| Authenticated HTTP `CONNECT` proxy | Partial (browser prompts on iOS; no fields on Android, where Chrome prompts) | No | Yes |
| Authenticated SOCKS5 proxy | No | Yes | Yes |
| App picker for per-app bypass (Android) | No | Manual package names | Visual app list |
| Free download on Google Play & App Store | Built in | GitHub releases | Google Play & App Store (with optional in-app upgrades) |

Verify the publisher name (**Stefan Scheler** / **SCHELER Software**, package `com.scheler.superproxy` on Android and app ID `6478274781` on iOS) before installing; mobile app stores list dozens of unrelated free-VPN clones with "Super" in their titles.

## Add and start a proxy profile

1. Disconnect any running VPN app on the phone, since both Android and iOS allow only one active user-space VPN tunnel at a time.
2. Open **Super Proxy** and tap **+ Add proxy** (or the plus button).
3. Enter the profile fields:
   - **Profile Name:** an identifiable label such as `ProxyJam-DE-ISP`.
   - **Protocol:** choose `HTTP` for an HTTP `CONNECT` proxy, `HTTPS` only if the proxy server itself expects TLS on its listening port, or `SOCKS5`.
   - **Server and Port:** paste the proxy hostname or IP address and its numeric port. Watch for the inline warning icon (`!`) if trailing whitespace sneaks in from clipboard paste.
   - **Authentication Method:** select `Username/Password` and enter your proxy credentials, or select `None` if your endpoint uses IP allowlisting.
4. (Android) If you only want selected apps routed through the proxy, open the profile's app bypass/routing list and exclude system services or local messaging apps using the visual app picker instead of typing package IDs by hand.
5. Tap **Save** in the top bar, then tap **Start** next to your saved profile.
6. Approve the **Add VPN Configuration** / **Connection request** prompt from iOS or Android. Once active, the OS status bar shows the `VPN` indicator.

Tip: in current releases (v3.2+), swiping right on a saved proxy lets you pin frequently used endpoints to the top of the list when managing multiple test locations.

## TCP tunneling, UDP blocking, and WebRTC behavior

Super Proxy handles transport protocols in a deliberate way that affects browser leak tests and real-time calls:

- **TCP is tunneled; UDP is blocked by default.** On stable builds across HTTP and SOCKS5 profiles, Super Proxy captures TCP traffic and drops outbound UDP packets rather than letting UDP escape over your direct carrier interface.
- **Effect on WebRTC and QUIC:** blocking outbound UDP prevents STUN requests from leaking your local cellular or Wi-Fi IP over UDP, and forces Chromium-based mobile browsers to fall back from HTTP/3 (QUIC over UDP) to HTTP/2 over TCP through your proxy.
- **Effect on voice calls and games:** apps that strictly require raw UDP media (such as certain multiplayer games or UDP-only VoIP channels) will not pass audio until the tunnel is stopped. Experimental UDP-over-SOCKS5 support exists in Super Proxy's Android beta track and requires a SOCKS5 server that implements `UDP ASSOCIATE`.

## Local hosts and DNS resolution

Configure bypass entries for private RFC 1918 ranges (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) and local domains if you need to reach LAN dev servers or captive Wi-Fi login screens while the tunnel runs. Keep remote DNS resolution active on the tunnel and disable custom OS-level encrypted DNS overrides (Android **Private DNS** or custom iOS DoH profiles) during geo-testing so DNS answers match the proxy's region.

## Verify the connection

1. With the profile showing **Running**, open Safari or Chrome on the device and load `https://api.ipify.org`. Confirm the displayed IP matches the address in your ProxyJam dashboard.
2. Run a quick WebRTC check page in the mobile browser to confirm no carrier IPv4 or IPv6 address appears alongside the proxy exit.
3. Tap **Stop** inside Super Proxy and reload `https://api.ipify.org` to confirm the device cleanly reverts to its direct network IP.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Profile starts but every app times out | **Start** brings up the local tunnel without proving the proxy works | Match **Protocol** to the port and test the same values with `curl` on a computer |
| `HTTPS` profile fails on a plain HTTP proxy port | `HTTPS` expects TLS on the proxy's listening port | Choose `HTTP`; `https://` sites still work through `CONNECT` |
| Server field shows a warning icon | Trailing whitespace from pasting | Delete the extra spaces |
| Calls or games have no audio or connection | Outbound UDP is blocked by default | Stop the tunnel for those apps or exclude them in the app list |
| Hotel or airport login page never loads | The captive portal sits in front of the tunnel | Stop the profile, sign in, then start it again |

Before enterprise use, review the developer's store privacy disclosure and `superproxy.cc/privacy.html`. If you prefer an open-source SOCKS5-only client on Android, compare [SocksDroid](../socksdroid-android-socks5-setup/).
