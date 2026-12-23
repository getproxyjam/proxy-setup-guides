---
title: "Prevent WebRTC and DNS Leaks in Browser Profiles"
description: "Find and close network leaks in multi-profile browsers by testing WebRTC candidates, DNS resolvers, and IPv6 paths against the configured proxy exit."
section: "multi-profile-browsers"
slug: "proxy-setup/multi-profile-browsers/prevent-webrtc-dns-leaks-browser-profiles"
primary_keyword: "webrtc leak browser profile"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://www.w3.org/TR/webrtc/"
  - "https://www.w3.org/TR/webrtc-stats/"
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=prevent-webrtc-dns-leaks-browser-profiles"
related:
  - "proxy-authentication-types-browser-profiles"
  - "organize-proxy-groups-browser-profiles"
  - "proxy-list-format-for-browser-profiles"
  - "test-proxy-before-launching-browser-profile"
  - "http-vs-socks5-proxy-browser-profile"
  - "fix-proxy-connection-errors-browser-profiles"
---

To reduce leaks, restrict or disable WebRTC in the profile, send hostnames to the proxy for resolution, and block or route IPv6. A setting alone is not proof, so test the page IP, WebRTC candidates, DNS resolver, and IPv6 inside the launched profile.

A profile can look correctly proxied while still revealing something about the local machine. The page travels through the proxy, but background browser features may open their own network paths. WebRTC can gather network candidates independently, DNS lookups can go to a local resolver in some configurations, and IPv6 can bypass an IPv4-only tunnel. These are normal browser behaviors that become a problem when the profile is supposed to present one consistent network identity.

This guide covers each leak path, the profile settings that affect it, and how to test the result. Profile managers differ in their controls, so treat menu names as examples and verify behavior with the tests below rather than trusting a checkbox label.

## How WebRTC can expose an address

WebRTC is a browser API for real-time audio and video. To establish a peer-to-peer connection, it uses STUN servers to discover which public address the client is reachable on, and it can also report local network candidates. Those discovery requests do not always follow the same proxy rules as normal HTTP requests. Depending on the browser, the proxy configuration, and the type of proxy, STUN traffic over UDP may go directly to the internet or may reveal the local host address in a candidate list.

An IP echo page can show the proxy address while a WebRTC test shows the machine's ISP address or a local `192.168.x.x` address. In a multi-profile browser, WebRTC handling is often a per-profile setting such as disabling WebRTC, substituting the reported public IP, or blocking. Disable or block WebRTC for profiles that do not need real-time calls. Where it is needed, verify the public candidate matches the proxy exit and local candidates do not expose the real LAN.

## How DNS can bypass the proxy

When the browser sends a hostname to an HTTP proxy using `CONNECT`, the proxy resolves it, so the local resolver is not involved. The picture is more varied with SOCKS5 and with browser-level settings. A SOCKS5 client can resolve locally and send the IP to the gateway, or send the hostname for remote resolution. If local resolution is used, the local DNS server sees every destination hostname even though the page content flows through the proxy.

Where a profile manager offers a DNS setting, prefer remote resolution for SOCKS5 and confirm with a test page that reports the resolver address. For HTTP proxies, check for a local PAC file or DNS prefetch path outside the tunnel; prefetching can reveal hostnames even when the connection is proxied, so disable it where possible.

## How IPv6 can leave the tunnel

A dual-stack machine may reach a site over IPv6 even when its proxy endpoint is IPv4 only. If the profile's proxy configuration does not include an IPv6 path, the browser might either fail the request or try direct IPv6 depending on the configuration. An IPv4-only mental model leaves a gap here.

Test with an IPv6-capable echo page inside the profile. If it reports a local IPv6 address instead of the proxy address, disable IPv6 on the active interface, use an endpoint that supports IPv6, or block IPv6 when no proxy path exists. Watch for WebRTC candidates in IPv6 form, which combine both leak classes.

## Test each leak path in order

Do this inside a freshly launched profile before logging into anything, and repeat after changing any network setting.

1. **Confirm the page exit IP.** Load an IP echo page and note the address and country. This is your baseline.
2. **Run a WebRTC leak test.** Use a test page that shows both public and local candidates, and note whether any address differs from the proxy exit or reveals a private range. If the test cannot connect at all, that may be acceptable for profiles that do not use real-time media, but confirm the profile was configured to block rather than just failing to gather candidates.
3. **Check the DNS resolver.** Use a test page that reports the resolver address and its approximate location, or capture DNS traffic on the local machine while loading a page. The resolver should be in the proxy region or operated by the proxy path, not your local ISP.
4. **Check IPv6.** Load an IPv6 echo page, or check the candidate list from the WebRTC test for IPv6 addresses that do not belong to the proxy.
5. **Repeat after a relaunch.** Some settings apply only after the profile restarts. Close the profile completely, reopen it, and rerun the four checks above.

To see where SOCKS5 resolution happens, compare `socks5h://` (hostname sent to the proxy) with `socks5://` (local resolution) using `curl`. Both can return the same IP for an IP endpoint, so inspect resolver data on a leak test page or capture DNS traffic with `tcpdump` during a page load to see whether queries leave outside the proxy connection.

## Handle UDP when the proxy does not relay it

SOCKS5 relayed UDP requires provider support for `UDP ASSOCIATE`. Where it is unavailable, block WebRTC and avoid assuming QUIC or other UDP traffic takes the tunnel. If your workflow genuinely needs UDP, confirm provider support and test that the WebRTC public candidate matches the proxy address.

## Verify the proxy exit with an independent source

After closing leaks, verify that the public address matches your provider dashboard and stays consistent over several minutes. With static residential endpoints from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=prevent-webrtc-dns-leaks-browser-profiles), the expected address is fixed, so anything else in a leak test (other than a private candidate address) is a finding. Review [pricing](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=prevent-webrtc-dns-leaks-browser-profiles) if your profiles require specific regional exits.

## Common errors

| Symptom | Cause | Fix |
|---|---|---|
| The IP page shows the proxy but the WebRTC test shows your ISP address | STUN traffic over UDP goes outside the proxy | Disable WebRTC or restrict it to proxied traffic, then relaunch |
| A private LAN address is listed as a candidate | Local host candidates are being exposed | Change the profile's WebRTC policy and run the test again |
| The resolver test names your local ISP | SOCKS5 resolves locally, or prefetching or a PAC file looks up names outside the tunnel | Use remote resolution where offered and turn off DNS prefetch |
| An IPv6 test shows your own address | The browser reaches IPv6 sites directly around an IPv4-only proxy path | Disable or block IPv6, or use a proxy path that documents IPv6 support |
| Results were clean once and leak later | A browser update, extension, or edit changed the policy | Repeat all four tests after every change and relaunch |

## Quick audit

- Page IP, WebRTC public candidate, and DNS resolver region match the proxy.
- No local LAN or ISP addresses appear in WebRTC candidates.
- IPv6 routes through the proxy or is disabled.
- SOCKS5 UDP behavior is confirmed with the provider and retested after any change.