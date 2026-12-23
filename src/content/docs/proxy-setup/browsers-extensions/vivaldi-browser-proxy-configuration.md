---
title: "Vivaldi Proxy Settings: Setup and Routing"
description: "Configure Vivaldi to use a proxy through system network settings, launch flags, or an extension, with practical verification and troubleshooting steps."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/vivaldi-browser-proxy-configuration"
primary_keyword: "vivaldi proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-23"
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

Do not expect a proxy field in Vivaldi's own settings. In Vivaldi 8.3 on Linux, **Settings > Network** holds DNS over HTTPS and browser brand options, with no proxy button. Open `vivaldi://settings/system` instead and click **Open your computer's proxy settings**. That opens the operating system's proxy configuration; without a supported desktop environment, it opens a Proxy Configuration Help page that points to command line flags and environment variables.

This is the important conceptual point: entering an address in that dialog changes the proxy for the operating system and for every application that reads system settings. Other browsers, package managers, and background services may start using the same endpoint. That is fine if you want a machine-wide route. If you want Vivaldi alone to use a proxy, skip the system dialog and use one of the methods below.

## Method A: operating system or desktop proxy

On Windows 11, open Settings, Network and Internet, Proxy, and configure Manual proxy setup. Enter the address and port, save, and then restart Vivaldi. On Windows 10 the path runs through Internet Options and LAN settings.

On macOS, open System Settings, Network, select the active interface, open Details, and go to Proxies. Enable Web proxy or Secure web proxy as needed, enter the server and port, and apply. Vivaldi generally picks up the change without a restart, but a restart avoids stale connections.

On Linux, the proxy comes from the desktop environment. GNOME and KDE expose their own proxy panels, and independent desktop setups may need environment variables such as `http_proxy` and `https_proxy` when launching Vivaldi. Since those variables are inherited by processes started from a terminal, they affect other programs launched the same way.

The operating system dialog may have no place for a username and password, in which case Vivaldi asks for them on the first request. If the endpoint is a static residential proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=vivaldi-browser-proxy-configuration), test both the authenticated host and port combination and any IP-allowlist option your plan describes, and watch for repeated 407 prompts.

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

Vivaldi cannot send a username and password to a SOCKS5 proxy: a SOCKS5 endpoint that requires them fails with `ERR_SOCKS_CONNECTION_FAILED`. Add `--proxy-bypass-list="localhost;127.0.0.1;*.local"` to keep internal names on a direct connection. The scheme determines the protocol: `http://`, `https://` for a TLS connection to the proxy, or `socks5://`. Omitting a scheme makes Chromium default to HTTP, which fails against a SOCKS5 port.

Flags apply to that browser process only, so a shortcut edited to include the flag is the usual way to make them persistent. This method does not accept embedded credentials in the URL in the way a terminal tool does. Vivaldi shows a **Sign in** dialog when the proxy challenges a request. A wrong password brings the empty dialog back without an error message. For endpoints that require a login on every start, an extension profile is usually more comfortable.

![Vivaldi Sign in dialog for the proxy http://203.0.113.10:8080 with user name proxy_user and a masked password](../../../../assets/screenshots/desktop-vivaldi-proxy-login.png)

## Method C: extension-managed proxy profiles

Extensions built on the Chromium proxy API can switch between several endpoints without changing the rest of the computer. Install one from the Chrome Web Store, such as SwitchyOmega or the maintained ZeroOmega fork, and open its options page.

Create a Proxy Profile with the scheme, server and port, add credentials through the lock button, and click **Apply changes**. Then select that profile from the toolbar menu; Direct and System Proxy are listed there too. Some extensions also support PAC URLs and per-host rules, which are useful when only one group of sites should use the proxy.

Remember that the extension controls browser requests under the permissions it was granted. Vivaldi's built-in mail, calendar, or sync features may not use the extension's route. Check each feature separately if it matters to your workflow.

## Verify which exit IP is in use

Vivaldi 8.3 also has a **VPN** button next to the address field; keep that VPN disconnected while you test your own proxy. Open a new tab and load an IP echo service such as `https://api.ipify.org` or `https://ipinfo.io/json`. Note the address, then compare it with the proxy details in the provider dashboard. If it matches your regular connection address, the route is not active.

Tested on 2026-12-23: Vivaldi 8.3.4191.64 on Linux, against a local authenticated test proxy. The test covered the launch flag, the sign-in dialog and the settings pages, not extensions, Mail, Calendar, Windows or macOS.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Tabs use the proxy but Vivaldi Mail or Calendar do not seem to | Extension routing covers only the requests it controls | Test each feature; use a system proxy if all of them must share the route |
| `ERR_SOCKS_CONNECTION_FAILED` | The SOCKS5 endpoint requires a login, which Vivaldi cannot send | Use the HTTP listener, or allowlist your IP |
| Another Vivaldi profile does not get its own route | Profiles share the browser process and its proxy settings | Use extension profiles and switch deliberately |

If none of these applies, test the same endpoint with `curl -x http://user:pass@host:port https://api.ipify.org`. A failure there points to the endpoint rather than the browser.

## Practical notes for Vivaldi users

Vivaldi profiles and private windows share the browser process, so the command-line proxy applies to all windows started from that process. Separate Vivaldi profiles do not create separate proxy routes by themselves. Workspaces group tabs for convenience, not network isolation. For distinct routes, use separate proxy profiles in the extension and switch deliberately.

Vivaldi's built-in tracking and ad blocking features are content filters, not network proxies. A proxy also is not a guarantee of anonymity: sites still see browser fingerprints, cookies, and login sessions unless you manage those separately. Keep Vivaldi current, since updates occasionally move where the network panel lives.
