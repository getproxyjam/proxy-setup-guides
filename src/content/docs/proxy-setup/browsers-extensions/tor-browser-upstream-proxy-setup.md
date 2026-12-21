---
title: "Tor Browser Proxy Setup Before Entry Guards"
description: "Configure an HTTP, HTTPS, or SOCKS5 upstream proxy in Tor Browser Connection Settings, understand what the entry guard and exit relay see, and fix errors."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/tor-browser-upstream-proxy-setup"
primary_keyword: "tor browser proxy"
search_intent: "informational"
last_reviewed: "2026-12-18"
sources:
  - "https://support.torproject.org/tor-browser/getting-started/first-launch/"
  - "https://support.torproject.org/tor-browser/encountering-issues/editing-torrc/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=tor-browser-upstream-proxy-setup"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=tor-browser-upstream-proxy-setup"
related:
  - "firefox-browser-proxy-configuration"
  - "socks5-proxy-configuration-fields"
  - "proxychains-linux-chain-configuration"
---

Tor Browser includes a built-in proxy setting, yet it sits in a different place in the network path than a proxy in Firefox or Chrome. When you configure a proxy inside Tor Browser's **Connection** settings, you are telling the bundled Tor client to connect to the Tor network *through* that proxy first:

`Your device -> Configured proxy -> Tor entry guard -> Middle relay -> Tor exit relay -> Website`

Because the proxy sits in front of the Tor entry guard, the destination website still sees the **Tor exit relay IP**, never the IP address of your proxy. If your goal is for a website to see a clean static residential (ISP) IP from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=tor-browser-upstream-proxy-setup), configure that proxy in Firefox or Chrome instead of Tor Browser. Use Tor Browser's proxy dialog when your local LAN requires an explicit HTTP or [SOCKS5 proxy](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=tor-browser-upstream-proxy-setup) to reach external ports, or when you want the Tor entry guard to see your proxy endpoint's IP instead of your local network address.

## Configure the proxy in Tor Browser

You can enter proxy details either on the initial launch screen (before clicking **Connect**) or at any time from preferences:

1. Launch Tor Browser. On the welcome tab, click **Configure Connection** (or open **Settings > Connection** from the top-right menu).
2. Scroll down to the **Advanced** section at the bottom of the Connection page.
3. Click **Settings...** next to **Configure how Tor Browser connects to the Internet**.
4. Tick **I use a proxy to connect to the Internet**.
5. Choose the **Proxy Type** that matches your server:
   - **SOCKS 5:** supports optional **Username** and **Password** fields and carries TCP connections cleanly to Tor relays.
   - **SOCKS 4:** legacy TCP proxy without username/password authentication.
   - **HTTP / HTTPS:** uses an HTTP `CONNECT`-capable proxy to establish TLS tunnels to Tor directory authorities and guard relays. Fill in **Username** and **Password** if required.
6. Enter the **Address** (hostname or IP literal, without `http://` or `socks5://`) and **Port**.
7. Click **OK**, return to the Connection tab, and click **Connect** if Tor has not connected yet.

Watch the bootstrap progress bar. A working setup advances through `Connecting to a relay`, `Handshaking with a relay`, and `Loading network status` until it reaches 100%.

## What not to touch: internal SOCKS listener and torrc

Tor Browser is built on Firefox ESR, and under the hood Firefox talks to a local `tor` daemon over a local loopback SOCKS port (`127.0.0.1:9150` by default). Two edits break this architecture:

- **Do not overwrite Firefox `network.proxy.*` keys in `about:config`.** Pointing those keys straight at an external proxy bypasses the local `tor` daemon completely, stripping Tor circuit routing while keeping Tor Browser's shared fingerprint.
- **Avoid manual `torrc` edits when the UI covers the setting.** Tor Browser stores its daemon config in `Browser/TorBrowser/Data/Tor/torrc` on Windows and Linux, and `~/Library/Application Support/TorBrowser-Data/Tor/torrc` on macOS. The Connection UI already manages `HTTPSProxy`, `HTTPSProxyAuthenticator`, `Socks5Proxy`, `Socks5ProxyUsername`, and `Socks5ProxyPassword` safely; editing `torrc` while Tor Browser is open causes changes to be overwritten or ignored by launcher flags.

## What each hop can observe

Understanding metadata visibility helps you decide whether an upstream proxy adds value or only adds latency:

- **Your local network / ISP:** sees an encrypted TLS or proxy connection to your configured proxy server's IP and port, rather than direct connections to public Tor guard relay IPs.
- **Your proxy provider:** sees your real source IP and sees that you are opening TCP connections to Tor guard relay IPs and ports (typically `443` or `9001`). It cannot read the contents of your Tor traffic, which are wrapped in three layers of Tor encryption.
- **The Tor entry guard:** sees the proxy server's exit IP instead of your local IP.
- **The target website:** sees only the Tor exit relay's IP address (or an onion circuit for `.onion` services). Websites that block public Tor exit lists will still block the request even when an ISP proxy sits before the guard.

## Verify that Tor uses your upstream proxy

Because an IP-check site inside Tor Browser always prints the Tor exit IP, verifying your upstream proxy takes two checks:

1. Visit `https://check.torproject.org/` inside Tor Browser. Confirm the page states that the browser is configured to use Tor.
2. Open **Settings > Connection > Advanced > View the Tor logs**. Look for bootstrap lines mentioning proxy connection handshakes (for example connecting to the guard through your configured proxy host and port) with zero fallback errors. If your proxy dashboard or self-hosted proxy logs active sessions, verify a live TCP session to port `443` or `9001` while loading a new circuit.

## Troubleshooting

- **"The proxy server is refusing connections" inside a tab.** In Tor Browser, this message usually refers to Tor Browser's *own* local `tor` process failing to start or crashing on `127.0.0.1:9150`, often because the upstream proxy rejected the bootstrap handshake. Open **Settings > Connection > View the Tor logs** to read the daemon error.
- **Bootstrap stalls at 5% or 10% (`conn_done` / `handshake`).** Your HTTP proxy may restrict `CONNECT` tunnels exclusively to port `443`, whereas Tor picked a guard relay listening on port `9001`. Test with a SOCKS5 endpoint or an HTTP proxy that permits `CONNECT` on standard relay ports, or combine with a Tor bridge listening on `443` if your local firewall restricts non-443 ports.
- **Authentication rejected in logs.** Re-enter the username and password in **Configure how Tor Browser connects to the Internet**, checking for stray spaces. For SOCKS5, RFC 1929 limits both username and password to 255 bytes each.
- **Need websites to see your residential proxy IP instead of a Tor exit.** Tor Browser is not designed to place a single static proxy *after* the Tor exit node from its UI. Use a dedicated profile in Firefox or Chrome for direct proxy tasks, and keep Tor Browser unmodified for onion routing. Ensure any network usage complies with local law and applicable service policies.
