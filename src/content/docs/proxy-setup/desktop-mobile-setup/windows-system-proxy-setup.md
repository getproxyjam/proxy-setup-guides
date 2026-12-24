---
title: "Windows Proxy Settings: Apps and WinHTTP"
description: "Configure the Windows system proxy, WinHTTP, and environment variables, then verify which apps actually use the endpoint."
section: "desktop-mobile-setup"
slug: "proxy-setup/desktop-mobile-setup/windows-system-proxy-setup"
primary_keyword: "windows proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-24"
sources:
  - "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/netsh-winhttp"
  - "https://learn.microsoft.com/en-us/windows/win32/wininet/using-wininet"
  - "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/invoke-webrequest"
  - "https://proxyjam.com/isp-proxies/"
related:
  - "samsung-galaxy-wifi-proxy-setup"
  - "macos-network-proxy-setup"
  - "linux-iptables-transparent-proxy"
  - "linux-desktop-proxy-setup"
  - "fiddler-classic-upstream-proxy"
  - "csharp-httpclient-proxy-configuration"
---

Go to **Settings > Network & internet > Proxy**, click **Set up** under manual proxy, turn on **Use a proxy server** and enter the address and port. Services using WinHTTP and most terminal tools need `netsh winhttp` or environment variables instead.

Windows does not have one proxy setting that every program obeys. The Settings app changes a per-user configuration that WinINet and many desktop applications read. Services and command line tools may use WinHTTP, .NET, curl, or environment variables instead, and each looks in a different place. If you set the proxy in Settings and a terminal command still connects directly, the endpoint is usually fine and the client is reading a different configuration layer.

This guide covers the three main layers for a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/): Windows Settings, WinHTTP, and process environment variables. Keep the proxy host, port, and credentials from your dashboard available.

## Layer 1: the Settings app (WinINet and user apps)

1. Open **Settings > Network & internet > Proxy**.
2. Under **Automatic proxy setup**, note whether **Automatically detect settings** is on. It uses WPAD to find a proxy, which can override your expectations on corporate or public networks. Turn it off for predictable testing.
3. Under **Manual proxy setup**, click **Set up** next to **Use a proxy server**.
4. Turn on **Use a proxy server**.
5. Enter the **Proxy IP address** (hostname or IP) and **Port**.
6. In **Do not use the proxy server for local (intranet) addresses**, add addresses such as `localhost;127.0.0.1;*.local;192.168.*`. Windows uses semicolons in this field, unlike comma-separated lists in some other systems.
7. Click **Save**.

This stores values in the current user's registry under `HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings` (`ProxyEnable`, `ProxyServer`, `ProxyOverride`). The UI has no separate username and password fields. When a client connects through an authenticated proxy, Windows normally shows a credential prompt, or the app supplies credentials from its own settings. For unattended machines, avoid relying on a saved prompt; use a client that takes credentials explicitly or an endpoint that authenticates by IP allowlist.

Edge, Chrome (on Windows it reads the system proxy by default), Office, and many .NET desktop apps follow this layer. Windows services, scheduled tasks running as SYSTEM, and some development tools do not.

## Layer 2: WinHTTP for services and system tools

WinHTTP has its own machine-wide configuration. Open an elevated Command Prompt or PowerShell and inspect it:

```cmd
netsh winhttp show proxy
```

The default is `Direct access (no proxy server)`. To set HTTP and HTTPS to the same endpoint:

```cmd
netsh winhttp set proxy proxy-server="http=proxy.example.net:8080;https=proxy.example.net:8080" bypass-list="localhost;127.0.0.1;<local>"
```

WinHTTP does not read the per-user Settings proxy, and it does not prompt interactively for proxy credentials in the same way WinINet does. Some Microsoft installers and system services use it. Reset to direct access when you finish testing:

```cmd
netsh winhttp reset proxy
```

Also check whether a proxy is configured through a WinHTTP PAC URL or a `WinHttpSettings` registry policy. On managed machines, Group Policy can lock this layer.

## Layer 3: environment variables for terminals

Command line tools such as curl, Git, Python requests, Node.js libraries, and package managers often read environment variables first:

```powershell
$env:HTTP_PROXY = "http://user:password@proxy.example.net:8080"
$env:HTTPS_PROXY = "http://user:password@proxy.example.net:8080"
$env:NO_PROXY = "localhost,127.0.0.1,.internal.example"
```

```cmd
set HTTP_PROXY=http://user:password@proxy.example.net:8080
set HTTPS_PROXY=http://user:password@proxy.example.net:8080
set NO_PROXY=localhost,127.0.0.1,.internal.example
```

The PowerShell form lasts for the current session. For a permanent user variable, use **System Properties > Environment Variables**, or `[Environment]::SetEnvironmentVariable("HTTPS_PROXY", "...", "User")`. Use the lowercase or uppercase names according to the tool; most accept both, but a few older libraries check only lowercase. Do not commit scripts containing credentials, and prefer a credential prompt or a protected secret store when the tool supports it.

PowerShell's `Invoke-WebRequest` can also take an explicit proxy:

```powershell
Invoke-WebRequest https://api.ipify.org -Proxy "http://proxy.example.net:8080"
```

Windows PowerShell 5.1 and PowerShell 7 differ in how they pick up system proxy settings, so pass `-Proxy` or set environment variables when you need certainty. The `curl.exe` shipped with Windows 11 reads `http_proxy` and `https_proxy`; pass `-x` to override them for one command.

## Turn the proxy off in Windows

Clear each layer you changed:

1. **Settings:** open **Settings > Network & internet > Proxy**, open the manual proxy entry, and turn off **Use a proxy server**. If a script address is set under automatic setup, turn off **Use setup script** too.
2. **WinHTTP:** run `netsh winhttp reset proxy` in an elevated prompt.
3. **Environment variables:** remove them from the current PowerShell session and from your user profile:

```powershell
Remove-Item Env:HTTP_PROXY, Env:HTTPS_PROXY -ErrorAction SilentlyContinue
[Environment]::SetEnvironmentVariable("HTTP_PROXY", $null, "User")
[Environment]::SetEnvironmentVariable("HTTPS_PROXY", $null, "User")
```

Open a new terminal afterwards. If the proxy switches itself back on, a VPN client, a script or Group Policy is setting it.

## Verify the route

Test each layer separately so you know which one is active:

```powershell
curl.exe -s https://api.ipify.org
```

Run this before and after enabling the proxy. The second result should match the exit IP in your ProxyJam dashboard. Then check a browser page and a service command, for example `winget` or a scheduled script, because those may exercise different layers. For a stricter check, visit a header echo site and compare the reported address with a direct request.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| Browser is proxied, terminal is not | The tool does not read the Settings proxy | Set `HTTPS_PROXY` in that shell or pass the tool's proxy flag |
| A Windows service still connects directly | WinHTTP has a separate machine-wide setting | Check `netsh winhttp show proxy` |
| 407 responses | The endpoint needs credentials and the client did not send them | Answer the prompt, or remove a wrong saved entry in Credential Manager |
| Intranet names go to the proxy | They are missing from the exceptions | Add them, separated by semicolons |
| Settings revert after sign-in | A VPN client, script or Group Policy rewrites them | Check the value after restart and ask the administrator |
| Store app cannot reach a debugging proxy on `127.0.0.1` | Loopback isolation for UWP apps | Add a `CheckNetIsolation` loopback exemption for development profiles only |


## FAQ

**Does the Windows Settings proxy apply to all users?** No. It is stored per user. WinHTTP is separate and machine-wide, and environment variables can be per session, per user, or per system.

**Where do I put username and password?** The Settings app does not store them. Enter them when prompted, or configure the client tool with explicit credentials or URL-embedded credentials where the tool supports it.

**Can Windows use a SOCKS5 proxy?** Individual applications such as browsers or curl support SOCKS5. The Settings manual form and WinHTTP are designed for HTTP proxies; check the specific client before assuming SOCKS5 support.
