---
title: "SwitchyOmega and ZeroOmega Proxy Setup"
description: "Set up SwitchyOmega or its ZeroOmega fork with proxy profiles, switch rules, authentication, and backups, and learn where extension-based routing stops."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/switchyomega-zeroomega-browser-profiles"
primary_keyword: "switchyomega proxy"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://github.com/zero-peak/ZeroOmega"
  - "https://developer.chrome.com/docs/extensions/reference/api/proxy"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=switchyomega-zeroomega-browser-profiles"
related:
  - "safari-macos-system-proxy-setup"
  - "vivaldi-browser-proxy-configuration"
  - "opera-browser-proxy-configuration"
  - "choosing-browser-proxy-extension"
  - "brave-browser-proxy-configuration"
  - "microsoft-edge-proxy-configuration"
---

SwitchyOmega is a browser extension for managing several proxy configurations from one toolbar menu. The original project is no longer actively maintained, and the community fork ZeroOmega continues the same workflow with Manifest V3 support for current Chromium browsers. Both use the same core model: proxy profiles hold connection details, switch profiles choose between them, and auto switch rules map sites to profiles.

This guide treats the two extensions together because the setup screens are nearly identical. Where a menu label differs slightly between the original and the fork, look for the same concept rather than the exact wording.

## What the extension can and cannot control

The extension uses the browser's proxy API. In Chrome and other Chromium browsers it applies to requests handled by that browser profile. It does not touch other applications, system services, or another browser on the same machine. In Firefox the equivalent API behaves differently, so install the Firefox build if you need it there and recheck the rules after import.

A proxy profile also does not encrypt traffic by itself. An HTTP proxy sees the destination host and the unencrypted request metadata. HTTPS content stays encrypted between your browser and the target site when the proxy is used as a tunnel. Treat the proxy endpoint as part of your trust boundary, and only send credentials to an extension and provider you trust.

## Create your first proxy profile

Open the extension options page. In the left column under Profiles, choose New profile and pick Proxy Profile. Give it a name that identifies the endpoint and purpose, for example "Office ISP US" or "Client A static". Names are local to the extension, so clear labels save time later.

Fill in the connection fields:

- **Protocol:** HTTP, HTTPS, SOCKS4, or SOCKS5. Choose the scheme your provider assigned to that port. HTTPS here means TLS between the browser and the proxy, not "for HTTPS sites".
- **Server:** hostname or IP address of the proxy.
- **Port:** the matching port number.
- **Authentication:** enter username and password if the endpoint requires them, or select the no-authentication option for IP-allowlisted access.

For SOCKS5, enable proxy DNS so hostnames are resolved through the proxy instead of your local resolver. If the endpoint is a static residential address from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=switchyomega-zeroomega-browser-profiles), copy the host, port, and credentials exactly as they appear in the dashboard and do not add an `http://` prefix inside the server field; the protocol dropdown already supplies the scheme.

Click Apply changes. A profile alone does nothing until a switch profile selects it.

## Connect profiles with a switch profile

Create a new profile and choose Switch Profile. This profile becomes the toolbar menu. You can add several entries, each pointing to one proxy profile, to a Direct entry, or to the System Proxy option. Set a default entry for when the menu has no explicit selection.

This is where the extension earns its place. A common layout is a three-way menu: Direct, a work endpoint, and a personal endpoint. Switching is one click, and the icon color or tooltip shows which route is active. For a single endpoint you could also just activate the proxy profile directly, but keeping a switch profile makes the state easier to read.

## Add automatic rules only when they are predictable

An Auto Switch profile evaluates requests against an ordered rule list and sends each match to a target profile. Rules can match a hostname pattern, a URL prefix, or a regular expression. The default rule at the bottom handles everything that does not match.

Automatic switching is convenient for a split setup: send a supplier portal through a fixed regional endpoint while local browsing stays direct. It is easy to get wrong, though. Wildcard patterns are matched by the extension, not by the target site, so a broad rule can capture more than intended. Start with a short ordered list, place specific hosts above broad suffixes, and test each one in a fresh tab.

If your organization publishes a PAC file, a PAC Profile can fetch and evaluate it. That keeps routing logic in one place, but it adds a network dependency: if the PAC URL is unreachable when the browser starts, routing may fall back to direct until the file loads.

## Verify, then back up

Visit an IP echo page with each switch entry and compare the result with the expected address. Also compare it with your direct address. If they are identical, the browser is not using the proxy, or the site matched Direct or a bypass rule.

Check for DNS behavior too. With SOCKS5 remote DNS enabled, the proxy should resolve the target hostname. Some IP echo pages show only the address, not the resolver, so use a DNS leak test page if name resolution matters to your task. Reload the page after changing profiles; existing keep-alive connections can survive a switch for a short time.

Use the Export and Import buttons on the options page to save your profiles. The export file contains server addresses and, if you entered them, proxy usernames and passwords in readable form. Store it like a password file, not in a shared drive or a public repository. Backups also make it easy to move the same setup to a second computer.

## When a switch silently fails

If switching profiles produces no change, separate the parts:

1. Test the endpoint outside the browser with `curl -x http://user:pass@host:port https://api.ipify.org`. If that fails, the problem is the endpoint or credentials, not the extension.
2. Confirm the profile is active in the toolbar menu and that the target site does not match a Direct rule in an auto-switch profile.
3. Check the browser's own settings for a competing system proxy or enterprise policy. In managed Chromium browsers, policy can prevent extensions from changing the proxy.
4. Look for a port and scheme mismatch, especially SOCKS5 versus HTTP.
5. If credentials contain special characters, retype them in the separate authentication fields rather than pasting an encoded URL.

## Should you use SwitchyOmega or ZeroOmega?

On current Chrome versions, install ZeroOmega from its maintained source if the original SwitchyOmega listing is unavailable or shows compatibility warnings. For Firefox, check which build is offered for your version. Either way, keep the extension updated and avoid unrelated extensions that also request proxy or broad network access. Two proxy managers competing for the same setting is a common source of confusing behavior.

For a broader comparison of extension options and permissions, see the guide to choosing a browser proxy extension.
