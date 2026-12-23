---
title: "FoxyProxy for Chrome: Setup and Rules (Firefox Too)"
description: "Set up FoxyProxy in Chrome or Firefox: add an HTTP or SOCKS5 proxy, route sites by URL pattern, use it in Incognito, back up settings and fix errors."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/foxyproxy-browser-extension-setup"
primary_keyword: "foxyproxy chrome"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://github.com/foxyproxy/browser-extension/blob/master/src/content/help.html"
  - "https://github.com/foxyproxy/browser-extension/blob/master/src/_locales/en/messages.json"
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/base/net_error_list.h"
  - "https://github.com/foxyproxy/browser-extension"
  - "https://man.openbsd.org/ssh"
  - "https://developer.mozilla.org/en-US/docs/Mozilla/Add-ons/WebExtensions/API/proxy"
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=foxyproxy-browser-extension-setup"
related:
  - "google-chrome-proxy-configuration"
  - "firefox-browser-proxy-configuration"
  - "switchyomega-zeroomega-browser-profiles"
  - "choosing-browser-proxy-extension"
---

To set up FoxyProxy, install the extension, open **Options > Proxies**, click **Add**, enter the proxy type, hostname, port and credentials, save, then select the proxy from the toolbar icon. In Firefox you must also allow the extension to run in private windows, and in Chrome a username and password work with HTTP and HTTPS proxies, not SOCKS5.

FoxyProxy lets you route Chrome, Edge, Brave, or Firefox through one or more proxy servers without changing your operating system's network settings. Version 8 and version 9 share a rewritten Manifest V3 codebase across Chromium browsers and Firefox, so the interface looks nearly identical in both, even though the underlying browser APIs behave differently under the hood. The extension is open source and does not come with a proxy of its own for this setup: you enter the endpoint you already have.

Before installing, pick the right edition from the Chrome Web Store or Mozilla Add-ons:

- **FoxyProxy Standard** includes URL pattern matching (wildcards and regular expressions), a built-in Pattern Tester, request logging, and per-tab or Firefox Container assignment.
- **FoxyProxy Basic** strips out URL pattern routing and acts strictly as a toolbar switcher between saved proxy endpoints and direct mode.

If you only use [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=foxyproxy-browser-extension-setup) static residential (ISP) proxies and want quick toolbar switching without third-party pattern rules, you can also check the [ProxyJam browser extension](https://proxyjam.com/browser-extension/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=foxyproxy-browser-extension-setup). Choose FoxyProxy Standard when you mix endpoints from different internal environments or route domains selectively inside one profile.

## Chrome vs Firefox capability differences

FoxyProxy's menus match across browsers, yet the browser engines enforce strict limits you must plan around:

| Capability | Chrome / Edge / Brave (Chromium) | Firefox |
|---|---|---|
| HTTP / HTTPS proxy with username & password | Supported (handled via `onAuthRequired`) | Supported |
| SOCKS5 proxy without credentials (IP allowlist) | Supported (DNS resolved on proxy) | Supported (enable Proxy DNS) |
| SOCKS5 proxy with username & password | Fails in Chromium socket layer | Supported |
| Different proxy per tab or Multi-Account Container | Profile-wide routing only | Supported via `proxy.onRequest` |

In Google Chrome, if your endpoint uses username and password authentication, select **HTTP** (not SOCKS5) in FoxyProxy. HTTP proxies still tunnel `https://` pages end-to-end via `CONNECT`. Reserve **SOCKS5** in Chrome for IP-allowlisted endpoints or local tunnels such as `127.0.0.1:1080`.

## Add a proxy endpoint in FoxyProxy v8/v9

Install FoxyProxy from [Mozilla Add-ons](https://addons.mozilla.org/en-US/firefox/addon/foxyproxy-standard/) or the Chrome Web Store, and check the publisher before you accept the permissions. Then allow private windows:

- **Firefox:** open `about:addons`, select FoxyProxy and allow **Run in Private Windows**. Firefox requires this for any extension that changes proxy settings, and FoxyProxy shows an alert until it is granted.
- **Chrome:** enable **Allow in Incognito** on the extension's details page only if incognito windows must use the proxy.

1. Click the FoxyProxy toolbar icon and open **Options**.
2. Go to the **Proxies** tab and click **Add**.
3. Fill in the server metadata and connection details:
   - **Title and Color:** pick a short label and badge color (for example `US-ISP-QA`) so you can spot the active exit on the toolbar icon.
   - **Type:** choose `HTTP` for standard HTTP `CONNECT` proxies, `HTTPS` only if the proxy server itself terminates TLS on its listening port, or `SOCKS5`.
   - **Hostname / IP Address and Port:** enter the host and port from your provider dashboard without `http://` prefixes or trailing slashes.
   - **Username and Password:** fill in your proxy credentials, or leave both blank when using IP allowlisting.
   - **Proxy DNS (Firefox SOCKS5):** keep remote DNS enabled so Firefox sends hostnames through the SOCKS5 tunnel instead of querying your local ISP resolver.
4. Click **Save**. Edits are not applied until you save.

![FoxyProxy Proxies tab in Firefox with an HTTP proxy titled US-ISP-QA, host 203.0.113.10, port 8080, user proxy_user and a masked password](../../../../assets/screenshots/foxyproxy-add-proxy.png)

Avoid installing two proxy extensions in the same browser profile at the same time. Whichever extension claims `chrome.proxy.settings` last silently overrides the other and makes troubleshooting confusing.

## Route specific domains with Proxy by Patterns

In **FoxyProxy Standard**, each saved proxy has a pattern list underneath its connection fields. Patterns are evaluated only when the toolbar popup is set to **Proxy by Patterns**; selecting a specific proxy name by title forces *all* browser traffic through that proxy and ignores its patterns.

To route only selected sites through an endpoint:

1. Open **Options > Proxies**, expand your saved proxy, and add an **Include** pattern:
   - **Wildcard example:** `*://*.example.com/*` matches `https://example.com/` and `https://app.example.com/login`.
   - **Host-only wildcard:** paying attention to the pattern type selector (`Wildcard` vs `RegEx`) prevents accidental mismatches where dots or asterisks are read literally.
2. Add **Exclude** (blacklist) patterns for hosts inside that domain that should never use this proxy, or for local subnets if you write broad wildcard rules.
3. Open the **Pattern Tester** tab in Options, paste three or four real target URLs (including subdomain and query-string variations), and confirm which proxy rule wins before browsing.
4. Click the FoxyProxy icon in the browser toolbar and select **Proxy by Patterns**. Proxies are checked in list order: a matching Exclude pattern skips that proxy, a matching Include pattern uses it, and a URL that matches nothing connects directly. The **Proxy by Patterns** entry appears only when at least one Include pattern exists.

![FoxyProxy proxy entry with an Include wildcard pattern for subdomains of example.com under Proxy by Patterns](../../../../assets/screenshots/foxyproxy-proxy-by-patterns.png)

![FoxyProxy toolbar popup in Firefox listing Disable, Proxy by Patterns and the US-ISP-QA proxy](../../../../assets/screenshots/foxyproxy-toolbar-popup.png)

## Everyday switches: off, exclusions, Incognito and shortcuts

- **Turn it off:** choose **Disable** in the toolbar popup. Your saved entries stay.
- **Global Exclude:** a list in Options of hosts that no FoxyProxy entry should proxy, separated by commas, spaces or new lines. Use it for intranet names instead of repeating an Exclude pattern on every proxy. The browser already keeps `localhost`, `127.0.0.1/8` and `::1` off the proxy.
- **Quick host rules:** in FoxyProxy Standard, **Include Host** and **Exclude Host** in the popup add the current page's host to a chosen proxy's patterns (HTTP and HTTPS pages only).
- **Incognito:** first allow the extension in private windows, then pick the Incognito proxy in Options. URL patterns do not apply to this setting.
- **Keyboard shortcuts:** associate a proxy with a shortcut in Options, then assign the keys on `chrome://extensions/shortcuts` in Chrome.
- **Sync:** leave **Enable Sync** off unless you want your proxy settings copied into browser sync storage.

## Use FoxyProxy with an SSH tunnel

If you have SSH access to a server, OpenSSH can provide a local SOCKS proxy for FoxyProxy:

```bash
ssh -N -D 127.0.0.1:1080 user@server.example.com
```

Leave the command running, add a proxy with type `SOCKS5`, hostname `127.0.0.1` and port `1080`, keep the username and password empty, and select it. In Firefox, keep **Proxy DNS** on. Websites then see the server's IP address. Because the local proxy takes no login, the Chrome SOCKS5 limit above does not apply.

## Bulk import and JSON backup safety

The **Import** tab accepts two workflows:

- **Proxy list import** for pasting plain lines (`host:port` or `host:port:username:password`) when setting up several endpoints at once.
- **Settings export/import** for saving the entire FoxyProxy configuration, including colors and URL patterns, as a `.json` file.

Treat exported FoxyProxy JSON files as secrets. They contain your proxy usernames and passwords in plain text so another browser instance can load them. Store backups in an encrypted vault, never commit them to a repository, and redact `username` and `password` keys before sharing pattern templates with teammates.

## Verify routing, DNS, and WebRTC

1. Select your new profile (or **Proxy by Patterns**) in the FoxyProxy popup and confirm the toolbar badge changes to your chosen label or color.
2. Open `https://api.ipify.org` and check that the displayed IP matches your ProxyJam dashboard address.
3. When testing **Proxy by Patterns**, open both a matched URL and an unmatched IP-echo URL side by side to verify that unmatched traffic still uses your direct network.
4. Optional permissions: FoxyProxy v8+ keeps browsing-data deletion and WebRTC IP handling behind optional browser permissions. If you click **Limit WebRTC** or **Delete Browsing Data** inside FoxyProxy, the browser prompts once to grant that specific permission.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Firefox alerts that private browsing permission is required for proxy settings | FoxyProxy is not allowed to run in private windows | `about:addons` > FoxyProxy > allow **Run in Private Windows**, then select the proxy again |
| `ERR_SOCKS_CONNECTION_FAILED` in Chrome while the same proxy works in Firefox | The entry is SOCKS5 with a username and password, which Chrome cannot send | Switch the entry to the provider's HTTP port, or use IP allowlisting if your provider offers it |
| Chrome keeps asking for the proxy username and password | Stored credentials are wrong, or the extension lacks site access to answer the challenge | Retype both fields without spaces and set the extension's site access to all sites in `chrome://extensions` |
| Toolbar icon is grey | Another extension controls the proxy setting | Disable the other proxy or VPN extension |
| Patterns never apply, or there is no **Proxy by Patterns** menu entry | A single proxy is selected, or no Include pattern is saved | Add an Include pattern, save, select **Proxy by Patterns** and check the URL in **Pattern Tester** |
| **Disable** is selected but traffic still uses a proxy | Disable hands control back to the browser, which may follow a system proxy | Check the proxy settings of Firefox, Windows or macOS |
