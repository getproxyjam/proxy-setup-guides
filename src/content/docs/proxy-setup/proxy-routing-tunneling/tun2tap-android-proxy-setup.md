---
title: "Tun2TAP on Android: What It Is and How to Use It"
description: "Tun2TAP turns a SOCKS5 or HTTP proxy into a local Android VPN. See what it does, what is unverified, how to test the exit IP, and alternatives."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/tun2tap-android-proxy-setup"
primary_keyword: "tun2tap"
search_intent: "informational"
last_reviewed: "2026-12-21"
sources:
  - "https://play.google.com/store/apps/details?id=com.newtoolsworks.tun2tap"
  - "https://www.newtoolsworks.com/"
  - "https://developer.android.com/reference/android/net/VpnService"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=tun2tap-android-proxy-setup"
related:
  - "socksdroid-android-socks5-setup"
  - "super-proxy-android-app-setup"
  - "android-wifi-proxy-setup"
  - "socks5-proxy-configuration-fields"
---

**Tun2TAP Socks/HTTP to VPN** is an Android app that takes a SOCKS5 or HTTP proxy you already have and exposes it to the phone as a local VPN, so apps that cannot take proxy settings still send traffic through it. It needs a working proxy server behind it. It is not a proxy service and does not provide one.

Two things to know before you install it. It is closed source, and the only documentation is the store listing, so field names below come from the listing text rather than from a manual. If you want a documented setup with a public repository, use [SocksDroid](../socksdroid-android-socks5-setup/) for SOCKS5 or [Super Proxy](../super-proxy-android-app-setup/) for HTTP.

## What was verified today

Checked on 2026-12-21 against the official Google Play page:

- Package `com.newtoolsworks.tun2tap`, published by New Tools Works, free, with ads.
- Listed as 1M+ downloads and about 6.9K reviews, with the last update shown as 10 December 2026. So it is available and was updated recently.
- The developer's own website mentions it but has no usage guide, and no source repository link appeared on either page.
- The Data safety section reads inconsistently: it says the app may share device or other IDs with third parties, and also says no data is collected. Treat that as unresolved and read the privacy policy linked from the listing before routing sensitive traffic through the app.
- Recent reviews include reports of connecting but getting no internet, and requests for SOCKS4 or SSH support. Those are user reports, not confirmed defects.

I could not verify exact menu labels, the supported authentication methods, or version numbers beyond the Play date, because no primary documentation exists. Third-party APK mirrors were not used.

## What the listing says it does

- Routes device traffic through a SOCKS5 or HTTP proxy via a VPN interface.
- Lets you choose which apps use the proxy and which bypass it.
- Lets you set DNS servers by hand.
- Offers UDP handling through badvpn-UDP or SOCKS5 UDP Associate.

That matches the standard pattern for this class of app: Android's `VpnService` API creates a local tunnel, and the app forwards its packets to your proxy. Android permits only one VPN connection at a time, and a new one deactivates the existing one, so Tun2TAP will switch off any other VPN you have running.

## Setup outline

Use a test endpoint first. From a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=tun2tap-android-proxy-setup) static residential plan you can use the HTTP or SOCKS5 port (the plans offer both). Keep credentials in a password manager, not in screenshots.

1. Install the app from the Play listing above, not from a mirror.
2. Enter the proxy host (`proxy.example.com`), port and protocol. Match the protocol to the port: an HTTP port will fail if the app is set to SOCKS5, and the reverse.
3. If the app offers credentials fields, enter the username and password. If you cannot find them, it may support only IP-allowlisted endpoints. That is unconfirmed, so test before relying on it.
4. In the app list, pick one app to start with, then expand later. Routing the whole phone sends background traffic through the proxy too.
5. Set a DNS server you trust, or the one your provider documents, and leave UDP off until the basics work.
6. Connect and accept Android's VPN prompt. The key icon in the status bar only proves the local tunnel exists, not that the upstream proxy accepted you.

## Verify the exit IP and DNS

1. In a routed app, open `https://api.ipify.org`. The address should match your proxy endpoint, not your carrier or Wi-Fi address.
2. In an app you excluded, load the same page. It should still show your normal address.
3. Run a DNS leak test page in the routed browser. The resolvers shown should be the ones you configured, not your carrier's. Android's Private DNS setting can interfere, so set it to Off or Automatic while testing.
4. Switch between Wi-Fi and cellular and repeat step 1.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Connected but no internet | Protocol does not match the port, or credentials are wrong | Change one setting at a time and test the endpoint from a computer |
| Browsing works but some apps stall after enabling UDP | The UDP method chosen (badvpn-UDP or SOCKS5 UDP Associate) is not supported by your server | Turn UDP off and retest |
| No field for credentials in your build | Unconfirmed: the listing does not document authentication | Test with a non-sensitive endpoint, or use SocksDroid or Super Proxy, which document it |
| Cannot add an SSH or SOCKS4 server | The listing names SOCKS5 and HTTP only | Use a supported protocol |
| Another VPN disconnects | Android runs one VPN at a time | Use one or the other |

## Undo

Disconnect in the app, then remove the VPN profile under Android's VPN settings and uninstall the app. Revoke any credentials you typed in by rotating them in your provider dashboard if you doubt the app. For plan details, see [ProxyJam pricing](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=tun2tap-android-proxy-setup). Field meanings are covered in [SOCKS5 configuration fields](../socks5-proxy-configuration-fields/).
