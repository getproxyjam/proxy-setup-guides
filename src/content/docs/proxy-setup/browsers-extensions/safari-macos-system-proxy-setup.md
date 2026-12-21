---
title: "Safari Proxy Settings for Mac and iPhone"
description: "Configure Safari proxy settings through macOS network settings or iPhone Wi-Fi. Learn where PAC files apply and how to verify the route."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/safari-macos-system-proxy-setup"
primary_keyword: "safari proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://support.apple.com/guide/mac-help/change-proxy-settings-on-mac-mchlp2591/mac"
  - "https://support.apple.com/guide/mac-help/use-proxy-servers-mchlp1133/mac"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=safari-macos-system-proxy-setup"
related:
  - "opera-browser-proxy-configuration"
  - "switchyomega-zeroomega-browser-profiles"
  - "microsoft-edge-proxy-configuration"
  - "firefox-browser-proxy-configuration"
  - "choosing-browser-proxy-extension"
---

Safari does not have its own proxy configuration screen. On macOS it uses the proxy settings of the active network service, and on iOS and iPadOS it uses the HTTP proxy settings of the current Wi-Fi network. That makes Safari simple in one sense: there is only one place to configure a proxy. It also means the setting is shared with other apps that follow system networking.

This guide covers both macOS and iOS, including the practical limits of each platform, how to test the route, and how to diagnose the most common failures.

## Configure a proxy on macOS

Open System Settings and go to Network. Select the network service in use, such as Wi-Fi or Ethernet, then click Details. In the sidebar choose Proxies. You will see separate options for Web proxy (HTTP), Secure web proxy (HTTPS), SOCKS proxy, and automatic configuration.

For a manual setup, turn on Web proxy and enter the server address and port from your provider. If your provider expects the same endpoint for HTTPS destinations, also turn on Secure web proxy and enter the same host and port. If you need SOCKS, turn on SOCKS proxy and enter the host and port, choosing SOCKS5 where the interface asks for a version.

You can add bypass entries for local addresses and internal domains in the "Bypass proxy settings for these Hosts and Domains" field, for example `localhost`, `127.0.0.1`, and `*.local`. Click OK to apply, then OK again on the network pane. Safari generally picks up the change at once, but reloading a page or restarting Safari avoids stale connections.

A proxy that requires a username and password will trigger a system authentication dialog on the first request. macOS can store the credentials in the keychain if you choose to save them. For a static residential proxy endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=safari-macos-system-proxy-setup), use the host, port, and login details exactly as shown in the dashboard. If the provider authenticates by IP allowlist instead, leave the credential prompt to fail and check that your public IP is registered.

For automatic configuration, turn on Automatic proxy configuration and enter a PAC file URL, or use Automatic proxy discovery if your network runs a discovery service. Avoid enabling manual and automatic options simultaneously unless you are certain which one takes precedence; on macOS the manual settings and an enabled PAC can combine in ways that are hard to predict.

## Configure a proxy on iOS and iPadOS

Safari on iPhone and iPad uses the Wi-Fi network's proxy settings. Open Settings, tap Wi-Fi, tap the connected network's Info button, scroll to HTTP Proxy, and choose Manual. Enter the server and port.

Two limits matter on iOS. First, the Wi-Fi proxy is an HTTP proxy setting, not a SOCKS5 configuration screen. Second, it offers server and port fields without separate username and password fields. If the endpoint requires authentication, Safari may present a prompt, but support is inconsistent across iOS versions. For work that depends on authenticated per-user credentials, test on the specific device and iOS version before relying on it, or use a network profile or a provider that supports IP-allowlisted access on that network.

The setting changes only that Wi-Fi network. Cellular connections and other saved Wi-Fi networks have their own settings. To stop using the proxy, return to the HTTP Proxy section and select Off. Turning the setting on affects other apps that respect the system Wi-Fi proxy, not only Safari.

## Check settings from the macOS terminal

The command-line tool `networksetup` reads and writes the same configuration as System Settings. First list your services:

```bash
networksetup -listallnetworkservices
```

Then inspect the HTTP proxy state for a service:

```bash
networksetup -getwebproxy "Wi-Fi"
```

You can set an HTTP proxy for a service with:

```bash
networksetup -setwebproxy "Wi-Fi" proxy.example.com 8080
networksetup -setsecurewebproxy "Wi-Fi" proxy.example.com 8080
networksetup -setwebproxystate "Wi-Fi" on
```

For SOCKS5:

```bash
networksetup -setsocksfirewallproxy "Wi-Fi" proxy.example.com 1080
```

The `scutil --proxy` command prints the proxy configuration macOS is actually using, including whether automatic discovery or PAC is active. That is useful when the System Settings pane and a network utility disagree, or when a VPN or profile is overriding the visible controls.

To troubleshoot from the terminal, test the endpoint without Safari involved:

```bash
curl -x http://user:pass@host:8080 https://api.ipify.org
```

If curl succeeds, the proxy and credentials work and the problem lies in the application or system configuration. If curl fails, fix the endpoint first.

## Verify that Safari uses the proxy

Open Safari and visit `https://api.ipify.org` or `https://ipinfo.io/json`. The returned address should match the endpoint in your provider dashboard. Compare it with a direct check after turning the proxy off to make sure the two addresses differ.

If the address is unchanged:

- Check that the proxy toggle for the correct proxy type is on and that the host and port are saved.
- On macOS, confirm no PAC URL or auto-discovery setting is overriding the manual proxy.
- Check whether a VPN or a configuration profile installed by work is rewiring traffic. VPN clients often have their own proxy behavior.
- On iOS, ensure you are editing the currently connected Wi-Fi network and that cellular data is not being used. Mobile data does not use the Wi-Fi proxy.
- Look for the authentication prompt. If no prompt appears and pages time out, the endpoint may require credentials or an allowlist update.

A 407 response means the proxy rejected authentication. A timeout points to the host, port, firewall, or allowlist. A page that loads with an unexpected region can still be using the proxy, but the endpoint may be registered in a different location than you expect.

## What Safari extensions and private browsing do

Safari's extension platform does not offer a general proxy-switching API comparable to Chromium's proxy API. Content blockers, password managers, and other Safari extensions do not route network traffic in the way a proxy manager extension does. Plan proxy changes at the system level and expect them to apply across apps that honor system networking.

Private Browsing windows use the same network proxy settings as regular windows. They limit local history and cookies, but they do not create a separate route or hide your connection from the proxy operator. Similarly, iCloud Private Relay is a separate Apple service and is not something you configure with a third-party proxy endpoint.

Proxies change the network path, not your rights or obligations. Use them for legitimate regional testing, privacy on untrusted networks, and separating work and personal access, and respect website terms and local law.
