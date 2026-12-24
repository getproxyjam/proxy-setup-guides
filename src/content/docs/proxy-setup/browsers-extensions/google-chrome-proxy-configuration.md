---
title: "Chrome Proxy Settings: System, CLI, and PAC"
description: "Configure Google Chrome proxy settings through OS controls, launch flags, PAC scripts, or browser extensions, and diagnose proxy connection errors."
section: "browsers-extensions"
slug: "proxy-setup/browsers-extensions/google-chrome-proxy-configuration"
primary_keyword: "chrome proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/base/net_error_list.h"
  - "https://chromium.googlesource.com/chromium/src/+/HEAD/net/docs/proxy.md"
  - "https://chromeenterprise.google/policies/#ProxySettings"
  - "https://proxyjam.com/isp-proxies/"
  - "https://proxyjam.com/browser-extension/"
related:
  - "foxyproxy-browser-extension-setup"
  - "choosing-browser-proxy-extension"
  - "microsoft-edge-proxy-configuration"
  - "firefox-browser-proxy-configuration"
  - "browser-extension-vs-system-proxy"
---

Google Chrome does not include an independent proxy configuration dialog inside its settings pages. Clicking **Settings > System > Open your computer's proxy settings** hands control to Windows, macOS, or your Linux desktop environment, which changes routing for every other application on the machine that follows the system network stack.

When you only want Chrome to use a proxy, or when you need one Chrome window on a dedicated static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/) while the rest of your workstation stays on its local connection, pick one of three Chrome-specific paths: a browser extension, command-line flags paired with a separate user data directory, or an enterprise policy.

## Choose the right configuration layer

| Method | Scope | Authenticated HTTP proxy | Authenticated SOCKS5 proxy | Best fit |
|---|---|---|---|---|
| OS proxy button in Chrome | Whole user session on the OS | Browser prompts on HTTP 407 | Unsupported by Chromium | Corporate workstation gateways |
| Browser proxy extension | Current Chrome profile only | Handled in extension storage | Depends on protocol or IP allowlist | Quick switching and everyday QA |
| `--proxy-server` CLI flag | One isolated Chrome process | Browser prompts on HTTP 407 | Unsupported (IP allowlist only) | Automated tests and repeatable debug runs |
| `ProxySettings` policy | Managed Chrome profiles or device | Browser prompts or Kerberos/NTLM | Unsupported | IT-managed fleets |

Two rules in Chromium's network stack trip people up immediately:

1. **No inline credentials in proxy strings.** Do not put a username or password in `--proxy-server`. In our test Chrome rejected the whole string `http://user:pass@proxy.example.com:8080` and every page failed with `ERR_NO_SUPPORTED_PROXIES`. Pass only the host and port; Chrome then asks for the login after a standard `407 Proxy Authentication Required` challenge from an HTTP or HTTPS proxy.
2. **No native SOCKS5 username/password authentication.** Chromium implements RFC 1928 SOCKS5 for TCP streams and always resolves DNS on the proxy side, yet it implements zero SOCKS5 authentication methods. If your SOCKS5 endpoint requires a username and password, connect over HTTP `CONNECT` instead, allowlist your public IP in your provider dashboard, or forward through a local client that handles SOCKS5 credentials.

## Path 1: System proxy settings from Chrome

Use this path only when you intend other system-aware software (such as Safari, Edge, or desktop wrappers) to share the same exit IP.

1. Open Chrome and go to `chrome://settings/system`.
2. Select **Open your computer's proxy settings**.
3. Complete the platform dialog:
   - **Windows:** enable **Use a proxy server** under Manual proxy setup, enter the host and port, add local exclusions, and click **Save**.
   - **macOS:** open the active Wi-Fi or Ethernet service, click **Details > Proxies**, enable **Web Proxy (HTTP)** and **Secure Web Proxy (HTTPS)** with the same host and port, and click **OK**.
   - **GNOME on Linux:** open **Settings > Network > Proxy**, switch to **Manual**, and populate the HTTP, HTTPS, or SOCKS host and port fields.
4. Open a fresh tab in Chrome and load an external HTTPS site. For an HTTP proxy protected by Basic authentication, Chrome displays a sign-in dialog once for the session.

![Chromium Settings, System page on Linux with the Open your computer's proxy settings row](../../../../assets/screenshots/chromium-settings-system-proxy.png)

## Path 2: Per-instance CLI flags without touching the OS

Launching Chrome with `--proxy-server` overrides the operating system proxy for that browser process alone. Always pair it with `--user-data-dir` pointing to a dedicated folder. Without a separate data directory, if any Chrome window is already open, the new command simply hands a new tab to the running process and silently drops your proxy flags.

On macOS:

```bash
/Applications/Google\ Chrome.app/Contents/MacOS/Google\ Chrome \
  --user-data-dir="$HOME/.chrome-proxy-qa" \
  --proxy-server="http://proxy.example.com:8080" \
  --proxy-bypass-list="*.internal.example;192.168.0.0/16"
```

On Linux:

```bash
google-chrome \
  --user-data-dir="$HOME/.chrome-proxy-qa" \
  --proxy-server="socks5://198.51.100.24:1080"
```

On Windows PowerShell:

```powershell
& "$env:ProgramFiles\Google\Chrome\Application\chrome.exe" `
  --user-data-dir="$env:LOCALAPPDATA\ChromeProxyQA" `
  --proxy-server="http://proxy.example.com:8080"
```

Useful details of `--proxy-server` and `--proxy-bypass-list`:

- **Single URI vs scheme map.** A single value like `http://proxy.example.com:8080` routes both `http://` and `https://` requests (using `CONNECT` for TLS) plus `ws://` and `wss://` WebSockets. A semicolon-separated map such as `http=http://p1.example.com:8080;https=http://p2.example.com:8080` splits traffic by target URL scheme.
- **HTTPS proxy transport.** Prefixing `https://proxy.example.com:8443` encrypts the connection between Chrome and the proxy server itself with TLS, hiding `CONNECT` target hostnames on your local LAN. Only use `https://` when the proxy port itself terminates TLS; most commercial HTTP proxies listen on plain TCP and expect `http://` even when visiting `https://` websites.
- **Implicit localhost bypass.** Since Chrome 72, Chromium automatically sends `localhost`, `*.localhost`, `127.0.0.1/8`, `[::1]`, and `169.254.0.0/16` directly for security reasons. If you are testing a remote environment's `localhost` through a proxy tunnel and intentionally want loopback proxied, pass `--proxy-bypass-list="<-loopback>"`.
- **CIDR rules match IP literals only.** Chrome decides the proxy route before running DNS. A bypass rule like `10.0.0.0/8` matches `http://10.1.2.3/` in the address bar, yet `http://intranet.corp/` still goes to the proxy even if it resolves to `10.1.2.3`. When you need routing decisions based on resolved IPs, write a PAC script with `dnsResolve()`.

## Path 3: Browser extension per Chrome profile

Each Chrome profile maintains its own extensions and cookies. Installing the [ProxyJam browser extension](https://proxyjam.com/browser-extension/) or a rule-based manager such as FoxyProxy inside a dedicated Chrome profile keeps proxy routing and credentials scoped to that profile without terminal commands.

Extensions rely on Chrome's `chrome.proxy` API. Under Manifest V3, an extension can assign a fixed proxy server or generate an in-memory PAC script for domain rules, and it can answer `407` challenges automatically for HTTP and HTTPS proxies through `webRequest.onAuthRequired`. Note that `chrome.proxy` still runs atop Chromium's socket layer, so an extension cannot add username/password authentication to a raw SOCKS5 socket inside Chrome.

## Turn the proxy off in Chrome

Undo it in the layer where you set it:

- **System proxy:** open `chrome://settings/system`, select **Open your computer's proxy settings**, and switch off **Use a proxy server** on Windows, both web proxy entries on macOS, or choose **Disabled** in GNOME. This also affects other apps that follow the system proxy.
- **Command-line flag:** close that Chrome window and start Chrome normally. The flag is not saved. To force a direct connection while a system proxy stays on, start Chrome with `--no-proxy-server` and its own `--user-data-dir`.
- **Extension:** switch it to its direct or system mode, or disable it at `chrome://extensions`.
- **Policy:** only the administrator who set it can remove it.

Then reload `https://api.ipify.org`. It should show your own address again.

## Inspect active state and clear cached bad proxies

When a proxy fails a TCP connection or proxy DNS lookup, Chrome marks that proxy identifier as "bad" for five minutes and moves it behind fallback entries. If you fix a typo or allowlist your IP and Chrome still refuses to use the proxy, clear its internal state:

1. Open `chrome://net-internals/#proxy` and click **Re-apply settings** followed by **Clear bad proxies**. The buttons give no visual toast; that is normal.
2. Open `chrome://policy` if settings appear locked. Look for `ProxyMode`, `ProxyServer`, or `ProxySettings`, or a warning banner saying an extension controls your proxy.
3. Visit `https://api.ipify.org` and verify that the returned IPv4 or IPv6 address matches the endpoint assigned in your ProxyJam dashboard.
4. For deep connection failures, open `chrome://net-export/`, start logging to disk, reproduce the failed tab load, stop capture, and inspect the JSON file in the Chromium NetLog Viewer under the **Proxy** and **Events** tabs.

![Chromium net-internals Proxy page with the Re-apply settings and Clear bad proxies buttons](../../../../assets/screenshots/chromium-net-internals-proxy.png)

Tested on 2026-12-24: Google Chrome 159.0.8154.112 on Linux, against a local authenticated test proxy. The test covered launch flags, the bypass list, the sign-in dialog, the proxy policy and the error codes, not extensions, Windows or macOS.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `ERR_PROXY_CONNECTION_FAILED` | Chrome could not resolve or open a connection to the proxy | Check host, port and firewall; do not use `https://` for a plain HTTP proxy port |
| `ERR_TUNNEL_CONNECTION_FAILED` | The HTTP proxy did not open the `CONNECT` tunnel | Check account status, allowlist and destination port restrictions with curl `-v` |
| `ERR_SOCKS_CONNECTION_FAILED` | The SOCKS5 server demands a login, or did not answer as SOCKS5 | Match the scheme to the port; use HTTP for authenticated endpoints. A wrong protocol can also show as a timeout or an empty response |
| `ERR_NO_SUPPORTED_PROXIES` | The proxy string contains a username and password | Pass only the scheme, host and port |
| `ERR_PROXY_AUTH_UNSUPPORTED` | The proxy asks for an authentication method Chrome does not support | Use a Basic authentication endpoint |
| `ERR_MANDATORY_PROXY_CONFIGURATION_FAILED` | A mandatory PAC script could not be fetched, parsed or run | Fix the PAC URL or script, then use **Re-apply settings** |

## Operational boundaries

Static residential endpoints work well in Chrome when one browser profile needs a consistent regional address across logins and multi-step QA checks. Changing the network exit does not isolate cookies, `localStorage`, or browser cache; keep separate Chrome profiles for separate environments. Always follow the target website's terms of service and applicable law.
