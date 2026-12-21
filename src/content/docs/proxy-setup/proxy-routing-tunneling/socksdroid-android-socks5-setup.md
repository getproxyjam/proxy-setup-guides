---
title: "SocksDroid Setup: SOCKS5 Routing on Android"
description: "Route Android apps through an authenticated SOCKS5 proxy with SocksDroid's local VpnService, configure per-app rules and DNS, and verify the exit IP."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/socksdroid-android-socks5-setup"
primary_keyword: "socksdroid"
search_intent: "transactional"
last_reviewed: "2026-12-18"
sources:
  - "https://github.com/bndeff/socksdroid"
  - "https://developer.android.com/reference/android/net/VpnService"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup"
related:
  - "android-wifi-proxy-setup"
  - "super-proxy-android-app-setup"
  - "socks5-proxy-configuration-fields"
  - "samsung-galaxy-wifi-proxy-setup"
---

Android's built-in Wi-Fi proxy menu has three gaps that block mobile testing: it works only on Wi-Fi (never on cellular data), it offers no username or password fields, and it speaks HTTP/PAC only. **SocksDroid** closes those gaps for SOCKS5 endpoints by creating a local virtual network interface through Android's `VpnService` API, forwarding app traffic to your SOCKS5 server without root access.

Two facts save time before you install it:

1. **SOCKS5 only.** SocksDroid does not speak HTTP `CONNECT`. Confirm that you are using the SOCKS5 port of your [ProxyJam](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup) static residential (ISP) endpoint. If you need HTTP proxy tunneling on Android, use [Super Proxy](../super-proxy-android-app-setup/) instead.
2. **Use the maintained fork.** The original `PeterCxy/SocksDroid` repository targets older Android releases. Install the maintained GPLv3 build from `bndeff/socksdroid` (package ID `net.typeblog.socks`, published on Google Play and GitHub Releases for Android 5.0 and newer) rather than unverified third-party APK mirrors.

## Configure a SOCKS5 profile

Gather your SOCKS5 server hostname or IPv4 address, SOCKS5 port, and credentials from your [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socksdroid-android-socks5-setup) dashboard. Test the endpoint once from a desktop terminal (`curl -x socks5h://user:pass@host:port https://api.ipify.org`) so you know the server is reachable before configuring the phone.

1. Open **SocksDroid**. Make sure the top-right connection switch is **Off** while editing fields; changes made while the tunnel is live do not apply until a reconnect.
2. Tap **Profile** at the top if you want to create and name separate profiles (for example `US-ISP-MobileQA`) instead of overwriting `Default`.
3. Tap **Server IP** and enter the SOCKS5 server IP or hostname (omit `socks5://` and any port suffix).
4. Tap **Server Port** and enter the numeric SOCKS5 port (such as `1080` or your assigned provider port).
5. Scroll to authentication:
   - For credentialed endpoints, enable **Username & Password Authentication**, then fill in **Username** and **Password** (RFC 1929).
   - For IP-allowlisted endpoints, leave authentication unchecked and make sure your phone's current Wi-Fi or cellular public IP is allowlisted first.
6. Flip the top-right switch **On** and tap **OK** on Android's system VPN connection prompt. A key or VPN badge appears in the Android status bar once the local `tun2socks` interface is up.

## Route only specific apps (Per-App Proxy)

Routing the entire phone through a proxy sends OS background sync, push notifications, and unrelated apps over your test endpoint. SocksDroid filters traffic by Android **package identifier** (for example `com.android.chrome`), not by display label.

1. Turn the SocksDroid switch **Off**.
2. Scroll to **Advanced** and enable **Per-app Proxy**.
3. Choose the filtering direction carefully:
   - **Include list (Bypass Mode unchecked):** *only* the package names you enter in **App List** use the SOCKS5 proxy; every other app connects directly. This is the safest choice for single-app QA.
   - **Exclude list (Bypass Mode checked):** every app uses the proxy *except* the package names in **App List**.
4. Tap **App List** and enter one package name per line, for example:
   ```text
   com.android.chrome
   org.mozilla.firefox
   ```
   If you have `adb` connected, list exact package IDs on your device with:
   ```bash
   adb shell pm list packages -3 | sort
   ```
5. Tap **OK** and toggle SocksDroid **On** again.

## DNS, IPv6, and UDP forwarding settings

Under **Advanced**, three protocol controls affect leaks and real-time media:

- **DNS Server and DNS Port:** SocksDroid defaults to `8.8.8.8` and forwards DNS queries so local carrier resolvers do not answer for proxied apps. Keep **IPV6** disabled unless your SOCKS5 server explicitly routes IPv6; enabling IPv6 against an IPv4-only SOCKS5 server can stall dual-stack connections or force fallback delays.
- **UDP Forwarding:** SOCKS5 supports UDP via the `UDP ASSOCIATE` command, and SocksDroid exposes a **UDP Forwarding** checkbox alongside a UDP gateway field where applicable. Enable it only if your SOCKS5 provider supports UDP relay. When your proxy supports TCP only, leave UDP Forwarding off (or note that WebRTC calls, QUIC/HTTP3, and UDP games will fail or fall back to TCP).
- **Android Private DNS interaction:** Android 9+ includes a system-wide **Private DNS** (DNS over TLS) setting under **Settings > Network & internet > Private DNS**. Set Private DNS to **Off** or **Automatic** while testing regional geo-DNS through SocksDroid so Android does not send encrypted queries to an unrelated global resolver.

## Verify the tunnel on Wi-Fi and cellular

1. Open an app included in your routing scope (such as Chrome) and load `https://api.ipify.org`. Confirm the address matches your ProxyJam SOCKS5 endpoint.
2. Switch Wi-Fi off so the phone moves to cellular data, wait five seconds, and reload `https://api.ipify.org`. Because SocksDroid runs as an Android `VpnService`, it stays active across Wi-Fi and mobile data (remember to update IP allowlists if you do not use username/password auth).
3. If you configured **Per-app Proxy**, open an excluded browser and load `https://api.ipify.org` to verify that non-listed apps still show your carrier IP.

## Common issues and fixes

- **Toggle turns on, status bar shows VPN key, zero pages load.** Either you entered an HTTP proxy port into SocksDroid, credentials have a typo, or **Username & Password Authentication** was left unchecked on an authenticated port. SocksDroid establishes the local Android TUN interface immediately, so the VPN icon only proves local capture, not a successful upstream SOCKS5 handshake.
- **Another VPN disconnects when SocksDroid starts.** Android permits only one active `VpnService` per Android user profile. You cannot stack SocksDroid on top of WireGuard or an enterprise VPN inside the same Android profile (though Android's **Work Profile** maintains a separate VPN slot).
- **Tunnel drops in the background after 15 minutes.** Aggressive OEM battery savers on Samsung, Xiaomi, or Oppo devices can kill background `VpnService` processes. Set SocksDroid's battery usage to **Unrestricted** and enable **Always-on VPN** under Android **Settings > Network & internet > VPN > SocksDroid** when running long QA sessions.
