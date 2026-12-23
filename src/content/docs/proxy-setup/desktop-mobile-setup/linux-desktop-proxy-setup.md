---
title: "Linux Proxy Settings and Environment Variables"
description: "Configure proxies for GNOME or KDE, package managers, and shell sessions on Linux, and avoid the common mismatch between GUI and CLI."
section: "desktop-mobile-setup"
slug: "proxy-setup/desktop-mobile-setup/linux-desktop-proxy-setup"
primary_keyword: "linux proxy settings"
search_intent: "informational"
last_reviewed: "2026-12-23"
sources:
  - "https://help.gnome.org/users/gnome-help/stable/net-proxy.html"
  - "https://manpages.debian.org/bookworm/apt/apt.conf.5.en.html"
  - "https://curl.se/docs/manpage.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=linux-desktop-proxy-setup"
related:
  - "linux-iptables-transparent-proxy"
  - "iphone-ipad-wifi-proxy-setup"
  - "android-wifi-proxy-setup"
  - "macos-network-proxy-setup"
  - "windows-system-proxy-setup"
---

On GNOME use **Settings > Network > Proxy**, and on KDE Plasma the Proxy page in System Settings. Terminal tools, package managers and services need their own settings, usually `http_proxy` and `HTTPS_PROXY`.

Unlike Windows or macOS, Linux has no single system proxy switch that every desktop and command line program respects. GNOME and KDE each expose a desktop proxy configuration that sandboxed apps and toolkit libraries may read, while shells, package managers, browsers, and services read environment variables or their own configuration files. A working setup therefore means configuring the layer your application actually uses, and then verifying the exit address instead of assuming it changed.

The examples below use a static residential (ISP) endpoint from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=linux-desktop-proxy-setup). Keep the host, port, and credentials from your dashboard ready; substitute them wherever `proxy.example.net:8080` appears.

## GNOME Settings

On GNOME 48, open **Settings > Network** and click the **Proxy** row (older releases label or place it differently). The **Network Proxy** switch turns the desktop proxy off or on, and **Configuration** offers two modes:

- **Manual:** enter a host and port for HTTP, HTTPS, FTP, and SOCKS, then list **Ignored Hosts**.
- **Automatic:** provide a PAC file address in **Configuration URL**.

For manual mode, turn on **Network Proxy** and set **Configuration** to **Manual**. Under **HTTP Proxy** and **HTTPS Proxy**, enter the host name or IP address (no `http://`) in **URL** and the number in **Port**, using the same endpoint for both if your provider does. Then click **Save**.

![GNOME Settings Proxy page in Manual mode with HTTP and HTTPS proxy 203.0.113.10 port 8080](../../../../assets/screenshots/desktop-gnome-network-proxy.png)

GNOME stores these values in `gsettings`, so you can also set them from a terminal:

```bash
gsettings set org.gnome.system.proxy mode 'manual'
gsettings set org.gnome.system.proxy.http host 'proxy.example.net'
gsettings set org.gnome.system.proxy.http port 8080
gsettings set org.gnome.system.proxy.https host 'proxy.example.net'
gsettings set org.gnome.system.proxy.https port 8080
gsettings set org.gnome.system.proxy ignore-hosts "['localhost', '127.0.0.0/8', '::1', '*.local']"
```

To clear it:

```bash
gsettings set org.gnome.system.proxy mode 'none'
```

These settings are read by GNOME applications and libraries that query the proxy resolver, including Firefox when set to use system proxy settings. They are not honored by curl, git, or most daemons run under systemd. The panel has no username or password fields. GNOME Web asked with an **Authentication Required** dialog on the first request, and asked again after a wrong password; a prompt like this is awkward for unattended jobs.

## KDE Plasma

KDE exposes its own proxy screen under **System Settings > Network > Proxy**. You can choose to use the environment variables, detect automatically, use a PAC script, or set a manual proxy per protocol. KDE stores these settings in its own configuration and applies them to KDE applications. If you use KDE, configure the same endpoint there as in your shell if you want both GUI and CLI tools routed.

## Environment variables for shells and tools

Set variables in your shell profile, such as `~/.profile` or `~/.bashrc`:

```bash
export http_proxy="http://user:password@proxy.example.net:8080"
export HTTP_PROXY="http://user:password@proxy.example.net:8080"
export HTTPS_PROXY="http://user:password@proxy.example.net:8080"
export ALL_PROXY="socks5h://user:password@proxy.example.net:1080"
export NO_PROXY="localhost,127.0.0.1,.local,192.168.0.0/16"
```

Set `http_proxy` in lowercase: curl ignores the uppercase `HTTP_PROXY` for `http://` addresses, while it does read `HTTPS_PROXY` and `ALL_PROXY` in uppercase. Other tools differ, so check yours. For SOCKS5, `socks5h://` resolves destination names on the proxy, while `socks5://` resolves locally. Working with an all-proxy variable alongside specific HTTP and HTTPS variables can confuse some programs, so remove `ALL_PROXY` if you do not need SOCKS.

For a system-wide default that affects login shells, add the exports to `/etc/environment` or a file in `/etc/profile.d/`. Graphical sessions launched from a display manager may start before those variables are read, so GNOME's settings panel remains the reliable path for GUI apps.

For systemd services, environment variables in your shell do nothing. Use a drop-in:

```ini
[Service]
Environment="HTTPS_PROXY=http://proxy.example.net:8080"
```

Then run `systemctl daemon-reload` and restart the service. For credentials, prefer an `EnvironmentFile` with restrictive permissions over inline values.

## Package managers and common tools

- **APT:** create `/etc/apt/apt.conf.d/80proxy` with `Acquire::http::Proxy "http://proxy.example.net:8080";` and the matching `https` line. Remove the file to revert.
- **snapd:** set `sudo snap set system proxy.http="http://proxy.example.net:8080"` and `proxy.https`.
- **Git:** `git config --global http.proxy http://proxy.example.net:8080` and `https.proxy`; unset with `--unset`.
- **curl:** reads `http_proxy` and `https_proxy`, or accepts `-x`.
- **Docker daemon:** configure `HTTP_PROXY` and `HTTPS_PROXY` through a systemd drop-in, and configure client proxy settings separately if required.

Suppose ProxyJam issues a username and password rather than an IP allowlist. The simplest route is an interactive prompt in your desktop app, or a credential helper in your shell. Avoid writing plaintext passwords into world-readable profile files. A local forwarder that holds the credentials and listens only on loopback is another option for tools with poor credential handling.

## Verify and debug

First test with curl explicitly:

```bash
curl -sS -x http://proxy.example.net:8080 https://api.ipify.org
```

The returned address should match the exit IP shown in your ProxyJam dashboard. Then test your shell environment:

```bash
env | grep -i proxy
curl -sS https://api.ipify.org
```

If `-x` works but the environment test does not, the variable is missing or misspelled, or the tool ignores it. For Firefox, check its proxy settings: it can follow system proxy settings, use a manual proxy, or connect directly. For Chromium-based browsers, command line flags such as `--proxy-server="http://proxy.example.net:8080"` override desktop settings.

To rule out DNS leakage with SOCKS5 or HTTP proxies, check what DNS resolution path your client takes. A browser that does DNS over HTTPS may resolve names locally even when the proxy is active. Test a geo-specific site and confirm the rendered region matches the endpoint.

Tested on 2026-12-23: GNOME Settings 48.4, GNOME Web 48.5 and curl 8.14.1 on Linux, against a local authenticated test proxy. The test covered the proxy panel, the `gsettings` commands and the shell variables, not KDE, APT, snapd, Git, Docker or systemd.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| GNOME proxy is set but `curl` goes direct | curl reads environment variables, not `gsettings` | Export `https_proxy` or pass `-x` |
| Works as your user, direct under `sudo` | `sudo` resets the environment | Configure the root tool itself, or use `sudo -E` for trusted commands |
| `apt` ignores the shell proxy | APT under `sudo` has its own configuration | Add `Acquire::http::Proxy` in `/etc/apt/apt.conf.d/` |
| A systemd service stays direct | Services do not read your shell profile | Add `Environment=` in a drop-in, reload and restart |
| A program misbehaves once `ALL_PROXY` is set | It conflicts with the HTTP and HTTPS variables | Unset `ALL_PROXY` unless you need SOCKS |
| Captive portal login page does not load | The request goes to the proxy | Disable the proxy until you have signed in |


## FAQ

**Is there a single Linux system proxy setting?** No. Desktop environments, browsers, package managers, and tools each read different sources. Configure what your workload uses and verify the result.

**Does ProxyJam support SOCKS5 on Linux tools?** Use whichever protocol your endpoint provides in the dashboard. The setup pattern is the same: export `ALL_PROXY` with `socks5h://`, or set the SOCKS host and port in your desktop proxy panel if it offers one.
