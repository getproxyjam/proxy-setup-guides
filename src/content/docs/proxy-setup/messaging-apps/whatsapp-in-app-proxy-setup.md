---
title: "WhatsApp Proxy Setup for iOS and Android"
description: "Use WhatsApp's built-in proxy setting to connect through an HTTP proxy, understand what the proxy can see, and troubleshoot stalled connections."
section: "messaging-apps"
slug: "proxy-setup/messaging-apps/whatsapp-in-app-proxy-setup"
primary_keyword: "whatsapp proxy"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://faq.whatsapp.com/464672393375909/"
  - "https://faq.whatsapp.com/general/security-and-privacy/end-to-end-encryption/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=whatsapp-in-app-proxy-setup"
related:
  - "viber-built-in-proxy-setup"
  - "telegram-mtproto-socks5-proxy"
  - "android-wifi-proxy-setup"
---

WhatsApp includes its own proxy setting inside the mobile app. Unlike a device-wide Wi-Fi proxy, this option applies to WhatsApp's connection itself, including on cellular data, and does not change how other apps reach the internet. It is intended for situations where WhatsApp is reachable only through an intermediary, for example on a restricted network or while testing from a specific exit address.

The built-in form asks for a proxy host and port. It is not a Telegram-style SOCKS5 or MTProto proxy selector, and it should not be confused with a full tunnel. This guide covers where to find the setting, what traffic it affects, and how to verify it is working.

A static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=whatsapp-in-app-proxy-setup) can serve as the HTTP proxy if your dashboard lists the host, port, and any credentials. Read the authentication note below before you start, because the WhatsApp form has limited fields.

## Where to find the proxy setting

Menu labels vary slightly by app version and platform, but the current paths are:

**Android**

1. Open WhatsApp and tap the three-dot menu, then **Settings**.
2. Tap **Storage and data**.
3. Find **Proxy** and tap it.
4. Turn on **Use proxy**.
5. Enter the **Proxy host** and **Proxy port**.
6. If the form shows username and password fields, fill them in if your provider requires authentication. Save and restart WhatsApp if asked.

**iOS**

1. Open WhatsApp and go to **Settings**.
2. Tap **Storage and Data**.
3. Tap **Proxy**.
4. Turn on **Use proxy**.
5. Enter the host and port, plus credentials if the fields are available.
6. Return to the chat list and let the connection re-establish.

Some builds do not show the Proxy item at all. Availability can depend on app version, regional rollout, or device management. Update WhatsApp from the official store first, and avoid installing modified builds to unlock the option.

## What kind of proxy WhatsApp expects

WhatsApp's in-app option connects to an HTTP proxy by hostname and port. It is commonly used with a plain HTTP CONNECT capable proxy. Your endpoint must be reachable from the phone's current network and accept connections without an interactive browser login page.

Authentication handling differs between versions. If the app does not offer username and password fields, it cannot send proxy credentials, so you need an endpoint that allows your phone's public IP or a provider configuration that supports that setup. Check your ProxyJam dashboard for the authentication method assigned to the endpoint before troubleshooting credentials inside WhatsApp.

A SOCKS5-only endpoint will not work in this field. WhatsApp does not expose SOCKS5 or MTProto choices in this screen; those belong to other messaging apps.

## What the proxy can and cannot see

WhatsApp messages, calls, and media are protected with end-to-end encryption, so the proxy does not get plaintext message content. The proxy does see connection metadata: your device's IP address, the WhatsApp server addresses and ports you connect to, timing, and traffic volume. That metadata can still be sensitive. Use a proxy you trust, and avoid free public proxies that may log connections or inject responses.

Using a proxy does not change your phone number, your WhatsApp account region, or your visible profile. It also does not unlock features tied to the app store account. Also check WhatsApp's terms and local law before relying on a proxy to work around a network policy you do not control.

## Verify that WhatsApp uses the proxy

There is no public IP echo built into WhatsApp, so verification is indirect:

1. Turn the proxy off and confirm WhatsApp sends and receives messages normally on the current network.
2. Enable the proxy with an endpoint you know is online and allowed to accept connections.
3. Send a test message to a second device or a trusted contact and wait for the delivery check marks. A message that stays on the clock icon suggests the connection is not established.
4. Check your proxy provider's dashboard or logs for connections from the phone's public IP to the proxy port. The ProxyJam dashboard is the place to look if your plan shows active connections or IP details.

If you need a stronger check, temporarily use a proxy on a network you administer and watch its access log while you send a message. You should see a CONNECT request to a WhatsApp domain, but not the message contents.

## Troubleshooting

**WhatsApp shows "connecting" indefinitely.** The phone cannot reach the proxy host or port. Test the same endpoint from a computer on another network, confirm the port, and make sure your mobile carrier or Wi-Fi does not block outbound connections to that port.

**Connection works briefly, then drops.** The endpoint may have session limits, may be rotating addresses, or may require re-authentication. Check provider documentation for the endpoint and try a stable static endpoint for a persistent login.

**Messages send but calls fail.** Voice and video calls have stricter latency and UDP requirements. A busy or distant proxy can make calls unusable even when text messages work. Test a call after sending a text to separate signaling from media problems.

**The Proxy menu is missing.** Update the app, check that you are using the official build, and remove any work profile or MDM policy that hides advanced network settings. If it is still missing, fall back to a device-level proxy or VPN that covers WhatsApp traffic.

**Other apps cannot connect.** The in-app proxy only affects WhatsApp. If the whole phone lost connectivity, check the Wi-Fi or cellular settings separately.

## WhatsApp Web and desktop

WhatsApp Web runs inside a browser and follows the browser or system proxy, not the mobile app's in-app setting. WhatsApp desktop apps follow their platform's proxy behavior through Chromium or the installed framework, which may also read system proxy settings. To route desktop WhatsApp through an endpoint, configure the system proxy on Windows or macOS, or launch the app in a browser profile with its own proxy settings. The phone still needs an internet connection to mirror chats to the web client.

## When to use it

The built-in proxy is best for a single phone that needs WhatsApp to connect through a specific exit, or for testing how the app behaves from another region. If you need all apps on the device to use the same endpoint, configure Wi-Fi proxy settings on Android or use a device-level tunnel on iOS, where the native Wi-Fi form supports only HTTP proxies. For a stable session where contacts and servers see an unchanging address, use a static residential endpoint from ProxyJam and keep its credentials private.
