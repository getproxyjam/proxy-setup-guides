---
title: "NekoRay Proxy Setup and Throne Migration"
description: "Set up a proxy profile in archived NekoRay or move to its active continuation, Throne. Review maintenance status, current builds, and practical migration notes."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/nekoray-proxy-setup-maintenance-status"
primary_keyword: "nekoray"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://github.com/MatsuriDayo/nekoray"
  - "https://github.com/throneproj/Throne"
  - "https://matsuridayo.github.io/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=nekoray-proxy-setup-maintenance-status"
related:
  - "throne-proxy-client-tun-dns"
  - "v2rayn-windows-proxy-routing"
  - "socks5-proxy-configuration-fields"
---

To use a proxy in an existing NekoRay install, add a SOCKS or HTTP server profile with the host, port and credentials, make it the active server, then turn on system proxy or TUN mode. NekoRay is archived, so new setups should use its continuation, Throne.

NekoRay was a Qt-based desktop proxy manager for Windows and Linux, built around a sing-box backend. Its interface made it easy to manage many outbound profiles, run a local proxy listener, and optionally capture system traffic through TUN. Many guides still refer to it, so users keep installing old builds.

There is an important status caveat before any setup steps: the original NekoRay project has been archived. Its README and the continuation project's FAQ state that the original developer stepped back and the repository is now archived. Development continues in **Throne**, a cross-platform Qt GUI that uses sing-box and optionally Xray, supports the same general workflow, and publishes current releases from the `throneproj/Throne` repository. For new installations, start with Throne and its primary documentation. The steps below explain how NekoRay worked for readers maintaining an existing copy, with notes on where the continuation differs.

## Before installing an archived build

Download only from the original `MatsuriDayo/nekoray` GitHub releases if you need to reproduce an existing setup. Archived builds do not receive security patches, core updates, or protocol changes. Running an old build with a current proxy server may fail when the server has moved to a newer transport or TLS requirement, and old cores may have known bugs. If you are choosing a client today, install Throne from its official releases instead of starting with NekoRay.

The original interface and the Throne interface are similar but not identical. Throne reorganized settings, added new protocols, and changed some defaults. Treat every NekoRay guide, including this one, as a description of the old layout and check the current Throne documentation when a menu is not where you expect.

## Adding a server in NekoRay

In NekoRay, choose "Preferences" or "Server" from the menu and select "Add server from clipboard" if you copied a share link, or "New server" to enter fields manually. The server dialog asks for a name, type, address, port, and the credentials or protocol-specific fields such as UUID, password, or SNI.

For a plain SOCKS5 or HTTP proxy such as a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=nekoray-proxy-setup-maintenance-status), pick the matching type and enter:

- **Address:** the proxy hostname or IP.
- **Port:** the assigned SOCKS5 or HTTP port.
- **Username and password:** the endpoint credentials from the dashboard, if the endpoint uses authentication.
- **Core:** leave the default unless your provider specifies Xray or sing-box for a particular protocol.

Save the profile. Select it in the server list and use the latency test or connection test in the right-click menu. A latency reading confirms reachability; a failed test usually means the address, port, type, or credentials are wrong, or the local network blocks outbound connections to that port.

Importing a subscription link is also supported. If the import fails, check whether the link contains a format the archived version cannot parse compared with the current Throne release. Newer protocols or subscription formats are a common reason an old NekoRay build rejects a working link.

## Routing traffic through the proxy

NekoRay's main window has a system proxy toggle and a TUN mode option. The system proxy toggle starts the local mixed listener and changes the operating system proxy settings. TUN mode creates a virtual interface so that applications ignoring system proxy settings are routed through the selected outbound. TUN requires elevated privileges: on Linux, the core needs root or capabilities to create the interface; on Windows, the TUN driver and administrator rights are involved.

Routing rules are stored in the Routing section. A basic profile sends private address ranges and localhost direct and routes the rest through the active server. Advanced users can add domain and IP rules. Keep a direct profile in the list as a fallback so you can restore connectivity if a rule or TUN session breaks.

DNS is handled by the core. In TUN mode, the core intercepts DNS queries and forwards them according to the configuration, which can include resolving names at the proxy for protocols that support it. In system proxy mode, only apps that honor the proxy use the local listener, so other apps may still query local DNS directly. As with any desktop client, verify with a DNS leak test rather than assuming every app follows the tunnel.

One known operational issue in this family of clients applies to both NekoRay and Throne: if the process is force-quit while system proxy is enabled, the OS proxy setting can stay pointed at a dead local port, making the browser appear offline. Reopen the client, enable system proxy, then disable it normally to reset the setting. On macOS, Throne's documentation adds a note about removing the quarantine attribute for unsigned builds and moving the app to `/Applications` before first launch.

## Migrating an existing NekoRay setup

Throne is the practical upgrade path. The exact migration depends on your profiles and how old your NekoRay build is, so follow the Throne project's documentation rather than expecting a guaranteed one-click import.

1. Export or note your server profiles, routing rules, and any custom core paths from NekoRay.
2. Install Throne from the official releases. Keep NekoRay installed until the new client is verified, then remove the old copy.
3. Recreate or import your profiles in Throne. Share links and common subscription formats are supported, though some legacy formats have limited support.
4. Rebuild routing rules using Throne's route profiles or your saved notes, then test each destination.
5. Verify the exit IP and DNS path with the new client before relying on it for work.

If your old configuration relied on a core binary that is no longer bundled or updated, do not copy that binary into Throne. Use the cores shipped or managed by the current project, and update them through the client.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Subscription or share link that works elsewhere is rejected on import | The archived build cannot parse a newer protocol or subscription format | Import the same link in a current Throne release |
| Server with a newer transport or TLS setting never connects | The bundled core receives no updates | Move the profile to Throne; do not copy old core binaries across |
| Browser is offline after NekoRay was force-quit | The system proxy still points at the local port that is no longer listening | Reopen the client, enable system proxy, then disable it normally |
| TUN mode does not start | The core lacks the rights needed to create the virtual interface | Run with administrator rights on Windows, or grant root or capabilities on Linux |

## Practical recommendation

For a stable, maintained setup, use Throne with a static ISP or SOCKS5 endpoint from ProxyJam and verify both the IP and DNS path after each major update. If you specifically need an older behavior that only NekoRay provided, isolate it and accept that it will not receive fixes. Do not download repackaged NekoRay installers from third-party sites, because archived projects attract unofficial builds. Check [ProxyJam plans](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=nekoray-proxy-setup-maintenance-status) when planning endpoint capacity, and use proxy routing only where you are authorized and within the target service's terms.
