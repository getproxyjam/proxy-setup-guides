---
title: "SocksDroid Setup: SOCKS5 Routing on Android"
description: "Route Android apps through an authenticated SOCKS5 proxy with SocksDroid's local VpnService, configure per-app rules and DNS, and verify the exit IP."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/socksdroid-android-socks5-setup"
primary_keyword: "socksdroid"
search_intent: "transactional"
last_reviewed: "2026-12-23"
sources:
  - "https://github.com/bndeff/socksdroid"
  - "https://github.com/bndeff/socksdroid/releases"
  - "https://github.com/bndeff/socksdroid/blob/master/app/src/main/res/xml/settings.xml"
  - "https://github.com/bndeff/socksdroid/blob/master/app/src/main/res/values/strings.xml"
  - "https://github.com/bndeff/socksdroid/blob/master/app/src/main/java/net/typeblog/socks/SocksVpnService.java"
  - "https://github.com/bndeff/socksdroid/blob/master/app/src/main/java/net/typeblog/socks/util/Profile.java"
  - "https://developer.android.com/reference/android/net/VpnService"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup"
related:
  - "android-wifi-proxy-setup"
  - "super-proxy-android-app-setup"
  - "socks5-proxy-configuration-fields"
  - "samsung-galaxy-wifi-proxy-setup"
---

To set up SocksDroid, enter your SOCKS5 server, port and (if required) username and password, flip the switch in the top bar and accept Android's VPN prompt. It routes apps through the proxy without root on Android 5.0 or newer. It speaks SOCKS5 only, so an HTTP proxy port will not work.

Tested on 2026-12-23: SocksDroid 1.0.4, Android 16 emulator, against a local authenticated test proxy. The test covered authentication, the switch, per-app rules, DNS and one UDP packet, not IPv6, UDP Forwarding, Connect on Boot, mobile handover or a physical phone.

## Download SocksDroid

Get it from the [releases page of `bndeff/socksdroid`](https://github.com/bndeff/socksdroid/releases), an updated open-source fork of the original PeterCxy app (package `net.typeblog.socks`). When we checked on 2026-12-23, the latest release was 1.0.4, with `socksdroid-1.0.4.apk` attached. The project describes itself as in maintenance mode: fixes and compatibility updates, no new features.

To install it, download the APK under **Assets** on the phone, open the file and allow your browser to install apps if Android asks.

The project README also links a Google Play listing, but that address returned "not found" when we checked on 2026-12-23. Avoid third-party APK mirrors. SocksDroid is an Android app; on iPhone or iPad see [Potatso](../potatso-ios-proxy-client-setup/) or [Super Proxy](../super-proxy-android-app-setup/).

## Set up a SOCKS5 profile

You need the server address, SOCKS5 port and credentials, for example from a [ProxyJam SOCKS5](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup) [static residential (ISP) proxy](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup). Test them first from a computer:

```bash
curl -x socks5h://user:pass@host:port https://api.ipify.org
```

Then, with the SocksDroid switch off:

1. Optionally add a profile from the menu (**Add Profile**) and choose it under **Profile**.
2. In **Server IP**, enter the address without `socks5://` or a port.
3. In **Server Port**, enter the SOCKS5 port. The field starts at `1080` and the server field at `127.0.0.1`, so replace both as needed.
4. Under **Authentication**, tick **Username & Password Authentication** and fill in **Username** and **Password**. Leave it unticked only if your proxy accepts your IP without credentials.
5. Turn on the switch in the top bar and accept Android's VPN request.

![SocksDroid profile screen with server 203.0.113.10, port 1080, Username & Password Authentication ticked, user proxy_user and a masked password](../../../../assets/screenshots/android-socksdroid-profile-auth.png)

Changes made while connected do not apply until you switch off and on again.

The VPN key icon only shows that the local tunnel started. With a wrong password, the switch stayed on and the app showed no error, while the proxy rejected every connection. Always run the check below.

## Per-app proxy

1. Under **Advanced**, tick **Per-app Proxy**.
2. Leave **Bypass Mode** unticked to proxy only the listed apps, or tick it to proxy everything except them.
3. In **App List**, enter one package name per line, such as `com.android.chrome`.
4. Reconnect.

![SocksDroid Advanced settings with Route, DNS Server, DNS Port (TCP), Per-app Proxy ticked, Bypass Mode unticked and App List](../../../../assets/screenshots/android-socksdroid-per-app-settings.png)

With `adb` you can list installed third-party packages:

```bash
adb shell pm list packages -3 | sort
```

Check the spelling: SocksDroid skips a name Android does not recognize without telling you. In our test with **Bypass Mode** unticked and only a misspelled name in the list, no app was routed through the proxy, although the switch stayed on.

## Other settings

| Setting | What it does |
|---|---|
| **Route** | **All (Default)** sends all IPv4 traffic into the tunnel; **Non-Chinese IPs** leaves some address ranges direct |
| **DNS Server**, **DNS Port (TCP)** | Server used by SocksDroid's own DNS helper over TCP, `8.8.8.8` port `53` by default. See the DNS note below |
| **IPv6** | Also captures IPv6; enable only if your SOCKS5 server can reach IPv6 |
| **UDP Forwarding** | Needs a `badvpn-udpgw` service running on the server side, default `127.0.0.1:7300`. It is not standard SOCKS5 UDP relay, so leave it off unless you run that service. With it off, a test UDP packet from a routed app did not arrive, either through the proxy or directly |
| **Connect on Boot** | Starts the default profile after a reboot, once VPN permission has been granted |

**About DNS:** the path depends on Android's **Private DNS** setting. In our test:

- With Private DNS on **Automatic** (the default), Android sent its lookups over DNS over TLS to `8.8.8.8` port `853` through the tunnel, so the proxy carried them. SocksDroid announces `8.8.8.8` to Android whatever **DNS Server** says. We still captured an occasional plain lookup leaving the device directly.
- With Private DNS **Off**, lookups left the device directly over TCP port `53`, not through the proxy. SocksDroid's helper asked the configured **DNS Server** and also contacted other name servers directly, because the app excludes itself from the VPN.

If DNS over TLS is unavailable through your proxy, **Automatic** can fall back to plain DNS and take the direct path. Do not rely on SocksDroid to hide DNS queries; if the DNS path matters, run a DNS leak test or choose a client that resolves names at the proxy.

## Verify the connection

1. In a routed app, open `https://api.ipify.org`. It should show the proxy's address.
2. Switch from Wi-Fi to mobile data and reload. If your proxy uses IP allowlisting, your new mobile address must be allowed too.
3. With per-app rules, load the same page in an excluded app. It should show your normal address.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Key icon shows but no pages load | HTTP port used, wrong credentials, or authentication left unticked | Use the SOCKS5 port, retype credentials, test with `curl -x socks5h://` |
| The switch turns itself off and the password contains a space | SocksDroid passes credentials to its helper as space-separated command arguments, and the tunnel did not start in our test | Use a password without spaces |
| Edited server but traffic behaves as before | The running tunnel keeps the old settings | Switch off, then on |
| A listed app is not routed (or not excluded) | The package name is misspelled and was skipped | Copy the name from `adb shell pm list packages` |
| Calls or games fail | UDP is not forwarded without `badvpn-udpgw` | Keep those apps out of the tunnel with the per-app list |
| "Failed to add profile" | A profile with that name already exists | Choose another name |
| Another VPN disconnects | Android runs one VPN per user profile | Disconnect one before starting the other |
| Tunnel stops after the phone has been idle | Battery management ended the app | Set SocksDroid's battery use to unrestricted |

## Frequently asked questions

**Is SocksDroid free?** The source is published on GitHub under GPL-3.0. It does not include a proxy server, so you need your own SOCKS5 endpoint.

**Does SocksDroid need root?** No. It uses Android's `VpnService` API.

**Does SocksDroid support HTTP proxies?** No, SOCKS5 only. For HTTP, use [Super Proxy](../super-proxy-android-app-setup/) or the [Android Wi-Fi proxy settings](../../desktop-mobile-setup/android-wifi-proxy-setup/).

**Does it work on mobile data?** Yes. It runs as a VPN, so it covers both Wi-Fi and cellular.
