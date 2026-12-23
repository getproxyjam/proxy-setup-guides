---
title: "ProxyChains vs tun2socks: Per-Command or Whole Route"
description: "ProxyChains hooks one program's TCP connections. tun2socks sends routed traffic through a virtual network interface. Compare scope and limits."
sources:
  - "https://github.com/rofl0r/proxychains-ng"
  - "https://github.com/xjasonlyu/tun2socks"
  - "https://docs.kernel.org/networking/tuntap.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxychains-vs-tun2socks"
related:
  - "proxychains-linux-chain-configuration"
  - "linux-iptables-transparent-proxy"
  - "throne-proxy-client-tun-dns"
---

Use ProxyChains to send the TCP connections of one command through a proxy. Use tun2socks when you need to capture traffic at the network layer, including programs that ProxyChains cannot hook. The price of tun2socks is that you must manage a virtual interface and routes, usually with administrator rights.

| | ProxyChains-NG | tun2socks |
|---|---|---|
| Mechanism | Preloads a library into a dynamically linked program | Reads packets from a TUN interface |
| Scope | The command you launch | Whatever your routes send to the interface |
| Statically linked programs | Not captured | Captured if routed |
| UDP | Not proxied | Depends on the upstream proxy type and server |
| Upstream proxies | HTTP, SOCKS4, SOCKS4a, SOCKS5 | HTTP, SOCKS and others listed in its README |
| Platforms | Unix-like systems | Linux, macOS, Windows, FreeBSD, OpenBSD |

This page covers the [xjasonlyu/tun2socks](https://github.com/xjasonlyu/tun2socks) project. Other programs use the same name.

## When to pick which

- **ProxyChains:** a quick test with `curl`, `git` over HTTPS or a similar tool, without changing the rest of the system. Follow the [ProxyChains guide](../../proxy-setup/proxy-routing-tunneling/proxychains-linux-chain-configuration/).
- **tun2socks:** static binaries, several programs at once, or a gateway for other devices. Exclude the proxy server's own address from the tunnel route, or the connection loops into itself.

## What the setup involves

ProxyChains needs one configuration file with the proxy entry, then a prefix on the command:

```bash
proxychains4 curl https://api.ipify.org
```

tun2socks needs an interface, an address and a route first. On Linux the outline is:

```bash
sudo ip tuntap add mode tun dev tun0
sudo ip addr add 198.18.0.1/15 dev tun0
sudo ip link set dev tun0 up
sudo tun2socks --device tun0 --proxy socks5://203.0.113.10:1080
```

Nothing uses the tunnel until you add routes to `tun0`. Start with a route to a single test address and move the default route only after that works. To undo it, stop tun2socks and run `sudo ip link delete tun0`.

## Limits to know

An HTTP proxy tunnel carries TCP, so do not expect UDP through it with either tool. If you want a graphical client with a TUN mode, see [Throne](../../proxy-setup/proxy-routing-tunneling/throne-proxy-client-tun-dns/). ProxyJam [static residential (ISP) proxies](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=proxychains-vs-tun2socks) support HTTP and SOCKS5.
