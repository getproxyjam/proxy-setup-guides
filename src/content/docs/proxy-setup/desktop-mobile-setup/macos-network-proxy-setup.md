---
title: "Mac Proxy Settings: System and Terminal"
description: "Configure HTTP, HTTPS, and SOCKS5 proxies on macOS, script network service changes with networksetup, and verify with scutil."
section: "desktop-mobile-setup"
slug: "proxy-setup/desktop-mobile-setup/macos-network-proxy-setup"
primary_keyword: "mac proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://support.apple.com/guide/mac-help/change-your-proxy-settings-on-mac-mchlp2591/mac"
  - "https://ss64.com/mac/networksetup.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=macos-network-proxy-setup"
related:
  - "linux-iptables-transparent-proxy"
  - "samsung-galaxy-wifi-proxy-setup"
  - "linux-desktop-proxy-setup"
  - "iphone-ipad-wifi-proxy-setup"
  - "windows-system-proxy-setup"
---

macOS stores proxy settings per network service, such as Wi-Fi and Ethernet, and supports HTTP, HTTPS, SOCKS5, FTP, and automatic PAC configuration. Apps built on Apple's system networking stack pick these settings up, while many command line tools and some third-party apps use environment variables or their own flags instead. That split is the main reason a proxy works in Safari but appears to be ignored in Terminal.

For a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=macos-network-proxy-setup), have the host, port, and credentials from your dashboard. The steps below work on current macOS releases; older versions use **System Preferences > Network > Advanced > Proxies** with the same fields.

## Configure through System Settings

1. Open **System Settings > Network**.
2. Select the active service, for example **Wi-Fi** or **Ethernet**, then click **Details**.
3. Open the **Proxies** tab.
4. Under **Configure Proxies**, choose **Manually** unless you have a PAC file URL and want **Automatic**.
5. Enable the proxy types you need:
   - **Web proxy (HTTP)** for plain HTTP requests.
   - **Secure web proxy (HTTPS)** for HTTPS requests sent to the proxy.
   - **SOCKS proxy** for a SOCKS5 endpoint.
6. For each enabled type, enter the **Server** and **Port**. For SOCKS, choose SOCKS5 if the interface offers a version selector.
7. Click **Authentication** if the endpoint requires a username and password. Choose **Password** or the credential type your provider documents, and enter the credentials. Leave authentication on **None** for IP-allowlisted endpoints.
8. In **Bypass proxy settings for these Hosts & Domains**, add entries such as `*.local, 169.254/16, localhost, 127.0.0.1`. Use commas or spaces as the field accepts; save your changes.
9. Click **OK** to apply. macOS may ask for your password to modify network settings.

Avoid enabling both a manual proxy and a PAC script at the same time. If a VPN or a corporate configuration profile is active, its settings may override or lock this panel.

## Script the same settings with networksetup

For repeatable lab setups, `networksetup` adjusts the same preferences from Terminal. List your services first:

```bash
networksetup -listallnetworkservices
```

Assume the service is `Wi-Fi`, the endpoint is `proxy.example.net:8080`. Set HTTP, HTTPS, and optionally SOCKS:

```bash
networksetup -setwebproxy "Wi-Fi" proxy.example.net 8080
networksetup -setsecurewebproxy "Wi-Fi" proxy.example.net 8080
networksetup -setsocksfirewallproxy "Wi-Fi" proxy.example.net 1080
```

Add authenticated proxy credentials separately:

```bash
networksetup -setwebproxystate "Wi-Fi" on
networksetup -setproxyauthentication "Wi-Fi" on
```

The `-setproxyauthentication` command and credential storage vary by macOS version, and some commands expect the password interactively. Check `man networksetup` on your machine before scripting. Set a bypass domain list with:

```bash
networksetup -setproxybypassdomains "Wi-Fi" "*.local" "169.254/16" "localhost" "127.0.0.1"
```

To inspect or reset everything:

```bash
networksetup -getwebproxy "Wi-Fi"
networksetup -getsecurewebproxy "Wi-Fi"
networksetup -getsocksfirewallproxy "Wi-Fi"
networksetup -setwebproxystate "Wi-Fi" off
networksetup -setsecurewebproxystate "Wi-Fi" off
networksetup -setsocksfirewallproxystate "Wi-Fi" off
```

## Check what macOS is actually using

`scutil --proxy` prints the effective system proxy dictionary:

```bash
scutil --proxy
```

Look for `HTTPEnable`, `HTTPProxy`, `HTTPPort`, `HTTPSEnable`, `SOCKSEnable`, and the corresponding bypass list. If the truthy flags are `0` while Settings shows a proxy, another network service or profile is taking precedence.

To test from the command line, remember that curl does not read the macOS system proxy settings:

```bash
curl -s https://api.ipify.org
curl -s -x http://proxy.example.net:8080 https://api.ipify.org
```

The first call goes direct unless `http_proxy` or `https_proxy` is set in your shell. The second should return the endpoint's exit address, matching the IP in your ProxyJam dashboard. For GUI apps, open Safari to `https://api.ipify.org` and compare.

## GUI apps versus developer tools

Most native macOS apps use `URLSession`, which honors system proxies, including the bypass list and authentication prompts. Developer tools behave differently:

- **curl and many CLI utilities** read environment variables only. Export `HTTPS_PROXY`, `HTTP_PROXY`, and `NO_PROXY` in your shell profile for persistent use.
- **Homebrew** often respects `HTTPS_PROXY`; Git reads `https.proxy` or `http.proxy` config keys.
- **Java applications** need `-Dhttps.proxyHost=...` and related properties unless configured otherwise.
- **Electron apps** vary. Some follow Chromium's system proxy lookup and others accept command line proxy flags.

Do not set both a system proxy and a shell proxy to different endpoints, or verification becomes confusing.

## Troubleshooting

**Safari works but curl shows the local IP.** Expected behavior. Add flags or environment variables for curl.

**Repeated authentication prompts.** Clear the saved proxy credential in **Keychain Access** (search for the proxy hostname), then re-enter it. Confirm the username does not include a domain prefix unless the provider requires one.

**Some sites fail after enabling HTTPS proxy.** The endpoint may not allow those ports or destinations. Try the SOCKS5 proxy if your provider offers one, and compare the error with a direct request.

**Proxy drops after switching networks.** Settings are attached to a service, not the machine. If you move from Wi-Fi to Ethernet or a different Wi-Fi network, check the service's Proxies tab or reapply the script to the new service.

## FAQ

**Can I use a different proxy for HTTP and HTTPS on macOS?** Yes. The Web and Secure Web proxy fields are independent, though most providers expect the same host and port for both.

**Does the macOS proxy cover other devices?** No. It applies to apps on the Mac. To share it with a phone or console, configure those devices separately or run a gateway setup.

**Is SOCKS5 supported in the GUI?** Yes, the SOCKS proxy option is part of the Proxies pane and has a version selector in current macOS versions. Verify that your provider's endpoint speaks SOCKS5 before enabling it.
