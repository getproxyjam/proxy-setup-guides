---
title: "Firefox Proxy Settings: HTTP, SOCKS5, and PAC"
description: "Configure Firefox proxy settings with HTTP, HTTPS, SOCKS5, PAC, or enterprise policy. Test the route and troubleshoot connection issues."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/firefox-browser-proxy-configuration"
primary_keyword: "firefox proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://support.mozilla.org/en-US/kb/connection-settings-firefox"
  - "https://developer.mozilla.org/en-US/docs/Mozilla/Add-ons/WebExtensions/API/proxy"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "choosing-browser-proxy-extension"
  - "assign-proxy-to-browser-profiles"
  - "browser-automation-studio-proxy-action"
  - "switchyomega-zeroomega-browser-profiles"
  - "safari-macos-system-proxy-setup"
  - "tor-browser-upstream-proxy-setup"
---

To set a proxy in Firefox, open **Settings > Privacy and security**, click **Configure proxy** under Proxy settings, choose **Manual proxy configuration**, enter the host and port, and click **OK**. The setting applies to the current Firefox profile only, not to the rest of the computer.

Firefox stands out among mainstream browsers because it includes its own proxy configuration dialog. Unlike Chromium-based browsers that mostly defer to the operating system, Firefox lets you set a proxy for the browser alone, independent of system settings. That makes it a good choice for testing an endpoint without affecting other applications.

The quickest path is the Connection Settings dialog under Settings, but the details matter: HTTP and HTTPS proxies are configured separately, SOCKS5 has its own DNS toggle, and extensions or enterprise policies can override whatever you choose.

## Configure the Connection Settings dialog

Open Firefox Settings and select **Privacy and security**. Find **Connection and software security**, click **Advanced settings**, then **Configure proxy**. Searching the settings for "proxy" also finds it. This is the path in Firefox 162. In Firefox 153 ESR the **Configure proxy** button is directly on the **Privacy and security** page, and older releases keep the same dialog under Network Settings.

![Firefox Connection and software security page with the Configure proxy button](../../../../assets/screenshots/firefox-connection-security-proxy-settings.png)

The Connection Settings dialog offers these choices:

- **No proxy:** direct connection, useful when testing.
- **Auto-detect proxy settings for this network:** uses WPAD or environment discovery. Convenient on corporate networks, but unpredictable on a machine that moves between networks.
- **Use system proxy settings:** follows the operating system, which is the default on many platforms and matches Chromium browser behavior.
- **Manual proxy configuration:** lets you enter each protocol separately.
- **Automatic proxy configuration URL:** loads a PAC file that decides routing per request.

For manual configuration, enter the HTTP proxy host and port. Also tick "Also use this proxy for HTTPS" if your provider expects the same endpoint for HTTPS targets. If you leave that box unticked and the HTTPS fields empty, HTTPS requests can go direct even though HTTP sites use the proxy, which produces confusing mixed results in an IP check.

![Firefox Connection Settings dialog with manual proxy configuration, HTTP proxy 203.0.113.10 port 8080 and Also use this proxy for HTTPS ticked](../../../../assets/screenshots/firefox-connection-settings-manual-proxy.png)

If the provider gives you a separate HTTPS/SSL proxy address, enter it in the HTTPS Proxy field instead. For SOCKS, enter a SOCKS host and port and choose SOCKS v5 unless your provider specifies v4. Leave the HTTP fields empty if you only want SOCKS routing. If you fill in both and leave the HTTPS field empty, HTTP pages use the HTTP proxy and HTTPS pages use SOCKS.

The DNS option under SOCKS is important. Enable "Proxy DNS when using SOCKS v5" so hostnames are resolved by the proxy rather than your local resolver. With that option on, the proxy sees the destination hostname and the DNS request follows the tunnel. With it off, Firefox resolves locally and sends the address, which can leak your location through DNS or return the wrong regional content if the site uses geo-aware DNS.

![Firefox Connection Settings dialog with SOCKS host 203.0.113.10 port 8080, SOCKS v5 selected and Proxy DNS when using SOCKS v5 ticked](../../../../assets/screenshots/firefox-connection-settings-socks5.png)

Firefox's DNS over HTTPS (DoH) settings can interact with proxy and SOCKS DNS behavior. If you use SOCKS remote DNS, review whether DoH is enabled and whether it overrides your intent. In many builds DoH is disabled when a proxy is configured, but checking avoids surprises.

Apply the settings with OK. Firefox applies them to new connections promptly, though a reload is a good idea.

## Inspect or script preferences with about:config

The dialog writes to Firefox preferences. You can view or set them directly at `about:config`, which helps when you want to replicate a configuration via a profile's `user.js` file. Relevant keys include:

- `network.proxy.type`: 0 for direct, 1 for manual, 2 for PAC, 4 for auto-detect, 5 for system.
- `network.proxy.http` and `network.proxy.http_port`.
- `network.proxy.ssl` and `network.proxy.ssl_port`.
- `network.proxy.socks` and `network.proxy.socks_port`, plus `network.proxy.socks_version`. Remote DNS is `network.proxy.socks5_remote_dns` for SOCKS v5 and `network.proxy.socks_remote_dns` for SOCKS v4.
- `network.proxy.autoconfig_url` for a PAC file.
- `network.proxy.no_proxies_on` for hosts and domains that bypass the proxy.

![Firefox about:config filtered to modified network.proxy preferences for a manual HTTP and HTTPS proxy at 203.0.113.10 port 8080](../../../../assets/screenshots/firefox-about-config-network-proxy.png)

Changing preferences directly is easy to get wrong because ports are integers and hostnames are strings. For a one-off setup, use the dialog. For a repeatable environment, put the same values in `user.js` inside a dedicated Firefox profile and launch Firefox with that profile. This is also a way to keep a proxied profile separate from your everyday browsing without changing system settings.

## Use an extension for switching and per-site routes

Proxy extensions can use Firefox's proxy API to provide more dynamic behavior than the built-in dialog. With a tool such as FoxyProxy or a switch-profile extension, you can define several endpoints and choose one from the toolbar, or route specific domains through different proxies.

Firefox's API differs from Chrome's. In Firefox, extensions can register a proxy request listener and decide per request, which allows patterns that Chromium's fixed proxy settings do not support in the same way. That flexibility is useful, but it also means an extension can inspect or change routing for every request. Install extensions from trusted publishers and review permissions.

If you already export a SwitchyOmega or ZeroOmega backup from a Chromium browser, note that some settings and PAC handling differ in Firefox. Set up or at least verify the profiles after importing rather than assuming identical behavior.

## Managed deployments

Organizations can lock proxy settings through a `policies.json` file or platform policies. The `Proxy` policy configures mode, HTTP, SSL, and SOCKS settings, PAC URL, and bypass list. When a policy is active, Settings shows "Your browser is being managed by your organization" and the Connection Settings fields are greyed out. That is expected on a managed device.

## Verify the connection

Visit `https://api.ipify.org` or `https://ipinfo.io/json` in a new tab. The returned address should match the endpoint in your provider dashboard. If you use a static residential address from [ProxyJam](https://proxyjam.com/isp-proxies/), compare the result with the host details shown there.

Tested on 2026-12-24: Firefox 162.0.2 and 153 ESR on Linux, against a local authenticated test proxy. The test covered the settings path, HTTP and SOCKS5 routing, the preferences and the `Proxy` policy, not DNS over HTTPS, Windows or macOS.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| HTTP sites use the proxy but HTTPS sites show your own address | **Also use this proxy for HTTPS** is unticked and the HTTPS fields are empty | Tick the box or fill in the HTTPS Proxy field |
| Sign-in prompt keeps returning (407) | The proxy rejects the credentials | Retype them and remove any stale saved login for the proxy |
| Settings are greyed out | An enterprise policy or an extension controls the proxy | Check `about:policies` and `about:addons` |
| Hostnames resolve locally with SOCKS5 | **Proxy DNS when using SOCKS v5** is off | Tick it, then retest with a DNS test page |

To separate a provider problem from a Firefox setting, test the endpoint with `curl -x http://user:pass@host:port https://api.ipify.org`.

## Final notes

Firefox profiles each have their own preferences, so two profiles can use different proxies at the same time. That is cleaner separation than a private window, which shares the profile's connection settings. Containers isolate cookies and site data, not the network route, unless combined with an extension that supports per-container proxy rules.

A proxy changes the network path but not your responsibilities. Respect site terms, use proxies for legitimate regional testing and account separation, and do not assume an endpoint makes you anonymous.
