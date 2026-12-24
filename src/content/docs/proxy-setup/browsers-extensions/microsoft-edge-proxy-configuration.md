---
title: "Microsoft Edge Proxy Settings: Setup Guide"
description: "Set Microsoft Edge proxy settings through Windows, macOS, launch flags, extensions, or enterprise policy. Verify the connection."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/microsoft-edge-proxy-configuration"
primary_keyword: "microsoft edge proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies"
  - "https://chromium.googlesource.com/chromium/src/+/main/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "assign-proxy-to-browser-profiles"
  - "opera-browser-proxy-configuration"
  - "firefox-browser-proxy-configuration"
  - "brave-browser-proxy-configuration"
  - "vivaldi-browser-proxy-configuration"
  - "choosing-browser-proxy-extension"
  - "browser-extension-vs-system-proxy"
---

Microsoft Edge is built on Chromium, and that inheritance explains most of its proxy behavior. By default the browser follows the proxy configured for the operating system. It also accepts Chromium command-line switches and several enterprise policies. You do not need a separate Edge-specific proxy service. You need to decide whether the proxy should cover the whole computer or only this browser.

## Option 1: follow the system proxy

This is the default and the simplest path. On Windows, open Settings, go to Network and Internet, then Proxy. Under Manual proxy setup, turn on the proxy switch and enter the address and port. On macOS, open System Settings, select Network, open the active connection's details, and use the Proxies tab.

Edge also provides a shortcut to the right panel. Open `edge://settings/system`, which shows **System and performance**, click **System**, then **Open proxy settings**. These are the labels in Edge 159 on Linux; wording can differ on other platforms and versions.

![Microsoft Edge Settings on Linux, System and performance then System, with the Open proxy settings row](../../../../assets/screenshots/desktop-edge-settings-proxy.png)

The tradeoff is scope. A system proxy sends traffic from Edge and from any other application that respects system settings. Mail clients, update services, and command-line tools may suddenly use the same address. If you only want browser traffic to leave through a proxy, use a command-line flag or an extension instead.

## Option 2: launch Edge with a proxy flag

Chromium supports the `--proxy-server` switch. Close every Edge window first, then start the browser with the flag appended to the executable path. On Windows, the typical command is:

```powershell
"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" --proxy-server="http://proxy.example.com:8080"
```

On macOS:

```bash
open -a "Microsoft Edge" --args --proxy-server="http://proxy.example.com:8080"
```

For a SOCKS5 endpoint without a login, use `socks5://proxy.example.com:1080`. Edge cannot send a username and password over SOCKS5: a SOCKS5 endpoint that requires them fails with `ERR_SOCKS_CONNECTION_FAILED`. The scheme matters: if you omit it, Chromium assumes HTTP. To exclude local or internal hosts from the tunnel, add `--proxy-bypass-list="localhost;127.0.0.1;*.internal.example"`. Semantically, `--proxy-server` overrides the system proxy for that browser process only.

One limitation catches people out. The flag does not carry a username and password. If your proxy requires authentication, Edge shows a **Sign in to access this site** dialog and offers to save the password after a successful sign-in. If you decline, be ready to enter it again after a restart. A wrong password brings the empty dialog back without an error message. A proxy profile or extension can be more practical for authenticated endpoints. If you already have a dedicated proxy from a provider such as [ProxyJam](https://proxyjam.com/isp-proxies/), check whether it authenticates by username and password or by IP allowlist before choosing the launch-flag method.

![Microsoft Edge sign-in dialog for the proxy http://203.0.113.10:8080 with user name proxy_user and a masked password](../../../../assets/screenshots/desktop-edge-proxy-login.png)

You can make the flag persistent by editing the Edge shortcut's Target field, or by creating a launcher script. Remember that an Edge update or a re-created shortcut may discard the edit.

## Option 3: manage the proxy through an extension

Extensions such as SwitchyOmega and its maintained fork ZeroOmega give Chromium browsers named proxy profiles, per-site switching, and PAC support. They are the usual choice when separate tasks need different endpoints: one profile for a client account, another for local browsing, and a direct connection for internal tools.

Install the extension from the Edge Add-ons store or, if it is published there, the Chrome Web Store. Create a proxy profile, enter the scheme, host and port, add credentials through the lock button, and click **Apply changes**. Then select the profile from the toolbar menu. Verify the setup in a fresh tab, because some already-open connections may keep the previous route until reloaded.

An extension changes only traffic handled by the browser. It cannot configure Windows updates, command-line tools, or another browser. It also has broad permissions over network requests, so install extensions you trust and review the permissions prompt carefully.

## Option 4: enterprise policies

Managed devices can set the proxy centrally through the `ProxySettings` and `ProxyMode` policies in Microsoft Edge. `ProxyMode` selects the strategy, for example `fixed_servers`, `auto_detect`, or `direct`, while `ProxySettings` supplies the server and bypass rules. Administrators deliver these through Windows Group Policy, the registry, or platform configuration profiles on macOS and Linux.

If a work computer ignores the settings you enter, a policy is a likely cause. Policies take precedence over user preferences and often appear as grayed-out controls. Check `edge://policy` to see which proxy-related policies are active. On a personal machine, no policy should be present unless you or an administrator added one.

## Verify the exit address

Open a new tab and visit an IP echo page such as `https://api.ipify.org` or `https://ipinfo.io/json`. Write down the address and compare it with the endpoint listed in your provider dashboard. If the page still shows your regular address, work through these checks in order:

1. Confirm the proxy host and port by testing them outside Edge, for example with `curl -x http://user:pass@host:port https://api.ipify.org`.
2. Make sure the proxy scheme matches the port. A SOCKS5 port used with `http://` fails quietly in some interfaces.
3. Quit every Edge process and relaunch, so that the launch flag is really applied.
4. Look at `edge://policy` for an overriding policy.
5. For extensions, confirm the intended profile is active and that the target site does not match a direct rule.

A 407 response in the network log means the proxy was reached but rejected the credentials. A connection timeout usually means the host, port, or firewall is wrong, or the provider requires your public IP to be allowlisted.

Tested on 2026-12-23: Microsoft Edge 159.0.4402.72 on Linux, against a local authenticated test proxy. The test covered the launch flag, the sign-in dialog and the settings path, not extensions, policies, Windows or macOS.

## Turn the proxy off in Edge

- **System proxy:** open `edge://settings/system`, click **System**, then **Open proxy settings**, and switch the manual proxy off. Other apps that follow the system proxy change too.
- **Launch flag:** close every Edge window and start Edge from a shortcut without `--proxy-server`. Remove the flag from the shortcut's Target field if you added it there. To force a direct connection while a system proxy stays on, start Edge with `--no-proxy-server`.
- **Extension:** choose its direct or system profile, or disable it at `edge://extensions`.
- **Policy:** if `edge://policy` lists a proxy policy, only the administrator can remove it.

Reload the IP echo page to confirm that your own address is back.

## InPrivate windows and multiple profiles

InPrivate windows use the browser's proxy configuration. They do not automatically create a separate proxy route, and they do not hide the connection from the proxy operator. Separate Edge profiles share the same system or command-line proxy unless an extension applies profiles per window or per account. Plan accordingly if you maintain several signed-in identities on one machine.

Proxies change the network path; they do not change a site's terms of service or local law. Use them for legitimate regional access, testing, and account isolation, and respect rate limits on the sites you visit.

## FAQ

**Does Edge have its own built-in proxy settings?** Edge exposes a button that opens the operating system proxy dialog. Its own controls are Chromium launch flags, extensions, and enterprise policies.

**Can I use SOCKS5 with Edge?** Yes, without a username and password. Pass a `socks5://` URL to `--proxy-server`, or choose SOCKS5 in an extension profile. Chromium sends DNS queries through SOCKS5 proxies, so name resolution follows the exit location.

**Why does the flag stop working after I sign out?** Launch flags apply only to the process started with them. If you start Edge from the taskbar, the flag is absent. Use a dedicated shortcut or launcher.

**Is a proxy the same as Edge's built-in security features?** No. SmartScreen and similar features filter or warn about pages; a proxy changes the network route. They solve different problems and can be used together.
