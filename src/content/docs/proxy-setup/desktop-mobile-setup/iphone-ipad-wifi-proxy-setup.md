---
title: "How to Configure an HTTP Proxy on iPhone and iPad"
description: "Set an HTTP proxy for Wi-Fi on iPhone or iPad. Learn how authentication works and verify which apps use the connection."
section: "desktop-mobile-setup"
slug: "proxy-setup/desktop-mobile-setup/iphone-ipad-wifi-proxy-setup"
primary_keyword: "ios proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://support.apple.com/guide/iphone/use-a-proxy-iphf3b1c1c0b/ios"
  - "https://developer.apple.com/documentation/cfnetwork"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=iphone-ipad-wifi-proxy-setup"
related:
  - "android-wifi-proxy-setup"
  - "samsung-galaxy-wifi-proxy-setup"
  - "linux-desktop-proxy-setup"
  - "macos-network-proxy-setup"
---

Go to **Settings > Wi-Fi**, tap the information icon next to your network, choose **Configure Proxy > Manual**, enter the server and port, add credentials under **Authentication** if needed, and save. The setting applies to that Wi-Fi network only, not to cellular data.

iOS and iPadOS keep proxy configuration inside each Wi-Fi network. There is no switch that applies a proxy to cellular data, and there is no SOCKS5 field in the standard interface. The built-in form is designed for HTTP and HTTPS proxies, with optional authentication and a bypass list. This matters when your proxy provider expects credentials or a specific protocol, so it is worth checking your endpoint details before changing anything.

For a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=iphone-ipad-wifi-proxy-setup), the host, port, and login come from your dashboard. Have them ready, then follow the steps below.

## Add a manual proxy to a Wi-Fi network

1. Open **Settings** and tap **Wi-Fi**.
2. Tap the blue information icon next to the network you are currently connected to.
3. Scroll down to **Configure Proxy** and tap it.
4. Choose **Manual**.
5. Enter the **Server** hostname or IP address and the **Port**.
6. If the endpoint requires credentials, turn on **Authentication** and enter the username and password. Leave it off for IP-allowlisted endpoints.
7. In **Ignore Proxy For**, add hosts that should connect directly, separated by commas. Common entries are `localhost`, `127.0.0.1`, and `.local`.
8. Tap **Save** at the top right, then confirm the network reconnects.

To remove the proxy later, return to the same screen, choose **Off**, and save. You can also use the **Automatic** option, which asks for a PAC file URL. Automatic configuration is useful in managed environments where an administrator publishes a routing script, but it makes troubleshooting harder because the proxy host can change with the script content.

## What the setting affects

Apple's networking frameworks read the system proxy settings for the active Wi-Fi interface. Safari, many native apps built with URLSession, and other well-behaved clients therefore use the proxy. Apps that manage their own connections, use low-level sockets, or ship an in-app proxy toggle may ignore it. If a single app keeps showing your local IP, check its own settings before blaming the endpoint.

Key limitations to plan around:

- **Cellular data has no proxy option.** When the iPhone leaves Wi-Fi, traffic goes directly over the carrier network.
- **Personal hotspots do not pass the proxy on.** Devices connected to your iPhone hotspot use their own settings.
- **VPN and proxy can conflict.** If a VPN profile is active, it may capture or override traffic. Disconnect the VPN while testing the proxy.
- **Only one proxy form is available per Wi-Fi network.** You cannot define separate HTTP and HTTPS hosts in the UI.

## Verify the route

Turn the proxy off first and open `https://api.ipify.org` in Safari. Note your normal public address. Now enable the manual proxy, reload the page, and compare. The address should match the exit IP assigned to your ProxyJam endpoint. You can cross-check in the provider dashboard if it displays the active IP or session details.

If authentication is enabled, iOS prompts for the password the first time a connection needs it. If you mistype it, the prompt can return repeatedly, or pages may stall. Go back into the proxy screen and re-enter the credentials carefully. Password managers can paste the value, but watch for trailing spaces.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Safari still shows your own address | The proxy was saved on a different Wi-Fi network | Open the network you are joined to and check **Configure Proxy** |
| Password prompt keeps returning | Wrong credentials, a trailing space, or an endpoint that expects IP allowlisting | Retype both fields and compare with a desktop client |
| Pages time out | Wrong port, or a SOCKS5 port in an HTTP-only form | Use the HTTP port |
| **Configure Proxy** is greyed out or locked | A configuration profile manages the network | Ask the administrator or test on a personal device |
| Proxy seems ignored while a VPN is on | The VPN captures or overrides the traffic | Disconnect it while testing |
| Only some sites fail | A PAC file or **Ignore Proxy For** entry, or the site rejects the exit address | Clear the bypass list and compare another site |

## Managed devices and configuration profiles

On company or school devices, the proxy may be locked by a configuration profile. You will see the fields greyed out, and manual changes will be disabled. Administrators can push a Wi-Fi payload containing the proxy host, port, and PAC URL. If you need a different proxy for testing, use a personal device or ask the administrator to update the profile. Installing an unsigned profile to override network settings is not recommended and may be blocked by iOS.

## SOCKS5 and per-app alternatives

Because the native iOS form does not support SOCKS5, choose one of these paths:

1. Ask your provider for an HTTP or HTTPS endpoint.
2. Use an app from the App Store that creates a local VPN or packet tunnel and can forward traffic to a SOCKS5 server. Review its privacy policy before sending credentials to it.
3. Configure SOCKS5 on a desktop or router that all your devices share.

For testing geo-specific behavior, remember that changing the exit IP does not change the device language, locale, or GPS location. Apps that rely on location services or device region will still report what iOS reports.

## FAQ

**Where are iOS proxy settings stored?** Per Wi-Fi network, inside the network's details screen. There is no global proxy switch for the whole device.

**Does the proxy encrypt my traffic?** No. An HTTP proxy forwards requests; HTTPS remains encrypted between the phone and the destination when certificate validation succeeds. The proxy sees the destination hostname and connection metadata, not the TLS payload.

**Can I use a proxy with a personal hotspot?** The phone acting as a hotspot does not advertise its Wi-Fi proxy to clients. Configure the proxy on each client device instead.

**Why does an app still show my real IP?** That app is likely ignoring the system proxy or using its own networking stack. Check its settings or use a proxy method that operates below the app layer.
