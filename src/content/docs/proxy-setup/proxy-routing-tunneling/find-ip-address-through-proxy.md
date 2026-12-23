---
title: "How to Find Your IP Address and Check a Proxy Exit"
description: "Find your public and local IP address, compare the direct and proxy exit with cURL or a browser, and check for IPv6, DNS and header leaks."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/find-ip-address-through-proxy"
primary_keyword: "how to find my ip address"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://curl.se/docs/manpage.html"
  - "https://www.ipify.org/"
  - "https://www.rfc-editor.org/rfc/rfc1918"
  - "https://www.rfc-editor.org/rfc/rfc9110"
  - "https://www.rfc-editor.org/rfc/rfc7239"
  - "https://man7.org/linux/man-pages/man8/ip-address.8.html"
  - "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig"
  - "https://www.tcpdump.org/manpages/tcpdump.1.html"
  - "https://proxyjam.com/what-is-my-ip/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=find-ip-address-through-proxy"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=find-ip-address-through-proxy"
related:
  - "curl-proxy-configuration"
  - "socks5-proxy-configuration-fields"
  - "prevent-webrtc-dns-leaks-browser-profiles"
---

To see your public IP address in a terminal, run `curl https://api.ipify.org`. To see the address a proxy gives you, run the same request with `-x` and your proxy URL. If the two results differ and the second matches your proxy's exit address, that request went through the proxy.

For a browser check without commands, open the ProxyJam [What Is My IP page](https://proxyjam.com/what-is-my-ip/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=find-ip-address-through-proxy) with the proxy off, then reload it with the proxy on. It shows the address, approximate location and provider that the site receives. This guide covers the rest: terminal checks, local addresses and leaks.

## Public address and local address

Your **public** address is what remote sites see. Your **local** address identifies your device inside your own network and is usually from a private range such as `192.168.0.0/16` (RFC 1918). A forward proxy changes the first, not the second.

To list local addresses:

```bash
ip -brief address            # Linux
ipconfig getifaddr en0       # macOS, en0 is often Wi-Fi
ipconfig                     # Windows
```

## Compare the direct and proxy exit

First take the direct address. `--noproxy '*'` makes cURL ignore proxy environment variables:

```bash
curl --noproxy '*' https://api.ipify.org
```

Then use the proxy. With only a username in `--proxy-user`, cURL asks for the password, which keeps it out of shell history:

```bash
curl -x http://proxy.example.com:8080 --proxy-user USERNAME https://api.ipify.org
curl -x socks5h://proxy.example.com:1080 --proxy-user USERNAME https://api.ipify.org
```

Replace the host, ports and username with yours. ProxyJam [static residential (ISP) proxies](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=find-ip-address-through-proxy) support HTTP and SOCKS5. In Windows PowerShell, type `curl.exe` so that you get cURL and not an alias.

## Read the result

| What you see | What it suggests |
|---|---|
| The proxy's exit address | This request used the proxy |
| Your direct address | The proxy was not applied, check bypass rules and settings |
| Error `407` | The HTTP proxy wants valid credentials |
| Timeout or connection refused | Wrong host, port or protocol, or a firewall |
| A third address | A VPN, another proxy setting or a different exit is involved |

One correct result proves only that this one request used the proxy. Test each application separately.

## Check for leaks

**IPv6.** `api64.ipify.org` answers over IPv4 or IPv6. Run it directly and through the proxy. If an application shows your direct IPv6 address while the proxy is on, some of its traffic goes around the proxy.

**DNS.** With `socks5://`, cURL resolves the hostname on your machine. With `socks5h://`, the proxy resolves it. To observe plain DNS queries on Linux or macOS, start a capture in one terminal and repeat the request in another:

```bash
sudo tcpdump -n -i any port 53
```

If the target hostname appears, something on your machine looked it up. The entry may be cached and encrypted DNS does not show on port 53, so an empty capture is not proof.

**WebRTC.** Terminal tests do not cover browser WebRTC. See [preventing WebRTC and DNS leaks](../../multi-profile-browsers/prevent-webrtc-dns-leaks-browser-profiles/).

**Forwarding headers.** A proxy that handles plain `http://` requests can add `Forwarded`, `X-Forwarded-For` or `Via`, and these can reveal your original address. Inside an HTTPS `CONNECT` tunnel the proxy relays encrypted bytes and cannot add headers to your request. To test plain HTTP, send a request to a server you control and read the headers it receives.

## If the address does not change

1. Confirm the protocol matches the port: HTTP and SOCKS5 ports are often different.
2. Look for `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY` and `NO_PROXY` in your environment.
3. Check the application's own proxy settings. Many ignore the system proxy.
4. Restart the application so it opens new connections.

See the [cURL proxy guide](../../scraping-data-extraction/curl-proxy-configuration/) for more options. An exit address check does not tell you how sites rate that address, and it is not a guarantee of anonymity.
