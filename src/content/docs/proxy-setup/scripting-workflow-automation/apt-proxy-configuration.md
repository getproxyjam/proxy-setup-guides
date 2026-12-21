---
title: "APT Proxy Setup: apt.conf.d, Per-Host Rules and Auth"
description: "Configure apt and apt-get to download through a proxy with Acquire::http::Proxy, per-host DIRECT rules, sudo-safe env vars and auth.conf credentials."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/apt-proxy-configuration"
primary_keyword: "apt proxy"
search_intent: "informational"
last_reviewed: "2026-12-21"
sources:
  - "https://manpages.debian.org/trixie/apt/apt-transport-http.1.en.html"
  - "https://manpages.debian.org/trixie/apt/apt.conf.5.en.html"
  - "https://manpages.debian.org/trixie/apt/apt_auth.conf.5.en.html"
  - "https://manpages.debian.org/trixie/apt/apt-config.8.en.html"
  - "https://www.sudo.ws/docs/man/1.8.32/sudoers.man/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=apt-proxy-configuration"
related:
  - "linux-desktop-proxy-setup"
  - "wget-proxy-configuration"
  - "curl-proxy-configuration"
  - "docker-daemon-container-proxy-setup"
---

APT does not read your shell proxy settings reliably, especially under `sudo`. The dependable way is a small file in `/etc/apt/apt.conf.d/` with an `Acquire::http::Proxy` line:

```bash
echo 'Acquire::http::Proxy "http://proxy.example.com:8080";' | sudo tee /etc/apt/apt.conf.d/95proxy
sudo apt-get update
```

For a single run with no file, pass the same option on the command line: `sudo apt-get -o Acquire::http::Proxy="http://proxy.example.com:8080" update`. The syntax below follows the Debian trixie manual pages (APT 3.0.4); Ubuntu uses the same APT options, though its version number differs. I did not run these commands on a Debian host in this review, so verify with the checks at the end.

## What APT accepts as a proxy

The `apt-transport-http` manual says APT-specific proxies are set with `Acquire::http::Proxy`, and host-specific ones with `Acquire::http::Proxy::host`. Values use the URI form `scheme://[[user][:pass]@]host[:port]/`, and the supported schemes are `http`, `https` and `socks5h` (SOCKS5 with DNS resolved on the proxy side). The special value `DIRECT` means no proxy. The environment variable `http_proxy` is supported for system-wide use, and `no_proxy` is honored as well.

If your provider offers both, as a [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=apt-proxy-configuration) static residential (ISP) proxy does with HTTP and SOCKS5, either the `http://` or the `socks5h://` form is valid for APT. `socks5h` is the only SOCKS spelling in the manual; do not write `socks5://`.

The manual documents the `http` option names. HTTPS repositories are normally configured with a matching `Acquire::https::Proxy` line, which is common in distribution Q&A but is not spelled out on that page, so confirm it with `apt-config dump` on your release.

## Config file layout

Fragments in `/etc/apt/apt.conf.d/` are read in alphanumeric order. A fragment must have no extension or `conf`, and its name may use only letters, digits, hyphen, underscore and period; otherwise APT prints a notice and skips it. A readable layout:

```text
Acquire::http::Proxy "http://proxy.example.com:8080";
Acquire::https::Proxy "http://proxy.example.com:8080";
Acquire::http::Proxy::deb.internal.example "DIRECT";
```

The third line sends one internal mirror straight out while everything else uses the proxy. The same shape appears in the manual's own example: `Proxy::example.org "DIRECT";`. Because each line is just a configuration item, `-o` on the command line can override any of them for one run.

## Why sudo seems to ignore your variables

`sudo apt update` runs as root, and by default `sudoers` resets the environment (the `env_reset` option), keeping only a short list unless `env_keep` says otherwise. So `export http_proxy=...` followed by `sudo apt update` often goes direct. Either set the config file above, or pass the variable through explicitly:

```bash
sudo env "http_proxy=$APT_PROXY_URL" apt-get update
```

This keeps the value for one command and does not edit any file.

## Credentials: where not to put them

Files in `apt.conf.d` must be readable by everyone, since APT clients need them. The `apt_auth.conf(5)` manual states that login information for a proxy or repository should not live in world-readable files and offers `/etc/apt/auth.conf` and `/etc/apt/auth.conf.d/*.conf` in a netrc-like format with restrictive permissions:

```bash
sudo install -m 600 /dev/null /etc/apt/auth.conf.d/proxy.conf
printf 'machine http://proxy.example.com login %s password %s\n' "$PROXY_USER" "$PROXY_PASS" | sudo tee /etc/apt/auth.conf.d/proxy.conf >/dev/null
```

Leave the credentials out of the proxy URI in `95proxy`. Note the format rule: with no protocol in the `machine` token, an entry matches only `https` and `tor+https`, so an `http://` proxy needs the `http://` prefix as above. I have not tested this entry against a live proxy, so check it against the debug output below. Percent-encode special characters if you ever embed credentials in the URI itself.

One security note from the transport manual: plain HTTP can be observed by an attacker on the path, but cannot be used to tamper with package contents, because APT verifies signatures independently of the transport.

## Verify APT is using the proxy

Show the configuration APT actually resolved:

```bash
apt-config dump | grep -i proxy
```

Then watch the downloads with the HTTP debug option documented in `apt.conf(5)`:

```bash
sudo apt-get -o Debug::Acquire::http=true update
```

Use `Debug::Acquire::https=true` for HTTPS sources. The output shows the connection and request lines for each fetch; if the proxy host and port you configured do not appear, a different file is overriding yours. Search for leftovers with:

```bash
grep -ri proxy /etc/apt/apt.conf /etc/apt/apt.conf.d/
```

Installers and cloud images sometimes drop their own proxy fragment, and later filenames win.

## Common errors

These are typical messages, not output captured for this guide.

- **`407  Proxy Authentication Required`.** The proxy rejected the credentials. Check `auth.conf` and the machine token.
- **`Could not connect to proxy.example.com:8080 ... Connection refused`.** Wrong host or port, or the proxy is down.
- **`Could not resolve` for the proxy or repository host.** Check the proxy hostname resolves on the machine with `getent hosts proxy.example.com`.
- **Fetches still go direct.** A `DIRECT` rule or `no_proxy` entry matches the host, or the `https` line is missing.

## Undo

```bash
sudo rm /etc/apt/apt.conf.d/95proxy /etc/apt/auth.conf.d/proxy.conf
apt-config dump | grep -i proxy
```

An empty result means APT is back to direct connections. Proxy plans and prices are listed on the [ProxyJam pricing page](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=apt-proxy-configuration). For desktop-wide settings see the [Linux proxy guide](../../desktop-mobile-setup/linux-desktop-proxy-setup/).
