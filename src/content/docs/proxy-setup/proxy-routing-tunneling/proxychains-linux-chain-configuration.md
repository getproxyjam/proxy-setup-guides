---
title: "ProxyChains Setup on Linux: Modes and DNS"
description: "Configure ProxyChains-NG on Linux, choose a chain mode, control DNS, and check which programs cannot use LD_PRELOAD."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/proxychains-linux-chain-configuration"
primary_keyword: "proxychains"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://github.com/rofl0r/proxychains-ng"
  - "https://raw.githubusercontent.com/rofl0r/proxychains-ng/master/README"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxychains-linux-chain-configuration"
related:
  - "openvpn-client-http-socks-proxy"
  - "socks5-proxy-configuration-fields"
  - "proxifier-proxy-rules-dns-setup"
---

ProxyChains is a Linux and Unix tool that forces dynamically linked programs to use a proxy without changing the program itself. It preloads a library through `LD_PRELOAD` and hooks libc functions such as `connect` and name lookup routines. Every TCP connection the process opens is redirected through the configured proxy chain.

The maintained implementation is ProxyChains-NG (`proxychains4`). It supports SOCKS4, SOCKS4a, SOCKS5, and HTTP proxies and handles TCP only. UDP and ICMP are not proxied, DNS behavior depends on the `proxy_dns` option and the program, and statically linked binaries cannot be captured.

This guide covers installation, the configuration file, chain modes, DNS, and verification on a typical Debian or Ubuntu system. Proxy endpoints can be local proxies or a remote SOCKS5/HTTP endpoint such as a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxychains-linux-chain-configuration).

## Installation and config file location

Most distributions ship a package:

```bash
sudo apt install proxychains4
```

On Arch Linux the package is `proxychains-ng`. You can also build from source using the instructions in the project README. After installation, the command is usually `proxychains4`; some distributions also provide a `proxychains` symlink.

The configuration file is read from `/etc/proxychains.conf` by default, but many setups use `/etc/proxychains4.conf`. The binary checks a small list of standard paths and then a user config. To see which file your build uses or to force one explicitly:

```bash
proxychains4 -f ~/.proxychains/proxychains.conf curl https://api.ipify.org
```

The environment variable `PROXYCHAINS_CONF_FILE` can also point to a specific configuration file, which is useful in scripts. Copy the default config to your home directory before editing, so package upgrades do not overwrite or conflict with your changes.

## Configuration structure

The config has general settings at the top, a chain mode section, and a proxy list at the bottom. Key options include `dynamic_chain`, `strict_chain`, or `random_chain` (choose one), `proxy_dns` for remote name resolution, `chain_len` for random mode, timeout values in milliseconds, and `[ProxyList]` with one proxy per line as `type host port [user pass]`. Comment out options you do not want. A minimal configuration looks like:

```text
dynamic_chain
proxy_dns
tcp_read_time_out 15000
tcp_connect_time_out 8000

[ProxyList]
socks5 203.0.113.10 1080 user pass
http 127.0.0.1 8080
```

Proxy types accepted in the list include `socks4`, `socks5`, and `http`. For authenticated SOCKS5, append the username and password after the port. If the password contains spaces or shell special characters, be careful with quoting rules; the config parser splits on whitespace, so prefer credentials without spaces or use a local authenticating proxy that injects them.

## Chain modes explained

**dynamic_chain** skips dead proxies and continues with the next one, so connections still succeed if one listed proxy is down. **strict_chain** requires every listed proxy to be available in order, which is useful when you must verify a specific path. **random_chain** picks `chain_len` proxies at random per connection, changing the exit path unpredictably; it is rarely suitable for a single static endpoint.

With one upstream proxy, dynamic and strict behave similarly, but strict states intent more clearly. Test each hop before chaining several proxies. For local Tor, the common entry is `socks5 127.0.0.1 9050`.

## DNS behavior

`proxy_dns` asks ProxyChains to intercept name resolution and pass hostnames to the proxy chain for SOCKS5/HTTP proxies that support remote resolution. In practice:

- With `proxy_dns` enabled, SOCKS5 proxies can receive the hostname and resolve it on the proxy side, which avoids local DNS leaks for supported lookup paths.
- Some applications perform DNS in ways that bypass the hooked functions, for example custom resolvers or programs that read `/etc/resolv.conf` directly and send raw DNS packets. Those lookups may still leak or fail.
- With `proxy_dns` disabled, names are resolved locally before the connection is proxied, so the local network sees the queried domains and the proxy receives an IP address.
- DNS over UDP is affected by the TCP-only limitation. If a program explicitly queries a remote DNS server over UDP, that traffic is not captured.

Verify DNS separately from TCP. Use an IP echo service through ProxyChains and compare it with the direct result, then test name resolution behavior from the actual application rather than assuming one setting covers all programs.

## Which programs work

ProxyChains hooks dynamically linked C library calls. It generally works with simple compiled programs such as curl, wget, git over HTTPS, ssh, and many dynamically linked CLI tools. It often fails with:

- **Statically linked binaries**, including many Go programs and some self-contained builds that make raw syscalls.
- **Programs using `setuid` or file capabilities**, because the loader strips `LD_PRELOAD` for security.
- **Some complex runtimes and daemons** that spawn many processes or load networking libraries in unusual ways, as the upstream README warns.
- **UDP-based applications**, because only TCP is redirected.

For those cases, use a network-namespace, nftables, or TUN-based solution instead. The upstream README itself recommends iptables-based approaches when ProxyChains does not work.

Also note that `sudo proxychains4 command` may not behave as expected when the target binary is setuid or when sudo resets the environment. Prefer running the tool as your user and only using root where truly required.

## Verification and troubleshooting

Start with an IP check:

```bash
proxychains4 curl -sS https://api.ipify.org
```

Compare the result with your direct address and with the proxy IP from the ProxyJam dashboard. Then check the exit status and verbose output if the connection fails:

```bash
proxychains4 -q curl -sS https://api.ipify.org
```

Without `-q`, ProxyChains prints diagnostic lines showing which config file and chain mode it loaded and connection attempts. Common failures include a typo in the proxy line, wrong authentication order, a proxy that only allows certain source IPs, and using a program that bypasses libc.

Useful checks:

- `ldd $(which program)` shows whether a binary is dynamically linked; "not a dynamic executable" or "statically linked" means ProxyChains will not intercept it.
- `file $(which program)` and `getcap $(which program)` help identify static or capability-bearing binaries.
- For a chain that fails in strict mode, test each proxy in the list individually by temporarily reducing the list to one entry.

ProxyChains is a per-command wrapper, not a system-wide VPN. Each command needs the `proxychains4` prefix, it provides no encryption beyond the proxy protocol, and it does not hide local metadata such as traffic volume. Review [ProxyJam plans](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxychains-linux-chain-configuration) when you need multiple static endpoints for different chains.
