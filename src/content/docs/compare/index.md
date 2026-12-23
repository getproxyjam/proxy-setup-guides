---
title: "Proxy Types and Methods: Which One Fits Your Task"
description: "Pick a proxy protocol and a configuration method by task: browser only, one command, a whole device, or apps without proxy settings."
sources:
  - "https://www.rfc-editor.org/rfc/rfc9110"
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=compare"
related:
  - "choose-proxy-type-browser-profiles"
  - "socks5-proxy-configuration-fields"
  - "linux-desktop-proxy-setup"
---

Start with the narrowest method that covers your traffic. For one browser, use a browser extension or the browser's own settings. For one command, use the tool's proxy option. For applications without proxy settings, use a client that redirects or tunnels their connections. Then choose HTTP or SOCKS5 according to what that software accepts.

## Choose by task

| Task | Method | Guide |
|---|---|---|
| Route one Chrome profile | Browser extension | [Chrome proxy settings](../proxy-setup/browsers-extensions/google-chrome-proxy-configuration/) |
| Route Firefox only | Firefox connection settings | [Firefox proxy settings](../proxy-setup/browsers-extensions/firefox-browser-proxy-configuration/) |
| Route one request or script | Tool option or environment variable | [cURL](../proxy-setup/scraping-data-extraction/curl-proxy-configuration/), [Python](../proxy-setup/scraping-data-extraction/python-proxy-configuration-socks-http/) |
| Apps that follow the OS setting | System proxy | [Windows](../proxy-setup/desktop-mobile-setup/windows-system-proxy-setup/), [macOS](../proxy-setup/desktop-mobile-setup/macos-network-proxy-setup/), [Linux](../proxy-setup/desktop-mobile-setup/linux-desktop-proxy-setup/) |
| A dynamically linked Linux program with no proxy option | ProxyChains | [ProxyChains on Linux](../proxy-setup/proxy-routing-tunneling/proxychains-linux-chain-configuration/) |
| Desktop apps with per-application rules | Rule-based client | [Proxifier](../proxy-setup/proxy-routing-tunneling/proxifier-proxy-rules-dns-setup/), [ProxyCap](../proxy-setup/proxy-routing-tunneling/proxycap-proxy-rules-setup/) |
| Android apps that ignore Wi-Fi proxy settings | Local VPN client | [SocksDroid](../proxy-setup/proxy-routing-tunneling/socksdroid-android-socks5-setup/), [Super Proxy](../proxy-setup/proxy-routing-tunneling/super-proxy-android-app-setup/) |

A proxy changes the network exit for the traffic that actually goes through it. It does not clear cookies, change browser fingerprints, or make you anonymous. After any setup, [check your exit IP](../proxy-setup/proxy-routing-tunneling/find-ip-address-through-proxy/).

ProxyJam [static residential (ISP) proxies](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=compare) support HTTP and SOCKS5.

## Comparisons

- [HTTP vs SOCKS5 proxy](http-vs-socks5-proxy/)
- [SOCKS4 vs SOCKS5](socks4-vs-socks5/)
- [Forward proxy vs reverse proxy](forward-proxy-vs-reverse-proxy/)
- [ProxyChains vs tun2socks](proxychains-vs-tun2socks/)
- [Browser extension vs system proxy](browser-extension-vs-system-proxy/)
