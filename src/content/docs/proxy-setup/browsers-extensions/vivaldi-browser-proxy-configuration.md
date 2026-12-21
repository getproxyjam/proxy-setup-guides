---
title: "Vivaldi Proxy Settings: Setup and Routing"
description: "Configure Vivaldi to use a proxy through system network settings, launch flags, or an extension, with practical verification and troubleshooting steps."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/vivaldi-browser-proxy-configuration"
primary_keyword: "vivaldi proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://help.vivaldi.com/"
  - "https://chromium.googlesource.com/chromium/src/+/main/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=vivaldi-browser-proxy-configuration"
related:
  - "switchyomega-zeroomega-browser-profiles"
  - "yandex-browser-proxy-configuration"
  - "safari-macos-system-proxy-setup"
  - "opera-browser-proxy-configuration"
  - "brave-browser-proxy-configuration"
  - "choosing-browser-proxy-extension"
---

Vivaldi is built on Chromium, and its network stack inherits Chromium's proxy behavior. The browser does not maintain an isolated proxy database of its own. Instead it follows the proxy settings of the operating system, and it can be overridden for a single launch with command-line switches or for longer sessions with an extension.

Because Vivaldi adds features standard Chromium browsers do not expose, such as workspaces, tab stacking, and built-in mail, it is worth knowing which parts respect the proxy. Browser tabs use the Chromium network stack. Whether Vivaldi's mail client and other integrated services honor the same system proxy depends on their implementation and platform, so verify each feature you rely on.

## Find Vivaldi's proxy control

Open Vivaldi's Settings and go to Network (the exact sidebar label may read Network or System depending on version and platform). There you will find a Proxy settings button. On Windows this typically opens the system Internet Options or Settings proxy dialog. On macOS it leads to the macOS network proxy panel, and on Linux it reflects the desktop environment's proxy configuration or offers a settings page for it.

This is the important conceptual point: entering an address in that dialog changes the proxy for the operating system and for every application that reads system settings. Other browsers, package managers, and background services may start using the same endpoint. That is fine if you want a machine-wide route. If you want Vivaldi alone to use a proxy, skip the system dialog and use one of the methods below.

## Method A: operating system or desktop proxy

On Windows 11, open Settings, Network and Internet, Proxy, and configure Manual proxy setup. Enter the address and port, save, and then restart Vivaldi. On Windows 10 the path runs through Internet Options and LAN settings.

On macOS, open System Settings, Network, select the active interface, open Details, and go to Proxies. Enable Web proxy or Secure web proxy as needed, enter the server and port, and apply. Vivaldi generally picks up the change without a restart, but a restart avoids stale connections.

On Linux, the proxy comes from the desktop environment. GNOME and KDE expose their own proxy panels, and independent desktop setups may need environment variables such as `http_proxy` and `https_proxy` when launching Vivaldi. Since those variables are inherited by processes started from a terminal, they affect other programs launched the same way.

Username and password handling varies by platform dialog. Some versions prompt once on the first request, while others require a separate credentials dialog. If the endpoint is a static residential proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=vivaldi-browser-proxy-configuration), test both the authenticated host and port combination and any IP-allowlist option your plan describes, and watch for repeated 407 prompts.

## Method B: Chromium launch flags

If system scope is too broad, start Vivaldi with Chromium's proxy switches. Close all Vivaldi windows first. On Windows:

```powershell
"C:\Users\you\AppData\Local\Vivaldi\Application\vivaldi.exe" --proxy-server="http://proxy.example.com:8080"
```

On macOS:

```bash
open -a Vivaldi --args --proxy-server="http://proxy.example.com:8080"
```

On Linux, where the binary may be `vivaldi` or `vivaldi-stable`:

```bash
vivaldi --proxy-server="socks5://proxy.example.com:1080"
```

Add `--proxy-bypass-list="localhost;127.0.0.1;*.local"` to keep internal names on a direct connection. The scheme determines the protocol: `http://`, `https://` for a TLS connection to the proxy, or `socks5://`. Omitting a scheme makes Chromium default to HTTP, which fails against a SOCKS5 port.

Flags apply to that browser process only, so a shortcut edited to include the flag is the usual way to make them persistent. This method does not accept embedded credentials in the URL in the way a terminal tool does. Expect Vivaldi to ask for authentication when the proxy challenges a request. For endpoints that require a login on every start, an extension profile is usually more comfortable.

## Method C: extension-managed proxy profiles

Extensions built on the Chromium proxy API can switch between several endpoints without changing the rest of the computer. Install one from the Chrome Web Store, such as SwitchyOmega or the maintained ZeroOmega fork, and open its options page.

Create a Proxy Profile with the protocol, host, port, and credentials. Then create a Switch Profile that points to it and to Direct. Select the switch profile from the toolbar before visiting the target site. Some extensions also support PAC URLs and per-host rules, which are useful when only one group of sites should use the proxy.

Remember that the extension controls browser requests under the permissions it was granted. Vivaldi's built-in mail, calendar, or sync features may not use the extension's route. Check each feature separately if it matters to your workflow.

## Verify which exit IP is in use

Open a new tab and load an IP echo service such as `https://api.ipify.org` or `https://ipinfo.io/json`. Note the address, then compare it with the proxy details in the provider dashboard. If it matches your regular connection address, the route is not active.

A few quick checks narrow down the cause:

- For command-line launches, confirm no existing Vivaldi process was already running. On Windows and macOS, a single-instance browser may hand the request to the old process, which lacks the flag.
- For system settings, check whether another proxy entry, such as a PAC URL or autoconfiguration, overrides manual settings.
- For extensions, reload the page after switching and confirm the active profile name in the toolbar.
- For SOCKS5, decide whether DNS should go through the proxy. Chromium resolves names through SOCKS5 proxies, which helps align the exit region, but check a DNS leak test if you need certainty.
- Test the same endpoint with `curl -x http://user:pass@host:port https://api.ipify.org` to separate a proxy failure from a Vivaldi configuration problem.

A 407 status means the proxy received the request and rejected the login. A timeout points to the host, port, firewall, or an IP allowlist. A page that loads but shows the wrong country can still be using the proxy, for example if the provider's endpoint geolocation differs from what you expected.

## Practical notes for Vivaldi users

Vivaldi profiles and private windows share the browser process, so the command-line proxy applies to all windows started from that process. Separate Vivaldi profiles do not create separate proxy routes by themselves. Workspaces group tabs for convenience, not network isolation. For distinct routes, use separate switch profiles in the extension and switch deliberately.

Vivaldi's built-in tracking and ad blocking features are content filters, not network proxies. A proxy also is not a guarantee of anonymity: sites still see browser fingerprints, cookies, and login sessions unless you manage those separately. Keep Vivaldi current, since updates occasionally move where the network panel lives.
