---
title: "Fiddler Proxy Setup with an Upstream Proxy"
description: "Chain Fiddler Classic to an upstream HTTP or SOCKS5 proxy, decrypt HTTPS locally, and verify that capture traffic leaves through the remote endpoint."
section: "traffic-inspection-debugging"
slug: "proxy-setup/traffic-inspection-debugging/fiddler-classic-upstream-proxy"
primary_keyword: "fiddler proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.telerik.com/fiddler/fiddler-classic/documentation/knowledge-base/proxy"
  - "https://www.telerik.com/fiddler/fiddler-classic/documentation/knowledge-base/optionsui"
  - "https://www.telerik.com/fiddler/fiddler-classic/documentation/configure-fiddler/advanced-options/chaintoupstreamproxy"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=fiddler-classic-upstream-proxy"
related:
  - "charles-proxy-upstream-setup"
  - "windows-system-proxy-setup"
  - "linux-iptables-transparent-proxy"
---

To send Fiddler Classic traffic through an upstream proxy, open **Tools > Options > Gateway**, choose **Manual Proxy Configuration**, and enter the endpoint as `host:port`. Fiddler keeps capturing on `127.0.0.1:8888` while requests leave through the upstream.

Fiddler Classic is a local interception proxy. It registers itself as the system proxy on Windows so browsers and other WinINet-aware apps send their requests to Fiddler on `127.0.0.1:8888`, where you can inspect, rewrite, and replay them. Often you also want those outbound requests to leave from a different network location, either to test geo-specific behavior, to debug a corporate gateway, or to compare responses from a clean exit. That is the upstream proxy or gateway feature.

This guide uses a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=fiddler-classic-upstream-proxy) as the upstream example. Keep the host, port, protocol, and credentials from your dashboard at hand.

## How chaining works

Without an upstream, the path is client, then Fiddler, then destination. With an upstream configured, it becomes client, Fiddler, remote proxy, destination. Fiddler still decrypts and displays traffic locally, while the remote proxy sees the connection from your Fiddler machine and forwards it to the target. HTTPS tunneled through the upstream remains encrypted between Fiddler and the destination unless you also enable Fiddler's HTTPS decryption.

You have two ways to set the upstream in Fiddler Classic:

1. **Inherit the system proxy.** By default, Fiddler chains to the WinINet proxy configured in Windows. This is convenient when the whole operating system already routes through a proxy, but confusing if you forget a stale LAN setting.
2. **Manual gateway configuration.** This is clearer for testing because the upstream lives only inside Fiddler and does not alter the rest of the machine.

## Configure a manual upstream

1. Close any running Fiddler Classic instance before changing network-level settings.
2. Open Fiddler Classic.
3. Go to **Tools > Options** and open the **Gateway** tab.
4. Select **Manual Proxy Configuration**.
5. In the proxy string field, enter the upstream address in `host:port` form, for example `proxy.example.net:8080`. For a SOCKS5 upstream, Fiddler accepts the `socks=host:port` form; check your build's documentation for the current syntax.
6. If the upstream requires authentication, enter the username and password in the credential fields. Fiddler uses basic authentication for HTTP upstreams and passes SOCKS5 credentials where supported.
7. Click **OK**.
8. Check **Tools > Options > Connections** if you also need Fiddler to accept traffic from other devices. Enable **Allow remote computers to connect** only on trusted networks, and note the firewall prompt.
9. Restart capture and make a request from a test browser.

If you use the system-proxy inheritance method, configure Windows **Internet Options > Connections > LAN Settings** instead, then restart Fiddler. The Fiddler **About** dialog or the Gateway tab shows the upstream it detected. An explicit manual gateway overrides the inherited one, so pick one method and remove the other.

## Decrypt HTTPS locally

Inspecting HTTPS bodies requires Fiddler to act as a man-in-the-middle for the client, independent of the upstream proxy:

1. Open **Tools > Options > HTTPS**.
2. Enable **Capture HTTPS CONNECTs** and **Decrypt HTTPS traffic**.
3. Install the Fiddler root certificate into the Windows trust store when prompted.
4. For mobile or non-Windows clients, export the root certificate and install it on the test device, then set that device's Wi-Fi proxy to your computer's IP and port `8888`.

Only decrypt traffic on devices and accounts you own or are authorized to test. Certificate pinning in mobile apps and some desktop clients will cause the connection to fail when interception is active; add those hosts to the bypass list or skip decryption for them.

## Verify the upstream route

With capture running, browse to `https://api.ipify.org` in a client that uses Fiddler. The page should display the exit IP of the upstream endpoint, matching what your ProxyJam dashboard reports, rather than your local address. In Fiddler's session list, inspect the tunnel or request and confirm the response came back successfully.

If the page shows your local IP, one of these is happening:

- Fiddler is bypassing its upstream for that host because of a bypass list or rule.
- The client is not using Fiddler at all, for example a browser with its own proxy extension or a service using WinHTTP.
- The upstream string has the wrong protocol, causing Fiddler to fall back to direct connections.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| The IP page shows your local address | The client is not using Fiddler, or the gateway setting is not applied | Check the client's proxy settings and the Gateway tab |
| Requests fail with 407 | The upstream rejects the credentials | Check them with curl against the same endpoint |
| Only `CONNECT` tunnels appear for HTTPS | **Decrypt HTTPS traffic** is off, or the certificate is not trusted | Enable it under **Tools > Options > HTTPS** and trust the root certificate |
| Internet access breaks after Fiddler closes unexpectedly | The system proxy still points to `127.0.0.1:8888` | Turn off the proxy in Windows proxy settings |

## Filtering the session view

Chaining through a remote proxy adds tunnel sessions for every HTTPS CONNECT. To keep the list readable:

- Right-click a session and choose **Filter Now > Show only this host** for the target you are debugging.
- Use the **Filters** tab to hide image and script requests or restrict to a single domain.
- Mark **Tools > Options > Connections > Act as System Proxy on startup** off if you only want to capture selected clients, then point those clients at `127.0.0.1:8888` manually.

## Clean up

When testing ends, set **Tools > Options > Gateway** back to **Use system proxy** or **None**, depending on how the machine should connect normally. Close Fiddler so it unregisters from WinINet. Remove the LAN proxy settings in Windows if you set them for the test. Uninstall the Fiddler root certificate from any shared device.

## FAQ

**Does Fiddler Classic work with SOCKS5 upstreams?** Yes, current builds support chaining to SOCKS5 in addition to HTTP proxies. Use the documented proxy string syntax and test connectivity before capturing a long session.

**Why does Fiddler show a CONNECT tunnel instead of decrypted HTTPS?** HTTPS decryption is disabled, the client does not trust the Fiddler root certificate, or the host is excluded from decryption because of pinning.

**Does the remote proxy see decrypted content?** No. Fiddler decrypts between the client and itself, then opens a fresh TLS connection to the destination through the upstream. The upstream sees the destination hostname and encrypted bytes, not the plaintext body.
