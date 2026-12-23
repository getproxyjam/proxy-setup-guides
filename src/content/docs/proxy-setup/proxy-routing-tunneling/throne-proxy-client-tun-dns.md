---
title: "Throne Proxy Setup: TUN Mode and DNS"
description: "Configure an outbound in Throne, decide between system proxy and TUN mode, and check that DNS queries follow the tunnel instead of leaking to the local network."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/throne-proxy-client-tun-dns"
primary_keyword: "throne proxy"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://github.com/throneproj/Throne"
  - "https://throneproj.github.io/"
  - "https://sing-box.sagernet.org/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=throne-proxy-client-tun-dns"
related:
  - "nekoray-proxy-setup-maintenance-status"
  - "shadowrocket-proxy-server-setup"
  - "win2socks-transparent-proxy-windows"
---

In Throne, create a Socks or HTTP profile with your endpoint details, make it active, then use system proxy mode for browsers or TUN mode for programs that ignore proxy settings. Verify both the exit IP and the DNS resolvers afterwards.

Throne is a cross-platform Qt desktop client that continues the NekoRay project after NekoRay was archived. It runs Sing-box as its core with optional Xray support, so it can manage SOCKS5 and HTTP proxies alongside modern protocols from one window. Two routing features matter most: system proxy mode, which points applications at a local port, and TUN mode, which creates a virtual interface so traffic from almost any process can be captured.

This guide focuses on a plain SOCKS5 or HTTP outbound such as an ISP endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=throne-proxy-client-tun-dns), then covers TUN and DNS checks. Throne is community-maintained with a fast release cadence, so verify labels against your build and the documentation at `throneproj.github.io`.

## Install and first launch

Download the release for your platform from the Throne GitHub releases page. Windows and Linux have portable archives, and Linux also has `.deb` and `.rpm` packages. On macOS the app is unsigned, so the project instructs users to move `Throne.app` to `/Applications` and run `xattr -d com.apple.quarantine /path/to/Throne.app` before the first launch. The app may also ask to install or update its core on first run.

On Linux, creating a TUN interface requires elevated privileges. Throne can set the core binary with the setuid bit so it can create the interface without running the desktop session as root. The project notes that automatic privilege escalation can be disabled with **Disable privilege request** under **Settings > Basic Settings > Security**, but features that need root then stop working until you grant the required capabilities manually.

Download only from the `throneproj/Throne` repository and compare checksums if the release page provides them.

## Adding a proxy profile

Choose **Program > New profile** (Ctrl+N), or right-click the profile list and choose **New profile**. The **Type** field starts on **Auto Selector**, so change it to **Socks** or **HTTP** for a generic proxy, then enter:

| Field | Value |
|---|---|
| Name | A label you will recognize in the routing list |
| Address | Proxy hostname or IP from your provider |
| Port | The assigned port |
| Username / Password | Endpoint credentials, if authentication is enabled |

For a ProxyJam ISP endpoint, take host, port, username, and password from the dashboard. The dialog shows the password as plain text (we typed dots for the screenshot), so mind who can see your screen. Click **OK**, then right-click the profile and choose **Test > URL test** to confirm that Throne can reach the proxy: the **Latency** column shows a time in milliseconds. With a wrong password it shows **Unknown** and the **Logs** tab says `authentication required`. Check the port and credentials before changing routing settings.

![Throne profile dialog with type HTTP, address 203.0.113.10, port 8080, user proxy_user and dots typed in place of the password](../../../../assets/screenshots/desktop-throne-profile.png)

To use the profile, select it and press Enter or the start button.

For subscription links or share URIs, use the import option. Confirm the imported profile type matches the credential format, because the wrong protocol fails at handshake time with an unhelpful error.

## System proxy versus TUN mode

System proxy mode is the least invasive. Tick **System proxy** at the top of the window; it is off on first launch. Throne runs a local mixed listener (shown as `Mixed: 127.0.0.1:2080` in the status bar) and updates the operating system proxy settings to point at it. Browsers and many desktop apps honor those settings, while apps that ignore system proxy settings, such as some command-line tools, games, and background services, connect directly.

TUN mode creates a virtual adapter and routes IP packets through the core. That captures traffic from processes regardless of whether they support proxies. Tick **Tun mode** in the main window after selecting the active profile. Expect these tradeoffs:

- **Privileges:** TUN needs administrator or root rights at least once to create the adapter. On Windows the core uses a TUN driver; on Linux it creates a tun device.
- **Scope:** TUN affects the whole machine unless you configure route rules or split tunneling, so a broken profile can interrupt general connectivity until you disable it.
- **Exit behavior:** if Throne is force-quit while system proxy is active, the operating system proxy setting may remain pointed at the dead local port. Reopen Throne, enable system proxy, then disable it normally to reset the setting. The project's FAQ documents this recovery.

If the system proxy toggle is enough for browser-only tasks, prefer it. Use TUN when an application ignores system proxy configuration or you need per-process routing rules.

## Routing rules and DNS

Throne's routing profiles decide which destinations use the selected outbound and which go direct. A typical setup sends private IPv4 and IPv6 ranges, localhost, and local domains direct, and the rest through the proxy. Start from a built-in profile or import a route profile from the project's routeprofiles repository, then adjust it. The first matching rule decides the route.

In system proxy mode, only applications that honor the proxy send lookups through the local listener, and other apps may still query local DNS. In TUN mode, the core intercepts DNS packets addressed to the system resolver and forwards them through the outbound or resolves names at the proxy depending on configuration. For SOCKS and HTTP outbounds, check whether the core sends domain names to the proxy or resolves them locally. Remote resolution is usually safer when you want the target site to see the proxy's region.

Throne also offers "System DNS", which changes the operating system resolver. The project warns that antivirus products may flag this because it edits system DNS settings. Enable it only if you understand how it interacts with your TUN profile, and note the previous DNS servers so you can restore them.

## Verify the tunnel and check for leaks

Before changing system settings, you can check the local listener from a terminal with `curl -x http://127.0.0.1:2080 https://api.ipify.org`.

1. With the profile active, open an IP echo page and compare the address with the proxy IP in your ProxyJam dashboard.
2. Run a DNS leak test in the same browser. The resolvers should belong to your configured DNS path, not your ISP or router.
3. With TUN on, run `curl https://api.ipify.org` in a terminal. If it shows your real address, a routing rule sent it direct or the app bypassed the tunnel.
4. Turn TUN off and repeat step 1 to confirm the difference.

If DNS leaks while the IP is correct, inspect the routing profile for a DNS rule pointing to a local resolver, and check whether the core sends names remotely. Browsers with their own secure DNS settings may bypass system DNS entirely, so test consistently.

Tested on 2026-12-23: Throne 1.4.7 on Linux, against a local authenticated test proxy. The test covered an HTTP profile, the URL test, a wrong password and the local listener. TUN mode, the system proxy switch, DNS behavior, Windows and macOS were not tested.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| macOS will not open `Throne.app` | The unsigned build is quarantined | Move it to `/Applications` and remove the quarantine attribute as described above |
| TUN toggle fails on Linux | Automatic privilege escalation is disabled or the core lacks capabilities | Untick **Disable privilege request** under **Basic Settings > Security**, or grant the capabilities |
| Offline after Throne was force-quit | The system proxy still points at the closed local port | Reopen Throne, enable system proxy, then disable it normally |
| Browser is proxied but a terminal or game is not | System proxy mode only reaches software that reads it | Use TUN mode |
| Antivirus warns after enabling **System DNS** | The option edits the operating system resolver | Leave it off unless your TUN profile needs it, and note the old DNS servers |
| Profile stopped working after an update | Core options changed between releases | Read the release notes before editing routes |

## Practical notes

Keep a known-good direct profile so you can restore connectivity after a routing change, and export profiles before major upgrades. Throne changes quickly, and community profiles may assume options that only exist in newer cores. When a profile stops working after an update, check the release notes and current documentation before editing rules.

For stable browsing and long-lived sessions, a single static endpoint is appropriate. If you need different exit addresses for different apps or regions, plan how you will select profiles and review available [ProxyJam](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=throne-proxy-client-tun-dns) plans rather than cycling one endpoint unpredictably. Use proxies only where authorized and in line with the target service's terms.
