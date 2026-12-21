---
title: "Viber Proxy Setup for Phone and Desktop"
description: "Configure Viber's built-in proxy setting with SOCKS5 or supported tunnel types on Android, iOS, and desktop, then verify calls and messages."
section: "messaging-apps"
slug: "proxy-setup/messaging-apps/viber-built-in-proxy-setup"
primary_keyword: "viber proxy"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://help.viber.com/hc/en-us/articles/20963313823773-Set-up-a-proxy-server"
  - "https://help.viber.com/hc/en-us/articles/9085121209117-Manage-your-desktop-settings"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=viber-built-in-proxy-setup"
related:
  - "telegram-mtproto-socks5-proxy"
  - "whatsapp-in-app-proxy-setup"
  - "android-wifi-proxy-setup"
---

Viber (Rakuten Viber) has a dedicated proxy screen inside the app on both mobile and desktop. Unlike configuring a proxy at the operating system level, this setting applies only to Viber's own connection and can stay active even when the phone moves between Wi-Fi and cellular data. The supported proxy types are broader than a typical HTTP form: Viber lists SOCKS5 along with several tunneling options such as ShadowSocks, GoQuiet, Cloak, SSH, and SSH with ShadowSocks.

For most users, SOCKS5 is the practical choice because it is a standard protocol and many proxy providers offer it. The rest of this guide focuses on where the settings live, what to enter, and how to tell whether Viber is actually connected through the proxy.

## Mobile setup

The exact labels depend on the Viber version and platform, but Viber's official steps are:

1. Open Viber on your phone.
2. Tap **More**, then **Settings**.
3. Open **General**.
4. Tap **Use proxy server**.
5. Turn the **Use proxy server** toggle on.
6. Select the proxy type. For a standard endpoint, choose **SOCKS5**.
7. For SOCKS5, fill in the **IP address** (or hostname), **port**, **username**, and **password**.
8. Go back to save the configuration.
9. Fully close and restart Viber so the new connection parameters are used.

If you select one of the other tunnel types, Viber asks for fields specific to it. For example, ShadowSocks requires an encryption method, while SSH asks for server address, port, username, and password. Only use those options if you already run the matching server; a standard provider endpoint will not work with an SSH or Cloak profile.

## Desktop setup

The desktop application exposes the same proxy types under a different menu:

1. Open Viber on your computer.
2. Click your profile picture in the top-left corner, then **Settings**.
3. Open **Privacy & Security**.
4. Find **Use proxy server** and click **Manage**.
5. Select the proxy type, for example **SOCKS5**.
6. Enter the host, port, username, and password supplied by your provider.
7. Click **Accept**.
8. Restart Viber completely, including the system tray icon, so the connection is recreated.

On some versions the proxy status appears below the toggle after you apply it. A green or connected indicator is useful, but test an actual message and call before assuming the path works end to end.

## Credentials and provider choice

Viber's SOCKS5 form expects an IP address or hostname, a port, and a username and password. If your proxy endpoint uses IP allowlisting instead of credentials, check whether Viber accepts a blank username and password or whether you need to configure the endpoint for username authentication. A static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=viber-built-in-proxy-setup) is a good fit when you need a stable exit address for a long-lived session; copy the host, port, and credentials exactly from your dashboard.

If your ProxyJam configuration uses a protocol other than SOCKS5, check the dashboard or provider documentation before filling in Viber. Do not assume an HTTP-only endpoint will work in the SOCKS5 fields, because Viber does not offer a plain HTTP proxy option in this menu.

## What Viber sends through the proxy

When the setting is enabled, Viber routes its own traffic through the configured proxy, including messaging and call signaling. That covers chat, presence, and account connection. Other apps on the phone are unaffected, and a browser on the same device continues to use Wi-Fi or cellular directly. Viber's end-to-end encryption protects message content; the proxy operator can see your device IP, the Viber servers you reach, and connection timing, but not the text of chats.

Because voice and video calls are sensitive to latency and packet loss, a distant or overloaded proxy can make calls choppy even when messages arrive instantly. If calls are the main reason for the setup, test call quality during your usual working hours and keep the endpoint geographically sensible.

## Verify the connection

Viber does not display your public IP inside the app, so verification is a process of observation:

1. With the proxy off, send a message and make a short test call to confirm the account works on the current network.
2. Enable the proxy and restart Viber as described above.
3. Send a message to a trusted contact and confirm delivery. Attempt a short call.
4. Check your provider's dashboard or connection log for sessions from the proxy port. A session from Viber's servers through the proxy confirms the path.
5. If you control the proxy server, watch its log while restarting Viber. You should see connections open to Viber destinations immediately after launch.

If Viber reconnects with no errors and messages sync, the proxy is likely active. To be certain, try a deliberately incorrect port: Viber should fail to connect. Restore the correct value afterward.

## Troubleshooting

**Viber stays offline after enabling the proxy.** Confirm the host and port, check that the proxy is reachable from the current network, and verify the username and password. Restart the app fully rather than just returning to the chat list.

**Messages work but calls fail.** Some networks block the UDP ports Viber uses for calls regardless of the proxy, or the proxy is too slow. Check with a different network and a closer endpoint.

**Authentication failures in the proxy log.** The SOCKS5 server rejected the credentials. Re-enter them carefully, watch for leading or trailing spaces pasted from a password manager, and confirm the endpoint is not locked to a different IP allowlist.

**Proxy worked yesterday and stopped today.** The endpoint address may have changed, or a rotating session may have been reassigned. Compare the current dashboard values with the app fields. A static endpoint avoids this class of failure.

**The proxy toggle is greyed out.** The device may be managed by an organization profile that restricts network configuration. Check with the administrator or test on a personal device.

## FAQ

**Does Viber support HTTP proxies?** The built-in menu in current versions lists SOCKS5 and tunnel types such as ShadowSocks, GoQuiet, Cloak, and SSH variants. For a standard proxy endpoint, use the SOCKS5 option.

**Does setting a proxy in Viber change my phone's IP for other apps?** No. It applies only to Viber. Configure the device Wi-Fi proxy or a system tunnel if other apps also need to route through the endpoint.

**Should I use a free public proxy?** No. Free proxies can be slow, unstable, and may log or alter traffic. Use a provider with clear terms and your own credentials.
