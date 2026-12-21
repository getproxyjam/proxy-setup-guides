---
title: "FoxyProxy Setup for Chrome and Firefox"
description: "Install and configure FoxyProxy v8+ in Chrome and Firefox with HTTP or SOCKS5 endpoints, URL pattern rules, JSON backups, and DNS checks."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/foxyproxy-browser-extension-setup"
primary_keyword: "foxyproxy chrome"
search_intent: "informational"
last_reviewed: "2026-12-18"
sources:
  - "https://github.com/foxyproxy/browser-extension"
  - "https://developer.mozilla.org/en-US/docs/Mozilla/Add-ons/WebExtensions/API/proxy"
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=foxyproxy-browser-extension-setup"
related:
  - "google-chrome-proxy-configuration"
  - "firefox-browser-proxy-configuration"
  - "switchyomega-zeroomega-browser-profiles"
  - "choosing-browser-proxy-extension"
---

FoxyProxy lets you route Chrome, Edge, Brave, or Firefox through one or more proxy servers without changing your operating system's network settings. Version 8 and version 9 share a rewritten Manifest V3 codebase across Chromium browsers and Firefox, so the interface looks nearly identical in both, even though the underlying browser APIs behave differently under the hood.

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

1. Click the FoxyProxy toolbar icon and open **Options**.
2. Go to the **Proxies** tab and click **Add**.
3. Fill in the server metadata and connection details:
   - **Title and Color:** pick a short label and badge color (for example `US-ISP-QA`) so you can spot the active exit on the toolbar icon.
   - **Type:** choose `HTTP` for standard HTTP `CONNECT` proxies, `HTTPS` only if the proxy server itself terminates TLS on its listening port, or `SOCKS5`.
   - **Hostname / IP Address and Port:** enter the host and port from your provider dashboard without `http://` prefixes or trailing slashes.
   - **Username and Password:** fill in your proxy credentials, or leave both blank when using IP allowlisting.
   - **Proxy DNS (Firefox SOCKS5):** keep remote DNS enabled so Firefox sends hostnames through the SOCKS5 tunnel instead of querying your local ISP resolver.
4. Click **Save**.

Avoid installing two proxy extensions in the same browser profile at the same time. Whichever extension claims `chrome.proxy.settings` last silently overrides the other and makes troubleshooting confusing.

## Route specific domains with Proxy by Patterns

In **FoxyProxy Standard**, each saved proxy has a pattern list underneath its connection fields. Patterns are evaluated only when the toolbar popup is set to **Proxy by Patterns**; selecting a specific proxy name by title forces *all* browser traffic through that proxy and ignores its patterns.

To route only selected sites through an endpoint:

1. Open **Options > Proxies**, expand your saved proxy, and add an **Include** pattern:
   - **Wildcard example:** `*://*.example.com/*` matches `https://example.com/` and `https://app.example.com/login`.
   - **Host-only wildcard:** paying attention to the pattern type selector (`Wildcard` vs `RegEx`) prevents accidental mismatches where dots or asterisks are read literally.
2. Add **Exclude** (blacklist) patterns for hosts inside that domain that should never use this proxy, or for local subnets if you write broad wildcard rules.
3. Open the **Pattern Tester** tab in Options, paste three or four real target URLs (including subdomain and query-string variations), and confirm which proxy rule wins before browsing.
4. Click the FoxyProxy icon in the browser toolbar and select **Proxy by Patterns**. Unmatched URLs fall back to a direct connection unless you place a catch-all pattern at the bottom of your proxy order.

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

## Troubleshooting

- **Repeated browser sign-in popups on Chrome.** Verify the username and password in **Options > Proxies** for trailing whitespace, and confirm that the extension has host permissions enabled (`Allow on all sites`) in `chrome://extensions` so its authentication listener can answer `407` challenges.
- **`ERR_SOCKS_CONNECTION_FAILED` in Chrome while the same proxy works in Firefox.** You configured an authenticated SOCKS5 proxy in Chrome. Switch the entry in FoxyProxy to the provider's HTTP port or enable IP allowlisting for the SOCKS5 port.
- **Extension set to Disable, yet Chrome still uses a proxy.** Selecting **Disable** in FoxyProxy hands control back to browser/system defaults; it does not erase an OS-level proxy configured in Windows or macOS settings.
- **Patterns never trigger.** Check the toolbar popup mode. Clicking a proxy's name puts FoxyProxy into global single-proxy mode; switch the popup radio button to **Proxy by Patterns** and test the exact URL (including `https://`) in the **Pattern Tester** tab.
