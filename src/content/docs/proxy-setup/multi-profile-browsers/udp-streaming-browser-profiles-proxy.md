---
title: "UDP and Streaming Through Browser Proxies"
description: "See which browser workloads use UDP, how HTTP and SOCKS5 proxies handle it, and how to test streaming, voice, and WebRTC traffic in a profile."
section: "multi-profile-browsers"
slug: "proxy-setup/multi-profile-browsers/udp-streaming-browser-profiles-proxy"
primary_keyword: "multi-profile browser proxy"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "add-proxy-to-isolated-browser-profile"
  - "backup-export-profile-proxy-mappings"
  - "browser-profile-bypass-lists-direct-routing"
---

An HTTP proxy carries no general UDP traffic, and a SOCKS5 proxy does so only when both the provider and the browser support UDP relay. Check whether your workflow needs calls, live media, or HTTP/3 before assuming a browser profile proxy will carry it.

Most page loads are TCP, which is why a basic proxy setup seems to work everywhere. Real-time and media features are different. Video calls, live streaming, voice chat, and WebRTC often use UDP because it tolerates packet loss better than TCP. If a browser profile's proxy only carries TCP, those features may fail, fall back to another path, or bypass the proxy entirely.

## Which traffic uses UDP in a browser

- WebRTC, used by many meeting and chat applications, can use UDP for media and for STUN/TURN connectivity checks.
- QUIC and HTTP/3 use UDP for page and API traffic when a site advertises them and the browser enables them.
- Some streaming and low-latency protocols use UDP or a UDP-like transport.
- DNS is usually UDP on the local network unless the browser uses DNS-over-HTTPS or the proxy resolves names.

Not every site uses every one of these. A project management app may never open a UDP socket, while a browser-based call center runs WebRTC all day. Check the actual workload before buying a proxy type for it.

## What HTTP and SOCKS5 proxies can carry

An HTTP proxy carries HTTP requests and HTTPS tunnels over TCP. It does not provide a general UDP relay. Chromium does not use HTTP/3 for requests it sends through a proxy, so pages load over TCP.

SOCKS5 can relay TCP easily and can support UDP through the `UDP ASSOCIATE` command. In a Chromium-based browser that does not help: [SOCKS5 there proxies TCP-based URL requests only](https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md) and cannot relay UDP. Other applications may support it, if the provider does too.

## Test inside the browser profile

Open a WebRTC candidate test page in the profile and inspect the candidates. Host candidates show local addresses; server-reflexive candidates show the public address seen by the STUN server. If a server-reflexive or relay data path reflects your real ISP address instead of the proxy exit, media is not staying on the proxy path.

Run a browser transport test page to see whether requests use HTTP/2 or HTTP/3. HTTP/3 in that list means the request went direct, because Chromium uses it only without a proxy. Look for a bypass rule or a PAC file that returns `DIRECT`. For WebRTC, check the browser's policy for non-proxied UDP. Chromium-family browsers and Firefox differ in which controls are exposed in a multi-profile build. If the browser has no setting to force WebRTC through the proxy, treat that profile as unsuitable for calls that require full network separation.

For streaming sites, watch the browser's developer tools network panel. Requests that show `h3` in the Protocol column did not use the proxy. Requests that show `h2` or `http/1.1` can be proxied, so confirm those with the proxy log.

## When a proxy is the wrong fit

A web proxy is not a VPN at the network layer. If a browser feature insists on UDP and the proxy cannot relay it, the safe options are to turn the feature off for that workflow, use an application setting that forces TCP or relay mode, or move that workflow to a network tunnel that carries IP traffic end to end. Running a VPN underneath a proxy or chaining the two introduces its own routing and DNS complexity; do not assume the browser profile controls it.

Also respect the service's rules. Using a proxy to evade regional restrictions on a streaming service or to impersonate another device can violate terms even when the network path is technically valid.

## Common errors

| Symptom | Cause | Fix |
|---|---|---|
| A meeting joins but has no audio or video | Media needs UDP or a relay that the profile's proxy or WebRTC policy does not allow | Check the WebRTC policy and whether the service can relay over TCP |
| Calls work, but the candidate list shows your real address | Media is going around the proxy | Restrict non-proxied UDP, or stop using that profile for calls |
| A live stream starts and then stalls | The proxy is too slow or closes long connections, or some requests go direct | Test the endpoint's speed, then check the Protocol column in developer tools for `h3` |
| Calls fail on a SOCKS5 endpoint | Chromium does not relay UDP over SOCKS5 | Use a service that can relay calls over TCP, or keep calls out of that profile |
| Calls stopped working after disabling non-proxied UDP | The policy did what it says and no proxied path exists | Move that workflow to a network tunnel or a connection that carries UDP |

## Practical checklist

1. Identify whether the workflow needs WebRTC, QUIC, or other UDP traffic.
2. If it does, plan that part without the browser proxy: no proxy type carries UDP for a Chromium profile.
3. Check that no request in the profile uses `h3`, which would mean it bypassed the proxy.
4. Test WebRTC candidates and a real call or stream inside the profile.
5. Document which profiles need UDP and how they reach the network.
6. Re-test after a browser upgrade, because proxy and WebRTC policies change.

Static residential [ProxyJam](https://proxyjam.com/isp-proxies/) endpoints are a good match for stable TCP-based profile work such as account management, QA, and research. They are not a way to carry calls or other UDP media from a browser.
