---
title: "SOCKS4 vs SOCKS5: Differences and When to Use Each"
description: "SOCKS5 adds authentication methods, UDP association, IPv6 and domain name targets to SOCKS4. See when an older SOCKS4 setting still matters."
sources:
  - "https://www.openssh.com/txt/socks4.protocol"
  - "https://www.openssh.com/txt/socks4a.protocol"
  - "https://www.rfc-editor.org/rfc/rfc1928"
  - "https://www.rfc-editor.org/rfc/rfc1929"
  - "https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socks4-vs-socks5"
related:
  - "socks5-proxy-configuration-fields"
  - "proxychains-linux-chain-configuration"
  - "a-parser-proxy-checker-task-setup"
---

Choose SOCKS5 whenever both your software and the proxy support it. SOCKS4 has no password authentication, no UDP, and addresses targets by IPv4. Pick it only when an older program offers nothing else and your endpoint accepts it.

| | SOCKS4 | SOCKS4a | SOCKS5 |
|---|---|---|---|
| Target address | IPv4 | IPv4 or domain name | IPv4, IPv6 or domain name |
| Authentication | User ID field, no password | User ID field, no password | Negotiated methods, including username and password (RFC 1929) |
| Commands | `CONNECT`, `BIND` | `CONNECT`, `BIND` | `CONNECT`, `BIND`, `UDP ASSOCIATE` |
| Name resolution on the proxy | No | Yes | Yes, when the client sends a name |

## When to pick which

- **SOCKS5:** new setups, endpoints with a username and password, remote DNS.
- **SOCKS4a:** a legacy client that needs the proxy to resolve names.
- **SOCKS4:** a legacy client where nothing newer is selectable.

## Check which version a port accepts

cURL can speak all three, so you can test an endpoint before configuring an application:

```bash
curl --socks4 203.0.113.10:1080 https://api.ipify.org
curl --socks4a 203.0.113.10:1080 https://api.ipify.org
curl --socks5-hostname 203.0.113.10:1080 --proxy-user 'proxy_user' https://api.ipify.org
```

The version that prints the proxy's address is the one to select. In the last command cURL asks for the password, so it stays out of the shell history. `--socks5-hostname` sends the name to the proxy, while plain `--socks5` resolves it on your machine.

## Compatibility notes

A SOCKS4 client cannot talk to a SOCKS5-only listener just because the port is right: the handshakes differ. A SOCKS5 label also does not guarantee UDP, which the server must permit.

[ProxyChains-NG](../../proxy-setup/proxy-routing-tunneling/proxychains-linux-chain-configuration/) accepts `socks4`, `socks5` and `http` entries. With `proxy_dns` on, a `socks4` entry can pass the hostname to the proxy in the SOCKS4a way. For the fields a SOCKS5 form asks for, see [SOCKS5 configuration fields](../../proxy-setup/proxy-routing-tunneling/socks5-proxy-configuration-fields/). ProxyJam static residential proxies support [SOCKS5](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=socks4-vs-socks5) and HTTP.
