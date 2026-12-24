---
title: "QUIC, HTTP/3, and UDP in Proxied Browser Profiles"
description: "Chromium does not send HTTP/3 through a proxy. Learn what h3 in a proxied profile means, when turning QUIC off helps, and how WebRTC differs."
section: "multi-profile-browsers"
slug: "proxy-setup/multi-profile-browsers/quic-http3-udp-proxy-profiles"
primary_keyword: "multi-profile browser proxy"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md"
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/http/http_stream_factory_job_controller.cc"
  - "https://chromeenterprise.google/policies/#QuicAllowed"
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "udp-streaming-browser-profiles-proxy"
  - "proxy-rotation-rules-browser-profiles"
  - "proxy-list-format-for-browser-profiles"
  - "add-proxy-to-isolated-browser-profile"
  - "backup-export-profile-proxy-mappings"
  - "browser-profile-bypass-lists-direct-routing"
---

Chromium-based browsers use HTTP/3 only for direct connections. When a profile sends a request through an HTTP or SOCKS5 proxy, the page loads over TCP. If you see HTTP/3 in a proxied profile, that request did not use the proxy.

QUIC is the transport under HTTP/3, and it runs over UDP. HTTP proxies tunnel TCP with `CONNECT`, and Chromium's [proxy documentation](https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md) states that SOCKS5 in Chrome cannot relay UDP either. So the browser does not try QUIC for a proxied request, and you do not need to turn it off to make the proxy work.

## What HTTP/3 in a proxied profile tells you

Open developer tools, go to **Network**, right-click the column header and turn on **Protocol**. Then reload the page once or twice, because the first load often uses TCP even on a direct connection.

![Chromium Network panel through a proxy with h2 in the Protocol column](../../../../assets/screenshots/chromium-devtools-network-protocol-proxy.png)

| Protocol column | Meaning in a Chromium profile with a proxy |
|---|---|
| `h2` or `http/1.1` | The request used TCP. It can be proxied, so confirm with the proxy log |
| `h3` | The request went direct, outside the proxy |

An `h3` entry usually has one of these causes:

- The host is on the bypass list. See [bypass lists and direct routing](../browser-profile-bypass-lists-direct-routing/).
- A PAC file returns `DIRECT` for that address, or falls back to it when the proxy fails.
- A proxy extension is off, or is set to direct for that site.
- The proxy works outside the browser, for example a TUN client. The browser then sees no proxy at all.

## When turning QUIC off helps

It helps when the browser believes it is direct but something else on the machine routes the traffic. A TUN client or a transparent gateway that does not forward UDP makes the browser wait for QUIC to fail before it falls back to TCP. Turning QUIC off removes that wait.

- In Chromium-based browsers, set `chrome://flags/#enable-quic` to **Disabled** and restart. On managed machines the `QuicAllowed` policy does the same.
- In Firefox, set `network.http.http3.enable` to `false` in `about:config`.

It does not repair a wrong bypass rule. With QUIC off, the same request still goes direct, only over TCP.

## WebRTC is a separate path

Calls and some live features use WebRTC, which has its own UDP connections and its own settings. A profile can load every page through the proxy and still show your real address in a WebRTC test. Neither proxy type carries that traffic for a Chromium profile. Handle it as described in [preventing WebRTC and DNS leaks](../prevent-webrtc-dns-leaks-browser-profiles/).

## Check a profile

1. Open an IP echo page such as `https://api.ipify.org` in the profile. It should show the proxy's address.
2. Load the site you work with and look at the **Protocol** column. No request should show `h3`.
3. If one does, find the rule that sends its host direct.
4. Open a WebRTC test page and compare the listed addresses with the proxy's address.
5. Repeat after a browser update or a change to the bypass list or extensions.

Tested on 2026-12-24: Chromium 156 on Linux through local HTTP and SOCKS5 test proxies. Proxied pages loaded over `h2`, a bypassed host used `h3`, and WebRTC still opened UDP connections of its own. Firefox and TUN clients were not part of this test.

## Common errors

| Symptom | Cause | Fix |
|---|---|---|
| Some requests show `h3` | They bypass the proxy | Check the bypass list, the PAC file and extension rules |
| The proxy log misses some requests | They went direct, over QUIC or TCP | Compare hosts in the log with the **Network** panel |
| Pages pause before loading with a TUN client | The client does not forward UDP, so QUIC has to fail first | Turn QUIC off in the browser or enable UDP in the client |
| HTTP/3 is still used after changing the flag | The browser was not fully restarted, or a policy sets the value | Close all browser processes and check `chrome://policy` |
| A WebRTC test shows another address | WebRTC uses its own UDP connections | Set the WebRTC policy separately |

For page and API work, a TCP proxy is enough. Static residential endpoints from [ProxyJam](https://proxyjam.com/isp-proxies/) support HTTP and SOCKS5; use HTTP when the endpoint needs a username and password.
