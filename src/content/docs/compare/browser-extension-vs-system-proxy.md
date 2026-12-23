---
title: "Browser Proxy Extension vs System Proxy Settings"
description: "A proxy extension routes one browser profile. A system proxy affects every app that reads OS settings. Compare scope, authentication and checks."
sources:
  - "https://developer.chrome.com/docs/extensions/reference/api/proxy"
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md"
  - "https://proxyjam.com/browser-extension/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=browser-extension-vs-system-proxy"
related:
  - "choosing-browser-proxy-extension"
  - "google-chrome-proxy-configuration"
  - "windows-system-proxy-setup"
---

Use a browser extension when only one browser profile should go through the proxy, or when you switch endpoints often. Use the system proxy when several applications must share one setting and they actually read it.

| | Browser extension | System proxy |
|---|---|---|
| Scope | The browser profile where it is installed | Apps that follow the OS setting |
| Switching | From the toolbar | In OS settings or a script |
| Domain rules | Depends on the extension | Bypass list or PAC file |
| Trust | The extension gets permission to control proxy settings | No third-party code in the browser |
| Command-line tools | Not affected | Many use their own flags or environment variables instead |

## When to pick which

- **Extension:** testing a site from another address while other apps stay direct. Read [how to choose a proxy extension](../../proxy-setup/browsers-extensions/choosing-browser-proxy-extension/) first, or see the [ProxyJam browser extension](https://proxyjam.com/browser-extension/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=browser-extension-vs-system-proxy).
- **System proxy:** a managed workstation or a tool set that reads OS settings. See [Windows](../../proxy-setup/desktop-mobile-setup/windows-system-proxy-setup/) or [macOS](../../proxy-setup/desktop-mobile-setup/macos-network-proxy-setup/).

## When both are set

A proxy extension overrides the system setting inside its own browser profile. Other applications keep following the operating system. If an administrator enforces a proxy through browser policy, the policy wins over the extension. This is a common reason for a browser and a desktop app on the same computer showing different exit addresses.

To see what is in effect:

- **Chrome:** open `chrome://net-internals/#proxy`, and check the extension's own popup.
- **macOS:** run `scutil --proxy` in Terminal to print the system proxy settings.
- **Windows:** open **Settings > Network & internet > Proxy**. `netsh winhttp show proxy` prints a separate WinHTTP setting that browsers do not use.

## Limits to know

In Chrome, an extension cannot add username and password authentication to SOCKS5. Use an HTTP endpoint or an IP allowlist, as described in the [Chrome guide](../../proxy-setup/browsers-extensions/google-chrome-proxy-configuration/). Neither method guarantees that all browser traffic, such as WebRTC, takes the proxy. [Check your exit IP](../../proxy-setup/proxy-routing-tunneling/find-ip-address-through-proxy/) after switching.
