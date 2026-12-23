---
title: "OpenVPN Proxy Setup with HTTP or SOCKS5"
description: "Route OpenVPN traffic through an HTTP CONNECT or SOCKS5 proxy with client flags and credential files. Verify the network path."
section: "proxy-routing-tunneling"
slug: "proxy-setup/proxy-routing-tunneling/openvpn-client-http-socks-proxy"
primary_keyword: "openvpn proxy"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://github.com/OpenVPN/openvpn/blob/master/src/openvpn/proxy.c"
  - "https://github.com/OpenVPN/openvpn/blob/master/src/openvpn/socks.c"
  - "https://github.com/OpenVPN/openvpn/blob/master/src/openvpn/options.c"
  - "https://openvpn.net/community-resources/reference-manual-for-openvpn-2-6/"
  - "https://openvpn.net/community-resources/how-to/"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=openvpn-client-http-socks-proxy"
related:
  - "socks5-proxy-configuration-fields"
  - "proxychains-linux-chain-configuration"
  - "proxifier-proxy-rules-dns-setup"
---

Add `http-proxy host port authfile` or `socks-proxy host port authfile` to the client `.ovpn` file, where the auth file holds the username and password on two lines. The HTTP option requires `proto tcp-client`, and the two options cannot be combined in one connection entry.

OpenVPN is a tunnel protocol, not a proxy-aware application in the browser sense. When you tell an OpenVPN client to use a proxy, the proxy carries the OpenVPN transport connection between the client and the OpenVPN server. The inner tunnel still does the encryption and carries all traffic that the VPN configuration routes into it. This distinction matters because the proxy only sees the address and port of your OpenVPN server, not the sites you visit inside the tunnel.

Typical uses are connecting from a network that only allows outbound traffic through an HTTP proxy, or chaining an OpenVPN connection over a SOCKS5 endpoint such as a static residential (ISP) proxy from [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=openvpn-client-http-socks-proxy). The OpenVPN client supports both HTTP proxying and SOCKS5 proxying natively; you do not need a separate transparent proxy wrapper for the VPN handshake.

## Which proxy options OpenVPN supports

OpenVPN 2.6 documents two relevant client options:

- `--http-proxy server port [authfile] [auth-method]` connects to the OpenVPN server through an HTTP proxy using the HTTP `CONNECT` method.
- `--socks-proxy server [port] [authfile]` connects through a SOCKS5 proxy. The port defaults to 1080 if omitted.

Both options accept credentials in a file containing the username and password on separate lines, or the keyword `stdin` to prompt interactively. The HTTP option also supports inline credentials with `--http-proxy-user-pass`, including inside an inline `<http-proxy-user-pass>` block in a config file. Authentication methods for the HTTP proxy include `none`, `basic`, `ntlm`, and several `auto` variants; choose the method your proxy expects.

In a configuration file, write the options without the leading `--`, one directive per line. In a shell command, include the dashes. These names are case-sensitive in config files.

## Command-line examples

Connect directly through an HTTP proxy with basic authentication:

```bash
openvpn --config client.ovpn \
  --http-proxy proxy.example.com 8080 \
  --http-proxy-user-pass /path/to/proxy-credentials.txt
```

Create the credentials file with two lines, username first, password second, and restrict its permissions:

```bash
printf '%s\n%s\n' 'user' 'pass' > /path/to/proxy-credentials.txt
chmod 600 /path/to/proxy-credentials.txt
```

Connect through a SOCKS5 proxy on the default port with a credentials file:

```bash
openvpn --config client.ovpn \
  --socks-proxy proxy.example.com 1080 /path/to/proxy-credentials.txt
```

To avoid exposing credentials in a process listing, prefer the credentials file over typing them on the command line. Some desktop NetworkManager and OpenVPN GUI integrations do not expose every proxy option in the graphical editor, so placing the directives in the `.ovpn` file is often simpler than fighting the GUI.

## Writing it into a client config

A minimal client configuration with proxy settings looks like this:

```text
client
dev tun
proto tcp-client
remote vpn.example.net 1194
ca ca.crt
cert client.crt
key client.key
http-proxy proxy.example.com 8080 auto
http-proxy-user-pass proxy-credentials.txt
```

For SOCKS5, replace the HTTP lines with:

```text
socks-proxy proxy.example.com 1080 proxy-credentials.txt
```

The credentials path is resolved relative to the directory where OpenVPN is started, or you can use an absolute path. Quote paths with spaces. If you use an inline credential block, the syntax is:

```text
<http-proxy-user-pass>
username
password
</http-proxy-user-pass>
```

Inline credentials make the config file sensitive; protect it with file permissions just as you would a private key.

## Transport choice matters

OpenVPN can carry its tunnel over UDP or TCP. An HTTP proxy works only with TCP transport: the client refuses to start with `http-proxy` unless the protocol is `tcp-client`. A SOCKS5 proxy is also simplest over TCP. With UDP transport, the SOCKS5 server has to support UDP relay. With SOCKS5 and a server that supports UDP ASSOCIATE, verify the specific combination in a test before relying on it.

Using TCP also interacts with performance: TCP over TCP can amplify retransmissions on lossy links. Expect slower throughput than a direct UDP connection, and keep the proxy path as short as practical.

## Verify the chain and troubleshoot

First confirm the proxy works independently from the OpenVPN client:

```bash
curl -x http://user:pass@proxy.example.com:8080 https://api.ipify.org
```

Then start OpenVPN with the proxy directives. In the client log, look for the proxy negotiation or connection lines near the start, followed by the TLS handshake with the VPN server. A successful log shows the initial connection moving from the proxy to the VPN server, then TLS session establishment and tunnel device configuration.

## Common errors

| Symptom or error | Cause | Fix |
|---|---|---|
| `--http-proxy MUST be used in TCP Client mode` | `proto udp` is still set | Set `proto tcp-client` and point `remote` at a TCP listener on the VPN server |
| `--http-proxy can not be used together with --socks-proxy` | Both directives are present for the same connection | Keep one of them |
| Log at `verb 2` or higher shows `Proxy requires authentication` | The HTTP proxy answered 407 | Supply an auth file with username on line one and password on line two; check the auth method |
| `HTTP proxy returned bad status` | The `CONNECT` request was answered with something other than 200, for example a blocked destination port | Set `verb 2` or higher to see the `HTTP proxy returned` line; ask whether `CONNECT` to your VPN port is allowed |
| `socks_username_password_auth: server refused the authentication` | The SOCKS5 server rejected the username or password | Check the two lines of the auth file and that the port is the SOCKS5 one |
| `recv_socks_reply: Socks proxy returned bad reply` | The SOCKS5 server did not complete the request to the VPN server | Confirm the proxy may reach that host and port |
| Tunnel comes up but no traffic flows | Routing or server-side push settings, after the proxy step already succeeded | Test the same profile without the proxy directives and compare routes |

Remember that the proxy sees the VPN server address, and the VPN server sees the traffic exiting the tunnel. The two layers provide different visibility and control. Use an endpoint you are authorized to use, and follow your organization's network policy along with [ProxyJam](https://proxyjam.com/pricing/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=openvpn-client-http-socks-proxy) terms when choosing an endpoint for the tunnel transport.
