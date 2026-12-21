---
title: "Charles Proxy Setup with an Upstream Proxy"
description: "Configure Charles Proxy's listener, chain it to an external HTTP or SOCKS5 proxy, enable SSL inspection, and verify the remote exit."
section: "traffic-inspection-debugging"
slug: "proxy-setup/traffic-inspection-debugging/charles-proxy-upstream-setup"
primary_keyword: "charles proxy setup"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.charlesproxy.com/documentation/configuration/proxy-settings/"
  - "https://www.charlesproxy.com/documentation/configuration/external-proxies/"
  - "https://www.charlesproxy.com/documentation/using-charles/ssl-certificates/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=charles-proxy-upstream-setup"
related:
  - "fiddler-classic-upstream-proxy"
  - "macos-network-proxy-setup"
  - "iphone-ipad-wifi-proxy-setup"
---

Charles Proxy is a desktop debugging proxy available for macOS, Windows, and Linux. It sits between a client and the destination, records requests, and lets you inspect or edit them. Its own listener is the local endpoint your browser or mobile device connects to. Separately, Charles can forward all outbound requests through an **external proxy**, which is where an upstream provider endpoint fits in.

This setup is useful when you need to see exactly what an app sends while the requests leave from a different address, for example a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=charles-proxy-upstream-setup). Have the upstream host, port, protocol, and credentials ready before starting.

## Step 1: Check Charles's local listener

Open Charles and go to **Proxy > Proxy Settings**. The HTTP proxy port is normally `8888`. For basic HTTP and HTTPS inspection, keep that port and leave SOCKS proxying off unless a client specifically needs it. If you want other devices on your network to connect to Charles, enable **Allow remote computers to connect** here or under **Proxy > Access Control Settings** and add only the device subnet you trust.

On macOS, Charles can also act as a system proxy on launch. On Windows it registers with WinINet when started. If you do not want the whole machine routed through Charles, turn system proxy mapping off in **Proxy > macOS Proxy** or the Windows equivalent, and configure just the test client.

## Step 2: Add the external proxy

1. Open **Proxy > External Proxy Settings**.
2. Enable **Use external proxy** or **Use HTTP proxy**, depending on your Charles version.
3. Under **Web Proxy**, enable **HTTP**, **HTTPS**, or both and enter the host and port. Most provider HTTP endpoints use the same host and port for both schemes.
4. Under **SOCKS Proxy**, if your endpoint is SOCKS5, enable the SOCKS proxy option, enter the host and port, and select SOCKS5. Some Charles versions offer a single external proxy mode, so choose the protocol matching the endpoint instead of filling both.
5. Enter the username and password under **Authentication** if your provider requires them. For an IP-allowlisted endpoint, leave credentials blank.
6. If your provider documents an excludes list, add local or internal domains you do not want sent upstream.
7. Click **OK** and restart capture if prompted.

Charles sends its own connections through this external proxy. Traffic still arrives at Charles from your client on the local listener, so you can inspect it, while the remote endpoint is the network exit.

## Step 3: Enable SSL proxying for the target hosts

Charles only shows decrypted HTTPS when it has generated a certificate the client trusts and the host is included in SSL proxying.

1. Open **Proxy > SSL Proxying Settings**.
2. Check **Enable SSL Proxying**.
3. Click **Add** and enter the host and port you are debugging, for example `api.example.com:443`. Use `*:443` only in a controlled test environment, since it decrypts everything and can break apps with certificate pinning.
4. Install and trust the Charles root certificate on the client:
   - **macOS:** **Help > SSL Proxying > Install Charles Root Certificate**, then set it to trusted in Keychain Access.
   - **Windows:** **Help > SSL Proxying > Install Charles Root Certificate** and complete the wizard.
   - **iOS or Android:** point the device's Wi-Fi proxy at your computer's IP on port `8888`, then open `chls.pro/ssl` in the device browser to download the certificate and install it. On recent Android versions you may need to place it as a user or system CA according to the device policy.

Only install the certificate on devices you control and remove it when the debugging session ends.

## Step 4: Verify the exit and watch the flow

Open `https://api.ipify.org` in the client while capture is running. You should see the request in Charles and the page should report the exit IP of the upstream endpoint, which should match the address in your ProxyJam dashboard. If the page loads but shows your local IP, Charles is either bypassing the external proxy for that host or the client is not sending traffic through Charles.

Useful places to look in Charles:

- **Notes/Overview tab** for a selected request shows request and response headers and timing.
- **Sequence view** helps see redirects and dependencies.
- **Repeat** and **Compose** (under the load icon or right-click) let you resend a request through the same path.
- **Focus** on a host to hide noise from unrelated domains.

If the client has its own proxy extension or VPN active, disable it, because two proxies on one client can conflict. Also remember that local services and apps that do not use the system proxy may bypass Charles entirely.

## Troubleshooting

**All requests hang or fail after enabling the external proxy.** The upstream host or port is unreachable, or credentials were rejected. Check with a direct request using curl from the same machine.

**Only CONNECT tunnels appear for HTTPS.** SSL proxying is not enabled for that host, or the client does not trust the Charles certificate. Check the SSL Proxying Settings host pattern.

**Some apps fail only during debugging.** Certificate pinning or mutual TLS rejects the Charles MITM certificate. Exclude those hosts from SSL proxying and inspect only the connection metadata.

**SOCKS5 endpoint connects but no traffic flows.** Confirm the endpoint speaks SOCKS5 and that the client protocol matches the field you filled in. An HTTP listener chained to a SOCKS5 upstream should work for HTTPS via CONNECT, but test with a single request first.

**Mobile device cannot connect.** Verify both devices are on the same network, the computer firewall permits inbound port `8888`, and Charles's access control list includes the device IP or subnet.

## Clean up

After testing, disable **Proxy > External Proxy Settings** or switch back to **Use system proxy**. Remove the client proxy configuration and uninstall the Charles root certificate from mobile devices and shared machines. Restore system proxy settings if Charles joined the system proxy list on launch. Leaving a debugging proxy active can cause confusing network failures later.

## FAQ

**Does Charles support an upstream SOCKS5 proxy?** Yes. Current versions provide an external SOCKS proxy option alongside HTTP and HTTPS. Use SOCKS5 only when your endpoint actually supports it.

**Can I capture mobile traffic and route it through a remote proxy at the same time?** Yes. The phone connects to Charles on your computer, and Charles forwards out through the external proxy. Both the local listener and the upstream must be reachable.

**What does the upstream proxy see?** It sees the destination host and port and the encrypted TLS bytes for HTTPS, not the decrypted request bodies that Charles displays locally.
