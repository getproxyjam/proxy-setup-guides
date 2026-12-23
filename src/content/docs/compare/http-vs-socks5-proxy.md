---
title: "HTTP vs SOCKS5 Proxy: Differences and Tool Support"
description: "Compare HTTP and SOCKS5 proxies: protocol scope, UDP, authentication, DNS, and which tools in our setup guides accept each one."
sources:
  - "https://www.rfc-editor.org/rfc/rfc9110"
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://www.rfc-editor.org/rfc/rfc1929"
  - "https://curl.se/docs/manpage.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=http-vs-socks5-proxy"
related:
  - "http-vs-socks5-proxy-browser-profile"
  - "socks5-proxy-configuration-fields"
  - "curl-proxy-configuration"
---

Use HTTP when your software expects an HTTP proxy, which covers many system dialogs and package managers. Use SOCKS5 when your software supports it and you work with non-HTTP TCP clients or need UDP relay that your proxy permits. Neither protocol encrypts your traffic by itself.

| Property | HTTP proxy | SOCKS5 proxy |
|---|---|---|
| What it understands | HTTP requests, plus tunnels opened with `CONNECT` | Connection requests for any TCP protocol |
| UDP | No general UDP relay | Defined as `UDP ASSOCIATE`; server and client must both support it |
| Username and password | `Proxy-Authorization` header | RFC 1929 method |
| Target hostname | Sent to the proxy by name | Client chooses to send a name or an IP address |

In cURL, `socks5h://` sends the hostname to the proxy, while `socks5://` resolves it on your machine.

## Support by tool

Each row repeats what the linked guide states. Versions change, so check the guide and your release.

| Tool | HTTP | SOCKS5 | Note |
|---|---|---|---|
| [Chrome](../../proxy-setup/browsers-extensions/google-chrome-proxy-configuration/) | Yes | Yes, without username and password | Use HTTP or an IP allowlist if you need authentication |
| [FoxyProxy in Firefox](../../proxy-setup/browsers-extensions/foxyproxy-browser-extension-setup/) | Yes | Yes, including authentication | Enable Proxy DNS for SOCKS5 |
| [macOS network settings](../../proxy-setup/desktop-mobile-setup/macos-network-proxy-setup/) | Yes | Yes | Some command-line tools ignore these settings |
| [iPhone and iPad Wi-Fi](../../proxy-setup/desktop-mobile-setup/iphone-ipad-wifi-proxy-setup/) | Yes | No | Built-in form only |
| [Android Wi-Fi](../../proxy-setup/desktop-mobile-setup/android-wifi-proxy-setup/) | Yes | No | No username or password fields either |
| [SocksDroid](../../proxy-setup/proxy-routing-tunneling/socksdroid-android-socks5-setup/) | No | Yes | SOCKS5 only |
| [Viber](../../proxy-setup/messaging-apps/viber-built-in-proxy-setup/) | No plain HTTP option | Yes | Also lists other tunnel types |
| [WhatsApp](../../proxy-setup/messaging-apps/whatsapp-in-app-proxy-setup/) | No | No | The in-app field needs a TCP proxy that forwards to WhatsApp |
| [Postman](../../proxy-setup/scripting-workflow-automation/postman-proxy-configuration/) | Yes | Yes | Choose the type in the dropdown |
| [apt](../../proxy-setup/scripting-workflow-automation/apt-proxy-configuration/) | Yes | Yes, as `socks5h` | Set in an apt configuration file |
| [pip](../../proxy-setup/scripting-workflow-automation/pip-proxy-configuration/) | Yes | Unreliable | It failed in the guide's test; use the HTTP port |
| [GNU Wget 1.x](../../proxy-setup/scraping-data-extraction/wget-proxy-configuration/) | Yes | No | Needs a wrapper such as ProxyChains for SOCKS |
| [HTTPX](../../proxy-setup/scripting-workflow-automation/httpx-proxy-configuration/) | Yes | Yes, optional extra | Install `httpx[socks]` |
| [aiohttp](../../proxy-setup/scripting-workflow-automation/aiohttp-proxy-configuration/) | Yes | Through `aiohttp-socks` | Separate package and connector |
| [Go net/http](../../proxy-setup/scripting-workflow-automation/go-net-http-proxy-configuration/) | Yes | Yes | Built into the standard library |
| [ProxyChains-NG](../../proxy-setup/proxy-routing-tunneling/proxychains-linux-chain-configuration/) | Yes | Yes | TCP only |
| [mitmproxy upstream](../../proxy-setup/traffic-inspection-debugging/mitmproxy-upstream-proxy-setup/) | Yes | No | Its SOCKS5 mode listens locally |
| [Screaming Frog](../../proxy-setup/scraping-data-extraction/screaming-frog-seo-spider-proxy-setup/) | Yes | No | One proxy for the whole application |

## When to pick which

- **HTTP:** system proxy dialogs, package managers, authenticated Chrome sessions.
- **SOCKS5:** non-HTTP TCP clients, tools that only offer SOCKS, and UDP relay where both ends support it.

Match the protocol to the port your provider lists. ProxyJam [static residential (ISP) proxies](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=http-vs-socks5-proxy) support both HTTP and SOCKS5. For browser profiles specifically, see [HTTP vs SOCKS5 in a browser profile](../../proxy-setup/multi-profile-browsers/http-vs-socks5-proxy-browser-profile/).
