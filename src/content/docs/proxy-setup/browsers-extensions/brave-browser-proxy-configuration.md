---
title: "Brave Proxy Settings: System and Extensions"
description: "Configure Brave proxy settings on Windows, macOS, or Linux. Compare system settings, Chromium flags, and extensions, then check DNS and the public exit IP."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/brave-browser-proxy-configuration"
primary_keyword: "brave proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://chromium.googlesource.com/chromium/src/+/main/net/docs/proxy.md"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=brave-browser-proxy-configuration"
related:
  - "browser-automation-studio-proxy-action"
  - "choosing-browser-proxy-extension"
  - "firefox-browser-proxy-configuration"
  - "vivaldi-browser-proxy-configuration"
  - "opera-browser-proxy-configuration"
  - "switchyomega-zeroomega-browser-profiles"
---

Brave is a Chromium-based browser, so its proxy options mirror Chromium's: it follows the operating system by default, accepts `--proxy-server` launch switches, and allows extensions that use the browser proxy API. Brave's own settings pages do not include a dedicated proxy editor. The Shields panel controls content blocking and privacy features, not the network path, so blocking an ad tracker is a different action from routing requests through a proxy.

This guide covers the three ways to set a proxy in Brave, how to verify it, and the small quirks that are specific to Brave.

## Check the default: system or environment proxy

Out of the box, Brave asks the operating system for proxy settings. On Windows, open Settings, Network and Internet, Proxy, then use Manual proxy setup to add the host and port. On macOS, open System Settings, Network, select the connected interface, click Details, then Proxies. Enable Web proxy, Secure web proxy, or SOCKS proxy according to the endpoint you received.

On Linux, Brave checks the desktop environment's proxy settings and, depending on how it was launched, environment variables such as `http_proxy`, `https_proxy`, and `all_proxy`. Desktop launchers may not inherit variables from your terminal profile, so a browser started from the applications menu can behave differently from one started in a shell. That difference explains many "it works in Firefox but not Brave" reports.

Brave also exposes a shortcut to the system dialog. Open `brave://settings/system` and click **Open your computer's proxy settings**. This saves navigation on Windows and macOS and makes clear that the actual values live outside the browser. On Linux without a supported desktop environment, the button opens a Proxy Configuration Help page (`brave://linux-proxy-config`) that points you to command line flags and environment variables.

![Brave Settings, System page on Linux with the Open your computer's proxy settings row](../../../../assets/screenshots/desktop-brave-settings-system.png)

The advantage of system-level configuration is consistency across applications. The disadvantage is scope: other programs use the same route, and a change made for one browser task can affect everything on the machine.

## Use a launch flag for a Brave-only proxy

Chromium's `--proxy-server` switch works in Brave. Quit every Brave window first, then start the browser from a terminal or a modified shortcut.

Windows:

```powershell
"C:\Program Files\BraveSoftware\Brave-Browser\Application\brave.exe" --proxy-server="http://proxy.example.com:8080"
```

macOS:

```bash
open -a "Brave Browser" --args --proxy-server="http://proxy.example.com:8080"
```

Linux:

```bash
brave-browser --proxy-server="socks5://proxy.example.com:1080"
```

Use `http://`, `https://`, or `socks5://` to match the proxy scheme, not the target site's URL. A common mistake is choosing `https://` because the websites you visit use HTTPS. If the provider gave you an HTTP proxy listener, use `http://`. Brave cannot send a username and password to a SOCKS5 proxy: against a SOCKS5 endpoint that requires a login, the page fails with `ERR_SOCKS_CONNECTION_FAILED` and no dialog appears. Use the HTTP listener for an endpoint with a login, or SOCKS5 with IP allowlisting. Add bypass rules with `--proxy-bypass-list="localhost;127.0.0.1;*.corp.example"` so local resources do not go through the endpoint.

The flag overrides system settings for that process. It does not include proxy credentials, so Brave shows a **Sign in** dialog when the proxy asks for them. After a successful sign-in Brave offers to save the password; if you do not save it, expect the dialog again after a restart. A wrong password produces no error message: the empty dialog simply comes back, and **Cancel** leaves a blank page.

![Brave Sign in dialog for the proxy http://203.0.113.10:8080 with user name proxy_user and a masked password](../../../../assets/screenshots/desktop-brave-proxy-login.png)

If you use a launcher, verify that an existing Brave process is not still running in the background. A new invocation often forwards to the resident process and the new flag is ignored. Check the task manager or quit Brave completely from the menu before relaunching.

## Use an extension for multiple endpoints

When different tabs or tasks need different proxies, use a Chromium-compatible extension such as SwitchyOmega or ZeroOmega. Create a Proxy Profile with the scheme, server and port, add credentials through the lock button, and click **Apply changes**. Then select that profile from the toolbar menu; Direct and System Proxy are listed there too.

Install it from the Chrome Web Store, which Brave supports with a warning that extensions are not reviewed by Brave. That warning is not a technical blocker, but it is a reminder to check the extension's publisher and permissions. A proxy extension can observe and modify browser requests, so only install one you trust.

Extensions are useful for account separation: one proxy profile can point to a static residential endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=brave-browser-proxy-configuration) for a work portal, while another leaves local sites direct. Keep in mind that Brave profiles share the browser process. An extension's proxy setting applies to the whole profile unless it uses rules by hostname. Opening a second Brave profile does not automatically isolate network routes.

## Verify the route and DNS behavior

After any configuration, open a new window and visit `https://api.ipify.org` or `https://ipinfo.io/json`. Compare the returned address with the endpoint in your provider dashboard. If both your direct and proxied checks show the same address, the proxy is not in use.

Then test name resolution if it matters. With SOCKS5, Chromium resolves hostnames through the proxy, so the proxy sees the requested domain and performs the lookup. With an HTTP proxy, the browser sends the target hostname in the request or `CONNECT` line, but local DNS may still be involved for some connections. A DNS leak test page shows which resolver the target observed. Do not assume every protocol hides local DNS; choose the protocol and settings that fit your goal.

Tested on 2026-12-23: Brave 1.101.68 (Chromium 159) on Linux, against a local authenticated test proxy. The test covered the launch flag, environment variables, the sign-in dialog and the settings button, not extensions, Tor windows, Windows or macOS.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `ERR_SOCKS_CONNECTION_FAILED` | The SOCKS5 endpoint requires a username and password, which Brave cannot send | Use the HTTP listener, or allowlist your IP |
| The Sign in dialog keeps coming back | Wrong username or password | Copy both again from your dashboard |
| Works from a terminal launch but not from the application menu on Linux | The desktop launcher does not inherit your proxy environment variables | Set the desktop proxy or add the flag to the launcher |
| A Tor private window shows a different address | Tor windows follow their own routing | Test in a normal window |
| Flags and settings are ignored on a work device | A policy overrides them | Check `brave://policy` |

If none of these applies, test the same endpoint with `curl -x http://user:pass@host:port https://api.ipify.org`. A failure there points to the endpoint rather than the browser.

## Brave-specific points worth knowing

Brave's Tor windows (**New private window with Tor** in the menu) are a separate feature from a conventional proxy. Do not confuse the two. An HTTP or SOCKS5 proxy you configure through system settings is used by regular Brave windows; the Tor window follows its own routing rules. If you need a specific commercial proxy for a task, use a normal or private window with the proxy configuration rather than assuming the Tor window will use it.

Shields can change what a site sees locally, for example by blocking scripts or canvases, but it does not change your IP address or the proxy exit. Conversely, a proxy does not make your browser fingerprint identical to another user's. Use each tool for the job it actually performs.

Finally, proxies do not override website terms, access controls, or local law. Use them for legitimate regional testing, privacy between your browser and the network, or separating work and personal sessions, and respect the limits of the sites you visit.
