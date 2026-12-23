---
title: "Opera Proxy Settings: HTTP and SOCKS5"
description: "Learn how to route Opera through your own proxy using system settings, launch flags, or extensions, and how the built-in VPN differs from a standard proxy."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/opera-browser-proxy-configuration"
primary_keyword: "opera proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://help.opera.com/en/"
  - "https://chromium.googlesource.com/chromium/src/+/main/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=opera-browser-proxy-configuration"
related:
  - "microsoft-edge-proxy-configuration"
  - "safari-macos-system-proxy-setup"
  - "assign-proxy-to-browser-profiles"
  - "vivaldi-browser-proxy-configuration"
  - "brave-browser-proxy-configuration"
  - "choosing-browser-proxy-extension"
---

To use your own proxy in Opera, set it in the operating system proxy settings, start Opera with `--proxy-server`, or add it to a proxy extension. Opera's built-in VPN cannot take a custom host and port, so turn it off while testing.

Opera is a Chromium-based browser with an extra network feature that confuses many setup guides: the built-in Opera VPN. The VPN is a browser-level privacy feature that sends traffic through Opera's own servers. It is not the same thing as configuring an HTTP, HTTPS, or SOCKS5 proxy that you obtained from a provider. If you need your own endpoint, such as a static residential address or a proxy tied to a specific region, you cannot enter it into Opera's VPN toggle. You need one of the standard Chromium methods described below.

This guide focuses on getting Opera and Opera GX onto a proxy you control. Opera's engine is Chromium, so the same system, flag, and extension concepts apply.

## Why the Opera VPN is not your proxy

The built-in VPN is convenient for casual browsing, but it is managed by Opera and offers only the choices Opera exposes. It does not accept a custom host and port, does not support your proxy credentials, and does not let you use a specific IP from a provider dashboard. It is also limited to the browser rather than the operating system, and some Opera features and websites may treat it differently from a regular proxy.

You can keep the VPN available for general browsing, but turn it off (**Settings > VPN > Enable VPN**) when you are testing or relying on your own proxy. Running both at once can make it unclear which route a request used, and some configurations conflict or stack in ways that are hard to diagnose.

## Method 1: follow the operating system proxy

Opera uses the system proxy by default. On Windows, open Settings, Network and Internet, Proxy, and use Manual proxy setup. On macOS, open System Settings, Network, open the active connection's details, and go to Proxies. On Linux, configure the desktop environment's proxy panel or launch Opera with environment variables such as `http_proxy` and `https_proxy`.

Opera also provides a direct shortcut to the relevant panel. Open `opera://settings/system` and click **Open your computer's proxy settings**. That button does not create an Opera-specific proxy; it opens the operating system dialog, which is a useful reminder that the setting is shared. Other apps on the machine will follow the same proxy if they respect system settings.

![Opera Settings, System page on Linux with the Open your computer's proxy settings row](../../../../assets/screenshots/desktop-opera-settings-system.png)

If the proxy requires a username and password, the operating system dialog may not offer fields for credentials. On Windows, Opera typically shows an authentication prompt when the proxy first requests it. Whether the credentials are remembered depends on the platform and the proxy challenge type. For endpoints with credentials, test the first page load carefully and be ready to re-enter them after restarting.

## Method 2: start Opera with a proxy flag

Chromium's `--proxy-server` switch gives you a browser-only route without changing system settings. Close every Opera window first, including background processes where applicable.

Windows:

```powershell
"C:\Users\you\AppData\Local\Programs\Opera\opera.exe" --proxy-server="http://proxy.example.com:8080"
```

macOS:

```bash
open -a Opera --args --proxy-server="http://proxy.example.com:8080"
```

Linux:

```bash
opera --proxy-server="socks5://proxy.example.com:1080"
```

Match the scheme to the proxy listener: `http://` for a standard HTTP proxy, `https://` if the provider offers TLS to the proxy itself, and `socks5://` for SOCKS5. Opera cannot send a username and password to a SOCKS5 proxy: a SOCKS5 endpoint that requires them fails with `ERR_SOCKS_CONNECTION_FAILED`. Use the HTTP listener, or SOCKS5 with IP allowlisting. Add bypass entries with `--proxy-bypass-list="localhost;127.0.0.1;*.internal"` when local resources should go direct.

The flag does not accept credentials the way a command-line tool does. When the proxy challenges a request, Opera shows a **Please Sign In** dialog. A wrong password brings the empty dialog back without an error message. If you want a persistent browser-only setup with authentication, put the flag in a dedicated shortcut or launcher script and keep in mind that you may still need to authenticate each session. Do not store a password in the shortcut path in plain text.

![Opera Please Sign In dialog for the proxy http://203.0.113.10:8080 with user name proxy_user and a masked password](../../../../assets/screenshots/desktop-opera-proxy-login.png)

## Method 3: use a proxy extension

Extensions are the most flexible option for multiple endpoints. Install SwitchyOmega or the maintained ZeroOmega fork from the Chrome Web Store. Opera accepts Chromium extensions, though some stores and versions may request an extra confirmation when installing.

Create a Proxy Profile with the scheme, server and port, add credentials through the lock button, and click **Apply changes**. Then select that profile from the toolbar menu; Direct and System Proxy are listed there too. If you use a static residential proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=opera-browser-proxy-configuration), for example, you can keep one profile for that endpoint and a second for testing, without touching the computer's network settings.

Extensions can also use PAC files and hostname rules. That is handy when only a subset of sites should go through the endpoint. Remember that an extension only controls requests inside the browser profile, and its permissions allow it to observe or modify network requests. Install only extensions whose publisher you trust and review the permissions.

## Confirm the proxy is working

Open a fresh tab and visit `https://api.ipify.org` or `https://ipinfo.io/json`. The returned address should match the proxy endpoint listed by your provider, not your regular connection address. Also confirm that Opera's VPN is off, otherwise your test may show an Opera VPN address instead of your proxy's address.

Tested on 2026-12-23: Opera 142.0.6098.63 on Linux, against a local authenticated test proxy. The test covered the launch flag, environment variables, the sign-in dialog and the settings pages, not extensions, the VPN connection, Opera GX, Windows or macOS.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| The IP page shows an address that is neither yours nor the proxy's | Opera's built-in VPN is on | Turn the VPN off and reload |
| `ERR_SOCKS_CONNECTION_FAILED` | The SOCKS5 endpoint requires a login, which Opera cannot send | Use the HTTP listener, or allowlist your IP |
| Launch flag has no effect | Opera is still running, possibly in the background | Quit completely and relaunch |

If none of these applies, test the same endpoint with `curl -x http://user:pass@host:port https://api.ipify.org`. A failure there points to the endpoint rather than the browser.

## Opera GX and profiles

Opera GX uses the same Chromium networking stack, so the methods above apply. GX adds gaming-oriented features and interface controls, but it does not have a separate proxy dialog for custom endpoints. The built-in VPN toggle may look different, but the distinction remains: Opera's VPN is separate from your own proxy.

Opera profiles share the browser process and its proxy settings. A separate profile does not create a separate network route unless an extension applies different rules per profile or you launch a separate process with its own flag. Private windows use the browser's current proxy configuration, so they do not isolate the network path from the proxy operator.

Use a proxy for legitimate access, testing, and privacy between your browser and the network, and respect site terms, rate limits, and applicable rules in your region.
