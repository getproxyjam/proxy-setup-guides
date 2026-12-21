---
title: "Yandex Browser Proxy Settings: System Dialog, Launch Switches, and Policies"
description: "Configure Yandex Browser with an HTTP or SOCKS5 proxy using its System settings, Chromium launch flags, or extensions. Check DNS and confirm the public exit IP."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/yandex-browser-proxy-configuration"
primary_keyword: "yandex browser proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://browser.yandex.com/help/"
  - "https://chromium.googlesource.com/chromium/src/+/main/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=yandex-browser-proxy-configuration"
related:
  - "vivaldi-browser-proxy-configuration"
  - "zennoposter-proxy-action-setup"
  - "switchyomega-zeroomega-browser-profiles"
  - "opera-browser-proxy-configuration"
  - "microsoft-edge-proxy-configuration"
---

Yandex Browser is based on Chromium, and it handles proxies in a way that surprises people expecting a browser-only proxy editor. Its settings page offers a Proxy server settings button, but that button opens the operating system's network configuration window rather than a Yandex-specific dialog. On Windows, this is usually the classic Internet Options window with a Connections tab and a LAN settings button. On macOS, the equivalent routes to the macOS network proxy panel.

A proxy configured through that button applies to Yandex Browser and to other applications that read the same system settings. To route only Yandex Browser through a proxy, use a launch flag or an extension instead. This guide covers all three options and how to verify the result.

## Option 1: use Yandex Browser's system proxy button

Open the Yandex Browser menu and choose Settings. In the left sidebar, switch to System (the Russian interface labels it "Системные"). Find the Network section and click Proxy server settings.

On Windows, a window opens with a Connections tab. Click LAN settings, tick the box to use a proxy server for your LAN, and enter the address and port. If your provider gave you a list of exceptions for local addresses or internal hosts, add them under Advanced. Leave the SOCKS field in that Advanced dialog alone unless you specifically need a SOCKS entry there; mixing HTTP and SOCKS entries in the old Windows dialog is a frequent source of confusion. Save and restart the browser.

On macOS, the button leads to System Settings, Network, the active connection, Details, Proxies. Enable the web proxy type that matches your endpoint, enter the server and port, and apply. Yandex Browser generally reads the system setting without a restart, but restarting clears any cached connections that still use the previous route.

Credentials are handled separately from the address fields. The Windows dialog has no place for a proxy username and password in the manual proxy section. When the browser first requests a page through an authenticated endpoint, it should display a proxy authentication dialog. Enter the credentials from your provider dashboard there. If the prompt keeps returning, the credentials are wrong, the provider expects an IP allowlist instead, or the endpoint requires a different port or scheme.

The system approach is easy to understand but broad. Once configured, other browsers and any desktop application that honors the system proxy may use the same endpoint. If that is not what you want, use the next option.

## Option 2: launch Yandex Browser with Chromium flags

Yandex Browser supports Chromium command-line switches, including `--proxy-server`. Close all Yandex Browser windows first so a resident process does not ignore the new parameters.

Windows example:

```powershell
"C:\Users\you\AppData\Local\Yandex\YandexBrowser\Application\browser.exe" --proxy-server="http://proxy.example.com:8080"
```

macOS example:

```bash
open -a "Yandex Browser" --args --proxy-server="http://proxy.example.com:8080"
```

Linux installations differ by package and distribution, so check the binary name or desktop launcher. The general form is:

```bash
yandex-browser --proxy-server="socks5://proxy.example.com:1080"
```

The scheme must match the proxy listener. `http://` for a normal HTTP proxy, `https://` only if the connection to the proxy itself uses TLS, and `socks5://` for SOCKS5. If you omit the scheme, Chromium assumes HTTP. To keep local addresses off the tunnel, add `--proxy-bypass-list="localhost;127.0.0.1;*.corp.example"`.

The flag overrides system proxy settings for that browser process only. It does not embed credentials, so Yandex Browser prompts for a username and password when challenged. To make the flag persistent, edit a dedicated shortcut target or create a launcher script. For endpoints that a provider such as [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=yandex-browser-proxy-configuration) supplies with username and password authentication, users often pair the flag with a credential prompt, or switch to an extension if they need multiple profiles.

One caveat: if an administrator policy sets `ProxySettings` on the computer, documentation for Yandex Browser for organisations states that the policy overrides settings passed on the command line. On a managed machine, the flag may appear to do nothing.

## Option 3: manage routes with an extension

Yandex Browser supports Chrome-compatible extensions, including proxy managers such as SwitchyOmega and ZeroOmega. Install one from the Yandex add-ons directory or a compatible extension store, open its options, and create a proxy profile with the protocol, server, port, and authentication.

Then create a Switch Profile that lists the proxy alongside Direct. Select it from the toolbar. This gives a browser-only route that does not depend on operating system settings, and it lets you keep separate profiles for different endpoints. It is the usual choice when you need to test a single site through a regional address or keep accounts on distinct routes.

The extension acts on requests inside the browser profile. It does not configure other apps, and it cannot change Yandex Browser's system dialog. As with any extension that can manipulate requests, install only trusted software and review the permissions request.

## Verify and troubleshoot

Open a new tab and visit `https://api.ipify.org` or `https://ipinfo.io/json`. Compare the address with the host details from your provider. If the result is your direct address, the proxy is not active.

Work through these checks:

- **Command-line flag ignored:** an existing browser process was running, or an enterprise `ProxySettings` policy overrides it. Open `yandex://policy` to inspect active policies.
- **Windows system dialog confusion:** if requests still go direct, look in Internet Options for two separate entries, one under LAN settings and one under the connection's own settings, and ensure no auto-configuration script overrides manual values.
- **Authentication prompt loops:** confirm the username, password, and port. Try the same endpoint in `curl -x http://user:pass@host:port https://api.ipify.org` to verify the credentials outside the browser.
- **SOCKS5 failure:** check the scheme and port. Chromium resolves names through SOCKS5 proxies, so remote DNS should work when the proxy accepts it.
- **Page loads with wrong region:** the proxy may be connected but assigned to another geo, or an extension switch profile may be sending the host direct.

## Points specific to Yandex Browser

Yandex Browser includes its own services, such as sync, suggestions, and security features. Not every internal service is guaranteed to follow a browser-extension proxy or launch flag like a regular page load. Treat browser tabs as the primary scope and test anything beyond that separately.

Profiles and private windows share the browser process and current proxy configuration. Opening a private window does not create an isolated route. For distinct simultaneous routes, use separate switch profiles or browser processes with their own flags, and confirm the active route before starting work.

Proxies do not grant access rights or guarantee anonymity. Use them for legitimate regional testing and account separation, subject to the target site's terms and local law.
