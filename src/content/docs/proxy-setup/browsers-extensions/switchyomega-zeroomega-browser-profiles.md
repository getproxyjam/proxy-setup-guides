---
title: "SwitchyOmega and ZeroOmega Proxy Setup"
description: "Set up SwitchyOmega or its ZeroOmega fork with proxy profiles, switch rules, authentication, and backups, and learn where extension-based routing stops."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/switchyomega-zeroomega-browser-profiles"
primary_keyword: "switchyomega proxy"
search_intent: "navigational"
last_reviewed: "2026-12-16"
sources:
  - "https://github.com/zero-peak/ZeroOmega/blob/master/omega-web/src/omega/controllers/fixed_profile.coffee"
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

In SwitchyOmega or ZeroOmega, create a Proxy Profile with the protocol, server and port, add the username and password through the lock button, click **Apply changes**, then pick the profile from the toolbar icon. Use a Switch Profile only when different sites should take different routes automatically.

SwitchyOmega is a browser extension for managing several proxy configurations from one toolbar menu. The original project is no longer actively maintained, and the community fork ZeroOmega continues the same workflow with Manifest V3 support for current Chromium browsers. Both use the same core model: proxy profiles hold connection details, you pick one from the toolbar, and switch profiles use rules to map sites to profiles.

This guide treats the two extensions together because the setup screens are nearly identical. Where a menu label differs slightly between the original and the fork, look for the same concept rather than the exact wording.

## What the extension can and cannot control

The extension uses the browser's proxy API. In Chrome and other Chromium browsers it applies to requests handled by that browser profile. It does not touch other applications, system services, or another browser on the same machine. In Firefox the equivalent API behaves differently, so install the Firefox build if you need it there and recheck the rules after import.

A proxy profile also does not encrypt traffic by itself. An HTTP proxy sees the destination host and the unencrypted request metadata. HTTPS content stays encrypted between your browser and the target site when the proxy is used as a tunnel. Treat the proxy endpoint as part of your trust boundary, and only send credentials to an extension and provider you trust.

## Create your first proxy profile

Open the extension options page. In the left column under Profiles, choose New profile and pick Proxy Profile. Give it a name that identifies the endpoint and purpose, for example "Office ISP US" or "Client A static". Names are local to the extension, so clear labels save time later.

![ZeroOmega New Profile dialog in Chromium with the name Office ISP US and the Proxy Profile type selected](../../../../assets/screenshots/zeroomega-new-profile.png)

Fill in the connection fields:

- **Protocol:** HTTP, HTTPS, SOCKS4, or SOCKS5. Choose the scheme your provider assigned to that port. HTTPS here means TLS between the browser and the proxy, not "for HTTPS sites".
- **Server:** hostname or IP address of the proxy.
- **Port:** the matching port number.
- **Authentication:** click the lock button at the end of the server row, enter the username and password, and click **Save changes**. Leave it empty if the endpoint needs no login.

![ZeroOmega Proxy Authentication dialog with user name proxy_user and a masked password](../../../../assets/screenshots/zeroomega-proxy-authentication.png)

For SOCKS5, keep **Proxy DNS requests via SOCKS proxy** ticked so hostnames are resolved through the proxy instead of your local resolver. If the endpoint is a static residential address from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=switchyomega-zeroomega-browser-profiles), copy the host, port, and credentials exactly as they appear in the dashboard and do not add an `http://` prefix inside the server field; the protocol dropdown already supplies the scheme.

![ZeroOmega proxy profile Office ISP US using HTTP, server 203.0.113.10 and port 8080, with a bypass list for localhost](../../../../assets/screenshots/zeroomega-proxy-profile.png)

Click **Apply changes**, then select the profile from the toolbar icon to route the browser through it. SOCKS5 username and password login works only in the Firefox build; in Chromium browsers use an HTTP profile for an authenticated endpoint.

## Switch between profiles

The toolbar menu lists Direct, System Proxy and your saved profiles, so one click changes the route. You do not need an extra profile to use a single endpoint. A common layout is Direct plus one profile per endpoint, with names that make the active route obvious.

## Add automatic rules only when they are predictable

A Switch Profile (shown as "auto switch" in a new install) evaluates requests against an ordered rule list and sends each match to a target profile. Rules can match a hostname pattern, a URL prefix, or a regular expression. The default rule at the bottom handles everything that does not match.

![ZeroOmega auto switch rules sending internal.example.com direct, subdomains of example.com to Office ISP US and everything else direct](../../../../assets/screenshots/zeroomega-auto-switch-rules.png)

Automatic switching is convenient for a split setup: send a supplier portal through a fixed regional endpoint while local browsing stays direct. It is easy to get wrong, though. Wildcard patterns are matched by the extension, not by the target site, so a broad rule can capture more than intended. Start with a short ordered list, place specific hosts above broad suffixes, and test each one in a fresh tab.

If your organization publishes a PAC file, a PAC Profile can fetch and evaluate it. That keeps routing logic in one place, but it adds a network dependency: if the PAC URL is unreachable when the browser starts, routing may fall back to direct until the file loads.

## Verify, then back up

Visit an IP echo page with each switch entry and compare the result with the expected address. Also compare it with your direct address. If they are identical, the browser is not using the proxy, or the site matched Direct or a bypass rule.

Check for DNS behavior too. With SOCKS5 remote DNS enabled, the proxy should resolve the target hostname. Some IP echo pages show only the address, not the resolver, so use a DNS leak test page if name resolution matters to your task. Reload the page after changing profiles; existing keep-alive connections can survive a switch for a short time.

Use the Export and Import buttons on the options page to save your profiles. The export file contains server addresses and, if you entered them, proxy usernames and passwords in readable form. Store it like a password file, not in a shared drive or a public repository. Backups also make it easy to move the same setup to a second computer.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| The exit address does not change after selecting a profile | Changes were not applied, or old connections are still open | Click **Apply changes**, select the profile again and reload the tab |
| No username and password fields are visible | Credentials sit behind the lock button on the server row | Click the lock and save both fields |
| A SOCKS5 profile with a login fails in Chrome or Edge | Chromium cannot send SOCKS5 credentials | Use the endpoint's HTTP port |
| One site stays direct under a Switch Profile | An earlier rule or the Default row sends it to Direct | Reorder the rules so specific hosts come first |
| The extension cannot change the proxy | Another extension or a browser policy controls the setting | Disable the other extension and check `chrome://policy` |

## Should you use SwitchyOmega or ZeroOmega?

On current Chrome versions, install ZeroOmega from its maintained source if the original SwitchyOmega listing is unavailable or shows compatibility warnings. For Firefox, check which build is offered for your version. Either way, keep the extension updated and avoid unrelated extensions that also request proxy or broad network access. Two proxy managers competing for the same setting is a common source of confusing behavior.

For a broader comparison of extension options and permissions, see the guide to choosing a browser proxy extension.
